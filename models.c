#include <stdint.h>
#include <stddef.h>

static const uint8_t data_tinypar_tpar[] = {
#embed "models/tinypar.tpar"
};
const uint8_t* blood_whisper_tinypar_tpar_ptr(void) { return data_tinypar_tpar; }
uint64_t blood_whisper_tinypar_tpar_length(void) { return sizeof(data_tinypar_tpar); }

static const uint8_t data_silero_vad_onnx[] = {
#embed "models/silero_vad.onnx"
};
const uint8_t* blood_whisper_silero_vad_onnx_ptr(void) { return data_silero_vad_onnx; }
uint64_t blood_whisper_silero_vad_onnx_length(void) { return sizeof(data_silero_vad_onnx); }
