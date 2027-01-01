// The kernel's calls, by their names in C
#include "native.h"
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <sched.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/epoll.h>
#include <sys/eventfd.h>
#include <sys/file.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/prctl.h>
#include <sys/random.h>
#include <sys/resource.h>
#include <sys/select.h>
#include <sys/stat.h>
#include <sys/statfs.h>
#include <sys/statvfs.h>
#include <sys/syscall.h>
#include <sys/sysinfo.h>
#include <sys/time.h>
#include <sys/timerfd.h>
#include <sys/uio.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#include <sys/xattr.h>
#include <time.h>
#include <unistd.h>

long syscall(long n, ...) {
    va_list more;
    va_start(more, n);
    long a = va_arg(more, long), b = va_arg(more, long), c = va_arg(more, long);
    long d = va_arg(more, long), e = va_arg(more, long), f = va_arg(more, long);
    return __call(n, a, b, c, d, e, f);
}

// ---- files ----

int open(const char *path, int flags, ...) {
    va_list more;
    va_start(more, flags);
    int mode = flags & (O_CREAT | O_TMPFILE) ? va_arg(more, int) : 0;
    return (int)CALL4(openat, AT_FDCWD, path, flags, mode);
}

int openat(int folder, const char *path, int flags, ...) {
    va_list more;
    va_start(more, flags);
    int mode = flags & (O_CREAT | O_TMPFILE) ? va_arg(more, int) : 0;
    return (int)CALL4(openat, folder, path, flags, mode);
}

int fcntl(int file, int what, ...) {
    va_list more;
    va_start(more, what);
    return (int)CALL3(fcntl, file, what, va_arg(more, long));
}

int ioctl(int file, unsigned long what, ...) {
    va_list more;
    va_start(more, what);
    return (int)CALL3(ioctl, file, what, va_arg(more, long));
}

int prctl(int what, ...) {
    va_list more;
    va_start(more, what);
    long a = va_arg(more, long), b = va_arg(more, long), c = va_arg(more, long);
    return (int)CALL5(prctl, what, a, b, c, va_arg(more, long));
}

int creat(const char *path, mode_t mode) { return open(path, O_WRONLY | O_CREAT | O_TRUNC, mode); }
int close(int file) { return (int)CALL1(close, file); }
ssize_t read(int file, void *to, size_t n) { return CALL3(read, file, to, n); }
ssize_t write(int file, const void *from, size_t n) { return CALL3(write, file, from, n); }
ssize_t pread(int file, void *to, size_t n, off_t at) { return CALL4(pread64, file, to, n, at); }
ssize_t pwrite(int file, const void *from, size_t n, off_t at) {
    return CALL4(pwrite64, file, from, n, at);
}
ssize_t readv(int file, const struct iovec *to, int n) { return CALL3(readv, file, to, n); }
ssize_t writev(int file, const struct iovec *from, int n) { return CALL3(writev, file, from, n); }
ssize_t preadv(int file, const struct iovec *to, int n, off_t at) {
    return CALL5(preadv, file, to, n, at, 0);
}
ssize_t pwritev(int file, const struct iovec *from, int n, off_t at) {
    return CALL5(pwritev, file, from, n, at, 0);
}
off_t lseek(int file, off_t to, int from) { return CALL3(lseek, file, to, from); }
int dup(int file) { return (int)CALL1(dup, file); }
int dup2(int from, int to) { return (int)CALL2(dup2, from, to); }
int dup3(int from, int to, int flags) { return (int)CALL3(dup3, from, to, flags); }
int pipe(int ends[2]) { return (int)CALL1(pipe, ends); }
int pipe2(int ends[2], int flags) { return (int)CALL2(pipe2, ends, flags); }
int fsync(int file) { return (int)CALL1(fsync, file); }
int fdatasync(int file) { return (int)CALL1(fdatasync, file); }
void sync(void) { CALL0(sync); }
int ftruncate(int file, off_t size) { return (int)CALL2(ftruncate, file, size); }
int truncate(const char *path, off_t size) { return (int)CALL2(truncate, path, size); }
int flock(int file, int how) { return (int)CALL2(flock, file, how); }
int posix_fadvise(int file, off_t at, off_t n, int what) {
    return (int)-__native_system(SYS_fadvise64, file, at, n, what, 0, 0, 0);
}
int fallocate(int file, int how, off_t at, off_t n) {
    return (int)CALL4(fallocate, file, how, at, n);
}
int posix_fallocate(int file, off_t at, off_t n) {
    return (int)-__native_system(SYS_fallocate, file, 0, at, n, 0, 0, 0);
}
ssize_t splice(int from, off_t *from_at, int to, off_t *to_at, size_t n, unsigned flags) {
    return CALL6(splice, from, from_at, to, to_at, n, flags);
}

int access(const char *path, int how) { return (int)CALL2(access, path, how); }
int faccessat(int folder, const char *path, int how, int flags) {
    return (int)CALL4(faccessat2, folder, path, how, flags);
}
int unlink(const char *path) { return (int)CALL1(unlink, path); }
int unlinkat(int folder, const char *path, int flags) {
    return (int)CALL3(unlinkat, folder, path, flags);
}
int rmdir(const char *path) { return (int)CALL1(rmdir, path); }
int mkdir(const char *path, mode_t mode) { return (int)CALL2(mkdir, path, mode); }
int mkdirat(int folder, const char *path, mode_t mode) {
    return (int)CALL3(mkdirat, folder, path, mode);
}
int mknod(const char *path, mode_t mode, dev_t which) {
    return (int)CALL3(mknod, path, mode, which);
}
int mkfifo(const char *path, mode_t mode) { return mknod(path, mode | S_IFIFO, 0); }
int rename(const char *from, const char *to) { return (int)CALL2(rename, from, to); }
int renameat(int from_in, const char *from, int to_in, const char *to) {
    return (int)CALL4(renameat, from_in, from, to_in, to);
}
int link(const char *from, const char *to) { return (int)CALL2(link, from, to); }
int linkat(int from_in, const char *from, int to_in, const char *to, int flags) {
    return (int)CALL5(linkat, from_in, from, to_in, to, flags);
}
int symlink(const char *what, const char *at) { return (int)CALL2(symlink, what, at); }
int symlinkat(const char *what, int folder, const char *at) {
    return (int)CALL3(symlinkat, what, folder, at);
}
ssize_t readlink(const char *path, char *to, size_t n) { return CALL3(readlink, path, to, n); }
ssize_t readlinkat(int folder, const char *path, char *to, size_t n) {
    return CALL4(readlinkat, folder, path, to, n);
}
int chmod(const char *path, mode_t mode) { return (int)CALL2(chmod, path, mode); }
int fchmod(int file, mode_t mode) { return (int)CALL2(fchmod, file, mode); }
int fchmodat(int folder, const char *path, mode_t mode, int flags) {
    return (int)CALL3(fchmodat, folder, path, mode);
}
int chown(const char *path, uid_t user, gid_t group) { return (int)CALL3(chown, path, user, group); }
int lchown(const char *path, uid_t user, gid_t group) {
    return (int)CALL3(lchown, path, user, group);
}
int fchown(int file, uid_t user, gid_t group) { return (int)CALL3(fchown, file, user, group); }
mode_t umask(mode_t mode) { return (mode_t)CALL1(umask, mode); }
int stat(const char *path, struct stat *to) { return (int)CALL2(stat, path, to); }
int lstat(const char *path, struct stat *to) { return (int)CALL2(lstat, path, to); }
int fstat(int file, struct stat *to) { return (int)CALL2(fstat, file, to); }
int fstatat(int folder, const char *path, struct stat *to, int flags) {
    return (int)CALL4(newfstatat, folder, path, to, flags);
}
int utimensat(int folder, const char *path, const struct timespec to[2], int flags) {
    return (int)CALL4(utimensat, folder, path, to, flags);
}
int futimens(int file, const struct timespec to[2]) {
    return (int)CALL4(utimensat, file, 0, to, 0);
}
int utimes(const char *path, const struct timeval to[2]) { return (int)CALL2(utimes, path, to); }
int statfs(const char *path, struct statfs *to) { return (int)CALL2(statfs, path, to); }
int fstatfs(int file, struct statfs *to) { return (int)CALL2(fstatfs, file, to); }

static int of_statfs(int failed, const struct statfs *from, struct statvfs *to) {
    if (failed) return -1;
    memset(to, 0, sizeof *to);
    to->f_bsize = from->f_bsize;
    to->f_frsize = from->f_frsize ? from->f_frsize : from->f_bsize;
    to->f_blocks = from->f_blocks;
    to->f_bfree = from->f_bfree;
    to->f_bavail = from->f_bavail;
    to->f_files = from->f_files;
    to->f_ffree = to->f_favail = from->f_ffree;
    to->f_fsid = (unsigned long)(unsigned)from->f_fsid.__val[0] |
                 (unsigned long)from->f_fsid.__val[1] << 32;
    to->f_flag = from->f_flags & ~32UL;
    to->f_namemax = from->f_namelen;
    return 0;
}

int statvfs(const char *path, struct statvfs *to) {
    struct statfs s;
    return of_statfs(statfs(path, &s), &s, to);
}

int fstatvfs(int file, struct statvfs *to) {
    struct statfs s;
    return of_statfs(fstatfs(file, &s), &s, to);
}

ssize_t getxattr(const char *path, const char *name, void *to, size_t n) {
    return CALL4(getxattr, path, name, to, n);
}
ssize_t lgetxattr(const char *path, const char *name, void *to, size_t n) {
    return CALL4(lgetxattr, path, name, to, n);
}
ssize_t fgetxattr(int file, const char *name, void *to, size_t n) {
    return CALL4(fgetxattr, file, name, to, n);
}
int setxattr(const char *path, const char *name, const void *from, size_t n, int flags) {
    return (int)CALL5(setxattr, path, name, from, n, flags);
}
int lsetxattr(const char *path, const char *name, const void *from, size_t n, int flags) {
    return (int)CALL5(lsetxattr, path, name, from, n, flags);
}
int fsetxattr(int file, const char *name, const void *from, size_t n, int flags) {
    return (int)CALL5(fsetxattr, file, name, from, n, flags);
}
ssize_t listxattr(const char *path, char *to, size_t n) { return CALL3(listxattr, path, to, n); }
ssize_t llistxattr(const char *path, char *to, size_t n) { return CALL3(llistxattr, path, to, n); }
ssize_t flistxattr(int file, char *to, size_t n) { return CALL3(flistxattr, file, to, n); }
int removexattr(const char *path, const char *name) { return (int)CALL2(removexattr, path, name); }
int lremovexattr(const char *path, const char *name) {
    return (int)CALL2(lremovexattr, path, name);
}
int fremovexattr(int file, const char *name) { return (int)CALL2(fremovexattr, file, name); }

int chdir(const char *path) { return (int)CALL1(chdir, path); }
int fchdir(int file) { return (int)CALL1(fchdir, file); }

char *getcwd(char *to, size_t n) {
    char *own = 0;
    if (!to) {
        if (!n) n = PATH_MAX;
        to = own = malloc(n);
        if (!to) return 0;
    }
    if (CALL2(getcwd, to, n) < 0) {
        free(own);
        return 0;
    }
    return to;
}

char *realpath(const char *path, char *to) {
    int file = open(path, O_PATH | O_CLOEXEC);
    if (file < 0) return 0;
    char link[40], found[PATH_MAX];
    snprintf(link, sizeof link, "/proc/self/fd/%d", file);
    ssize_t n = readlink(link, found, sizeof found - 1);
    close(file);
    if (n < 0) return 0;
    found[n] = 0;
    return to ? strcpy(to, found) : strdup(found);
}

static int with_chance(char *path) {
    size_t n = strlen(path);
    if (n < 6 || strcmp(path + n - 6, "XXXXXX")) {
        errno = EINVAL;
        return 0;
    }
    unsigned long x;
    arc4random_buf(&x, sizeof x);
    for (int i = 0; i < 6; i++, x /= 36) path[n - 6 + i] = "abcdefghijklmnopqrstuvwxyz0123456789"[x % 36];
    return 1;
}

int mkstemp(char *path) {
    for (int i = 0; i < 100; i++) {
        if (!with_chance(path)) return -1;
        int file = open(path, O_RDWR | O_CREAT | O_EXCL, 0600);
        if (file >= 0 || errno != EEXIST) return file;
        strcpy(path + strlen(path) - 6, "XXXXXX");
    }
    return -1;
}

char *mkdtemp(char *path) {
    if (!with_chance(path) || mkdir(path, 0700)) return 0;
    return path;
}

int isatty(int file) {
    struct winsize w;
    return !ioctl(file, TIOCGWINSZ, &w);
}

// ---- waiting ----

int poll(struct pollfd *files, nfds_t n, int time) { return (int)CALL3(poll, files, n, time); }
int ppoll(struct pollfd *files, nfds_t n, const struct timespec *time, const sigset_t *signals) {
    struct timespec left;
    if (time) left = *time;
    return (int)CALL5(ppoll, files, n, time ? &left : 0, signals, 8);
}
int select(int n, fd_set *in, fd_set *out, fd_set *wrong, struct timeval *time) {
    return (int)CALL5(select, n, in, out, wrong, time);
}
int epoll_create(int size) { return (int)CALL1(epoll_create1, 0); }
int epoll_create1(int flags) { return (int)CALL1(epoll_create1, flags); }
int epoll_ctl(int set, int what, int file, struct epoll_event *event) {
    return (int)CALL4(epoll_ctl, set, what, file, event);
}
int epoll_wait(int set, struct epoll_event *to, int n, int time) {
    return (int)CALL4(epoll_wait, set, to, n, time);
}
int epoll_pwait(int set, struct epoll_event *to, int n, int time, const sigset_t *signals) {
    return (int)CALL6(epoll_pwait, set, to, n, time, signals, 8);
}
int eventfd(unsigned first, int flags) { return (int)CALL2(eventfd2, first, flags); }
int eventfd_read(int file, eventfd_t *to) { return read(file, to, sizeof *to) == 8 ? 0 : -1; }
int eventfd_write(int file, eventfd_t x) { return write(file, &x, sizeof x) == 8 ? 0 : -1; }
int timerfd_create(clockid_t clock, int flags) { return (int)CALL2(timerfd_create, clock, flags); }
int timerfd_settime(int file, int flags, const struct itimerspec *to, struct itimerspec *was) {
    return (int)CALL4(timerfd_settime, file, flags, to, was);
}
int timerfd_gettime(int file, struct itimerspec *to) {
    return (int)CALL2(timerfd_gettime, file, to);
}

// ---- memory ----

void *mmap(void *at, size_t n, int how, int flags, int file, off_t from) {
    return (void *)CALL6(mmap, at, n, how, flags, file, from);
}
int munmap(void *at, size_t n) { return (int)CALL2(munmap, at, n); }
int mprotect(void *at, size_t n, int how) { return (int)CALL3(mprotect, at, n, how); }
int msync(void *at, size_t n, int how) { return (int)CALL3(msync, at, n, how); }
int madvise(void *at, size_t n, int what) { return (int)CALL3(madvise, at, n, what); }
int mlock(const void *at, size_t n) { return (int)CALL2(mlock, at, n); }
int munlock(const void *at, size_t n) { return (int)CALL2(munlock, at, n); }
int memfd_create(const char *name, unsigned flags) { return (int)CALL2(memfd_create, name, flags); }

// ---- the process and the machine ----

pid_t getpid(void) { return (pid_t)CALL0(getpid); }
pid_t getppid(void) { return (pid_t)CALL0(getppid); }
pid_t gettid(void) { return (pid_t)CALL0(gettid); }
pid_t getpgid(pid_t p) { return (pid_t)CALL1(getpgid, p); }
pid_t getpgrp(void) { return getpgid(0); }
pid_t getsid(pid_t p) { return (pid_t)CALL1(getsid, p); }
uid_t getuid(void) { return (uid_t)CALL0(getuid); }
uid_t geteuid(void) { return (uid_t)CALL0(geteuid); }
gid_t getgid(void) { return (gid_t)CALL0(getgid); }
gid_t getegid(void) { return (gid_t)CALL0(getegid); }
int uname(struct utsname *to) { return (int)CALL1(uname, to); }
int sysinfo(struct sysinfo *to) { return (int)CALL1(sysinfo, to); }
int getrlimit(int which, struct rlimit *to) { return (int)CALL2(getrlimit, which, to); }
int setrlimit(int which, const struct rlimit *to) { return (int)CALL2(setrlimit, which, to); }
int getrusage(int whose, struct rusage *to) { return (int)CALL2(getrusage, whose, to); }
ssize_t getrandom(void *to, size_t n, unsigned flags) { return CALL3(getrandom, to, n, flags); }
int getentropy(void *to, size_t n) {
    if (n > 256) {
        errno = EIO;
        return -1;
    }
    return getrandom(to, n, 0) == (ssize_t)n ? 0 : -1;
}
int sched_yield(void) { return (int)CALL0(sched_yield); }
int sched_getaffinity(pid_t p, size_t n, cpu_set_t *to) {
    long had = CALL3(sched_getaffinity, p, n, to);
    if (had < 0) return -1;
    memset((char *)to + had, 0, n - had);
    return 0;
}
int sched_setaffinity(pid_t p, size_t n, const cpu_set_t *to) {
    return (int)CALL3(sched_setaffinity, p, n, to);
}
int __cpu_count(const cpu_set_t *set) {
    int n = 0;
    for (int i = 0; i < 16; i++) n += __builtin_popcountl(set->__bits[i]);
    return n;
}
int get_nprocs(void) {
    cpu_set_t set;
    return sched_getaffinity(0, sizeof set, &set) ? 1 : CPU_COUNT(&set);
}
int get_nprocs_conf(void) { return get_nprocs(); }
int getpagesize(void) { return 4096; }

int gethostname(char *to, size_t n) {
    struct utsname u;
    if (uname(&u)) return -1;
    if (strlcpy(to, u.nodename, n) < n) return 0;
    errno = ENAMETOOLONG;
    return -1;
}

long sysconf(int what) {
    struct rlimit r;
    struct sysinfo s;
    switch (what) {
    case _SC_ARG_MAX: return ARG_MAX;
    case _SC_CLK_TCK: return 100;
    case _SC_OPEN_MAX: return getrlimit(RLIMIT_NOFILE, &r) ? -1 : (long)r.rlim_cur;
    case _SC_PAGESIZE: return 4096;
    case _SC_IOV_MAX: return IOV_MAX;
    case _SC_NPROCESSORS_CONF:
    case _SC_NPROCESSORS_ONLN: return get_nprocs();
    case _SC_PHYS_PAGES: return sysinfo(&s) ? -1 : (long)(s.totalram * s.mem_unit / 4096);
    case _SC_AVPHYS_PAGES: return sysinfo(&s) ? -1 : (long)(s.freeram * s.mem_unit / 4096);
    }
    errno = EINVAL;
    return -1;
}

// ---- folders ----

struct __dirstream {
    int file, at, end;
    struct dirent one;
    char room[4096];
};

DIR *fdopendir(int file) {
    DIR *d = calloc(1, sizeof *d);
    if (d) d->file = file;
    return d;
}

DIR *opendir(const char *path) {
    int file = open(path, O_RDONLY | O_DIRECTORY | O_CLOEXEC);
    return file < 0 ? 0 : fdopendir(file);
}

struct dirent *readdir(DIR *d) {
    if (d->at >= d->end) {
        d->at = 0;
        d->end = (int)CALL3(getdents64, d->file, d->room, sizeof d->room);
        if (d->end <= 0) return 0;
    }
    struct dirent *from = (struct dirent *)(d->room + d->at);
    memcpy(&d->one, from, from->d_reclen < sizeof d->one ? from->d_reclen : sizeof d->one);
    d->at += from->d_reclen;
    return &d->one;
}

int closedir(DIR *d) {
    int out = close(d->file);
    free(d);
    return out;
}

int dirfd(DIR *d) { return d->file; }

void rewinddir(DIR *d) {
    lseek(d->file, 0, SEEK_SET);
    d->at = d->end = 0;
}

int alphasort(const struct dirent **a, const struct dirent **b) {
    return strcmp((*a)->d_name, (*b)->d_name);
}

int scandir(const char *path, struct dirent ***to, int (*wanted)(const struct dirent *),
            int (*compare)(const struct dirent **, const struct dirent **)) {
    DIR *d = opendir(path);
    if (!d) return -1;
    struct dirent **list = 0, *one;
    int n = 0, room = 0;
    while ((one = readdir(d))) {
        if (wanted && !wanted(one)) continue;
        if (n == room) list = realloc(list, (room = room ? room * 2 : 16) * sizeof *list);
        list[n] = malloc(sizeof *one);
        memcpy(list[n++], one, sizeof *one);
    }
    closedir(d);
    if (compare && n) qsort(list, n, sizeof *list, (int (*)(const void *, const void *))compare);
    *to = list;
    return n;
}
