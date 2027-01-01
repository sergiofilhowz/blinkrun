#pragma once
#include <mach/mach_types.h>
#include <mach/message.h>
#define SWITCH_OPTION_NONE 0
#define SWITCH_OPTION_DEPRESS 1
#define SWITCH_OPTION_WAIT 2
#define swtch_pri(pri) thread_switch(THREAD_NULL, SWITCH_OPTION_DEPRESS, 0)
kern_return_t thread_switch(mach_port_name_t thread_name, int option, mach_msg_timeout_t option_time);
