// What mach and `sysctl` say of a process, and what Swift and C have together: locks of four bytes, the environment and the
// arguments. Only what every machine says alike; the rest is an iPhone's, in `C/src/apple.c`.
#include "Mach.h"
#include <crt_externs.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <pthread.h>
#include <sys/sysctl.h>
#include <mach/mach.h>
#include <mach/mach_time.h>
#include <mach/mach_host.h>
#include <mach/clock.h>
#include <os/lock.h>
#include <os/os_sync_wait_on_address.h>
#include <unistd.h>
static void name(const char *n) {
    unsigned char b[1024]; size_t z = sizeof b; memset(b, 0, sizeof b); errno = 0;
    int r = sysctlbyname(n, b, &z, 0, 0);
    printf("%s %d %d %zu ", n, r, errno, r ? 0 : z);
    if (!r) { if (z == 4) printf("%d", *(int *)b); else if (z == 8) printf("%lld", *(long long *)b); else if (z != 16) printf("%s", b); }
    size_t want = 0; int r2 = sysctlbyname(n, 0, &want, 0, 0);
    int mib[12]; size_t m = 12; int r3 = sysctlnametomib(n, mib, &m);
    printf(" | %d %zu | %d", r2, want, r3); if (!r3) for (size_t i = 0; i < m; i++) printf(" %d", mib[i]);
    printf("\n");
}
int mach_calls(void) {
    const char *all[] = {"hw.machine", "hw.pagesize", "hw.pagesize32", "hw.cpufrequency", "hw.tbfrequency", "hw.cachelinesize", "hw.byteorder", "hw.cputype", "hw.cpusubtype", "hw.cpu64bit_capable",
        "hw.packages", "hw.epoch", "hw.vectorunit", "kern.ostype", "kern.osrelease", "kern.osrevision", "kern.boottime", "kern.argmax", "kern.ngroups", "kern.posix1version", "kern.job_control",
        "kern.saved_ids", "vm.pagesize", "nope.nope", "hw.nope", ""};
    for (size_t i = 0; i < sizeof all / sizeof *all; i++) name(all[i]);
    int mib[4] = {CTL_HW, HW_MEMSIZE, 0, 0}; long long mem = 0; size_t z = 4; errno = 0;
    int r = sysctl(mib, 2, &mem, &z, 0, 0); printf("short %d %d %zu\n", r, errno, z);
    int want[][2] = {{CTL_KERN,KERN_OSTYPE},{CTL_KERN,KERN_OSRELEASE},{CTL_KERN,KERN_OSREV},{CTL_KERN,KERN_ARGMAX},{CTL_HW,HW_MACHINE},{CTL_HW,HW_BYTEORDER},{CTL_HW,HW_PAGESIZE},{CTL_HW,HW_CPU_FREQ},{CTL_HW,HW_BUS_FREQ},{CTL_HW,HW_TB_FREQ},{CTL_HW,HW_MACHINE_ARCH},{CTL_HW,HW_CACHELINE},{CTL_USER,USER_CS_PATH},{CTL_USER,USER_LINE_MAX},{CTL_HW,99},{77,1}};
    for (size_t i = 0; i < sizeof want / sizeof *want; i++) { char b[512]; memset(b, 0, 512); size_t n = 512; errno = 0; r = sysctl(want[i], 2, b, &n, 0, 0); printf("%d.%d %d %d %zu %s\n", want[i][0], want[i][1], r, errno, n, n == 4 || n == 8 || n == 16 ? "" : b); if (n == 4) printf("  %d\n", *(int *)b); if (n == 8) printf("  %lld\n", *(long long *)b); }
    struct kinfo_proc k; int pm[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()}; z = sizeof k;
    r = sysctl(pm, 4, &k, &z, 0, 0); printf("proc %d %zu %d %d %d %d\n", r, z, k.kp_proc.p_pid == getpid(), k.kp_eproc.e_ppid == getppid(), k.kp_proc.p_stat, (k.kp_proc.p_flag & P_TRACED) != 0);
    printf("flags %x uid %d %d\n", k.kp_proc.p_flag & P_LP64, k.kp_eproc.e_ucred.cr_uid == getuid(), k.kp_eproc.e_pcred.p_ruid == getuid());
    printf("%d %d %d %lu %lu %d\n", mach_task_self() != 0, mach_host_self() != 0, mach_thread_self() == pthread_mach_thread_np(pthread_self()), vm_page_size, vm_page_mask, vm_page_shift);
    printf("%lu %lu %d\n", vm_kernel_page_size, vm_kernel_page_mask, vm_kernel_page_shift);
    vm_size_t p; r = host_page_size(mach_host_self(), &p); printf("%d %lu\n", r, p);
    host_basic_info_data_t h; mach_msg_type_number_t c = HOST_BASIC_INFO_COUNT; r = host_info(mach_host_self(), HOST_BASIC_INFO, (host_info_t)&h, &c); printf("host %d %u %x %x %d\n", r, c, h.cpu_type, h.cpu_subtype, h.max_cpus == h.logical_cpu);
    semaphore_t s; printf("sem %d", semaphore_create(mach_task_self(), &s, SYNC_POLICY_FIFO, 1)); printf(" %d", semaphore_wait(s)); mach_timespec_t w = {0, 1000000}; printf(" %d", semaphore_timedwait(s, w)); printf(" %d", semaphore_signal(s)); printf(" %d", semaphore_signal_all(s)); printf(" %d", semaphore_destroy(mach_task_self(), s)); printf(" %d", semaphore_wait(s)); printf(" %d\n", semaphore_destroy(mach_task_self(), s));
    for (int i = 0; i <= 57; i++) printf("%d %s\n", i, mach_error_string(i));
    printf("%s|%s|%s\n", mach_error_string(0x10000003), mach_error_string(0x10004003), mach_error_string(-1));
    printf("%s|%s|%s\n", mach_error_type(1), mach_error_type(0x10000003), mach_error_type(-1));
    mach_error("here", 4); mach_error("there", 0x10004003);
    vm_address_t at = 0; r = vm_allocate(mach_task_self(), &at, 100, VM_FLAGS_ANYWHERE); printf("vm %d %d %lu %d", r, at != 0, at % 16384, *(char *)at); *(char *)at = 3; printf(" %d", vm_protect(mach_task_self(), at, 100, 0, VM_PROT_READ)); printf(" %d", vm_deallocate(mach_task_self(), at, 100)); printf(" %d\n", vm_deallocate(mach_task_self(), 0, 0));
    uint64_t a = mach_absolute_time(); printf("%d ", mach_wait_until(a + 24000)); printf("%d %d\n", mach_absolute_time() >= a + 24000, mach_approximate_time() > 0);
    clock_serv_t cs; mach_timespec_t now; printf("%d ", host_get_clock_service(mach_host_self(), CALENDAR_CLOCK, &cs)); r = clock_get_time(cs, &now); printf("%d %d ", r, now.tv_sec > 1700000000); printf("%d\n", mach_port_deallocate(mach_task_self(), cs));
    struct task_basic_info b; c = TASK_BASIC_INFO_COUNT; r = task_info(mach_task_self(), TASK_BASIC_INFO, (task_info_t)&b, &c); printf("%d %u %d\n", r, c, b.resident_size > 0);
    struct mach_task_basic_info m; c = MACH_TASK_BASIC_INFO_COUNT; r = task_info(mach_task_self(), MACH_TASK_BASIC_INFO, (task_info_t)&m, &c); printf("%d %u %d %d\n", r, c, m.policy, m.suspend_count);
    c = 3; printf("%d\n", task_info(mach_task_self(), MACH_TASK_BASIC_INFO, (task_info_t)&m, &c));
    task_vm_info_data_t v; c = TASK_VM_INFO_COUNT; r = task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&v, &c); printf("%d %u %d %d\n", r, c, v.page_size, v.phys_footprint > 0);
    task_events_info_data_t e; c = TASK_EVENTS_INFO_COUNT; r = task_info(mach_task_self(), TASK_EVENTS_INFO, (task_info_t)&e, &c); printf("%d %u\n", r, c);
    task_thread_times_info_data_t tt; c = TASK_THREAD_TIMES_INFO_COUNT; r = task_info(mach_task_self(), TASK_THREAD_TIMES_INFO, (task_info_t)&tt, &c); printf("%d %u\n", r, c);
    thread_basic_info_data_t ti; c = THREAD_BASIC_INFO_COUNT; r = thread_info(mach_thread_self(), THREAD_BASIC_INFO, (thread_info_t)&ti, &c); printf("%d %u %d %d %d\n", r, c, ti.policy, ti.run_state, ti.flags);
    os_unfair_lock l = OS_UNFAIR_LOCK_INIT; os_unfair_lock_lock(&l); printf("%d ", os_unfair_lock_trylock(&l)); os_unfair_lock_assert_owner(&l); os_unfair_lock_unlock(&l); os_unfair_lock_assert_not_owner(&l); printf("%d\n", os_unfair_lock_trylock(&l));
    unsigned num = 5; errno = 0; printf("%d ", os_sync_wait_on_address(&num, 4, 4, 0)); printf("%d ", os_sync_wait_on_address_with_timeout(&num, 5, 4, 0, OS_CLOCK_MACH_ABSOLUTE_TIME, 1000000)); printf("%d ", errno); errno = 0; printf("%d ", os_sync_wake_by_address_any(&num, 4, 0)); printf("%d ", errno); errno = 0; printf("%d ", os_sync_wait_on_address(&num, 4, 3, 0)); printf("%d\n", errno);
    return 0;
}

int take(os_unfair_lock_t l, int *turn) {
    os_unfair_lock_lock(l);
    int had = (*turn)++;
    for (int i = 0; i < 3; i++) usleep(200);
    os_unfair_lock_unlock(l);
    return had;
}
const char *variable(const char *name) { return getenv(name); }
void set(const char *name, const char *value) {
    if (value) setenv(name, value, 1);
    else unsetenv(name);
}
int listed(const char *text) {
    int n = 0;
    for (char **at = *_NSGetEnviron(); *at; at++) n += !strcmp(*at, text);
    return n;
}
int arguments(void) { return *_NSGetArgc() == 1 && (*_NSGetArgv())[0] && !(*_NSGetArgv())[1] && **_NSGetProgname(); }
