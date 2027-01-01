#pragma once
#include <mach/message.h>
typedef natural_t *thread_state_t;
typedef natural_t thread_state_data_t[1296];
typedef int thread_state_flavor_t;
typedef thread_state_flavor_t *exception_flavor_array_t;
typedef thread_state_flavor_t *thread_state_flavor_array_t;
#define THREAD_STATE_FLAVOR_LIST 0
#define THREAD_STATE_NONE 13
#define THREAD_STATE_MAX 1296
