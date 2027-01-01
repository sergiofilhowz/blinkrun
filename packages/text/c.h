#include <stddef.h>
#include <stdint.h>

// Where the stack ends that this thread runs on, when a program has made that one itself; 0: it is
// the thread's own. Weak, so that all that read this file have one.
__attribute__((weak)) _Thread_local uintptr_t text_stack_end;

static inline uint64_t text_use_stack(uint64_t end) {
    uint64_t before = text_stack_end;
    text_stack_end = (uintptr_t)end;
    return before;
}

// How many bytes are left of it, or all ones.
static inline uint64_t text_stack_left(void) {
    if (text_stack_end == 0) {
        return UINT64_MAX;
    }
    uintptr_t here = (uintptr_t)__builtin_frame_address(0);
    return here > text_stack_end ? here - text_stack_end : 0;
}

// Tables that lie in the program as they are in `data`, and are read where they lie.
enum { TEXT_ZONES, TEXT_LOCALES, TEXT_TREES, TEXT_WORDS, TEXT_NAMES, TEXT_ORDERS, TEXT_KINDS, TEXT_RULES };
const uint8_t *text_table(uint32_t which, size_t *length);

static inline size_t text_table_length(uint32_t which) {
    size_t length = 0;
    text_table(which, &length);
    return length;
}

// A number of up to 8 bytes, little-endian; 0 past the end
static inline uint64_t text_table_get(uint32_t which, size_t at, size_t bytes) {
    size_t length = 0;
    const uint8_t *from = text_table(which, &length);
    uint64_t x = 0;
    if (bytes > 8 || at > length || bytes > length - at) return 0;
    for (size_t i = 0; i < bytes; i++) x |= (uint64_t)from[at + i] << 8 * i;
    return x;
}

// What was unpacked of them, which stays as long as the process does. Of two threads that come with
// the same, one is heard.
enum { TEXT_KEPT = 192 };
const uint8_t *text_kept(uint32_t which);
void text_keep(uint32_t which, const uint8_t *bytes, size_t length);
extern uint8_t *text_kept_all[TEXT_KEPT];

// A word of what is kept, which has to be there
static inline uint32_t text_kept_word(uint32_t which, size_t i) {
    return ((const uint32_t *)__atomic_load_n(&text_kept_all[which], __ATOMIC_ACQUIRE))[i];
}
