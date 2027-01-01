#pragma once
#include <stdint.h>
typedef uint32_t removefile_flags_t;
typedef struct _removefile_state *removefile_state_t;
typedef int (*removefile_callback_t)(removefile_state_t state, const char *path, void *context);
#define REMOVEFILE_RECURSIVE (1 << 0)
#define REMOVEFILE_KEEP_PARENT (1 << 1)
#define REMOVEFILE_SECURE_7_PASS (1 << 2)
#define REMOVEFILE_SECURE_35_PASS (1 << 3)
#define REMOVEFILE_SECURE_1_PASS (1 << 4)
#define REMOVEFILE_SECURE_3_PASS (1 << 5)
#define REMOVEFILE_SECURE_1_PASS_ZERO (1 << 6)
#define REMOVEFILE_CROSS_MOUNT (1 << 7)
#define REMOVEFILE_ALLOW_LONG_PATHS (1 << 8)
#define REMOVEFILE_STATE_CONFIRM_CALLBACK 1
#define REMOVEFILE_STATE_CONFIRM_CONTEXT 2
#define REMOVEFILE_STATE_ERROR_CALLBACK 3
#define REMOVEFILE_STATE_ERROR_CONTEXT 4
#define REMOVEFILE_STATE_ERRNO 5
#define REMOVEFILE_STATE_STATUS_CALLBACK 6
#define REMOVEFILE_STATE_STATUS_CONTEXT 7
enum { REMOVEFILE_PROCEED = 0, REMOVEFILE_SKIP = 1, REMOVEFILE_STOP = 2 };
removefile_state_t removefile_state_alloc(void);
int removefile_state_free(removefile_state_t);
int removefile_state_get(removefile_state_t state, uint32_t key, void *dst);
int removefile_state_set(removefile_state_t state, uint32_t key, const void *value);
int removefile(const char *path, removefile_state_t state, removefile_flags_t flags);
int removefileat(int fd, const char *path, removefile_state_t state, removefile_flags_t flags);
int removefile_cancel(removefile_state_t state);
