#pragma once
#include <mach/mach_types.h>
#include <mach/message.h>
#include <mach/thread_switch.h>
kern_return_t task_for_pid(mach_port_name_t target_tport, int pid, mach_port_name_t *t);
kern_return_t task_name_for_pid(mach_port_name_t target_tport, int pid, mach_port_name_t *tn);
kern_return_t pid_for_task(mach_port_name_t t, int *x);
mach_port_name_t task_self_trap(void);
boolean_t swtch(void);
