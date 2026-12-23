#include "IslandLlama.h"

#if __has_include(<llama/llama.h>)
#include <llama/llama.h>
#include <llama/ggml-backend.h>
#else
#include <llama.h>
#include <ggml-backend.h>
#endif

#include <stdlib.h>
#include <string.h>

enum { context_size = 1024, max_prompt_bytes = 8192, piece_limit = 4096 };

struct island_llama {
    struct llama_model *model;
};

island_llama *island_llama_open(const char *path, int32_t gpu_layers) {
    if (!path || gpu_layers < 0) return NULL;
    island_llama *engine = calloc(1, sizeof(*engine));
    if (!engine) return NULL;
    ggml_backend_load_all();
    llama_backend_init();
    struct llama_model_params params = llama_model_default_params();
    params.n_gpu_layers = gpu_layers;
    engine->model = llama_model_load_from_file(path, params);
    if (!engine->model) {
        island_llama_close(engine);
        return NULL;
    }
    return engine;
}

void island_llama_close(island_llama *engine) {
    if (!engine) return;
    if (engine->model) llama_model_free(engine->model);
    llama_backend_free();
    free(engine);
}

island_llama_result island_llama_generate(
    island_llama *engine, const char *prompt, int32_t max_new_tokens, uint32_t seed,
    island_llama_piece on_piece, island_llama_cancelled cancelled, void *state) {
    if (!engine || !prompt || !on_piece || max_new_tokens < 1 || max_new_tokens > 256) {
        return ISLAND_LLAMA_INVALID_ARGUMENT;
    }
    size_t length = strnlen(prompt, max_prompt_bytes + 1);
    if (!length || length > max_prompt_bytes) return ISLAND_LLAMA_INVALID_ARGUMENT;
    if (cancelled && cancelled(state)) return ISLAND_LLAMA_CANCELLED;

    const struct llama_vocab *vocab = llama_model_get_vocab(engine->model);
    llama_token tokens[context_size];
    int32_t count = llama_tokenize(vocab, prompt, (int32_t)length, tokens,
                                  context_size - max_new_tokens, false, true);
    if (count <= 0) return ISLAND_LLAMA_INVALID_ARGUMENT;

    struct llama_context_params params = llama_context_default_params();
    params.n_ctx = context_size;
    params.n_batch = context_size;
    params.n_ubatch = 128;
    params.n_threads = 3;
    params.n_threads_batch = 3;
    params.abort_callback = cancelled;
    params.abort_callback_data = state;
    struct llama_context *context = llama_init_from_model(engine->model, params);
    if (!context) return ISLAND_LLAMA_CONTEXT_ERROR;

    struct llama_sampler *sampler = llama_sampler_chain_init(llama_sampler_chain_default_params());
    llama_sampler_chain_add(sampler, llama_sampler_init_top_k(20));
    llama_sampler_chain_add(sampler, llama_sampler_init_top_p(0.8f, 1));
    llama_sampler_chain_add(sampler, llama_sampler_init_temp(0.7f));
    llama_sampler_chain_add(sampler, llama_sampler_init_dist(seed));
    struct llama_batch batch = llama_batch_get_one(tokens, count);
    llama_token next;
    island_llama_result result = ISLAND_LLAMA_OK;
    for (int32_t index = 0; index < max_new_tokens; index++) {
        if (cancelled && cancelled(state)) {
            result = ISLAND_LLAMA_CANCELLED;
            break;
        }
        if (llama_decode(context, batch) != 0) {
            result = cancelled && cancelled(state) ? ISLAND_LLAMA_CANCELLED : ISLAND_LLAMA_DECODE_ERROR;
            break;
        }
        next = llama_sampler_sample(sampler, context, -1);
        if (llama_vocab_is_eog(vocab, next)) break;
        char bytes[piece_limit];
        int32_t size = llama_token_to_piece(vocab, next, bytes, sizeof(bytes), 0, false);
        if (size < 0) {
            result = ISLAND_LLAMA_DECODE_ERROR;
            break;
        }
        if (size > 0) on_piece(bytes, (size_t)size, state);
        batch = llama_batch_get_one(&next, 1);
    }
    llama_sampler_free(sampler);
    llama_free(context);
    return result;
}
