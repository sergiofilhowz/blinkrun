// The kernel's calls, by their names in C
#include "kernel.h"
#include <dirent.h>
#include <stddef.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <pwd.h>
#include <sched.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/fcntl.h>
#include <sys/file.h>
#include <sys/param.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/mount.h>
#include <sys/random.h>
#include <sys/resource.h>
#include <sys/select.h>
#include <sys/statvfs.h>
#include <sys/time.h>
#include <sys/uio.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#include <sys/xattr.h>
#include <termios.h>
#include <unistd.h>

// ---- files ----

// A path that may not go by a link, or leave the folder that it begins in
enum { NO_LINKS = 4, BENEATH = 8, OWN_LAST_LINK = 0400000, OWN_EMPTY = 0x1000 };
static int open_within(int folder, const char *path, int own, int mode, int within) {
    struct { unsigned long flags, mode, within; } how = {own, mode, within};
    int file = (int)CALL4(openat2, OWN_FOLDER(folder), path, &how, sizeof how);
    if (file < 0 && errno == EXDEV) errno = ENOTCAPABLE;
    return file;
}
// What the ways of a call with a folder say of that, or -1 where one isn't a way of it. `known`:
// what the call itself sees to.
static int within(const char *call, int flags, int known) {
    const int more = AT_REALDEV | AT_FDONLY | AT_NODELETEBUSY | AT_UNIQUE;
    if (flags & ~(known | more | AT_SYMLINK_NOFOLLOW_ANY | AT_RESOLVE_BENEATH)) {
        errno = EINVAL;
        return -1;
    }
    if (flags & ~known & more) __not_ready(call, flags & ~known & more);
    return (flags & AT_SYMLINK_NOFOLLOW_ANY ? NO_LINKS : 0) | (flags & AT_RESOLVE_BENEATH ? BENEATH : 0);
}
// What is there, held by a file of ours
static int held(int folder, const char *path, int flags, int how) {
    int last = flags & (AT_SYMLINK_NOFOLLOW | AT_SYMLINK_NOFOLLOW_ANY) ? OWN_LAST_LINK : 0;
    return open_within(folder, path, OWN_PATH | OWN_CLOEXEC | last, 0, how);
}
static long let_go(int file, long got) {
    int why = errno;
    close(file);
    errno = why;
    return got;
}

static int stays(int folder, const char *path, int grows);

int openat(int folder, const char *path, int flags, ...) {
    va_list more;
    va_start(more, flags);
    int mode = flags & O_CREAT ? va_arg(more, int) : 0;
    int how = (flags & O_NOFOLLOW_ANY ? NO_LINKS : 0) | (flags & O_RESOLVE_BENEATH ? BENEATH : 0);
    if (flags & O_UNIQUE) __not_ready("open", O_UNIQUE);
    if (((flags & O_ACCMODE) != O_RDONLY || flags & O_TRUNC) && stays(folder, path, flags & O_APPEND)) return -1;
    int file = how ? open_within(folder, path, __open_flags(flags), mode, how)
                   : (int)CALL4(openat, OWN_FOLDER(folder), path, __open_flags(flags), mode);
    __fork_closes_is(file, flags & O_CLOFORK);
    if (file < 0 || !(flags & (O_SHLOCK | O_EXLOCK))) return file;
    if (!flock(file, (flags & O_EXLOCK ? LOCK_EX : LOCK_SH) | (flags & O_NONBLOCK ? LOCK_NB : 0))) return file;
    close(file);
    errno = EWOULDBLOCK;
    return -1;
}

int open(const char *path, int flags, ...) {
    va_list more;
    va_start(more, flags);
    return openat(AT_FDCWD, path, flags, flags & O_CREAT ? va_arg(more, int) : 0);
}

static int path_of(int file, char *to, size_t room) {
    char link[40];
    snprintf(link, sizeof link, "/proc/self/fd/%d", file);
    ssize_t n = readlink(link, to, room - 1);
    if (n >= 0) to[n] = 0;
    else errno = EBADF;
    return n < 0 ? -1 : 0;
}

// Who has the lock may be another stack: then this one asks again a little later.
static int ask_again(long got, int may_wait) {
#ifdef __IN_SWIFT
    if (got >= 0 || !may_wait || errno != EAGAIN) return 0;
    struct timespec t = {0, 2000000};
    nanosleep(&t, 0);
    return 1;
#else
    return 0;
#endif
}

struct own_lock { short type, whence; long start, size; int who; };

static int lock(int file, int how, struct flock *l) {
    struct own_lock own = {l->l_type == F_RDLCK ? 0 : l->l_type == F_WRLCK ? 1 : 2, l->l_whence,
                           l->l_start, l->l_len, 0};
    int waits = how == F_SETLKW;
#ifdef __IN_SWIFT
    if (waits) how = F_SETLK;
#endif
    long got;
    do got = CALL3(fcntl, file, how == F_GETLK ? 5 : how == F_SETLK ? 6 : 7, &own);
    while (ask_again(got, waits));
    if (got) return -1;
    if (how != F_GETLK) return 0;
    if (own.type == 2) l->l_type = F_UNLCK;
    else *l = (struct flock){own.start, own.size, own.who, own.type ? F_WRLCK : F_RDLCK, own.whence};
    return 0;
}

// Room for a file that will grow. How long the file is doesn't change.
static int allocate(int file, fstore_t *s) {
    off_t from = s->fst_offset;
    if (s->fst_posmode == F_PEOFPOSMODE) {
        struct stat now;
        if (fstat(file, &now)) return -1;
        from += now.st_size;
    }
    if (CALL4(fallocate, file, 1, from, s->fst_length)) return -1;
    s->fst_bytesalloc = s->fst_length;
    return 0;
}

// A second number of a file, of which the program thinks the same
static int twin(int file, int new) {
    if (new < 0 || new == file) return new;
    __file_way_is(__fork_closes_is(new, 0), 0);
    __file_way_is(new, __file_way(file));
    return new;
}

int fcntl(int file, int what, ...) {
    va_list more;
    va_start(more, what);
    long x = va_arg(more, long);
    switch (what) {
    case F_DUPFD: return twin(file, (int)CALL3(fcntl, file, 0, (int)x));
    case F_DUPFD_CLOEXEC: return twin(file, (int)CALL3(fcntl, file, 1030, (int)x));
    case F_DUPFD_CLOFORK: return __fork_closes_is(twin(file, (int)CALL3(fcntl, file, 0, (int)x)), 1);
    case F_GETFD: {
        int own = (int)CALL3(fcntl, file, 1, 0);
        return own < 0 ? own : own | (__fork_closes(file) ? FD_CLOFORK : 0);
    }
    case F_SETFD: {
        int out = (int)CALL3(fcntl, file, 2, (int)x & FD_CLOEXEC);
        if (!out) __fork_closes_is(file, (int)x & FD_CLOFORK);
        return out;
    }
    case F_GETFL: {
        int own = (int)CALL3(fcntl, file, 3, 0);
        if (own >= 0 && __file_way(file) == 1) own &= ~OWN_NONBLOCK;
        return own < 0 ? own : __flags_of(own);
    }
    case F_SETFL: {
        int own = __open_flags((int)x);
        if (__file_way(file)) {
            __file_way_is(file, own & OWN_NONBLOCK ? 2 : 1);
            own |= OWN_NONBLOCK;
        }
        return (int)CALL3(fcntl, file, 4, own);
    }
    case F_GETOWN: return (int)CALL3(fcntl, file, 9, 0);
    case F_SETOWN: return (int)CALL3(fcntl, file, 8, (int)x);
    case F_GETLK:
    case F_SETLK:
    case F_SETLKW: return lock(file, what, (struct flock *)x);
    case F_FULLFSYNC:
    case F_BARRIERFSYNC: return fsync(file);
    case F_PREALLOCATE: return allocate(file, (fstore_t *)x);
    case F_PUNCHHOLE: {
        fpunchhole_t *hole = (fpunchhole_t *)x;
        return (int)CALL4(fallocate, file, 3, hole->fp_offset, hole->fp_length);
    }
    case F_GETPATH:
    case F_GETPATH_NOFIRMLINK: return path_of(file, (char *)x, MAXPATHLEN);
    // How the system reads ahead is its own business, and no program here gets a SIGPIPE.
    case F_NOCACHE:
    case F_RDAHEAD:
    case F_RDADVISE:
    case F_SETNOSIGPIPE:
    case F_GETNOSIGPIPE: return CALL3(fcntl, file, 1, 0) < 0 ? -1 : 0;
    }
    __not_ready("fcntl", what);
}

static const struct { unsigned long ours, own; } controls[] = {
    {FIONREAD, 0x541B},   {FIONBIO, 0x5421},    {FIOASYNC, 0x5452},  {FIOCLEX, 0x5451},
    {FIONCLEX, 0x5450},   {TIOCGWINSZ, 0x5413}, {TIOCSWINSZ, 0x5414}, {TIOCOUTQ, 0x5411},
    {TIOCEXCL, 0x540C},   {TIOCNXCL, 0x540D},   {TIOCGPGRP, 0x540F}, {TIOCSPGRP, 0x5410},
    {TIOCSCTTY, 0x540E},  {TIOCNOTTY, 0x5422},  {SIOCATMARK, 0x8905},
};

int ioctl(int file, unsigned long what, ...) {
    va_list more;
    va_start(more, what);
    long x = va_arg(more, long);
    if (what == FIONBIO && __file_way(file)) {
        __file_way_is(file, *(int *)x ? 2 : 1);
        return 0;
    }
    for (size_t i = 0; i < sizeof controls / sizeof *controls; i++) {
        if (controls[i].ours == what) return (int)CALL3(ioctl, file, controls[i].own, x);
    }
    __not_ready("ioctl", (long)what);
}

int creat(const char *path, mode_t mode) { return open(path, O_WRONLY | O_CREAT | O_TRUNC, mode); }
int close(int file) {
    __file_way_is(__fork_closes_is(file, 0), 0);
    return (int)CALL1(close, file);
}
ssize_t read(int file, void *to, size_t n) {
    if (!__wait_turn(file, POLLIN)) return -1;
    return CALL3(read, file, to, n);
}
ssize_t readv(int file, const struct iovec *to, int n) {
    if (!__wait_turn(file, POLLIN)) return -1;
    return CALL3(readv, file, to, n);
}

// Who waits writes all of it, and the kernel would hold up everybody until somebody has read it.
#define OWN_NOWAIT 8
ssize_t writev(int file, const struct iovec *from, int n) {
#ifdef __IN_SWIFT
    size_t all = 0, gone = 0;
    for (int i = 0; i < n; i++) all += from[i].iov_len;
    if (!__wait_turn(file, POLLOUT)) return -1;
    // There is always room for so much in what has any.
    struct stat s;
    if (all <= 4096 || fstat(file, &s) || S_ISREG(s.st_mode)) return CALL3(writev, file, from, n);
    long got = CALL6(pwritev2, file, from, n, -1, -1, OWN_NOWAIT);
    if (got < 0 && errno == EOPNOTSUPP) return CALL3(writev, file, from, n);
    while (got >= 0 ? (gone += got) < all && __file_blocks(file) : errno == EAGAIN) {
        if (!__wait_again(file, POLLOUT)) break;
        size_t skip = gone;
        int i = 0;
        while (skip >= from[i].iov_len) skip -= from[i++].iov_len;
        struct iovec rest = {(char *)from[i].iov_base + skip, from[i].iov_len - skip};
        got = CALL6(pwritev2, file, &rest, 1, -1, -1, OWN_NOWAIT);
    }
    return gone ? (ssize_t)gone : got;
#else
    return CALL3(writev, file, from, n);
#endif
}
ssize_t write(int file, const void *from, size_t n) {
    struct iovec one = {(void *)from, n};
    return writev(file, &one, 1);
}
ssize_t pread(int file, void *to, size_t n, off_t at) { return CALL4(pread64, file, to, n, at); }
ssize_t pwrite(int file, const void *from, size_t n, off_t at) {
    return CALL4(pwrite64, file, from, n, at);
}
ssize_t preadv(int file, const struct iovec *to, int n, off_t at) {
    return CALL5(preadv, file, to, n, at, 0);
}
ssize_t pwritev(int file, const struct iovec *from, int n, off_t at) {
    return CALL5(pwritev, file, from, n, at, 0);
}
off_t lseek(int file, off_t to, int from) {
    return CALL3(lseek, file, to, from == SEEK_HOLE ? 4 : from == SEEK_DATA ? 3 : from);
}
int dup(int file) { return twin(file, (int)CALL1(dup, file)); }
int dup2(int from, int to) { return twin(from, (int)CALL2(dup2, from, to)); }
int dup3(int from, int to, int flags) { return __fork_closes_is(twin(from, (int)CALL3(dup3, from, to, __open_flags(flags))), flags & O_CLOFORK); }
int pipe(int ends[2]) { return (int)CALL1(pipe, ends); }
int pipe2(int ends[2], int flags) {
    if (CALL2(pipe2, ends, __open_flags(flags))) return -1;
    for (int i = 0; i < 2; i++) __fork_closes_is(ends[i], flags & O_CLOFORK);
    return 0;
}
// Other threads go on while one waits for the disk. Here one thread runs all of them, which waits itself: so they go first. A database
// that tells of a change after it was written counts on that.
int fsync(int file) {
    sched_yield();
    return (int)CALL1(fsync, file);
}
int fdatasync(int file) {
    sched_yield();
    return (int)CALL1(fdatasync, file);
}
void sync(void) { CALL0(sync); }
int ftruncate(int file, off_t size) { return (int)CALL2(ftruncate, file, size); }
int truncate(const char *path, off_t size) { return stays(AT_FDCWD, path, 0) ? -1 : (int)CALL2(truncate, path, size); }
int flock(int file, int how) {
    long got;
#ifdef __IN_SWIFT
    do got = CALL2(flock, file, how | LOCK_NB);
    while (ask_again(got, !(how & LOCK_NB)));
#else
    got = CALL2(flock, file, how);
#endif
    return (int)got;
}
int access(const char *path, int how) { return (int)CALL2(access, path, how); }
int faccessat(int folder, const char *path, int how, int flags) {
    int in = within("faccessat", flags, AT_EACCESS | AT_SYMLINK_NOFOLLOW);
    if (in < 0) return -1;
    if (in) {
        int file = held(folder, path, flags, in);
        return file < 0 ? -1 : (int)let_go(file, CALL4(faccessat2, file, "", how, OWN_EMPTY | (flags & AT_EACCESS ? 0x200 : 0)));
    }
    int own = (flags & AT_EACCESS ? 0x200 : 0) | (flags & AT_SYMLINK_NOFOLLOW ? OWN_NOFOLLOW : 0);
    return (int)CALL4(faccessat2, OWN_FOLDER(folder), path, how, own);
}
int unlink(const char *path) { return stays(AT_FDCWD, path, 0) ? -1 : (int)CALL1(unlink, path); }
int unlinkat(int folder, const char *path, int flags) {
    int in = within("unlinkat", flags, AT_REMOVEDIR), own = flags & AT_REMOVEDIR ? 0x200 : 0;
    if (in < 0 || stays(folder, path, 0)) return -1;
    if (!in) return (int)CALL3(unlinkat, OWN_FOLDER(folder), path, own);
    // The folder that it is in, which may not be gone to otherwise, and the last name
    char where[PATH_MAX];
    size_t n = strlen(path);
    if (n >= sizeof where) {
        errno = ENAMETOOLONG;
        return -1;
    }
    memcpy(where, path, n + 1);
    while (n > 1 && where[n - 1] == '/') where[--n] = 0;
    char *slash = strrchr(where, '/');
    const char *last = slash ? slash + 1 : where;
    if (slash) *slash = 0;
    int file = held(folder, !slash ? "." : slash == where ? "/" : where, 0, in);
    return file < 0 ? -1 : (int)let_go(file, CALL3(unlinkat, file, last, own));
}
int rmdir(const char *path) { return stays(AT_FDCWD, path, 0) ? -1 : (int)CALL1(rmdir, path); }
int mkdir(const char *path, mode_t mode) { return (int)CALL2(mkdir, path, mode); }
int mkdirat(int folder, const char *path, mode_t mode) {
    return (int)CALL3(mkdirat, OWN_FOLDER(folder), path, mode);
}
int mknod(const char *path, mode_t mode, dev_t which) {
    return (int)CALL3(mknod, path, mode, which);
}
int mkfifo(const char *path, mode_t mode) { return mknod(path, mode | S_IFIFO, 0); }
int rename(const char *from, const char *to) { return renameat(AT_FDCWD, from, AT_FDCWD, to); }
int renameat(int from_in, const char *from, int to_in, const char *to) {
    if (stays(from_in, from, 0) || stays(to_in, to, 0)) return -1;
    return (int)CALL4(renameat, OWN_FOLDER(from_in), from, OWN_FOLDER(to_in), to);
}
int renameatx_np(int from_in, const char *from, int to_in, const char *to, unsigned flags) {
    if (stays(from_in, from, 0) || stays(to_in, to, 0)) return -1;
    unsigned own = (flags & RENAME_EXCL ? 1 : 0) | (flags & RENAME_SWAP ? 2 : 0);
    return (int)CALL5(renameat2, OWN_FOLDER(from_in), from, OWN_FOLDER(to_in), to, own);
}
int renamex_np(const char *from, const char *to, unsigned flags) {
    return renameatx_np(AT_FDCWD, from, AT_FDCWD, to, flags);
}
int link(const char *from, const char *to) { return (int)CALL2(link, from, to); }
int linkat(int from_in, const char *from, int to_in, const char *to, int flags) {
    int in = within("linkat", flags, AT_SYMLINK_FOLLOW);
    if (in > 0) __not_ready("linkat", flags);
    if (in < 0) return -1;
    return (int)CALL5(linkat, OWN_FOLDER(from_in), from, OWN_FOLDER(to_in), to,
                      flags & AT_SYMLINK_FOLLOW ? 0x400 : 0);
}
int symlink(const char *what, const char *at) { return (int)CALL2(symlink, what, at); }
int symlinkat(const char *what, int folder, const char *at) {
    return (int)CALL3(symlinkat, what, OWN_FOLDER(folder), at);
}
ssize_t readlink(const char *path, char *to, size_t n) { return CALL3(readlink, path, to, n); }
ssize_t readlinkat(int folder, const char *path, char *to, size_t n) {
    return CALL4(readlinkat, OWN_FOLDER(folder), path, to, n);
}
int chmod(const char *path, mode_t mode) { return (int)CALL2(chmod, path, mode); }
int lchmod(const char *path, mode_t mode) {
    struct stat s;
    if (lstat(path, &s)) return -1;
    if (!S_ISLNK(s.st_mode)) return chmod(path, mode);
    // A link has no mode of its own here.
    if ((mode & 07777) != 0755 && (mode & 07777) != 0777)
        __native_fail("not ready: lchmod of a link, with a mode of its own", 86);
    return 0;
}
int fchmod(int file, mode_t mode) { return (int)CALL2(fchmod, file, mode); }
int fchmodat(int folder, const char *path, mode_t mode, int flags) {
    return (int)CALL3(fchmodat, OWN_FOLDER(folder), path, mode);
}
int chown(const char *path, uid_t user, gid_t group) { return (int)CALL3(chown, path, user, group); }
int lchown(const char *path, uid_t user, gid_t group) {
    return (int)CALL3(lchown, path, user, group);
}
int fchown(int file, uid_t user, gid_t group) { return (int)CALL3(fchown, file, user, group); }
mode_t umask(mode_t mode) { return (mode_t)CALL1(umask, mode); }

// ---- flags ----

// The kernel lets nobody but root say these of a file, so they are written beside it, by a name that no program has for its own.
#define FLAGS "user.\1flags"

// Where a file is: a path that is good from anywhere
static const char *place(int folder, const char *path, char *room, size_t n) {
    if (folder == HERE || *path == '/') return path;
    snprintf(room, n, *path ? "/proc/self/fd/%d/%s" : "/proc/self/fd/%d", folder, path);
    return room;
}
static uint32_t flags_at(int folder, const char *path) {
    char room[PATH_MAX + 32];
    uint32_t flags = 0;
    long n = __native_system(SYS_getxattr, (long)place(folder, path, room, sizeof room), (long)FLAGS, (long)&flags, sizeof flags, 0, 0, 0);
    return n == sizeof flags ? flags : 0;
}
// Whether a file is to stay as it is, as `uchg` and, unless it only grows, `uappnd` say
static int stays(int folder, const char *path, int grows) {
    uint32_t flags = flags_at(OWN_FOLDER(folder), path);
    if (!(flags & UF_IMMUTABLE) && !(flags & UF_APPEND && !grows)) return 0;
    errno = EPERM;
    return 1;
}
static int set_flags(int folder, const char *path, uint32_t flags, int of_link) {
    struct stat now;
    if (fstatat(folder, path, &now, of_link ? AT_SYMLINK_NOFOLLOW : 0)) return -1;
    if (S_ISLNK(now.st_mode)) __not_ready("lchflags", flags);
    if (flags & ~UF_SETTABLE) {
        errno = EPERM;
        return -1;
    }
    char room[PATH_MAX + 32];
    const char *at = place(OWN_FOLDER(folder), path, room, sizeof room);
    if (flags) return (int)CALL5(setxattr, at, FLAGS, &flags, sizeof flags, 0);
    return now.st_flags ? (int)CALL2(removexattr, at, FLAGS) : 0;
}
int chflags(const char *path, unsigned flags) { return set_flags(AT_FDCWD, path, flags, 0); }
int lchflags(const char *path, uint32_t flags) { return set_flags(AT_FDCWD, path, flags, 1); }
int fchflagsat(int folder, const char *path, uint32_t flags, int how) { return set_flags(folder, path, flags, how & AT_SYMLINK_NOFOLLOW); }
int fchflags(int file, unsigned flags) {
    char room[PATH_MAX];
    return path_of(file, room, sizeof room) ? -1 : set_flags(AT_FDCWD, place(file, "", room, sizeof room), flags, 0);
}

// `struct statx`, the one that knows when a file was made
struct own_time { long seconds; unsigned nanos; int pad; };
struct own_stat {
    unsigned mask, block;
    unsigned long attributes;
    unsigned links, user, group;
    unsigned short mode, pad;
    unsigned long inode, size, blocks, attributes_mask;
    struct own_time read, made, changed, written;
    unsigned device_major, device_minor, in_major, in_minor;
    unsigned long rest[14];
};

static dev_t device(unsigned major, unsigned minor) {
    return (dev_t)((minor & 0xff) | (major & 0xfff) << 8 | (minor & ~0xffU) << 12);
}
static struct timespec when(struct own_time t) { return (struct timespec){t.seconds, t.nanos}; }

static int look(int folder, const char *path, int flags, struct stat *to) {
    struct own_stat s;
    if (CALL5(statx, folder, path, flags, 0xfff, &s)) return -1;
    memset(to, 0, sizeof *to);
    to->st_dev = device(s.in_major, s.in_minor);
    to->st_mode = s.mode;
    to->st_nlink = (nlink_t)s.links;
    to->st_ino = s.inode;
    to->st_uid = s.user;
    to->st_gid = s.group;
    to->st_rdev = device(s.device_major, s.device_minor);
    to->st_atimespec = when(s.read);
    to->st_mtimespec = when(s.written);
    to->st_ctimespec = when(s.changed);
    // Where the volume doesn't say when a file was made: when it last changed
    to->st_birthtimespec = when(s.mask & 0x800 ? s.made : s.changed);
    to->st_size = (off_t)s.size;
    to->st_blocks = (blkcnt_t)s.blocks;
    to->st_blksize = 4096;
    if (S_ISREG(s.mode) || S_ISDIR(s.mode)) to->st_flags = flags_at(folder, path);
    return 0;
}

int stat(const char *path, struct stat *to) { return look(HERE, path, 0, to); }
int lstat(const char *path, struct stat *to) { return look(HERE, path, OWN_NOFOLLOW, to); }
int fstat(int file, struct stat *to) { return look(file, "", 0x1000, to); }
int fstatat(int folder, const char *path, struct stat *to, int flags) {
    int in = within("fstatat", flags, AT_SYMLINK_NOFOLLOW | AT_FDONLY);
    if (in < 0) return -1;
    if (flags & AT_FDONLY) return fstat(folder, to);
    if (in) {
        int file = held(folder, path, flags, in);
        return file < 0 ? -1 : (int)let_go(file, look(file, "", OWN_EMPTY, to));
    }
    return look(OWN_FOLDER(folder), path, flags & AT_SYMLINK_NOFOLLOW ? OWN_NOFOLLOW : 0, to);
}

static int set_times(int folder, const char *path, const struct timespec to[2], int flags) {
    struct timespec own[2];
    for (int i = 0; to && i < 2; i++) {
        own[i] = to[i];
        if (to[i].tv_nsec == UTIME_NOW) own[i].tv_nsec = (1L << 30) - 1;
        if (to[i].tv_nsec == UTIME_OMIT) own[i].tv_nsec = (1L << 30) - 2;
    }
    return (int)CALL4(utimensat, folder, path, to ? own : 0, flags);
}
int utimensat(int folder, const char *path, const struct timespec to[2], int flags) {
    int in = within("utimensat", flags, AT_SYMLINK_NOFOLLOW);
    if (in > 0) __not_ready("utimensat", flags);
    if (in < 0) return -1;
    return set_times(OWN_FOLDER(folder), path, to, flags & AT_SYMLINK_NOFOLLOW ? OWN_NOFOLLOW : 0);
}
int futimens(int file, const struct timespec to[2]) { return set_times(file, 0, to, 0); }

static int set_micros(int folder, const char *path, const struct timeval to[2], int flags) {
    struct timespec t[2];
    for (int i = 0; to && i < 2; i++) TIMEVAL_TO_TIMESPEC(&to[i], &t[i]);
    return set_times(folder, path, to ? t : 0, flags);
}
int utimes(const char *path, const struct timeval to[2]) { return set_micros(HERE, path, to, 0); }
int lutimes(const char *path, const struct timeval to[2]) {
    return set_micros(HERE, path, to, OWN_NOFOLLOW);
}
int futimes(int file, const struct timeval to[2]) { return set_micros(file, 0, to, 0); }

// ---- volumes ----

struct own_volume {
    long type, block, blocks, free, available, files, files_free;
    int id[2];
    long name_length, fragment, flags, rest[4];
};

static int of_volume(const struct own_volume *from, struct statfs *to) {
    memset(to, 0, sizeof *to);
    long size = from->fragment ? from->fragment : from->block;
    to->f_bsize = (uint32_t)size;
    to->f_iosize = (int32_t)from->block;
    to->f_blocks = (uint64_t)from->blocks;
    to->f_bfree = (uint64_t)from->free;
    to->f_bavail = (uint64_t)from->available;
    to->f_files = (uint64_t)from->files;
    to->f_ffree = (uint64_t)from->files_free;
    to->f_fsid = (fsid_t){{from->id[0], from->id[1]}};
    to->f_flags = MNT_LOCAL | (from->flags & 1 ? MNT_RDONLY : 0) | (from->flags & 2 ? MNT_NOSUID : 0);
    // An iPhone has nothing but these.
    strcpy(to->f_fstypename, "apfs");
    strcpy(to->f_mntonname, "/");
    strcpy(to->f_mntfromname, "/dev/disk1s1");
    return 0;
}

int statfs(const char *path, struct statfs *to) {
    struct own_volume v;
    return CALL2(statfs, path, &v) ? -1 : of_volume(&v, to);
}
int fstatfs(int file, struct statfs *to) {
    struct own_volume v;
    return CALL2(fstatfs, file, &v) ? -1 : of_volume(&v, to);
}

static int of_statfs(int failed, const struct statfs *from, struct statvfs *to) {
    if (failed) return -1;
    memset(to, 0, sizeof *to);
    to->f_bsize = (unsigned long)from->f_iosize;
    to->f_frsize = from->f_bsize;
    to->f_blocks = (fsblkcnt_t)from->f_blocks;
    to->f_bfree = (fsblkcnt_t)from->f_bfree;
    to->f_bavail = (fsblkcnt_t)from->f_bavail;
    to->f_files = (fsfilcnt_t)from->f_files;
    to->f_ffree = to->f_favail = (fsfilcnt_t)from->f_ffree;
    to->f_fsid = (unsigned)from->f_fsid.val[0];
    to->f_flag = from->f_flags & MNT_RDONLY ? ST_RDONLY : 0;
    to->f_namemax = NAME_MAX;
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

// ---- what is written beside a file ----

// The kernel lets a program choose names only behind `user.`.
static const char *mark(const char *name, char *room) {
    if (strlen(name) > XATTR_MAXNAMELEN) return 0;
    strcpy(room, "user.");
    return strcpy(room + 5, name) - 5;
}
#define MARK(name) \
    char room[XATTR_MAXNAMELEN + 6]; \
    const char *own = mark(name, room); \
    if (!own) { \
        errno = ENAMETOOLONG; \
        return -1; \
    }
static long marked(long out) {
    if (out < 0 && errno == ENODATA) errno = ENOATTR;
    return out;
}

ssize_t getxattr(const char *path, const char *name, void *to, size_t n, uint32_t at, int how) {
    MARK(name)
    return marked(how & XATTR_NOFOLLOW ? CALL4(lgetxattr, path, own, to, n) : CALL4(getxattr, path, own, to, n));
}
ssize_t fgetxattr(int file, const char *name, void *to, size_t n, uint32_t at, int how) {
    MARK(name)
    return marked(CALL4(fgetxattr, file, own, to, n));
}
#define OWN_HOW(how) ((how) & XATTR_CREATE ? 1 : (how) & XATTR_REPLACE ? 2 : 0)
int setxattr(const char *path, const char *name, const void *from, size_t n, uint32_t at, int how) {
    MARK(name)
    return (int)marked(how & XATTR_NOFOLLOW ? CALL5(lsetxattr, path, own, from, n, OWN_HOW(how))
                                            : CALL5(setxattr, path, own, from, n, OWN_HOW(how)));
}
int fsetxattr(int file, const char *name, const void *from, size_t n, uint32_t at, int how) {
    MARK(name)
    return (int)marked(CALL5(fsetxattr, file, own, from, n, OWN_HOW(how)));
}
int removexattr(const char *path, const char *name, int how) {
    MARK(name)
    return (int)marked(how & XATTR_NOFOLLOW ? CALL2(lremovexattr, path, own) : CALL2(removexattr, path, own));
}
int fremovexattr(int file, const char *name, int how) {
    MARK(name)
    return (int)marked(CALL2(fremovexattr, file, own));
}

// Of the names that the kernel gives, those that a program chose, as it chose them
static ssize_t names(ssize_t had, const char *all, char *to, size_t n) {
    size_t out = 0;
    for (const char *at = all; had > 0 && at < all + had; at += strlen(at) + 1) {
        if (strncmp(at, "user.", 5) || !strcmp(at, FLAGS)) continue;
        size_t k = strlen(at + 5) + 1;
        if (to && out + k > n) {
            errno = ERANGE;
            return -1;
        }
        if (to) memcpy(to + out, at + 5, k);
        out += k;
    }
    return had < 0 ? had : (ssize_t)out;
}
#define ALL_NAMES 65536
ssize_t listxattr(const char *path, char *to, size_t n, int how) {
    char *all = malloc(ALL_NAMES);
    ssize_t had = how & XATTR_NOFOLLOW ? CALL3(llistxattr, path, all, ALL_NAMES) : CALL3(listxattr, path, all, ALL_NAMES);
    ssize_t out = names(had, all, to, n);
    free(all);
    return out;
}
ssize_t flistxattr(int file, char *to, size_t n, int how) {
    char *all = malloc(ALL_NAMES);
    ssize_t out = names(CALL3(flistxattr, file, all, ALL_NAMES), all, to, n);
    free(all);
    return out;
}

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
    int file = (int)CALL4(openat, HERE, path, OWN_PATH | OWN_CLOEXEC, 0);
    if (file < 0) return 0;
    char found[PATH_MAX];
    int failed = path_of(file, found, sizeof found);
    close(file);
    if (failed) return 0;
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

struct own_poll { int file; short events, came; };
enum { OWN_IN = 1, OWN_OUT = 4, OWN_ERROR = 8, OWN_OVER = 16, OWN_NO_FILE = 32, OWN_NO_MORE = 0x2000 };

static unsigned long now(void) {
    struct timespec t;
    clock_gettime(CLOCK_UPTIME_RAW, &t);
    return t.tv_sec * 1000000000UL + t.tv_nsec;
}
// Until something comes from one of the files, or until the time
static void wait_watched(const struct own_poll *files, nfds_t n, unsigned long until) {
#ifdef __IN_SWIFT
    long me = __native_current(0);
    for (nfds_t i = 0; i < n; i++) {
        if (files[i].file >= 0 && (files[i].came & (OWN_OUT | OWN_OVER)) != (OWN_OUT | OWN_OVER)) {
            __native_stack(NATIVE_WATCH, files[i].file, (unsigned short)files[i].events);
        }
    }
    if (until) __native_stack(NATIVE_WAKE_AT, me, until);
    __native_stack(NATIVE_PARK, 0, 0);
    if (until) __native_stack(NATIVE_WAKE_AT, me, 0);
    __native_stack(NATIVE_WATCHED, 0, 0);
#else
    unsigned long left = until ? until - now() : 0;
    struct timespec time = {left / 1000000000, left % 1000000000};
    CALL5(ppoll, files, n, until ? &time : 0, 0, 8);
#endif
}

#ifdef __IN_SWIFT
// `select`, whose sets the kernel writes over
static int chosen(int n, fd_set *sets[3], unsigned long until, int waits) {
    fd_set own[3];
    struct { long seconds, micros; } none = {0, 0};
    size_t size = (size_t)(n + 63) / 64 * 8;
    for (;;) {
        for (int k = 0; k < 3; k++) {
            if (sets[k]) memcpy(&own[k], sets[k], size);
        }
        long out = CALL5(select, n, sets[0] ? &own[0] : 0, sets[1] ? &own[1] : 0, sets[2] ? &own[2] : 0, &none);
        if (out < 0) return -1;
        if (out || !waits || (until && __native_time() >= until)) {
            for (int k = 0; k < 3; k++) {
                if (sets[k]) memcpy(sets[k], &own[k], size);
            }
            return (int)out;
        }
        struct own_poll files[FD_SETSIZE];
        int count = 0;
        for (int i = 0; i < n; i++) {
            int events = (sets[0] && FD_ISSET(i, sets[0]) ? POLLIN : 0) | (sets[1] && FD_ISSET(i, sets[1]) ? POLLOUT : 0) |
                         (sets[2] && FD_ISSET(i, sets[2]) ? POLLPRI : 0);
            if (events) files[count++] = (struct own_poll){i, (short)events, 0};
        }
        wait_watched(files, count, until);
    }
}
#endif

#define TO_READ (POLLIN | POLLRDNORM | POLLPRI | POLLRDBAND)
#define TO_WRITE (POLLOUT | POLLWRBAND)

// What the kernel says, as Apple's does: the end is only told to who asks for what has ended, and who is told that isn't told
// that it may write. -1 is a socket that hasn't called anybody, which has nothing to say yet.
static int as_told(int events, int came) {
    if (came & OWN_NO_FILE) return POLLNVAL;
    if (came & OWN_OUT && came & OWN_OVER && !(came & (OWN_NO_MORE | OWN_ERROR))) return -1;
    int no_more = came & (OWN_NO_MORE | OWN_OVER | OWN_ERROR), over = came & (OWN_OVER | OWN_ERROR);
    int out = no_more ? events & TO_READ : came & OWN_IN ? events & (POLLIN | POLLRDNORM) : 0;
    out |= came & events & POLLPRI;
    if ((no_more && events & (TO_READ | POLLHUP)) || (over && events & (TO_WRITE | POLLHUP))) return out | POLLHUP;
    return came & OWN_OUT ? out | (events & TO_WRITE) : out;
}

int poll(struct pollfd *files, nfds_t n, int time) {
    struct own_poll few[16], *own = few;
    if (n > 16 && !(own = malloc(n * sizeof *own))) return -1;
    for (nfds_t i = 0; i < n; i++) {
        own[i].file = files[i].events ? files[i].fd : -1;
        own[i].events = OWN_IN | OWN_OUT | POLLPRI | OWN_NO_MORE;
    }
    unsigned long until = time > 0 ? now() + time * 1000000UL : 0;
    int out = 0;
    for (;;) {
        if (CALL3(poll, own, n, 0) < 0) out = -1;
        unsigned long next = until;
        for (nfds_t i = 0; i < n && out >= 0; i++) {
            int told = own[i].file < 0 ? 0 : as_told(files[i].events, own[i].came);
            // It is asked again and again, since the kernel would say all the time that it is over.
            if (told < 0) next = now() + 10000000, told = 0;
            files[i].revents = (short)told;
            out += !!told;
        }
        if (out || !time || (until && now() >= until)) break;
        // All was asked of each file; only what this one wants is waited for.
        for (nfds_t i = 0; i < n; i++) {
            int events = files[i].events;
            own[i].events = (short)((events & TO_READ ? OWN_IN : 0) | (events & TO_WRITE ? OWN_OUT : 0) | (events & POLLPRI) |
                                    (events & (TO_READ | POLLHUP) ? OWN_NO_MORE : 0));
        }
        wait_watched(own, n, until && until < next ? until : next);
        for (nfds_t i = 0; i < n; i++) own[i].events = OWN_IN | OWN_OUT | POLLPRI | OWN_NO_MORE;
    }
    if (own != few) free(own);
    return out;
}
int select(int n, fd_set *in, fd_set *out, fd_set *wrong, struct timeval *time) {
    struct { long seconds, micros; } own = {0, 0};
    if (time) own.seconds = time->tv_sec, own.micros = time->tv_usec;
#ifdef __IN_SWIFT
    fd_set *sets[3] = {in, out, wrong};
    if (n >= 0 && n <= FD_SETSIZE && own.seconds >= 0 && own.micros >= 0) {
        long left = own.seconds * 1000000000 + own.micros * 1000;
        return chosen(n, sets, time ? __native_time() + left : 0, !time || left);
    }
#endif
    return (int)CALL5(select, n, in, out, wrong, time ? &own : 0);
}
int pselect(int n, fd_set *in, fd_set *out, fd_set *wrong, const struct timespec *time, const sigset_t *signals) {
    struct timespec own;
    unsigned long set = signals ? __own_signals(*signals) : 0;
    struct { unsigned long *set; size_t size; } with = {signals ? &set : 0, 8};
    if (time) own = *time;
#ifdef __IN_SWIFT
    if (!signals && (!time || own.tv_nsec >= 0)) {
        struct timeval t = {time ? own.tv_sec : 0, time ? (suseconds_t)((own.tv_nsec + 999) / 1000) : 0};
        return select(n, in, out, wrong, time ? &t : 0);
    }
#endif
    return (int)CALL6(pselect6, n, in, out, wrong, time ? &own : 0, &with);
}

// ---- memory ----

void *mmap(void *at, size_t n, int how, int flags, int file, off_t from) {
    int own = (flags & (MAP_SHARED | MAP_PRIVATE | MAP_FIXED)) | (flags & MAP_ANON ? 0x20 : 0) |
              (flags & MAP_NORESERVE ? 0x4000 : 0);
    return (void *)CALL6(mmap, at, n, how, own, file, from);
}
int munmap(void *at, size_t n) { return (int)CALL2(munmap, at, n); }
int mprotect(void *at, size_t n, int how) { return (int)CALL3(mprotect, at, n, how); }
int msync(void *at, size_t n, int how) {
    return (int)CALL3(msync, at, n, (how & 3) | (how & MS_SYNC ? 4 : 0));
}
int madvise(void *at, size_t n, int what) {
    switch (what) {
    case MADV_NORMAL:
    case MADV_RANDOM:
    case MADV_SEQUENTIAL:
    case MADV_WILLNEED: return (int)CALL3(madvise, at, n, what);
    // The memory may go, but what is in it stays: to the kernel the same number says that it is zeros from then on.
    case MADV_DONTNEED:
    case MADV_ZERO_WIRED_PAGES:
    case MADV_FREE_REUSE:
    case MADV_CAN_REUSE:
    case MADV_PAGEOUT: return 0;
    case MADV_FREE:
    case MADV_FREE_REUSABLE: return CALL3(madvise, at, n, 8) && errno != EINVAL ? -1 : 0;
    }
    errno = EINVAL;
    return -1;
}
int posix_madvise(void *at, size_t n, int what) { return madvise(at, n, what) ? errno : 0; }
int mlock(const void *at, size_t n) { return (int)CALL2(mlock, at, n); }
int munlock(const void *at, size_t n) { return (int)CALL2(munlock, at, n); }

// ---- the process and the machine ----

pid_t getpid(void) { return (pid_t)CALL0(getpid); }
pid_t getppid(void) { return (pid_t)CALL0(getppid); }
pid_t getpgid(pid_t p) { return (pid_t)CALL1(getpgid, p); }
pid_t getpgrp(void) { return getpgid(0); }
pid_t getsid(pid_t p) { return (pid_t)CALL1(getsid, p); }
uid_t getuid(void) { return (uid_t)CALL0(getuid); }
uid_t geteuid(void) { return (uid_t)CALL0(geteuid); }
gid_t getgid(void) { return (gid_t)CALL0(getgid); }
gid_t getegid(void) { return (gid_t)CALL0(getegid); }
// What an iPhone says
int uname(struct utsname *to) {
    memset(to, 0, sizeof *to);
    strcpy(to->sysname, "Darwin");
    strcpy(to->nodename, "iPhone");
    strcpy(to->release, "27.2.0");
    strcpy(to->version, "Darwin Kernel Version 27.2.0");
    strcpy(to->machine, "arm64");
    return 0;
}

// The kernel's number of each limit
static const unsigned char limits[RLIM_NLIMITS] = {0, 1, 2, 3, 4, 9, 8, 6, 7};

static int is_limit(int which) {
    if (which >= 0 && which < RLIM_NLIMITS) return 1;
    errno = EINVAL;
    return 0;
}
// The kernel here counts the other way around, from 1 to 40. A thread's is a hint to hold it back: none is held back here.
int getpriority(int which, id_t who) {
    if (which == PRIO_DARWIN_THREAD || which == PRIO_DARWIN_PROCESS) return 0;
    if (which > PRIO_DARWIN_PROCESS) __not_ready("getpriority", which);
    long n = CALL2(getpriority, which, who);
    return n < 0 ? -1 : 20 - (int)n;
}
int setpriority(int which, id_t who, int to) {
    if (which >= PRIO_DARWIN_THREAD && to) __not_ready("setpriority", which);
    return which >= PRIO_DARWIN_THREAD ? 0 : (int)CALL3(setpriority, which, who, to);
}
int getrlimit(int which, struct rlimit *to) {
    if (!is_limit(which) || CALL2(getrlimit, limits[which], to)) return -1;
    if (to->rlim_cur > RLIM_INFINITY) to->rlim_cur = RLIM_INFINITY;
    if (to->rlim_max > RLIM_INFINITY) to->rlim_max = RLIM_INFINITY;
    return 0;
}
int setrlimit(int which, const struct rlimit *to) {
    struct rlimit own = *to;
    if (own.rlim_cur >= RLIM_INFINITY) own.rlim_cur = ~0ULL;
    if (own.rlim_max >= RLIM_INFINITY) own.rlim_max = ~0ULL;
    return is_limit(which) ? (int)CALL2(setrlimit, limits[which], &own) : -1;
}
int getrusage(int whose, struct rusage *to) {
    struct { long seconds, micros; } *t = (void *)to;
    if (CALL2(getrusage, whose, to)) return -1;
    // The millionths are 32 bits wide, with nothing beside them.
    for (int i = 0; i < 2; i++) t[i].micros = (unsigned)t[i].micros;
    to->ru_maxrss *= 1024;
    return 0;
}
int getentropy(void *to, size_t n) {
    if (n > 256) {
        errno = EIO;
        return -1;
    }
    return CALL3(getrandom, to, n, 0) == (long)n ? 0 : -1;
}
int getpagesize(void) { return 16384; }
int getdtablesize(void) { return 256; }
int issetugid(void) { return 0; }

int gethostname(char *to, size_t n) {
    struct utsname u;
    if (uname(&u)) return -1;
    if (strlcpy(to, u.nodename, n) < n) return 0;
    errno = ENAMETOOLONG;
    return -1;
}

// What an iPhone has
long sysconf(int what) {
    switch (what) {
    case _SC_ARG_MAX: return ARG_MAX;
    case _SC_CHILD_MAX: return CHILD_MAX;
    case _SC_CLK_TCK: return 100;
    case _SC_NGROUPS_MAX: return NGROUPS_MAX;
    case _SC_OPEN_MAX: return 256;
    case _SC_JOB_CONTROL: return _POSIX_JOB_CONTROL;
    case _SC_SAVED_IDS: return 1;
    case _SC_VERSION:
    case _SC_THREADS:
    case _SC_MAPPED_FILES: return _POSIX_VERSION;
    case _SC_LINE_MAX: return LINE_MAX;
    case _SC_RE_DUP_MAX: return RE_DUP_MAX;
    case _SC_STREAM_MAX: return 256;
    case _SC_TZNAME_MAX:
    case _SC_HOST_NAME_MAX:
    case _SC_LOGIN_NAME_MAX:
    case _SC_TTY_NAME_MAX: return 255;
    case _SC_PAGESIZE: return 16384;
    case _SC_IOV_MAX: return IOV_MAX;
    case _SC_NPROCESSORS_CONF:
    case _SC_NPROCESSORS_ONLN: return 6;
    case _SC_GETGR_R_SIZE_MAX:
    case _SC_GETPW_R_SIZE_MAX: return 4096;
    case _SC_THREAD_KEYS_MAX: return PTHREAD_KEYS_MAX;
    case _SC_THREAD_STACK_MIN: return PTHREAD_STACK_MIN;
    case _SC_THREAD_DESTRUCTOR_ITERATIONS: return PTHREAD_DESTRUCTOR_ITERATIONS;
    case _SC_ATEXIT_MAX: return INT_MAX;
    case _SC_SYMLOOP_MAX: return 32;
    case _SC_MONOTONIC_CLOCK: return -1;
    case _SC_PHYS_PAGES: return (8L << 30) / 16384;
    }
    errno = EINVAL;
    return -1;
}

size_t confstr(int what, char *to, size_t n) {
    const char *text = 0;
    switch (what) {
    case _CS_PATH: text = "/usr/bin:/bin:/usr/sbin:/sbin"; break;
    case _CS_DARWIN_USER_TEMP_DIR:
        text = getenv("TMPDIR");
        if (!text || !*text) text = "/tmp";
        break;
    }
    if (!text) {
        // The others are those of compilers, and folders that an app doesn't see
        if ((what >= 2 && what <= 35) || (what >= _CS_DARWIN_USER_DIR && what <= _CS_DARWIN_USER_CACHE_DIR)) __not_ready("confstr", what);
        errno = EINVAL;
        return 0;
    }
    size_t own = strlen(text), bare = what != _CS_PATH && own && text[own - 1] != '/';
    for (size_t i = 0; to && n && i < n; i++) {
        to[i] = i < own ? text[i] : i == own && bare ? '/' : 0;
        if (!to[i] || i + 1 == n) {
            to[i] = 0;
            break;
        }
    }
    return own + bare + 1;
}

long pathconf(const char *path, int what) {
    struct stat s;
    if (stat(path, &s)) return -1;
    switch (what) {
    case _PC_LINK_MAX: return 32767;
    case _PC_MAX_CANON:
    case _PC_MAX_INPUT: return MAX_INPUT;
    case _PC_NAME_MAX: return NAME_MAX;
    case _PC_PATH_MAX: return PATH_MAX;
    case _PC_PIPE_BUF: return PIPE_BUF;
    case _PC_CHOWN_RESTRICTED:
    case _PC_NO_TRUNC:
    case _PC_CASE_SENSITIVE:
    case _PC_CASE_PRESERVING: return 1;
    case _PC_VDISABLE: return _POSIX_VDISABLE;
    }
    errno = EINVAL;
    return -1;
}

long fpathconf(int file, int what) {
    struct stat s;
    return fstat(file, &s) ? -1 : pathconf("/", what);
}

// ---- who ----

static struct passwd someone;
static char someone_is[256];

// Whoever runs this is `mobile`, as on an iPhone; in Apple's simulator nobody has the number that an app runs under, nor that
// name. `Darwin/Folders.swift` says the same.
static int entry(uid_t id, const char *name, struct passwd *to, char *room, size_t n, struct passwd **out) {
    static const struct { uid_t id; const char *text[6]; } all[] = {
        {0, {"root", "*", "", "System Administrator", "/var/root", "/bin/sh"}},
        {(uid_t)-2, {"nobody", "*", "", "Unprivileged User", "/var/empty", "/usr/bin/false"}},
        {0, {"mobile", "*", "", "Mobile User", "/var/mobile", "/bin/sh"}},
    };
    *out = 0;
    uid_t me = getuid();
    int k = 0;
    while (k < 3 && (name ? strcmp(name, all[k].text[0]) : id != (k == 2 ? me : all[k].id))) k++;
    if (k == 3 || (k == 2 && getenv("SIMULATOR_UDID"))) return 0;
    char *part[6];
    for (int i = 0; i < 6; i++) {
        size_t size = strlen(all[k].text[i]) + 1;
        if (size > n) return ERANGE;
        part[i] = memcpy(room, all[k].text[i], size);
        room += size;
        n -= size;
    }
    *to = (struct passwd){part[0], part[1], k == 2 ? me : all[k].id, k == 2 ? getgid() : (gid_t)all[k].id, 0, part[2], part[3], part[4], part[5], 0};
    *out = to;
    return 0;
}

int getpwuid_r(uid_t id, struct passwd *to, char *room, size_t n, struct passwd **out) {
    return entry(id, 0, to, room, n, out);
}
int getpwnam_r(const char *name, struct passwd *to, char *room, size_t n, struct passwd **out) {
    return entry(0, name, to, room, n, out);
}
struct passwd *getpwuid(uid_t id) {
    struct passwd *out;
    return entry(id, 0, &someone, someone_is, sizeof someone_is, &out) ? 0 : out;
}
struct passwd *getpwnam(const char *name) {
    struct passwd *out;
    return entry(0, name, &someone, someone_is, sizeof someone_is, &out) ? 0 : out;
}

// ---- terminals ----

// The kernel's `struct termios`, and where it has each key and each way
struct own_terminal {
    unsigned in, out, control, local;
    unsigned char line, keys[19];
};
struct pair { unsigned ours, own; };
static const struct pair in_ways[] = {
    {IGNBRK, 1}, {BRKINT, 2}, {IGNPAR, 4}, {PARMRK, 8}, {INPCK, 0x10}, {ISTRIP, 0x20}, {INLCR, 0x40},
    {IGNCR, 0x80}, {ICRNL, 0x100}, {IXON, 0x400}, {IXANY, 0x800}, {IXOFF, 0x1000}, {IMAXBEL, 0x2000},
    {IUTF8, 0x4000}, {0, 0},
};
static const struct pair out_ways[] = {
    {OPOST, 1}, {ONLCR, 4}, {OCRNL, 8}, {ONOCR, 0x10}, {ONLRET, 0x20}, {OXTABS, 0x1800}, {0, 0},
};
static const struct pair control_ways[] = {
    {CS6, 0x10}, {CS7, 0x20}, {CSTOPB, 0x40}, {CREAD, 0x80}, {PARENB, 0x100}, {PARODD, 0x200},
    {HUPCL, 0x400}, {CLOCAL, 0x800}, {0, 0},
};
static const struct pair local_ways[] = {
    {ISIG, 1}, {ICANON, 2}, {ECHO, 8}, {ECHOE, 0x10}, {ECHOK, 0x20}, {ECHONL, 0x40}, {NOFLSH, 0x80},
    {TOSTOP, 0x100}, {ECHOCTL, 0x200}, {ECHOPRT, 0x400}, {ECHOKE, 0x800}, {FLUSHO, 0x1000},
    {PENDIN, 0x4000}, {IEXTEN, 0x8000}, {EXTPROC, 0x10000}, {0, 0},
};
static const unsigned char own_keys[NCCS] = {
    4, 11, 16, 2, 14, 3, 12, 255, 0, 1, 10, 255, 8, 9, 15, 13, 6, 5, 255, 255,
};
static const struct { unsigned short speed; unsigned char own; } speeds[] = {
    {0, 0}, {50, 1}, {75, 2}, {110, 3}, {134, 4}, {150, 5}, {200, 6}, {300, 7}, {600, 8}, {1200, 9},
    {1800, 10}, {2400, 11}, {4800, 12}, {9600, 13}, {19200, 14}, {38400, 15},
};

static tcflag_t ours(const struct pair *p, unsigned own) {
    tcflag_t out = 0;
    for (; p->own; p++) {
        if ((own & p->own) == p->own) out |= p->ours;
    }
    return out;
}
static unsigned theirs(const struct pair *p, tcflag_t flags) {
    unsigned out = 0;
    for (; p->own; p++) {
        if ((flags & p->ours) == p->ours) out |= p->own;
    }
    return out;
}

int tcgetattr(int file, struct termios *to) {
    struct own_terminal own;
    if (CALL3(ioctl, file, 0x5401, &own)) return -1;
    to->c_iflag = ours(in_ways, own.in);
    to->c_oflag = ours(out_ways, own.out);
    to->c_cflag = ours(control_ways, own.control);
    to->c_lflag = ours(local_ways, own.local);
    for (int i = 0; i < NCCS; i++) {
        unsigned char key = own_keys[i] == 255 ? 0 : own.keys[own_keys[i]];
        // No key at all is 0 there, and 255 here.
        to->c_cc[i] = !key && i != VMIN && i != VTIME ? _POSIX_VDISABLE : key;
    }
    unsigned code = own.control & 0x100f;
    to->c_ospeed = code == 0x1001 ? B57600 : code == 0x1002 ? B115200 : code == 0x1003 ? B230400 : B38400;
    for (size_t i = 0; i < sizeof speeds / sizeof *speeds; i++) {
        if (speeds[i].own == code) to->c_ospeed = speeds[i].speed;
    }
    to->c_ispeed = to->c_ospeed;
    return 0;
}

int tcsetattr(int file, int when, const struct termios *from) {
    struct own_terminal own;
    when &= ~TCSASOFT;
    if (when < TCSANOW || when > TCSAFLUSH) {
        errno = EINVAL;
        return -1;
    }
    if (CALL3(ioctl, file, 0x5401, &own)) return -1;
    own.in = theirs(in_ways, from->c_iflag);
    own.out = theirs(out_ways, from->c_oflag);
    own.control = theirs(control_ways, from->c_cflag);
    own.local = theirs(local_ways, from->c_lflag);
    for (int i = 0; i < NCCS; i++) {
        int is_time = i == VMIN || i == VTIME;
        if (own_keys[i] == 255 || (is_time && from->c_lflag & ICANON)) continue;
        own.keys[own_keys[i]] = from->c_cc[i] == _POSIX_VDISABLE && !is_time ? 0 : from->c_cc[i];
    }
    unsigned code = from->c_ospeed == B57600 ? 0x1001 : from->c_ospeed == B115200 ? 0x1002 : from->c_ospeed == B230400 ? 0x1003 : 15;
    for (size_t i = 0; i < sizeof speeds / sizeof *speeds; i++) {
        if (speeds[i].speed == from->c_ospeed) code = speeds[i].own;
    }
    own.control |= code;
    return (int)CALL3(ioctl, file, 0x5402 + when, &own);
}

speed_t cfgetispeed(const struct termios *t) { return t->c_ispeed; }
speed_t cfgetospeed(const struct termios *t) { return t->c_ospeed; }
int cfsetispeed(struct termios *t, speed_t to) {
    t->c_ispeed = to;
    return 0;
}
int cfsetospeed(struct termios *t, speed_t to) {
    t->c_ospeed = to;
    return 0;
}
int cfsetspeed(struct termios *t, speed_t to) {
    t->c_ispeed = t->c_ospeed = to;
    return 0;
}
void cfmakeraw(struct termios *t) {
    t->c_iflag &= ~(tcflag_t)(IMAXBEL | IXOFF | INPCK | BRKINT | PARMRK | ISTRIP | INLCR | IGNCR | ICRNL | IXON | IGNPAR);
    t->c_iflag |= IGNBRK;
    t->c_oflag &= ~(tcflag_t)OPOST;
    t->c_lflag &= ~(tcflag_t)(ECHO | ECHOE | ECHOK | ECHONL | ICANON | ISIG | IEXTEN | NOFLSH | TOSTOP | PENDIN);
    t->c_cflag &= ~(tcflag_t)(CSIZE | PARENB);
    t->c_cflag |= CS8 | CREAD;
    t->c_cc[VMIN] = 1;
    t->c_cc[VTIME] = 0;
}
int tcdrain(int file) { return (int)CALL3(ioctl, file, 0x5409, 1); }
int tcflush(int file, int what) { return (int)CALL3(ioctl, file, 0x540B, what - TCIFLUSH); }
int tcflow(int file, int what) { return (int)CALL3(ioctl, file, 0x540A, what - TCOOFF); }
int tcsendbreak(int file, int time) { return (int)CALL3(ioctl, file, 0x5409, 0); }

// ---- folders ----

DIR *fdopendir(int file) {
    DIR *d = calloc(1, sizeof *d);
    if (d) d->_file = file;
    return d;
}

DIR *opendir(const char *path) {
    int file = open(path, O_RDONLY | O_DIRECTORY | O_CLOEXEC);
    return file < 0 ? 0 : fdopendir(file);
}

// `struct linux_dirent64`
struct own_entry {
    unsigned long inode, next;
    unsigned short size;
    unsigned char kind;
    char name[1];
};

struct dirent *readdir(DIR *d) {
    if (d->_at >= d->_end) {
        d->_at = 0;
        d->_end = (int)CALL3(getdents64, d->_file, d->_room, sizeof d->_room);
        if (d->_end <= 0) return 0;
    }
    const struct own_entry *from = (const struct own_entry *)(d->_room + d->_at);
    size_t n = strlen(from->name);
    d->_at += from->size;
    d->_one.d_ino = from->inode;
    d->_one.d_seekoff = from->next;
    d->_one.d_type = from->kind;
    d->_one.d_namlen = (uint16_t)n;
    d->_one.d_reclen = (uint16_t)((offsetof(struct dirent, d_name) + n + 1 + 3) & ~3UL);
    memcpy(d->_one.d_name, from->name, n + 1);
    return &d->_one;
}

int readdir_r(DIR *d, struct dirent *to, struct dirent **out) {
    int had = errno, wrong = 0;
    errno = 0;
    struct dirent *one = readdir(d);
    if (one) memcpy(to, one, offsetof(struct dirent, d_name) + one->d_namlen + 1);
    else wrong = errno;
    *out = one ? to : 0;
    errno = had;
    return wrong;
}

int closedir(DIR *d) {
    int out = close(d->_file);
    free(d);
    return out;
}

int dirfd(DIR *d) { return d->_file; }

void rewinddir(DIR *d) {
    lseek(d->_file, 0, SEEK_SET);
    d->_at = d->_end = 0;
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
        size_t size = offsetof(struct dirent, d_name) + one->d_namlen + 1;
        list[n] = malloc((size + 7) & ~7UL);
        memcpy(list[n++], one, size);
    }
    closedir(d);
    if (compare && n) qsort(list, n, sizeof *list, (int (*)(const void *, const void *))compare);
    *to = list;
    return n;
}

// ---- what mach's headers have as variables: they are here, since `apple.c` is read only for its functions ----

#include <mach/mach_init.h>
mach_port_t mach_task_self_ = 0x103, bootstrap_port = 0x707;
vm_size_t vm_page_size = 16384, vm_page_mask = 16383, vm_kernel_page_size = 16384, vm_kernel_page_mask = 16383;
int vm_page_shift = 14, vm_kernel_page_shift = 14;
