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
#include "tinyasr.h"

#define SAMPLE_RATE 16000
#define CHUNK_SAMPLES 160
#define PREBUF_SAMPLES 4800
#define MAX_REC_SAMPLES (SAMPLE_RATE * 120)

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
static float g_prebuf[PREBUF_SAMPLES];
static unsigned long g_pre_pos = 0;
static int g_pre_full = 0;
static float *g_rec = NULL;
static unsigned long g_rec_len = 0;
static unsigned long g_drain_pos = 0; /* next sample not yet drained for streaming */

static void *audio_worker(void *arg) {
    pa_simple *pa = (pa_simple *)arg;
    pthread_mutex_lock(&g_lock);
    if (!pa) {
        g_stream_error = 1;
        atomic_store(&g_recording, 0);
        g_worker_done = 1;
        g_stop_ack = g_stop_seq;
        pthread_cond_broadcast(&g_stop_cond);
        pthread_mutex_unlock(&g_lock);
        return NULL;
    }
    pthread_mutex_unlock(&g_lock);

    int16_t buf[CHUNK_SAMPLES];
    int err = 0;
    while (atomic_load(&g_running)) {
        if (pa_simple_read(pa, buf, sizeof(buf), &err) < 0) {
            fprintf(stderr, "blood-whisper: audio read error: %s\n", pa_strerror(err));
            pthread_mutex_lock(&g_lock);
            g_read_error = 1;
            atomic_store(&g_recording, 0);
            g_worker_done = 1;
            g_stop_ack = g_stop_seq;
            pthread_cond_broadcast(&g_stop_cond);
            pthread_mutex_unlock(&g_lock);
            break;
        }
        {
            // RMS of this chunk, compressed with a sqrt curve so quiet
            // speech still moves the capsule and loud peaks saturate.
            double sum_sq = 0.0;
            for (int i = 0; i < CHUNK_SAMPLES; i++) {
                double s = (double)buf[i] / 32768.0;
                sum_sq += s * s;
            }
            float raw = sqrtf((float)(sum_sq / CHUNK_SAMPLES) * 3.0f);
            if (raw > 1.0f) raw = 1.0f;
            float prev = atomic_load(&g_level);
            atomic_store(&g_level, 0.65f * raw + 0.35f * prev);
        }
        pthread_mutex_lock(&g_lock);
        for (int i = 0; i < CHUNK_SAMPLES; i++) {
            float s = (float)buf[i] / 32768.0f;
            if (atomic_load(&g_recording)) {
                if (g_rec_len >= MAX_REC_SAMPLES) {
                    g_too_long = 1;
                    atomic_store(&g_recording, 0);
                    break;
                }
                g_rec[g_rec_len++] = s;
            } else {
                g_prebuf[g_pre_pos++] = s;
                if (g_pre_pos >= PREBUF_SAMPLES) { g_pre_pos = 0; g_pre_full = 1; }
            }
        }
        if (!atomic_load(&g_recording)) {
            g_stop_ack = g_stop_seq;
            pthread_cond_broadcast(&g_stop_cond);
        }
        pthread_mutex_unlock(&g_lock);
    }
    pthread_mutex_lock(&g_lock);
    atomic_store(&g_recording, 0);
    atomic_store(&g_level, 0.0f);
    g_worker_done = 1;
    g_stop_ack = g_stop_seq;
    pthread_cond_broadcast(&g_stop_cond);
    pthread_mutex_unlock(&g_lock);
    pa_simple_free(pa);
    return NULL;
}

int blood_whisper_audio_init(void) {
    if (atomic_load(&g_running)) return 1;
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
    atomic_store(&g_running, 1);
    atomic_store(&g_recording, 0);
    g_worker_done = 0;
    g_stream_error = 0;
    g_read_error = 0;
    g_too_long = 0;
    g_pre_pos = 0;
    g_pre_full = 0;
    g_stop_seq = 0;
    g_stop_ack = 0;
    if (!pa) g_stream_error = 1;
    pthread_mutex_unlock(&g_lock);

    if (pthread_create(&g_thread, NULL, audio_worker, pa) != 0) {
        pthread_mutex_lock(&g_lock);
        atomic_store(&g_running, 0);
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
    if (!atomic_load(&g_running)) {
        pthread_mutex_unlock(&g_lock);
        return AUDIO_ERR;
    }
    int rc = g_stream_error ? AUDIO_ERR : AUDIO_OK;
    g_rec_len = 0;
    if (g_pre_full) {
        unsigned long tail = PREBUF_SAMPLES - g_pre_pos;
        memcpy(g_rec, g_prebuf + g_pre_pos, tail * sizeof(float));
        memcpy(g_rec + tail, g_prebuf, g_pre_pos * sizeof(float));
        g_rec_len = PREBUF_SAMPLES;
    } else if (g_pre_pos > 0) {
        memcpy(g_rec, g_prebuf, g_pre_pos * sizeof(float));
        g_rec_len = g_pre_pos;
    }
    g_pre_pos = 0;
    g_pre_full = 0;
    g_read_error = 0;
    g_too_long = 0;
    g_drain_pos = 0;
    atomic_store(&g_recording, 1);
    pthread_mutex_unlock(&g_lock);
    return rc;
}

int blood_whisper_audio_stop(void) {
    pthread_mutex_lock(&g_lock);
    atomic_store(&g_recording, 0);
    atomic_store(&g_level, 0.0f);
    g_stop_seq++;
    if (g_worker_done) g_stop_ack = g_stop_seq;
    pthread_cond_broadcast(&g_stop_cond);
    pthread_mutex_unlock(&g_lock);
    return 1;
}

int blood_whisper_audio_copy(float *dst, unsigned long capacity, unsigned long *out_len) {
    if (!dst || !out_len) return AUDIO_ERR;
    *out_len = 0;
    pthread_mutex_lock(&g_lock);
    if (!g_worker_done) {
        struct timespec deadline = { time(NULL) + 2, 0 };
        while (g_stop_ack < g_stop_seq && !g_worker_done) {
            if (pthread_cond_timedwait(&g_stop_cond, &g_lock, &deadline) == ETIMEDOUT) {
                g_read_error = 1;
                break;
            }
        }
    }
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
    return atomic_load(&g_level);
}

/* Copy only samples appended since the last drain, advancing the cursor.
   The full g_rec buffer is kept untouched for the final transcription. */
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
    if (!atomic_load(&g_running)) {
        pthread_mutex_unlock(&g_lock);
        return;
    }
    atomic_store(&g_running, 0);
    atomic_store(&g_recording, 0);
    atomic_store(&g_level, 0.0f);
    pthread_cond_broadcast(&g_stop_cond);
    pthread_mutex_unlock(&g_lock);
    pthread_join(g_thread, NULL);
    free(g_rec);
    g_rec = NULL;
}
