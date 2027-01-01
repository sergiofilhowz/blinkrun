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
