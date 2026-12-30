// What stands in for the kernel's binder driver, loaded before everything else (LD_PRELOAD).
//
// One process holds the whole device, so no transaction ever has to leave it: Java services are objects of the same
// VM, and a Parcel hands them over as pointers. What remains are the C++ clients that look for a service manager.
// They get an answer to a ping and a failure for all else, at once, so nothing waits for a system that isn't there.
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/android/binder.h>
#include <pthread.h>
#include <sched.h>
#include <stdarg.h>
#include <stdint.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <unistd.h>

#define MAX_FD 4096
static unsigned char binder_fd[MAX_FD];
static __thread int replies[8];     // what this thread's next reads get
static __thread int waiting;

enum { DONE = 1, EMPTY_REPLY = 2, FAILED = 3 };

static int is_binder(const char *path) {
    return path && (!strcmp(path, "/dev/binder") || !strcmp(path, "/dev/hwbinder") || !strcmp(path, "/dev/vndbinder"));
}

static int open_binder(void) {
    int fd = (int)syscall(SYS_memfd_create, "binder", 1u /* close on exec */);
    if (fd < 0) return fd;
    if (ftruncate(fd, 4 << 20) != 0 || fd >= MAX_FD) { close(fd); errno = ENOENT; return -1; }
    binder_fd[fd] = 1;
    return fd;
}

int open(const char *path, int flags, ...) {
    if (is_binder(path)) return open_binder();
    va_list ap; va_start(ap, flags); int mode = va_arg(ap, int); va_end(ap);
    if ((flags & O_CREAT) == 0 && (flags & O_TMPFILE) != O_TMPFILE) mode = 0;
    return (int)syscall(SYS_openat, AT_FDCWD, path, flags | O_LARGEFILE, mode);
}
int __open_2(const char *path, int flags) { return open(path, flags); }
int open64(const char *path, int flags, ...) {
    va_list ap; va_start(ap, flags); int mode = va_arg(ap, int); va_end(ap);
    return open(path, flags, mode);
}

static void push(int what) { if (waiting < 8) replies[waiting++] = what; }

static void take_writes(struct binder_write_read *w) {
    uint8_t *p = (uint8_t *)(uintptr_t)(w->write_buffer + w->write_consumed), *end = (uint8_t *)(uintptr_t)(w->write_buffer + w->write_size);
    while (p + 4 <= end) {
        uint32_t cmd; memcpy(&cmd, p, 4); p += 4;
        if (cmd == BC_TRANSACTION || cmd == BC_TRANSACTION_SG) {
            struct binder_transaction_data t; memcpy(&t, p, sizeof t);
            push(DONE);
            if ((t.flags & TF_ONE_WAY) == 0) push(t.target.handle == 0 && t.code == 0x5f504e47 /* _PNG */ ? EMPTY_REPLY : FAILED);
        }
        p += _IOC_SIZE(cmd);
    }
    w->write_consumed = w->write_size;
}

static void give_reads(struct binder_write_read *w) {
    if (w->read_size == 0) return;
    if (waiting == 0) for (;;) pause();     // a thread of the pool: nobody outside will ever call
    static uint8_t nothing[16];
    uint8_t *start = (uint8_t *)(uintptr_t)w->read_buffer, *p = start;
    for (int i = 0; i < waiting; i++) {
        uint32_t cmd = replies[i] == DONE ? BR_TRANSACTION_COMPLETE : replies[i] == EMPTY_REPLY ? BR_REPLY : BR_FAILED_REPLY;
        memcpy(p, &cmd, 4); p += 4;
        if (cmd == BR_REPLY) {
            struct binder_transaction_data t; memset(&t, 0, sizeof t);
            t.data.ptr.buffer = t.data.ptr.offsets = (uintptr_t)nothing;
            memcpy(p, &t, sizeof t); p += sizeof t;
        }
    }
    waiting = 0;
    w->read_consumed = (binder_size_t)(p - start);
}

// Android's kernels answer ashmem's calls on a memfd too; others don't know them.
static int ashmem(int fd, unsigned request, void *arg) {
    struct stat st;
    switch (_IOC_NR(request)) {
        case 3: return ftruncate(fd, (off_t)(uintptr_t)arg);
        case 4: return fstat(fd, &st) == 0 ? (int)st.st_size : -1;
        case 5: return ((uintptr_t)arg & PROT_WRITE) ? 0 : fcntl(fd, 1033 /* F_ADD_SEALS */, 0x10 /* F_SEAL_FUTURE_WRITE */);
        case 6: return PROT_READ | PROT_EXEC | ((fcntl(fd, 1034 /* F_GET_SEALS */) & 0x18) > 0 ? 0 : PROT_WRITE);
        default: return 0;
    }
}

int ioctl(int fd, int request, ...) {
    va_list ap; va_start(ap, request); void *arg = va_arg(ap, void *); va_end(ap);
    if (_IOC_TYPE((unsigned)request) == 0x77) return ashmem(fd, (unsigned)request, arg);
    if (fd < 0 || fd >= MAX_FD || !binder_fd[fd]) return (int)syscall(SYS_ioctl, fd, (unsigned)request, arg);
    switch ((unsigned)request) {
        case BINDER_VERSION: ((struct binder_version *)arg)->protocol_version = BINDER_CURRENT_PROTOCOL_VERSION; return 0;
        case BINDER_WRITE_READ: take_writes(arg); give_reads(arg); return 0;
        default: return 0;
    }
}

int close(int fd) {
    if (fd >= 0 && fd < MAX_FD) binder_fd[fd] = 0;
    return (int)syscall(SYS_close, fd);
}

// Priorities belong to the machine's owner, not to a guest that shares it with other tests.
int setpriority(int which, id_t who, int priority) { (void)which; (void)who; (void)priority; return 0; }
int sched_setscheduler(pid_t pid, int policy, const struct sched_param *param) { (void)pid; (void)policy; (void)param; return 0; }

// An app's own user: the framework refuses some things to root.
uid_t getuid(void) { return 10100; }
uid_t geteuid(void) { return 10100; }

// The framework's own C++, for libkovanatives: only what is loaded with the system sees it.
__attribute__((visibility("default"))) void *kova_symbol(const char *library, const char *name) { void *l = dlopen(library, RTLD_NOW); return l ? dlsym(l, name) : 0; }

// No graphics memory: who can do without (Bitmap's own code can) does.
int AHardwareBuffer_allocate(const void *wanted, void **buffer) { (void)wanted; *buffer = 0; return -ENOMEM; }
int AHardwareBuffer_isSupported(const void *wanted) { (void)wanted; return 0; }
