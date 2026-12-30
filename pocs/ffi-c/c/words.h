#ifndef WORDS_H
#define WORDS_H

#include <stddef.h>
#include <stdint.h>

#define WORDS_OK 0
#define WORDS_EMPTY 1
#define WORDS_NO_MEMORY 2

typedef struct words words;
typedef struct words_top words_top;

words *words_new(void);
void words_free(words *w);
int32_t words_add(words *w, const uint8_t *text, size_t len);
uint64_t words_total(const words *w);
uint64_t words_unique(const words *w);
uint64_t words_count(const words *w, const uint8_t *text, size_t len);

words_top *words_top_new(const words *w, uint64_t limit);
void words_top_free(words_top *top);
uint64_t words_top_len(const words_top *top);
uint64_t words_top_count(const words_top *top, uint64_t index);
uint64_t words_top_size(const words_top *top, uint64_t index);
uint64_t words_top_copy(const words_top *top, uint64_t index, uint8_t *out, size_t capacity);

int64_t words_live_blocks(void);
void words_fail_after(int64_t allocations);

#endif
