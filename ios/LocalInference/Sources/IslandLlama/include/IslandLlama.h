#ifndef ISLAND_LLAMA_H
#define ISLAND_LLAMA_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef struct island_llama island_llama;
typedef bool (*island_llama_cancelled)(void *state);
typedef void (*island_llama_piece)(const char *bytes, size_t length, void *state);

typedef enum {
    ISLAND_LLAMA_OK,
    ISLAND_LLAMA_INVALID_ARGUMENT,
    ISLAND_LLAMA_CONTEXT_ERROR,
    ISLAND_LLAMA_DECODE_ERROR,
    ISLAND_LLAMA_CANCELLED
} island_llama_result;

// Use one model on one worker. Cancel via the callback, then close on that worker.
island_llama *island_llama_open(const char *path, int32_t gpu_layers);
void island_llama_close(island_llama *engine);

// Accepts a formatted model prompt. Pieces can end with an incomplete UTF-8 sequence.
island_llama_result island_llama_generate(
    island_llama *engine, const char *prompt, int32_t max_new_tokens, uint32_t seed,
    island_llama_piece on_piece, island_llama_cancelled cancelled, void *state);

#endif
