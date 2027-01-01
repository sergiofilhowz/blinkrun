#pragma once
#include <stdint.h>
uintptr_t pthread_stack_frame_decode_np(uintptr_t frame_addr, uintptr_t *return_addr);
