#include <pulse/simple.h>
#include <pulse/error.h>
#include <pthread.h>
#include <stdatomic.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <time.h>
#include <math.h>
#include <unistd.h>
#include "tinyasr.h"

#define SAMPLE_RATE 16000
#define CHUNK_SAMPLES 160
#define PREBUF_SAMPLES 4800
#define MAX_REC_SAMPLES (SAMPLE_RATE * 120)
#define INV_32768 (1.0f / 32768.0f)

#define AUDIO_OK 0
#define AUDIO_ERR 1
#define AUDIO_TOO_LONG 2

static pthread_t g_thread;
static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t g_stop_cond = PTHREAD_COND_INITIALIZER;
static _Atomic int g_running = 0;
static _Atomic int g_recording = 0;
static _Atomic float g_level = 0.0f;
static int g_worker_done = 0;
static int g_stream_error = 0;
static int g_read_error = 0;
static int g_too_long = 0;
static unsigned long g_stop_seq = 0;
static unsigned long g_stop_ack = 0;
static int16_t g_prebuf[PREBUF_SAMPLES];
static unsigned long g_pre_pos = 0;
static int g_pre_full = 0;
static float *g_rec = NULL;
static unsigned long g_rec_len = 0;
static unsigned long g_drain_pos = 0; /* next sample not yet drained for streaming */

static float convert_and_rms(const int16_t *src, float *dst, int n) {
    float sum_sq = 0.0f;
    for (int i = 0; i < n; i++) {
        float s = (float)src[i] * INV_32768;
        dst[i] = s;
        sum_sq += s * s;
    }
    float raw = sqrtf((sum_sq / (float)n) * 3.0f);
    return raw > 1.0f ? 1.0f : raw;
}

static void convert_only(const int16_t *src, float *dst, unsigned long n) {
    for (unsigned long i = 0; i < n; i++) {
        dst[i] = (float)src[i] * INV_32768;
    }
}

static void prebuf_push_locked(const int16_t *src, unsigned long n) {
    unsigned long first = PREBUF_SAMPLES - g_pre_pos;
    if (n < first) {
        memcpy(g_prebuf + g_pre_pos, src, n * sizeof(int16_t));
        g_pre_pos += n;
    } else {
        memcpy(g_prebuf + g_pre_pos, src, first * sizeof(int16_t));
        unsigned long rem = n - first;
        if (rem > 0) {
            memcpy(g_prebuf, src + first, rem * sizeof(int16_t));
        }
        g_pre_pos = rem;
        g_pre_full = 1;
    }
}

static void wait_stop_ack_locked(void) {
    if (g_worker_done || !atomic_load_explicit(&g_running, memory_order_acquire) || g_stop_ack >= g_stop_seq) {
        return;
    }
    struct timespec deadline;
    clock_gettime(CLOCK_REALTIME, &deadline);
    deadline.tv_sec += 2;
    while (g_stop_ack < g_stop_seq && !g_worker_done) {
        if (pthread_cond_timedwait(&g_stop_cond, &g_lock, &deadline) == ETIMEDOUT) {
            g_read_error = 1;
            g_stop_ack = g_stop_seq; /* prevent double wait in audio_copy */
            break;
        }
    }
}

static void *audio_worker(void *arg) {
    pa_simple *pa = (pa_simple *)arg;
    pthread_mutex_lock(&g_lock);
    if (!pa) {
        g_stream_error = 1;
        atomic_store_explicit(&g_recording, 0, memory_order_release);
        g_worker_done = 1;
        g_stop_ack = g_stop_seq;
        pthread_cond_broadcast(&g_stop_cond);
        pthread_mutex_unlock(&g_lock);
        return NULL;
    }
    pthread_mutex_unlock(&g_lock);

    int16_t buf[CHUNK_SAMPLES];
    float fbuf[CHUNK_SAMPLES];
    int err = 0;

    while (atomic_load_explicit(&g_running, memory_order_acquire)) {
        if (pa_simple_read(pa, buf, sizeof(buf), &err) < 0) {
            fprintf(stderr, "blood-whisper: audio read error: %s\n", pa_strerror(err));
            pthread_mutex_lock(&g_lock);
            g_read_error = 1;
            atomic_store_explicit(&g_recording, 0, memory_order_release);
            atomic_store_explicit(&g_level, 0.0f, memory_order_relaxed);
            g_worker_done = 1;
            g_stop_ack = g_stop_seq;
            pthread_cond_broadcast(&g_stop_cond);
            pthread_mutex_unlock(&g_lock);
            break;
        }

        int was_rec = atomic_load_explicit(&g_recording, memory_order_relaxed);
        int converted = 0;
        float raw_level = 0.0f;
        if (was_rec) {
            raw_level = convert_and_rms(buf, fbuf, CHUNK_SAMPLES);
            converted = 1;
        }

        pthread_mutex_lock(&g_lock);
        int rec = atomic_load_explicit(&g_recording, memory_order_relaxed);
        if (rec) {
            if (!converted) {
                raw_level = convert_and_rms(buf, fbuf, CHUNK_SAMPLES);
            }
            unsigned long space = MAX_REC_SAMPLES - g_rec_len;
            unsigned long take = (unsigned long)CHUNK_SAMPLES <= space ? (unsigned long)CHUNK_SAMPLES : space;
            if (take > 0) {
                memcpy(g_rec + g_rec_len, fbuf, take * sizeof(float));
                g_rec_len += take;
            }
            if (take < (unsigned long)CHUNK_SAMPLES) {
                g_too_long = 1;
                atomic_store_explicit(&g_recording, 0, memory_order_release);
                atomic_store_explicit(&g_level, 0.0f, memory_order_relaxed);
                rec = 0;
            } else {
                float prev = atomic_load_explicit(&g_level, memory_order_relaxed);
                atomic_store_explicit(&g_level, 0.65f * raw_level + 0.35f * prev, memory_order_relaxed);
            }
        } else {
            prebuf_push_locked(buf, CHUNK_SAMPLES);
        }
        if (!rec && g_stop_ack < g_stop_seq) {
            g_stop_ack = g_stop_seq;
            pthread_cond_broadcast(&g_stop_cond);
        }
        pthread_mutex_unlock(&g_lock);
    }

    pthread_mutex_lock(&g_lock);
    atomic_store_explicit(&g_recording, 0, memory_order_release);
    atomic_store_explicit(&g_level, 0.0f, memory_order_relaxed);
    g_worker_done = 1;
    g_stop_ack = g_stop_seq;
    pthread_cond_broadcast(&g_stop_cond);
    pthread_mutex_unlock(&g_lock);
    pa_simple_free(pa);
    return NULL;
}

int blood_whisper_audio_init(void) {
    if (atomic_load_explicit(&g_running, memory_order_acquire)) return 1;
    g_rec = (float *)malloc(MAX_REC_SAMPLES * sizeof(float));
    if (!g_rec) return 0;

    pa_sample_spec ss = { PA_SAMPLE_S16LE, SAMPLE_RATE, 1 };
    pa_buffer_attr attr;
    memset(&attr, 0, sizeof(attr));
    attr.maxlength = (uint32_t)-1;
    attr.fragsize = CHUNK_SAMPLES * sizeof(int16_t);

    int pa_err = 0;
    pa_simple *pa = pa_simple_new(NULL, "blood-whisper", PA_STREAM_RECORD, NULL, "record", &ss, NULL, &attr, &pa_err);
    if (!pa) fprintf(stderr, "blood-whisper: audio stream error: %s\n", pa_strerror(pa_err));

    pthread_mutex_lock(&g_lock);
    atomic_store_explicit(&g_running, 1, memory_order_release);
    atomic_store_explicit(&g_recording, 0, memory_order_release);
    atomic_store_explicit(&g_level, 0.0f, memory_order_relaxed);
    g_worker_done = 0;
    g_stream_error = pa ? 0 : 1;
    g_read_error = 0;
    g_too_long = 0;
    g_pre_pos = 0;
    g_pre_full = 0;
    g_rec_len = 0;
    g_drain_pos = 0;
    g_stop_seq = 0;
    g_stop_ack = 0;
    pthread_mutex_unlock(&g_lock);

    if (pthread_create(&g_thread, NULL, audio_worker, pa) != 0) {
        pthread_mutex_lock(&g_lock);
        atomic_store_explicit(&g_running, 0, memory_order_release);
        pthread_mutex_unlock(&g_lock);
        if (pa) pa_simple_free(pa);
        free(g_rec);
        g_rec = NULL;
        return 0;
    }
    return 1;
}

int blood_whisper_audio_start(void) {
    pthread_mutex_lock(&g_lock);
    if (!atomic_load_explicit(&g_running, memory_order_acquire) || !g_rec) {
        pthread_mutex_unlock(&g_lock);
        return AUDIO_ERR;
    }
    int rc = g_stream_error ? AUDIO_ERR : AUDIO_OK;
    g_rec_len = 0;
    if (g_pre_full) {
        unsigned long tail = PREBUF_SAMPLES - g_pre_pos;
        convert_only(g_prebuf + g_pre_pos, g_rec, tail);
        if (g_pre_pos > 0) {
            convert_only(g_prebuf, g_rec + tail, g_pre_pos);
        }
        g_rec_len = PREBUF_SAMPLES;
    } else if (g_pre_pos > 0) {
        convert_only(g_prebuf, g_rec, g_pre_pos);
        g_rec_len = g_pre_pos;
    }
    g_pre_pos = 0;
    g_pre_full = 0;
    g_read_error = 0;
    g_too_long = 0;
    g_drain_pos = 0;
    atomic_store_explicit(&g_level, 0.0f, memory_order_relaxed);
    atomic_store_explicit(&g_recording, 1, memory_order_release);
    pthread_mutex_unlock(&g_lock);
    return rc;
}

int blood_whisper_audio_stop(void) {
    pthread_mutex_lock(&g_lock);
    int was_rec = atomic_exchange_explicit(&g_recording, 0, memory_order_acq_rel);
    atomic_store_explicit(&g_level, 0.0f, memory_order_relaxed);
    if (was_rec) {
        g_stop_seq++;
        if (g_worker_done || !atomic_load_explicit(&g_running, memory_order_acquire)) {
            g_stop_ack = g_stop_seq;
        } else {
            pthread_cond_broadcast(&g_stop_cond);
            wait_stop_ack_locked();
        }
    }
    pthread_mutex_unlock(&g_lock);
    return 1;
}

int blood_whisper_audio_copy(float *dst, unsigned long capacity, unsigned long *out_len) {
    if (!dst || !out_len) return AUDIO_ERR;
    *out_len = 0;
    pthread_mutex_lock(&g_lock);
    wait_stop_ack_locked();
    int rc = AUDIO_OK;
    if (g_stream_error || g_read_error) rc = AUDIO_ERR;
    else if (g_too_long || capacity < g_rec_len) rc = AUDIO_TOO_LONG;
    if (rc == AUDIO_OK && g_rec_len > 0) {
        memcpy(dst, g_rec, g_rec_len * sizeof(float));
        *out_len = g_rec_len;
    }
    pthread_mutex_unlock(&g_lock);
    return rc;
}

const float *blood_whisper_audio_ptr(void) {
    pthread_mutex_lock(&g_lock);
    const float *p = g_rec;
    pthread_mutex_unlock(&g_lock);
    return p;
}

float blood_whisper_audio_level(void) {
    return atomic_load_explicit(&g_level, memory_order_relaxed);
}

/* Copy only samples appended since the last drain, advancing the cursor.
   The full g_rec buffer is kept untouched for the fallback transcription. */
int blood_whisper_audio_drain_new(float *dst, unsigned long capacity, unsigned long *out_len) {
    if (!dst || !out_len) return AUDIO_ERR;
    *out_len = 0;
    pthread_mutex_lock(&g_lock);
    unsigned long avail = g_rec_len > g_drain_pos ? g_rec_len - g_drain_pos : 0;
    unsigned long n = avail < capacity ? avail : capacity;
    if (n > 0) {
        memcpy(dst, g_rec + g_drain_pos, n * sizeof(float));
        g_drain_pos += n;
        *out_len = n;
    }
    pthread_mutex_unlock(&g_lock);
    return AUDIO_OK;
}

/* Atomic file writer used by write_embedded in main.blood. */
int blood_whisper_write_file(const char *path, const uint8_t *data, unsigned long len) {
    if (!path || (!data && len > 0)) {
        return -1;
    }

    char stack_tmp[512];
    char *tmp = stack_tmp;
    int needed = snprintf(stack_tmp, sizeof(stack_tmp), "%s.tmp.%ld", path, (long)getpid());
    if (needed < 0) {
        return -1;
    }
    if ((size_t)needed >= sizeof(stack_tmp)) {
        tmp = (char *)malloc((size_t)needed + 1);
        if (!tmp) {
            return -1;
        }
        snprintf(tmp, (size_t)needed + 1, "%s.tmp.%ld", path, (long)getpid());
    }

    FILE *f = fopen(tmp, "wb");
    if (!f) {
        if (tmp != stack_tmp) free(tmp);
        return -1;
    }

    int ok = 1;
    if (len > 0 && fwrite(data, 1, (size_t)len, f) != (size_t)len) {
        ok = 0;
    }
    if (ok && fflush(f) != 0) {
        ok = 0;
    }
    if (fclose(f) != 0) {
        ok = 0;
    }
    if (!ok || rename(tmp, path) != 0) {
        remove(tmp);
        if (tmp != stack_tmp) free(tmp);
        return -1;
    }

    if (tmp != stack_tmp) free(tmp);
    return 0;
}

/* Streaming session glue: keeps the TinyASR callback signature (a clock
   function pointer) in C, so main.blood can drive sessions through plain
   u64 handles like tinyasr_file. clock is NULL (no timestamps needed). */
tinyasr_session *blood_whisper_stream_new(tinyasr_models *m, const char *lang, char *err, size_t err_len) {
    return tinyasr_session_new(m, lang, NULL, 0, 0, err, err_len);
}
const char *blood_whisper_stream_push(tinyasr_session *s, const float *pcm, size_t n) {
    return tinyasr_session_push(s, pcm, n);
}
const char *blood_whisper_stream_finish(tinyasr_session *s) {
    return tinyasr_session_finish(s);
}
void blood_whisper_stream_free(tinyasr_session *s) {
    tinyasr_session_free(s);
}

unsigned long blood_whisper_audio_len(void) {
    pthread_mutex_lock(&g_lock);
    unsigned long n = g_rec_len;
    pthread_mutex_unlock(&g_lock);
    return n;
}

void blood_whisper_audio_shutdown(void) {
    pthread_mutex_lock(&g_lock);
    if (!atomic_load_explicit(&g_running, memory_order_acquire)) {
        pthread_mutex_unlock(&g_lock);
        return;
    }
    atomic_store_explicit(&g_running, 0, memory_order_release);
    atomic_store_explicit(&g_recording, 0, memory_order_release);
    atomic_store_explicit(&g_level, 0.0f, memory_order_relaxed);
    pthread_cond_broadcast(&g_stop_cond);
    pthread_mutex_unlock(&g_lock);
    pthread_join(g_thread, NULL);
    free(g_rec);
    g_rec = NULL;
}