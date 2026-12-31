#include <stdint.h>
#include <stddef.h>

static const uint8_t data_start_wav[] = {
#embed "sounds/start.wav"
};
const uint8_t* blood_whisper_start_wav_ptr(void) { return data_start_wav; }
uint64_t blood_whisper_start_wav_length(void) { return sizeof(data_start_wav); }

static const uint8_t data_stop_wav[] = {
#embed "sounds/stop.wav"
};
const uint8_t* blood_whisper_stop_wav_ptr(void) { return data_stop_wav; }
uint64_t blood_whisper_stop_wav_length(void) { return sizeof(data_stop_wav); }

static const uint8_t data_cancel_wav[] = {
#embed "sounds/cancel.wav"
};
const uint8_t* blood_whisper_cancel_wav_ptr(void) { return data_cancel_wav; }
uint64_t blood_whisper_cancel_wav_length(void) { return sizeof(data_cancel_wav); }

static const uint8_t data_error_wav[] = {
#embed "sounds/error.wav"
};
const uint8_t* blood_whisper_error_wav_ptr(void) { return data_error_wav; }
uint64_t blood_whisper_error_wav_length(void) { return sizeof(data_error_wav); }
