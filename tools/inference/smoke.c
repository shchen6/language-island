#include "IslandLlama.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

struct sample {
    size_t pieces;
    size_t cancel_after;
    double started;
    double first_piece;
};

static double seconds(void) {
    struct timespec time;
    clock_gettime(CLOCK_MONOTONIC, &time);
    return time.tv_sec + time.tv_nsec / 1e9;
}

static void emit(const char *bytes, size_t length, void *opaque) {
    struct sample *sample = opaque;
    if (sample->pieces++ == 0) sample->first_piece = seconds();
    fwrite(bytes, 1, length, stdout);
}

static bool cancelled(void *opaque) {
    const struct sample *sample = opaque;
    return sample->cancel_after && sample->pieces >= sample->cancel_after;
}

int main(int argc, char *argv[]) {
    if (argc < 2) return EXIT_FAILURE;
    double start = seconds();
    island_llama *model = island_llama_open(argv[1], 0);
    if (!model) return EXIT_FAILURE;
    printf("load_seconds=%.3f\n", seconds() - start);
    const char *requests[] = {
        "用香港粵語答一句：喺茶餐廳點一杯凍奶茶，可以點講？",
        "日本語で、駅員にトイレの場所を丁寧に尋ねる一文を書いてください。",
        "한국어로 식당에서 물을 정중하게 부탁하는 문장을 하나 써 주세요.",
    };
    const char **prompts = requests;
    size_t count = sizeof(requests) / sizeof(*requests);
    if (argc > 2) {
        prompts = (const char **)(argv + 2);
        count = (size_t)(argc - 2);
    }
    int status = EXIT_SUCCESS;
    for (size_t i = 0; i < count; i++) {
        char prompt[8192];
        snprintf(prompt, sizeof(prompt),
                 "<|im_start|>user\n%s /no_think<|im_end|>\n"
                 "<|im_start|>assistant\n<think>\n\n</think>\n\n", prompts[i]);
        struct sample sample = { .started = seconds() };
        printf("sample=%zu\n", i + 1);
        island_llama_result result = island_llama_generate(model, prompt, 48, 42, emit, cancelled, &sample);
        printf("\nresult=%d pieces=%zu first_piece_seconds=%.3f total_seconds=%.3f\n",
               result, sample.pieces, sample.pieces ? sample.first_piece - sample.started : 0, seconds() - sample.started);
        fflush(stdout);
        if (result != ISLAND_LLAMA_OK || !sample.pieces) status = EXIT_FAILURE;
    }
    if (argc > 2) {
        island_llama_close(model);
        return status;
    }
    struct sample stop = { .cancel_after = 1 };
    const char *cancel_prompt = "<|im_start|>user\nList five colors. /no_think<|im_end|>\n<|im_start|>assistant\n";
    island_llama_result cancellation = island_llama_generate(model, cancel_prompt, 48, 42, emit, cancelled, &stop);
    printf("\ncancellation_result=%d pieces=%zu\n", cancellation, stop.pieces);
    if (cancellation != ISLAND_LLAMA_CANCELLED || stop.pieces != 1) status = EXIT_FAILURE;
    island_llama_close(model);
    return status;
}
