#pragma once
#include <mach/mach_types.h>
#include <mach/vm_page_size.h>
#include <stdarg.h>
// What these ports are told apart by; nothing is sent through them.
extern mach_port_t mach_task_self_;
#define mach_task_self() mach_task_self_
#define current_task() mach_task_self()
extern mach_port_t bootstrap_port;
mach_port_t mach_host_self(void);
mach_port_t mach_thread_self(void);
boolean_t mach_task_is_self(task_name_t task);
kern_return_t host_page_size(host_t host, vm_size_t *size);
