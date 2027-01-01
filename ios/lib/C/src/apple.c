// What only Apple's systems have: mach's calls as far as they say something about this process, locks of four bytes,
// questions to the system by name, and lists that need no lock.
#include "kernel.h"
#include "waiting.h"
#include <crt_externs.h>
#include <errno.h>
#include <fcntl.h>
#include <libkern/OSAtomic.h>
#include <libkern/OSCacheControl.h>
#include <mach/clock.h>
#include <mach/mach.h>
#include <mach/mach_host.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#include <os/lock.h>
#include <os/os_sync_wait_on_address.h>
#include <os/proc.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/sysctl.h>
#include <sys/time.h>
#include <sys/utsname.h>
#include <unistd.h>

// An iPhone as `Darwin/Apple.swift` has it
#define CPUS 6
#define MEMORY (8L << 30)
#define PAGE 16384L

// ---- time ----

uint64_t mach_absolute_time(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW); }
uint64_t mach_approximate_time(void) { return mach_absolute_time(); }
uint64_t mach_continuous_time(void) { return mach_absolute_time(); }
uint64_t mach_continuous_approximate_time(void) { return mach_absolute_time(); }
kern_return_t mach_timebase_info(mach_timebase_info_t to) {
    to->numer = to->denom = 1;
    return KERN_SUCCESS;
}
kern_return_t mach_wait_until(uint64_t at) {
    uint64_t now;
    while ((now = mach_absolute_time()) < at) {
        struct timespec t = {(at - now) / 1000000000, (at - now) % 1000000000};
        nanosleep(&t, 0);
    }
    return KERN_SUCCESS;
}

// ---- what went wrong ----

static const char kernel_errors[] =
    "successful\0invalid address\0protection failure\0no space available\0invalid argument\0failure\0resource shortage\0not receiver\0no access\0"
    "memory failure\0memory error\0already in set\0not in set\0name exists\0aborted\0invalid name\0invalid task\0invalid right\0invalid value\0"
    "urefs overflow\0invalid capability\0right exists\0invalid host\0memory present\0memory data moved\0memory restart copy\0"
    "invalid processor set\0policy limit\0invalid policy\0invalid object\0already waiting\0default set\0exception protected\0invalid ledger\0"
    "invalid memory control\0invalid security\0not depressed\0object terminated\0lock set destroyed\0lock unstable\0lock owned by another\0"
    "lock owned by self\0semaphore destroyed\0RPC terminated\0terminate orphan\0let orphan continue\0service not supported\0remote node down\0"
    "thread not waiting\0operation timed out\0code signing error\0policy is static\0insufficient input buffer size\0denied by security policy\0"
    "missing kernel collection\0invalid kernel collection\0result not found\0access to unmapped guard-object slot attempted\0";

char *mach_error_type(mach_error_t e) {
    if (!(e & ~0x3fff)) return "(os/kern)";
    if ((e & ~0x3fff) == 0x10000000) return "(ipc/send)";
    if ((e & ~0x3fff) == 0x10004000) return "(ipc/rcv)";
    return "(?/?)";
}
char *mach_error_string(mach_error_t e) {
    static char text[80];
    if (e & ~0x3fff) __not_ready("mach_error_string", e);
    const char *at = kernel_errors;
    for (mach_error_t i = 0; i < e && *at; i++) at += strlen(at) + 1;
    if (!*at) return "unknown error code";
    snprintf(text, sizeof text, "(os/kern) %s", at);
    return text;
}
void mach_error(const char *what, mach_error_t e) { fprintf(stderr, "%s %s\n", what, mach_error_string(e)); }

// ---- this process, its thread and the machine ----

// Each has a number of its own, and there is nothing behind it: a thread's is its serial.
enum { HOST = 0x203, CLOCK_PORT = 0x303, CALENDAR_PORT = 0x403 };
mach_port_t mach_host_self(void) { return HOST; }
mach_port_t mach_thread_self(void) { return (mach_port_t)__native_current(1); }
boolean_t mach_task_is_self(task_name_t task) { return task == mach_task_self(); }
kern_return_t mach_port_deallocate(ipc_space_t task, mach_port_name_t port) { return KERN_SUCCESS; }
kern_return_t host_page_size(host_t host, vm_size_t *size) {
    *size = PAGE;
    return KERN_SUCCESS;
}
kern_return_t host_info(host_t host, host_flavor_t what, host_info_t to, mach_msg_type_number_t *count) {
    if (what != HOST_BASIC_INFO) __not_ready("host_info", what);
    if (*count < HOST_BASIC_INFO_COUNT) return KERN_FAILURE;
    struct host_basic_info info = {CPUS, CPUS, 0x7fffc000, CPU_TYPE_ARM64, CPU_SUBTYPE_ARM64E, 0, CPUS, CPUS, CPUS, CPUS, MEMORY};
    memcpy(to, &info, sizeof info);
    *count = HOST_BASIC_INFO_COUNT;
    return KERN_SUCCESS;
}
kern_return_t host_get_clock_service(host_t host, clock_id_t which, clock_serv_t *to) {
    if (which != SYSTEM_CLOCK && which != CALENDAR_CLOCK) return KERN_INVALID_ARGUMENT;
    *to = which == SYSTEM_CLOCK ? CLOCK_PORT : CALENDAR_PORT;
    return KERN_SUCCESS;
}
kern_return_t clock_get_time(clock_serv_t clock, mach_timespec_t *to) {
    if (clock != CLOCK_PORT && clock != CALENDAR_PORT) return KERN_INVALID_ARGUMENT;
    struct timespec t;
    clock_gettime(clock == CLOCK_PORT ? CLOCK_UPTIME_RAW : CLOCK_REALTIME, &t);
    to->tv_sec = (unsigned)t.tv_sec;
    to->tv_nsec = (clock_res_t)t.tv_nsec;
    return KERN_SUCCESS;
}

// Bytes of address space, of memory, and of what of it is shared with files
static void memory_of_process(uint64_t *all, uint64_t *here, uint64_t *shared) {
    char text[128];
    *all = *here = *shared = 0;
    int f = open("/proc/self/statm", O_RDONLY);
    if (f < 0) return;
    ssize_t n = read(f, text, sizeof text - 1);
    close(f);
    text[n > 0 ? n : 0] = 0;
    char *at = text;
    *all = strtoul(at, &at, 10) * 4096;
    *here = strtoul(at, &at, 10) * 4096;
    *shared = strtoul(at, &at, 10) * 4096;
}
static time_value_t value_of(struct timeval t) { return (time_value_t){(integer_t)t.tv_sec, t.tv_usec}; }

// Versions of `task_vm_info`, by how many words they have: who asks has room for one of them.
static const unsigned char vm_info_versions[] = {93, 89, 87, 86, 84, 42, 38, 36};

kern_return_t task_info(task_name_t task, task_flavor_t what, task_info_t to, mach_msg_type_number_t *count) {
    if (task != mach_task_self()) return KERN_INVALID_ARGUMENT;
    uint64_t all, here, shared;
    memory_of_process(&all, &here, &shared);
    struct rusage used;
    getrusage(RUSAGE_SELF, &used);
    uint64_t own = here > shared ? here - shared : 0, most = here > used.ru_maxrss ? here : used.ru_maxrss;
    union {
        struct task_basic_info_64 basic;
        struct mach_task_basic_info mach;
        struct task_events_info events;
        struct task_thread_times_info times;
        struct task_vm_info vm;
    } info;
    memset(&info, 0, sizeof info);
    unsigned words;
    switch (what) {
    case TASK_BASIC_INFO_64:
        info.basic.virtual_size = all;
        info.basic.resident_size = here;
        info.basic.policy = POLICY_TIMESHARE;
        words = TASK_BASIC_INFO_64_COUNT;
        break;
    case MACH_TASK_BASIC_INFO:
        info.mach.virtual_size = all;
        info.mach.resident_size = here;
        info.mach.resident_size_max = most;
        info.mach.policy = POLICY_TIMESHARE;
        words = MACH_TASK_BASIC_INFO_COUNT;
        break;
    case TASK_EVENTS_INFO:
        info.events.faults = (integer_t)(used.ru_minflt + used.ru_majflt);
        info.events.pageins = (integer_t)used.ru_majflt;
        info.events.csw = (integer_t)(used.ru_nvcsw + used.ru_nivcsw);
        words = TASK_EVENTS_INFO_COUNT;
        break;
    case TASK_THREAD_TIMES_INFO:
        info.times.user_time = value_of(used.ru_utime);
        info.times.system_time = value_of(used.ru_stime);
        words = TASK_THREAD_TIMES_INFO_COUNT;
        break;
    case TASK_VM_INFO:
        words = 0;
        for (size_t i = 0; !words && i < sizeof vm_info_versions; i++)
            if (vm_info_versions[i] <= *count) words = vm_info_versions[i];
        if (!words) return KERN_INVALID_ARGUMENT;
        info.vm.virtual_size = all;
        info.vm.page_size = 4096;
        info.vm.resident_size = here;
        info.vm.resident_size_peak = most;
        info.vm.internal = info.vm.phys_footprint = own;
        info.vm.internal_peak = most - own > shared ? most - shared : own;
        info.vm.external = info.vm.external_peak = shared;
        info.vm.ledger_phys_footprint_peak = (int64_t)info.vm.internal_peak;
        break;
    default: __not_ready("task_info", what);
    }
    if (*count < words) return KERN_INVALID_ARGUMENT;
    memcpy(to, &info, words * sizeof(integer_t));
    *count = words;
    return KERN_SUCCESS;
}
// Of this thread only: the others wait as long as somebody asks.
kern_return_t thread_info(thread_inspect_t thread, thread_flavor_t what, thread_info_t to, mach_msg_type_number_t *count) {
    if (what == THREAD_IDENTIFIER_INFO) {
        if (*count < THREAD_IDENTIFIER_INFO_COUNT) return KERN_INVALID_ARGUMENT;
        struct thread_identifier_info info = {thread, thread, 0};
        memcpy(to, &info, sizeof info);
        *count = THREAD_IDENTIFIER_INFO_COUNT;
        return KERN_SUCCESS;
    }
    if (what != THREAD_BASIC_INFO) __not_ready("thread_info", what);
    if (*count < THREAD_BASIC_INFO_COUNT) return KERN_INVALID_ARGUMENT;
    struct thread_basic_info info = {0};
    info.policy = POLICY_TIMESHARE;
    info.run_state = thread == mach_thread_self() ? TH_STATE_RUNNING : TH_STATE_WAITING;
    memcpy(to, &info, sizeof info);
    *count = THREAD_BASIC_INFO_COUNT;
    return KERN_SUCCESS;
}
size_t os_proc_available_memory(void) { return 2L << 30; }

// ---- memory ----

kern_return_t vm_allocate(vm_map_t task, vm_address_t *at, vm_size_t size, int how) {
    size = (size + PAGE - 1) & -PAGE;
    if (!(how & VM_FLAGS_ANYWHERE)) __not_ready("vm_allocate", how);
    if (!size) {
        *at = 0;
        return KERN_SUCCESS;
    }
    // Pages are larger there than here: what is before and after them goes back.
    char *got = mmap(0, size + PAGE, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
    if (got == MAP_FAILED) return KERN_NO_SPACE;
    char *to = (char *)(((unsigned long)got + PAGE - 1) & -PAGE);
    if (to != got) munmap(got, to - got);
    if (to != got + PAGE) munmap(to + size, got + PAGE - to);
    *at = (vm_address_t)to;
    return KERN_SUCCESS;
}
static void whole_pages(vm_address_t *at, vm_size_t *size) {
    vm_address_t end = (*at + *size + PAGE - 1) & -PAGE;
    *at &= -PAGE;
    *size = end - *at;
}
kern_return_t vm_deallocate(vm_map_t task, vm_address_t at, vm_size_t size) {
    if (!size) return KERN_SUCCESS;
    whole_pages(&at, &size);
    return munmap((void *)at, size) ? KERN_INVALID_ADDRESS : KERN_SUCCESS;
}
kern_return_t vm_protect(vm_map_t task, vm_address_t at, vm_size_t size, boolean_t most, vm_prot_t may) {
    if (most || (may & ~VM_PROT_ALL)) __not_ready("vm_protect", may);
    if (!size) return KERN_SUCCESS;
    whole_pages(&at, &size);
    return mprotect((void *)at, size, may) ? KERN_INVALID_ADDRESS : KERN_SUCCESS;
}
kern_return_t vm_copy(vm_map_t task, vm_address_t from, vm_size_t size, vm_address_t to) {
    memmove((void *)to, (void *)from, size);
    return KERN_SUCCESS;
}
kern_return_t vm_read_overwrite(vm_map_read_t task, vm_address_t from, vm_size_t size, vm_address_t to, vm_size_t *got) {
    *got = size;
    return vm_copy(task, from, size, to);
}

int sys_cache_control(int what, void *at, size_t n) { return 0; }
void sys_icache_invalidate(void *at, size_t n) {}
void sys_dcache_flush(void *at, size_t n) {}

// The one heap, under any name
struct _malloc_zone_t {
    const char *name;
};
static struct _malloc_zone_t zone = {"DefaultMallocZone"};
malloc_zone_t *malloc_default_zone(void) { return &zone; }
malloc_zone_t *malloc_default_purgeable_zone(void) { return &zone; }
malloc_zone_t *malloc_create_zone(vm_size_t size, unsigned how) { return calloc(1, sizeof(malloc_zone_t)); }
malloc_zone_t *malloc_zone_from_ptr(const void *at) { return at ? &zone : 0; }
void *malloc_zone_malloc(malloc_zone_t *z, size_t n) { return malloc(n); }
void *malloc_zone_calloc(malloc_zone_t *z, size_t count, size_t n) { return calloc(count, n); }
void *malloc_zone_valloc(malloc_zone_t *z, size_t n) { return valloc(n); }
void *malloc_zone_realloc(malloc_zone_t *z, void *at, size_t n) { return realloc(at, n); }
void *malloc_zone_memalign(malloc_zone_t *z, size_t align, size_t n) { return aligned_alloc(align, n); }
void malloc_zone_free(malloc_zone_t *z, void *at) { free(at); }
unsigned malloc_zone_batch_malloc(malloc_zone_t *z, size_t n, void **to, unsigned count) {
    for (unsigned i = 0; i < count; i++)
        if (!(to[i] = malloc(n))) return i;
    return count;
}
void malloc_zone_batch_free(malloc_zone_t *z, void **all, unsigned count) {
    for (unsigned i = 0; i < count; i++) free(all[i]);
}
// The blocks of a zone go with it there, and here nobody knows which they are.
void malloc_destroy_zone(malloc_zone_t *z) { __not_ready("malloc_destroy_zone", 0); }
size_t malloc_zone_pressure_relief(malloc_zone_t *z, size_t goal) { return 0; }
void malloc_set_zone_name(malloc_zone_t *z, const char *name) { z->name = name ? strdup(name) : 0; }
const char *malloc_get_zone_name(malloc_zone_t *z) { return z->name; }
bool malloc_zone_check(malloc_zone_t *z) { return 1; }

// ---- the program ----

char ***_NSGetEnviron(void) { return &environ; }
char ***_NSGetArgv(void) { return &__arguments; }
int *_NSGetArgc(void) { return &__argument_count; }
char **_NSGetProgname(void) { return (char **)&__progname; }

// ---- a lock of four bytes ----

// Who has it, and no room for who waits: they are all in one list that Swift has as well, told apart by where their lock is.
struct at_lock {
    struct waiting w;
    os_unfair_lock_t lock;
};
#ifdef __IN_SWIFT
#define AT_LOCKS ((struct waiting **)(__native_errno() + 2))
#else
static struct waiting *at_locks;
#define AT_LOCKS (&at_locks)
#endif
static uint32_t short_serial(void) { return (uint32_t)__native_current(1); }
_Noreturn static void misused(const char *why) { __native_fail(why, 133); }

bool os_unfair_lock_trylock(os_unfair_lock_t l) {
    if (l->_os_unfair_lock_opaque) return 0;
    l->_os_unfair_lock_opaque = short_serial();
    return 1;
}
void os_unfair_lock_lock(os_unfair_lock_t l) {
    if (l->_os_unfair_lock_opaque == short_serial()) misused("BUG IN CLIENT OF LIBPLATFORM: Trying to recursively lock an os_unfair_lock");
    while (!os_unfair_lock_trylock(l)) {
        struct at_lock me;
        me.lock = l;
        wait_begin(&me.w, AT_LOCKS);
        wait_end(&me.w, AT_LOCKS, 0);
    }
}
void os_unfair_lock_lock_with_flags(os_unfair_lock_t l, os_unfair_lock_flags_t how) { os_unfair_lock_lock(l); }
void os_unfair_lock_unlock(os_unfair_lock_t l) {
    if (l->_os_unfair_lock_opaque != short_serial()) misused("BUG IN CLIENT OF LIBPLATFORM: Unlock of an os_unfair_lock not owned by current thread");
    l->_os_unfair_lock_opaque = 0;
    for (struct waiting **at = AT_LOCKS; *at; at = &(*at)->next)
        if (((struct at_lock *)*at)->lock == l) {
            tell(at, 0);
            return;
        }
}
void os_unfair_lock_assert_owner(const os_unfair_lock *l) {
    if (l->_os_unfair_lock_opaque != short_serial()) misused("BUG IN CLIENT OF LIBPLATFORM: Lock unexpectedly not owned by current thread");
}
void os_unfair_lock_assert_not_owner(const os_unfair_lock *l) {
    if (l->_os_unfair_lock_opaque == short_serial()) misused("BUG IN CLIENT OF LIBPLATFORM: Lock unexpectedly owned by current thread");
}

// ---- waiting for a number in memory ----

struct at_address {
    struct waiting w;
    void *at;
};
static struct waiting *at_addresses;
static int who_waits_at(void *at) {
    int n = 0;
    for (struct waiting *w = at_addresses; w; w = w->next) n += ((struct at_address *)w)->at == at;
    return n;
}
static int wait_at(void *at, uint64_t value, size_t size, int how, unsigned long until) {
    if (!at || (size != 4 && size != 8) || (unsigned long)at % size || how & ~1) {
        errno = EINVAL;
        return -1;
    }
    if ((size == 4 ? *(uint32_t *)at == (uint32_t)value : *(uint64_t *)at == value)) {
        struct at_address me;
        me.at = at;
        wait_begin(&me.w, &at_addresses);
        if (!wait_end(&me.w, &at_addresses, until)) {
            errno = ETIMEDOUT;
            return -1;
        }
    }
    return who_waits_at(at);
}
int os_sync_wait_on_address(void *at, uint64_t value, size_t size, os_sync_wait_on_address_flags_t how) { return wait_at(at, value, size, how, 0); }
int os_sync_wait_on_address_with_deadline(void *at, uint64_t value, size_t size, os_sync_wait_on_address_flags_t how, os_clockid_t clock, uint64_t until) {
    if (clock != OS_CLOCK_MACH_ABSOLUTE_TIME || !until) {
        errno = EINVAL;
        return -1;
    }
    return wait_at(at, value, size, how, until);
}
int os_sync_wait_on_address_with_timeout(void *at, uint64_t value, size_t size, os_sync_wait_on_address_flags_t how, os_clockid_t clock, uint64_t ns) {
    return os_sync_wait_on_address_with_deadline(at, value, size, how, clock, ns ? mach_absolute_time() + ns : 0);
}
static int wake_at(void *at, int all) {
    int n = 0;
    for (struct waiting **p = &at_addresses; *p && (all || !n);)
        if (((struct at_address *)*p)->at == at) {
            tell(p, 0);
            n++;
        } else p = &(*p)->next;
    if (n) return 0;
    errno = ENOENT;
    return -1;
}
int os_sync_wake_by_address_any(void *at, size_t size, os_sync_wake_by_address_flags_t how) { return wake_at(at, 0); }
int os_sync_wake_by_address_all(void *at, size_t size, os_sync_wake_by_address_flags_t how) { return wake_at(at, 1); }

// ---- mach's semaphores ----

// Their numbers are ports', which end in 3; one that is over leaves its place to another.
struct semaphore {
    int count, used;
    struct waiting *line;
};
static struct semaphore *semaphores;
static unsigned semaphore_room;
#define SEMAPHORE(i) (((i) + 16) << 8 | 3)

static struct semaphore *semaphore_of(semaphore_t s) {
    unsigned i = (s >> 8) - 16;
    return (s & 0xff) == 3 && i < semaphore_room && semaphores[i].used ? &semaphores[i] : 0;
}
kern_return_t semaphore_create(task_t task, semaphore_t *to, int policy, int value) {
    if (value < 0 || policy < 0 || policy > SYNC_POLICY_PREPOST) return KERN_INVALID_ARGUMENT;
    unsigned i = 0;
    while (i < semaphore_room && semaphores[i].used) i++;
    if (i == semaphore_room) {
        unsigned room = i ? i * 2 : 8;
        // Who waits has where the line begins: the list stays where it is while somebody does.
        for (unsigned k = 0; k < i; k++)
            if (semaphores[k].line) __not_ready("more semaphores while one is waited for", i);
        struct semaphore *more = realloc(semaphores, room * sizeof *more);
        if (!more) return KERN_RESOURCE_SHORTAGE;
        memset(more + i, 0, (room - i) * sizeof *more);
        semaphores = more;
        semaphore_room = room;
    }
    semaphores[i] = (struct semaphore){value, 1, 0};
    *to = SEMAPHORE(i);
    return KERN_SUCCESS;
}
