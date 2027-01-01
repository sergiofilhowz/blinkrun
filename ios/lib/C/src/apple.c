// What only Apple's systems have: mach's calls as far as they say something about this process, locks of four bytes,
// questions to the system by name, and lists that need no lock.
#include "kernel.h"
#include "waiting.h"
#include <crt_externs.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <libkern/OSAtomic.h>
#include <limits.h>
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
#include <sys/param.h>
#include <sys/resource.h>
#include <sys/stat.h>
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

static const char send_errors[] =
    "no error\0send in progress\0invalid data\0invalid destination port\0timed out\0invalid voucher\0unused error\0interrupted\0msg too small\0"
    "invalid reply port\0invalid port right\0invalid notify port\0invalid memory\0no msg buffer\0msg too large\0invalid msg-type\0"
    "invalid msg-header\0invalid msg-trailer\0invalid context for reply\0unused error\0unused error\0out-of-line buffer too large\0"
    "destination does not accept OOL ports\0";
static const char receive_errors[] =
    "no error\0receive in progress\0invalid name\0timed out\0msg too large\0interrupted\0port changed\0invalid notify port\0invalid data\0"
    "port died\0port in set\0header error\0body error\0invalid scatter list entry\0overwrite region too small\0invalid msg-trailer\0"
    "DIPC transport error\0";

char *mach_error_type(mach_error_t e) {
    if (!(e & ~0x3fff)) return "(os/kern)";
    if ((e & ~0x3fff) == 0x10000000) return "(ipc/send)";
    if ((e & ~0x3fff) == 0x10004000) return "(ipc/rcv)";
    return "(?/?)";
}
char *mach_error_string(mach_error_t e) {
    // Each stays what it was.
    static char *said[3][64];
    char *type = mach_error_type(e);
    if (type[1] == '?') return 0;
    int kind = type[1] == 'o' ? 0 : type[5] == 's' ? 1 : 2;
    const char *at = kind == 0 ? kernel_errors : kind == 1 ? send_errors : receive_errors;
    for (int i = e & 0x3fff; i && *at; i--) at += strlen(at) + 1;
    if (!*at) return "unknown error code";
    char **to = &said[kind][e & 0x3fff];
    if (!*to) asprintf(to, "%s %s", type, at);
    return *to;
}
void mach_error(const char *what, mach_error_t e) { fprintf(stderr, "%s %s\n", what, mach_error_string(e)); }

// ---- this process, its thread and the machine ----

// Each has a number of its own, and there is nothing behind it: a thread's is its serial.
enum { HOST = 0x203, CLOCK_PORT = 0x303, CALENDAR_PORT = 0x403 };
mach_port_t mach_host_self(void) { return HOST; }
mach_port_t mach_thread_self(void) { return (mach_port_t)__native_current(1); }
boolean_t mach_task_is_self(task_name_t task) { return task == mach_task_self(); }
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
        info.vm.page_size = PAGE;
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
// The other threads wait as long as somebody asks.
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
#ifdef __IN_SWIFT
    long worked = __native_stack(NATIVE_WORKED, thread, 0);
    info.user_time.seconds = (integer_t)(worked / 1000000000);
    info.user_time.microseconds = (integer_t)(worked % 1000000000 / 1000);
#endif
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

// Who has an object of Swift's is counted in it, after what it is.
#ifdef __IN_SWIFT
void *swift_retain_n(void *object, unsigned n) {
    if (object) ((unsigned *)object)[2] += n;
    return object;
}
void swift_release_n(void *object, unsigned n) {
    if (!object) return;
    unsigned *count = (unsigned *)object + 2;
    if (*count > n) *count -= n;
    else __native_release(object);
}
void *swift_retain(void *object) { return swift_retain_n(object, 1); }
void swift_release(void *object) { swift_release_n(object, 1); }
#endif

// The one heap, under any name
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
void malloc_set_zone_name(malloc_zone_t *z, const char *name) { z->zone_name = name ? strdup(name) : 0; }
const char *malloc_get_zone_name(malloc_zone_t *z) { return z->zone_name; }
boolean_t malloc_zone_check(malloc_zone_t *z) { return 1; }
// Of all zones, as there is one. What was cut once stays, and so it is the most there has been.
#ifdef __IN_SWIFT
void malloc_zone_statistics(malloc_zone_t *z, malloc_statistics_t *to) {
    unsigned long all = __native_in_use(2);
    *to = (malloc_statistics_t){.blocks_in_use = (unsigned)__native_in_use(0), .size_in_use = __native_in_use(1), .max_size_in_use = all, .size_allocated = all};
}
#else
void malloc_zone_statistics(malloc_zone_t *z, malloc_statistics_t *to) { __not_ready("malloc_zone_statistics", 0); }
#endif

static size_t zone_size(malloc_zone_t *z, const void *at) { return malloc_size(at); }
static void zone_free_sized(malloc_zone_t *z, void *at, size_t n) { free(at); }
static boolean_t zone_claims(malloc_zone_t *z, void *at) { return malloc_size(at) != 0; }
#define ZONE(name) \
    { \
        .size = zone_size, .malloc = malloc_zone_malloc, .calloc = malloc_zone_calloc, .valloc = malloc_zone_valloc, .free = malloc_zone_free, .realloc = malloc_zone_realloc, \
        .destroy = malloc_destroy_zone, .zone_name = name, .batch_malloc = malloc_zone_batch_malloc, .batch_free = malloc_zone_batch_free, .version = 16, .memalign = malloc_zone_memalign, \
        .free_definite_size = zone_free_sized, .pressure_relief = malloc_zone_pressure_relief, .claimed_address = zone_claims, \
    }
static malloc_zone_t zone = ZONE("DefaultMallocZone"), another = ZONE(0);
malloc_zone_t *malloc_default_zone(void) { return &zone; }
malloc_zone_t *malloc_default_purgeable_zone(void) { return &zone; }
malloc_zone_t *malloc_create_zone(vm_size_t size, unsigned how) {
    malloc_zone_t *z = malloc(sizeof *z);
    if (z) *z = another;
    return z;
}
malloc_zone_t *malloc_zone_from_ptr(const void *at) { return at ? &zone : 0; }

// ---- the program ----

#ifdef __IN_SWIFT
// As it is now: what one changes in it is seen by who asks here only.
char ***_NSGetEnviron(void) {
    static char **now;
    if (now) {
        for (char **at = now; *at; at++) free(*at);
        free(now);
    }
    now = __all_given(1, 0);
    return &now;
}
static void begin_arguments(void) {
    if (!__arguments) __arguments = __all_given(0, &__argument_count);
}
#else
char ***_NSGetEnviron(void) { return &environ; }
static void begin_arguments(void) {}
#endif
char ***_NSGetArgv(void) {
    begin_arguments();
    return &__arguments;
}
int *_NSGetArgc(void) {
    begin_arguments();
    return &__argument_count;
}
char **_NSGetProgname(void) {
    getprogname();
    return (char **)&__progname;
}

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
        wait_shared(&me.w, AT_LOCKS);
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
        wait_shared(&me.w, &at_addresses);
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

// Their numbers are ports', which end in 3. One that is over leaves its number to another.
struct semaphore {
    struct semaphore *next;
    semaphore_t name;
    int count, used;
    struct waiting *line;
};
static struct semaphore *semaphores;
enum { ENDED = 2, NO_SUCH_RIGHT = 0x1000000a };

static struct semaphore *semaphore_of(semaphore_t name) {
    for (struct semaphore *s = semaphores; s; s = s->next)
        if (s->name == name) return s->used ? s : 0;
    return 0;
}
kern_return_t semaphore_create(task_t task, semaphore_t *to, int policy, int value) {
    if (value < 0 || policy < 0 || policy > SYNC_POLICY_LIFO) return KERN_INVALID_ARGUMENT;
    struct semaphore *s = semaphores;
    while (s && s->used) s = s->next;
    if (!s) {
        s = malloc(sizeof *s);
        if (!s) return KERN_RESOURCE_SHORTAGE;
        s->name = semaphores ? semaphores->name + 0x100 : 0x1003;
        s->next = semaphores;
        semaphores = s;
    }
    s->count = value;
    s->used = 1;
    s->line = 0;
    *to = s->name;
    return KERN_SUCCESS;
}
kern_return_t semaphore_destroy(task_t task, semaphore_t name) {
    struct semaphore *s = semaphore_of(name);
    if (!s) return NO_SUCH_RIGHT;
    while (s->line) {
        struct waiting *w = s->line;
        tell(&s->line, 0);
        w->told = ENDED;
    }
    s->used = 0;
    return KERN_SUCCESS;
}
static kern_return_t signal_one(semaphore_t name, int all) {
    struct semaphore *s = semaphore_of(name);
    if (!s) return KERN_INVALID_NAME;
    if (s->line) tell(&s->line, all);
    else if (!all) s->count++;
    return KERN_SUCCESS;
}
kern_return_t semaphore_signal(semaphore_t name) { return signal_one(name, 0); }
kern_return_t semaphore_signal_all(semaphore_t name) { return signal_one(name, 1); }
static kern_return_t wait_for(semaphore_t name, unsigned long until) {
    struct semaphore *s = semaphore_of(name);
    if (!s) return KERN_INVALID_NAME;
    if (s->count > 0) {
        s->count--;
        return KERN_SUCCESS;
    }
    struct waiting me;
    wait_begin(&me, &s->line);
    if (!wait_end(&me, &s->line, until)) return KERN_OPERATION_TIMED_OUT;
    return me.told == ENDED ? KERN_TERMINATED : KERN_SUCCESS;
}
static unsigned long in(mach_timespec_t t) { return mach_absolute_time() + t.tv_sec * 1000000000UL + t.tv_nsec; }
kern_return_t semaphore_wait(semaphore_t name) { return wait_for(name, 0); }
kern_return_t semaphore_timedwait(semaphore_t name, mach_timespec_t t) { return wait_for(name, in(t)); }
kern_return_t semaphore_wait_signal(semaphore_t name, semaphore_t other) {
    kern_return_t r = semaphore_signal(other);
    return r ? r : semaphore_wait(name);
}
kern_return_t semaphore_timedwait_signal(semaphore_t name, semaphore_t other, mach_timespec_t t) {
    kern_return_t r = semaphore_signal(other);
    return r ? r : semaphore_timedwait(name, t);
}

// ---- lists that need no lock: nobody else runs meanwhile ----

#define NEXT(at, offset) (*(void **)((char *)(at) + (offset)))
void OSAtomicEnqueue(OSQueueHead *list, void *one, size_t offset) {
    NEXT(one, offset) = list->opaque1;
    list->opaque1 = one;
}
void *OSAtomicDequeue(OSQueueHead *list, size_t offset) {
    void *one = list->opaque1;
    if (one) list->opaque1 = NEXT(one, offset);
    return one;
}
void OSAtomicFifoEnqueue(OSFifoQueueHead *list, void *one, size_t offset) {
    NEXT(one, offset) = 0;
    if (list->opaque2) NEXT(list->opaque2, offset) = one;
    else list->opaque1 = one;
    list->opaque2 = one;
}
void *OSAtomicFifoDequeue(OSFifoQueueHead *list, size_t offset) {
    void *one = list->opaque1;
    if (!one) return 0;
    list->opaque1 = NEXT(one, offset);
    if (!list->opaque1) list->opaque2 = 0;
    return one;
}

// ---- questions to the system ----

// What an iPhone has, as `Darwin/Apple.swift` says it, with the numbers that a Mac has for the names. A size of 0 is a text,
// and -1 a name to which there is no answer.
static const struct question {
    const char *name;
    short a, b, size;
    long value;
    const char *text;
} questions[] = {
    {"kern.ostype", CTL_KERN, KERN_OSTYPE, 0, 0, "Darwin"},
    {"kern.osrelease", CTL_KERN, KERN_OSRELEASE, 0, 0, "27.2.0"},
    {"kern.osrevision", CTL_KERN, KERN_OSREV, 4, 199506},
    {"kern.version", CTL_KERN, KERN_VERSION, 0, 0, "Darwin Kernel Version 27.2.0"},
    {"kern.argmax", CTL_KERN, KERN_ARGMAX, 4, 1048576},
    {"kern.hostname", CTL_KERN, KERN_HOSTNAME, 0, 0, "iPhone"},
    {"kern.posix1version", CTL_KERN, KERN_POSIX1, 4, 200112},
    {"kern.ngroups", CTL_KERN, KERN_NGROUPS, 4, 16},
    {"kern.job_control", CTL_KERN, KERN_JOB_CONTROL, 4, 1},
    {"kern.saved_ids", CTL_KERN, KERN_SAVED_IDS, 4, 1},
    {"kern.osversion", CTL_KERN, KERN_OSVERSION, 0, 0, "24C52"},
    {"kern.osproductversion", CTL_KERN, 138, 0, 0, "27.2"},
    {"hw.machine", CTL_HW, HW_MACHINE, 0, 0, "arm64"},
    {"hw.model", CTL_HW, HW_MODEL, 0, 0, "iPhone18,3"},
    {"hw.product", CTL_HW, HW_PRODUCT, 0, 0, "iPhone18,3"},
    {"hw.ncpu", CTL_HW, HW_NCPU, 4, CPUS},
    {"hw.activecpu", CTL_HW, HW_AVAILCPU, 4, CPUS},
    {"hw.physicalcpu", CTL_HW, 105, 4, CPUS},
    {"hw.physicalcpu_max", CTL_HW, 106, 4, CPUS},
    {"hw.logicalcpu", CTL_HW, 107, 4, CPUS},
    {"hw.logicalcpu_max", CTL_HW, 108, 4, CPUS},
    {"hw.byteorder", CTL_HW, HW_BYTEORDER, 4, 1234},
    {"hw.memsize", CTL_HW, HW_MEMSIZE, 8, MEMORY},
    {"hw.cputype", CTL_HW, 109, 4, CPU_TYPE_ARM64},
    {"hw.cpusubtype", CTL_HW, 110, 4, CPU_SUBTYPE_ARM64E},
    {"hw.cpu64bit_capable", CTL_HW, 111, 4, 1},
    {"hw.pagesize", CTL_HW, 116, 8, PAGE},
    {"hw.pagesize32", CTL_HW, 117, 8, PAGE},
    {"hw.cachelinesize", CTL_HW, 124, 8, 128},
    {"hw.busfrequency", CTL_HW, 118, -1},
    {"hw.cpufrequency", CTL_HW, 121, -1},
    {"hw.tbfrequency", CTL_HW, 129, 8, 24000000},
    {"hw.packages", CTL_HW, 131, 4, 1},
    {"hw.epoch", CTL_HW, HW_EPOCH, 4, 1},
    {"hw.vectorunit", CTL_HW, HW_VECTORUNIT, 4, 0},
    {"hw.optional.arm64", CTL_HW, 100, 4, 1},
    {"hw.optional.neon", CTL_HW, 100, 4, 1},
    {"hw.optional.floatingpoint", CTL_HW, 100, 4, 1},
    {"vm.pagesize", CTL_VM, 265, 4, PAGE},
    {"sysctl.proc_translated", 0, 100, 4, 0},
    {"sysctl.proc_native", 0, 101, 4, 1},
    {"user.cs_path", CTL_USER, USER_CS_PATH, 0, 0, "/usr/bin:/bin:/usr/sbin:/sbin"},
    {"user.line_max", CTL_USER, USER_LINE_MAX, 4, LINE_MAX},
    // By number only: smaller than what the name gives
    {0, CTL_HW, HW_PAGESIZE, 4, PAGE},
    {0, CTL_HW, HW_CACHELINE, 4, 128},
    {0, CTL_HW, HW_TB_FREQ, 4, 24000000},
};
static int refused(int why) {
    errno = why;
    return -1;
}
static int give(const void *from, size_t n, void *to, size_t *room) {
    if (to && *room < n) {
        // A number of eight bytes says so where there are four.
        if (n == 8 && *room == 4) return refused(ERANGE);
        *room = 0;
        return refused(ENOMEM);
    }
    if (to) memcpy(to, from, n);
    if (room) *room = n;
    return 0;
}
static int answer(const struct question *q, void *to, size_t *room) {
    if (q->size < 0) return refused(ENOENT);
    if (!q->size) return give(q->text, strlen(q->text) + 1, to, room);
    return give(&q->value, q->size, to, room);
}
static void boot_time(struct timeval *boot) {
    struct timeval now;
    gettimeofday(&now, 0);
    boot->tv_sec = now.tv_sec - (time_t)(mach_absolute_time() / 1000000000);
    boot->tv_usec = 0;
}
// What the kernel tells of a process, in Apple's words; 0 where there is none.
static int describe(pid_t pid, struct kinfo_proc *k) {
    char path[40], text[1024];
    snprintf(path, sizeof path, "/proc/%d/stat", pid);
    int file = open(path, O_RDONLY);
    if (file < 0) return 0;
    struct stat owner;
    fstat(file, &owner);
    ssize_t n = read(file, text, sizeof text - 1);
    close(file);
    // The name, in brackets, may have anything in it: the state and the numbers follow its last one.
    char *after = 0, state;
    if (n > 0) text[n] = 0, after = strrchr(text, ')');
    if (!after) return 0;
    *after = 0;
    int from, group, session, terminal, front, nice;
    unsigned long long start;
    if (sscanf(after + 1, " %c %d %d %d %d %d %*u %*u %*u %*u %*u %*u %*u %*d %*d %*d %d %*d %*d %llu", &state, &from, &group, &session, &terminal, &front, &nice, &start) != 8) return 0;
    memset(k, 0, sizeof *k);
    struct extern_proc *p = &k->kp_proc;
    struct eproc *e = &k->kp_eproc;
    boot_time(&p->p_starttime);
    p->p_starttime.tv_sec += start / 100;
    p->p_starttime.tv_usec = start % 100 * 10000;
    p->p_pid = pid;
    p->p_stat = state == 'T' || state == 't' ? SSTOP : state == 'Z' ? SZOMB : SRUN;
    p->p_flag = P_LP64 | P_EXEC;
    p->p_priority = 40;
    p->p_nice = nice;
    strlcpy(p->p_comm, pid == getpid() ? getprogname() : strchr(text, '(') + 1, sizeof p->p_comm);
    snprintf(path, sizeof path, "/proc/%d/status", pid);
    if ((file = open(path, O_RDONLY)) >= 0) {
        n = read(file, text, sizeof text - 1);
        close(file);
        text[n > 0 ? n : 0] = 0;
        const char *by = strstr(text, "\nTracerPid:");
        if (by && atoi(by + 11)) p->p_flag |= P_TRACED;
    }
    e->e_ppid = from;
    e->e_pgid = group;
    e->e_tdev = terminal ? terminal : NODEV;
    e->e_tpgid = terminal ? front : 0;
    e->e_flag = (terminal ? EPROC_CTTY : 0) | (session == pid ? EPROC_SLEADER : 0);
    if (terminal) p->p_flag |= P_CONTROLT;
    e->e_pcred.p_ruid = e->e_pcred.p_svuid = e->e_ucred.cr_uid = owner.st_uid;
    e->e_pcred.p_rgid = e->e_pcred.p_svgid = e->e_ucred.cr_groups[0] = owner.st_gid;
    e->e_ucred.cr_ngroups = 1;
    return 1;
}
static int of_processes(const int *mib, u_int count, void *to, size_t *room) {
    if (count == 2) return refused(ENOENT);
    int what = mib[2], who = count > 3 ? mib[3] : 0;
    if (count != 4 && !(count == 3 && what == KERN_PROC_ALL)) return refused(EINVAL);
    if (what == KERN_PROC_SESSION || what < 0 || what > KERN_PROC_RUID) return refused(ENOENT);
    struct kinfo_proc k;
    int before = errno;
    size_t n = 0, all = to && room ? *room / sizeof k : 0;
    DIR *list = what == KERN_PROC_PID ? 0 : opendir("/proc");
    for (struct dirent *d = 0; what == KERN_PROC_PID ? !n : (list && (d = readdir(list)));) {
        pid_t pid = d ? atoi(d->d_name) : who;
        if (pid <= 0 || !describe(pid, &k)) {
            if (!d) break;
            continue;
        }
        const struct eproc *e = &k.kp_eproc;
        // Who only asks how much room it takes is told of all.
        if (to && (what == KERN_PROC_PGRP && e->e_pgid != who || what == KERN_PROC_TTY && (!who || e->e_tdev != who) ||
                (what == KERN_PROC_UID || what == KERN_PROC_RUID) && e->e_ucred.cr_uid != who))
            continue;
        if (to && n == all) {
            if (list) closedir(list);
            *room = 0;
            return refused(ENOMEM);
        }
        if (to) memcpy((char *)to + n * sizeof k, &k, sizeof k);
        n++;
    }
    if (list) closedir(list);
    errno = before;
    // Room for some that may start in the meantime
    if (room) *room = (to ? n : n + 5) * sizeof k;
    return 0;
}
static int since(void *to, size_t *room) {
    struct timeval boot;
    boot_time(&boot);
    return give(&boot, sizeof boot, to, room);
}
int sysctl(int *mib, u_int count, void *to, size_t *room, void *new, size_t new_size) {
    if (new) return refused(EPERM);
    if (count < 2) return refused(count ? EISDIR : EINVAL);
    if (mib[0] == CTL_KERN && mib[1] == KERN_BOOTTIME) return since(to, room);
    if (mib[0] == CTL_KERN && mib[1] == KERN_PROC) return of_processes(mib, count, to, room);
    if (mib[0] == CTL_KERN && (mib[1] == KERN_PROCARGS || mib[1] == KERN_PROCARGS2)) __not_ready("sysctl KERN_PROCARGS", 0);
    if (count == 2)
        for (size_t i = 0; i < sizeof questions / sizeof *questions; i++)
            if (questions[i].a == mib[0] && questions[i].b == mib[1]) return answer(&questions[i], to, room);
    return refused(ENOENT);
}
// What an iPhone answers and isn't known here
static const char *const unanswered[] = {
    "hw.physmem", "hw.usermem", "hw.l1dcachesize", "hw.l1icachesize", "hw.l2cachesize", "hw.cpufamily", "hw.cpusubfamily", "hw.target", "hw.targettype",
    "hw.nperflevels", "hw.perflevel0.physicalcpu", "hw.perflevel1.physicalcpu", "hw.perflevel0.logicalcpu", "hw.perflevel1.logicalcpu", "kern.maxproc",
    "kern.maxfiles", "kern.maxfilesperproc", "kern.maxprocperuid", "kern.ipc.somaxconn", "kern.ipc.maxsockbuf", "kern.uuid", "kern.bootsessionuuid",
    "kern.waketime", "kern.sleeptime", "machdep.cpu.brand_string", "machdep.cpu.core_count", "vm.swapusage", "vm.loadavg",
    "vm.page_free_count", "kern.memorystatus_vm_pressure_level", "kern.monotonicclock_usecs",
};
static const struct question *named(const char *name) {
    for (size_t i = 0; i < sizeof unanswered / sizeof *unanswered; i++)
        if (!strcmp(unanswered[i], name)) {
            char text[64];
            snprintf(text, sizeof text, "sysctl `%s`", name);
            __not_ready(text, 0);
        }
    for (size_t i = 0; questions[i].name; i++)
        if (!strcmp(questions[i].name, name)) return &questions[i];
    return 0;
}
int sysctlbyname(const char *name, void *to, size_t *room, void *new, size_t new_size) {
    if (new) return refused(EPERM);
    if (!strcmp(name, "kern.boottime")) return since(to, room);
    if (!strncmp(name, "kern.proc.", 10)) return refused(EINVAL);
    const struct question *q = named(name);
    return q ? answer(q, to, room) : refused(ENOENT);
}
int sysctlnametomib(const char *name, int *mib, size_t *count) {
    const struct question *q = named(name);
    int boot = !strcmp(name, "kern.boottime");
    // Those of a third number have no place in the list.
    if ((!q || q->b == 100) && !boot) return refused(ENOENT);
    if (*count < 2) return refused(ENOMEM);
    mib[0] = boot ? CTL_KERN : q->a;
    mib[1] = boot ? KERN_BOOTTIME : q->b;
    *count = 2;
    return 0;
}
