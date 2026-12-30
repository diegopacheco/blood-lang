#include "words.h"

#include <stdlib.h>
#include <string.h>

#define FIRST_CAPACITY 64

typedef struct entry {
    struct entry *next;
    uint8_t *text;
    size_t len;
    uint64_t count;
} entry;

struct words {
    entry **buckets;
    size_t capacity;
    size_t unique;
    uint64_t total;
};

struct words_top {
    const entry **entries;
    size_t len;
};

static _Thread_local int64_t live_blocks = 0;
static _Thread_local int64_t allowed = -1;

static void *take(size_t count, size_t size) {
    if (allowed == 0) return NULL;
    if (allowed > 0) allowed--;
    void *block = calloc(count, size);
    if (block != NULL) live_blocks++;
    return block;
}

static void give(void *block) {
    if (block == NULL) return;
    live_blocks--;
    free(block);
}

static uint64_t hash(const uint8_t *text, size_t len) {
    uint64_t value = 14695981039346656037u;
    for (size_t i = 0; i < len; i++) value = (value ^ text[i]) * 1099511628211u;
    return value;
}

static entry *find(const words *w, const uint8_t *text, size_t len) {
    entry *e = w->buckets[hash(text, len) % w->capacity];
    while (e != NULL && (e->len != len || memcmp(e->text, text, len) != 0)) e = e->next;
    return e;
}

static void grow(words *w) {
    size_t capacity = w->capacity * 2;
    entry **buckets = take(capacity, sizeof(entry *));
    if (buckets == NULL) return;
    for (size_t i = 0; i < w->capacity; i++) {
        entry *e = w->buckets[i];
        while (e != NULL) {
            entry *next = e->next;
            size_t slot = hash(e->text, e->len) % capacity;
            e->next = buckets[slot];
            buckets[slot] = e;
            e = next;
        }
    }
    give(w->buckets);
    w->buckets = buckets;
    w->capacity = capacity;
}

words *words_new(void) {
    words *w = take(1, sizeof(words));
    if (w == NULL) return NULL;
    w->buckets = take(FIRST_CAPACITY, sizeof(entry *));
    if (w->buckets == NULL) {
        give(w);
        return NULL;
    }
    w->capacity = FIRST_CAPACITY;
    return w;
}

void words_free(words *w) {
    for (size_t i = 0; i < w->capacity; i++) {
        entry *e = w->buckets[i];
        while (e != NULL) {
            entry *next = e->next;
            give(e->text);
            give(e);
            e = next;
        }
    }
    give(w->buckets);
    give(w);
}

int32_t words_add(words *w, const uint8_t *text, size_t len) {
    if (len == 0) return WORDS_EMPTY;
    entry *e = find(w, text, len);
    if (e == NULL) {
        e = take(1, sizeof(entry));
        if (e == NULL) return WORDS_NO_MEMORY;
        e->text = take(len, 1);
        if (e->text == NULL) {
            give(e);
            return WORDS_NO_MEMORY;
        }
        memcpy(e->text, text, len);
        e->len = len;
        if (w->unique >= w->capacity) grow(w);
        size_t slot = hash(text, len) % w->capacity;
        e->next = w->buckets[slot];
        w->buckets[slot] = e;
        w->unique++;
    }
    e->count++;
    w->total++;
    return WORDS_OK;
}

uint64_t words_total(const words *w) { return w->total; }

uint64_t words_unique(const words *w) { return w->unique; }

uint64_t words_count(const words *w, const uint8_t *text, size_t len) {
    if (len == 0) return 0;
    const entry *e = find(w, text, len);
    return e == NULL ? 0 : e->count;
}

static int by_count(const void *left, const void *right) {
    const entry *a = *(const entry *const *)left;
    const entry *b = *(const entry *const *)right;
    if (a->count != b->count) return a->count < b->count ? 1 : -1;
    int order = memcmp(a->text, b->text, a->len < b->len ? a->len : b->len);
    if (order != 0) return order;
    return (a->len > b->len) - (a->len < b->len);
}

words_top *words_top_new(const words *w, uint64_t limit) {
    words_top *top = take(1, sizeof(words_top));
    if (top == NULL) return NULL;
    top->entries = take(w->unique + 1, sizeof(entry *));
    if (top->entries == NULL) {
        give(top);
        return NULL;
    }
    size_t found = 0;
    for (size_t i = 0; i < w->capacity; i++)
        for (const entry *e = w->buckets[i]; e != NULL; e = e->next) top->entries[found++] = e;
    qsort(top->entries, found, sizeof(entry *), by_count);
    top->len = found < limit ? found : (size_t)limit;
    return top;
}

void words_top_free(words_top *top) {
    give(top->entries);
    give(top);
}

uint64_t words_top_len(const words_top *top) { return top->len; }

uint64_t words_top_count(const words_top *top, uint64_t index) {
    return index < top->len ? top->entries[index]->count : 0;
}

uint64_t words_top_size(const words_top *top, uint64_t index) {
    return index < top->len ? top->entries[index]->len : 0;
}

uint64_t words_top_copy(const words_top *top, uint64_t index, uint8_t *out, size_t capacity) {
    if (index >= top->len || top->entries[index]->len > capacity) return 0;
    memcpy(out, top->entries[index]->text, top->entries[index]->len);
    return top->entries[index]->len;
}

int64_t words_live_blocks(void) { return live_blocks; }

void words_fail_after(int64_t allocations) { allowed = allocations; }
