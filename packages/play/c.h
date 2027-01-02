// What a native function of the test realm does at once. Natives get no `std::Io` (docs/PLAY_NATIVE.md), so files, processes and the
// terminal go to libc here. Every function gives a value of its own or -errno.
#ifndef BLINKRUN_PLAY_C_H
#define BLINKRUN_PLAY_C_H

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <netdb.h>
#include <arpa/inet.h>
#include <poll.h>
#include <pthread.h>
#include <pwd.h>
#include <sched.h>
#include <signal.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/ioctl.h>
#include <sys/prctl.h>
#include <sys/random.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/sysinfo.h>
#include <sys/sysmacros.h>
#include <sys/types.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

static inline int64_t kv_result(int64_t r) { return r < 0 ? -(int64_t)errno : r; }

// ---- files

static inline int kv_flag(int which) {
  switch (which) {
    case 0: return O_RDONLY;
    case 1: return O_WRONLY;
    case 2: return O_RDWR;
    case 3: return O_CREAT;
    case 4: return O_TRUNC;
    case 5: return O_APPEND;
    case 6: return O_EXCL;
    default: return O_SYNC;
  }
}
static inline int64_t kv_open(const char *path, int flags, uint32_t mode) {
  for (;;) {
    int fd = open(path, flags | O_CLOEXEC, (mode_t)mode);
    if (fd >= 0 || errno != EINTR) return kv_result(fd);
  }
}
static inline int64_t kv_close(int fd) { return kv_result(close(fd)); }
static inline int64_t kv_read(int fd, uint8_t *to, size_t length, int64_t position) {
  for (;;) {
    ssize_t n = position < 0 ? read(fd, to, length) : pread(fd, to, length, (off_t)position);
    if (n >= 0 || errno != EINTR) return kv_result(n);
  }
}
static inline int64_t kv_write(int fd, const uint8_t *from, size_t length, int64_t position) {
  for (;;) {
    ssize_t n = position < 0 ? write(fd, from, length) : pwrite(fd, from, length, (off_t)position);
    if (n >= 0) return n;
    if (errno == EAGAIN) {
      struct pollfd p = {fd, POLLOUT, 0};
      poll(&p, 1, -1);
    } else if (errno != EINTR) {
      return -(int64_t)errno;
    }
  }
}

typedef struct {
  uint32_t mode, uid, gid;
  int64_t size, ino, dev, nlink, rdev, blksize, blocks;
  double atime, mtime, ctime, birthtime;
} kv_stat;

static inline double kv_ms(struct timespec t) { return (double)t.tv_sec * 1000.0 + (double)t.tv_nsec / 1e6; }
static inline double kv_xms(struct statx_timestamp t) { return (double)t.tv_sec * 1000.0 + (double)t.tv_nsec / 1e6; }
// `path` null: the descriptor itself.
static inline int64_t kv_stat_of(int fd, const char *path, bool follow, kv_stat *out) {
  struct statx s;
  int flags = (path ? 0 : AT_EMPTY_PATH) | (follow ? 0 : AT_SYMLINK_NOFOLLOW);
  if (statx(path ? AT_FDCWD : fd, path ? path : "", flags, STATX_BASIC_STATS | STATX_BTIME, &s) < 0) return -(int64_t)errno;
  out->mode = s.stx_mode;
  out->uid = s.stx_uid;
  out->gid = s.stx_gid;
  out->size = (int64_t)s.stx_size;
  out->ino = (int64_t)s.stx_ino;
  out->dev = (int64_t)gnu_dev_makedev(s.stx_dev_major, s.stx_dev_minor);
  out->nlink = s.stx_nlink;
  out->rdev = (int64_t)gnu_dev_makedev(s.stx_rdev_major, s.stx_rdev_minor);
  out->blksize = s.stx_blksize;
  out->blocks = (int64_t)s.stx_blocks;
  out->atime = kv_xms(s.stx_atime);
  out->mtime = kv_xms(s.stx_mtime);
  out->ctime = kv_xms(s.stx_ctime);
  out->birthtime = kv_xms(s.stx_btime);
  return 0;
}

// Entries as [type: u32][length: u32][name], one behind the other. Gives the size of them all, which may be more than there is room for.
static inline int64_t kv_readdir(const char *path, uint8_t *to, size_t room) {
  DIR *dir = opendir(path);
  if (!dir) return -(int64_t)errno;
  size_t at = 0;
  for (;;) {
    errno = 0;
    struct dirent *e = readdir(dir);
    if (!e) break;
    if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) continue;
    uint32_t length = (uint32_t)strlen(e->d_name), type = (uint32_t)DTTOIF(e->d_type);
    if (e->d_type == DT_UNKNOWN) {
      struct stat s;
      if (!fstatat(dirfd(dir), e->d_name, &s, AT_SYMLINK_NOFOLLOW)) type = s.st_mode & S_IFMT;
    }
    if (at + 8 + length <= room) {
      memcpy(to + at, &type, 4);
      memcpy(to + at + 4, &length, 4);
      memcpy(to + at + 8, e->d_name, length);
    }
    at += 8 + length;
  }
  int failed = errno;
  closedir(dir);
  return failed ? -(int64_t)failed : (int64_t)at;
}

static inline int64_t kv_mkdir(const char *path, uint32_t mode) { return kv_result(mkdir(path, (mode_t)mode)); }
static inline int64_t kv_rmdir(const char *path) { return kv_result(rmdir(path)); }
static inline int64_t kv_unlink(const char *path) { return kv_result(unlink(path)); }
static inline int64_t kv_rename(const char *from, const char *to) { return kv_result(rename(from, to)); }
static inline int64_t kv_link(const char *from, const char *to) { return kv_result(link(from, to)); }
static inline int64_t kv_symlink(const char *target, const char *path) { return kv_result(symlink(target, path)); }
static inline int64_t kv_chmod(const char *path, uint32_t mode) { return kv_result(chmod(path, (mode_t)mode)); }
static inline int64_t kv_access(const char *path, int mode) { return kv_result(access(path, mode)); }
static inline int64_t kv_truncate(int fd, int64_t length) { return kv_result(ftruncate(fd, (off_t)length)); }
static inline int64_t kv_fsync(int fd) { return kv_result(fsync(fd)); }
// Children don't get the descriptor, so the lock ends with it here.
static inline int64_t kv_lock(const char *path) {
  int64_t fd = kv_open(path, O_RDWR | O_CREAT, 0666);
  if (fd < 0 || flock((int)fd, LOCK_EX | LOCK_NB) == 0) return fd;
  int64_t failed = -(int64_t)errno;
  close((int)fd);
  return failed;
}
static inline int64_t kv_readlink(const char *path, uint8_t *to, size_t room) { return kv_result(readlink(path, (char *)to, room)); }
// `to` holds PATH_MAX bytes.
static inline int64_t kv_realpath(const char *path, uint8_t *to) {
  char found[4096];
  if (!realpath(path, found)) return -(int64_t)errno;
  size_t n = strlen(found);
  memcpy(to, found, n);
  return (int64_t)n;
}
static inline struct timespec kv_time(double ms) {
  struct timespec t;
  double s = ms / 1000.0;
  t.tv_sec = (time_t)s;
  if ((double)t.tv_sec > s) t.tv_sec -= 1;
  t.tv_nsec = (long)((s - (double)t.tv_sec) * 1e9);
  return t;
}
static inline int64_t kv_utimes(const char *path, double atime, double mtime) {
  struct timespec t[2] = {kv_time(atime), kv_time(mtime)};
  return kv_result(utimensat(AT_FDCWD, path, t, 0));
}

// ---- this process and its machine

// Signals come as bytes out of a pipe, which a task of the loop reads.
static int kv_signals[2] = {-1, -1};
static void kv_note_signal(int number) {
  int was = errno;
  unsigned char byte = (unsigned char)number;
  if (write(kv_signals[1], &byte, 1) < 0) {}
  errno = was;
}
static int32_t kv_watch_signals(void) {
  if (pipe2(kv_signals, O_CLOEXEC) != 0) return -errno;
  fcntl(kv_signals[1], F_SETFL, O_NONBLOCK);
  struct sigaction action = {.sa_handler = kv_note_signal, .sa_flags = SA_RESTART};
  sigaction(SIGINT, &action, NULL);
  sigaction(SIGTERM, &action, NULL);
  sigaction(SIGHUP, &action, NULL);
  return kv_signals[0];
}
// Ends the process as the signal would have.
static void kv_die_of(int32_t number) {
  signal(number, SIG_DFL);
  raise(number);
  _exit(128 + number);
}

static inline int64_t kv_pid(void) { return getpid(); }
static inline int64_t kv_ppid(void) { return getppid(); }
static inline int64_t kv_kill(int64_t pid, int signal) { return kv_result(kill((pid_t)pid, signal)); }
static inline int64_t kv_chdir(const char *path) { return kv_result(chdir(path)); }
static inline int64_t kv_cwd(uint8_t *to, size_t room) { return getcwd((char *)to, room) ? (int64_t)strlen((char *)to) : -(int64_t)errno; }
static inline void kv_exit(int code) { _exit(code); }
static inline int64_t kv_isatty(int fd) { return isatty(fd); }
static inline int64_t kv_columns(int fd) {
  struct winsize w;
  return ioctl(fd, TIOCGWINSZ, &w) < 0 ? 0 : w.ws_col;
}
static inline double kv_cpu_us(bool of_system) {
  struct rusage u;
  getrusage(RUSAGE_SELF, &u);
  struct timeval t = of_system ? u.ru_stime : u.ru_utime;
  return (double)t.tv_sec * 1e6 + (double)t.tv_usec;
}
static inline double kv_children_cpu_us(void) {
  struct rusage u;
  getrusage(RUSAGE_CHILDREN, &u);
  return (double)(u.ru_stime.tv_sec + u.ru_utime.tv_sec) * 1e6 + (double)(u.ru_stime.tv_usec + u.ru_utime.tv_usec);
}
static inline int64_t kv_cpus(bool available) {
  if (available) {
    cpu_set_t set;
    if (!sched_getaffinity(0, sizeof set, &set)) return CPU_COUNT(&set);
  }
  return sysconf(_SC_NPROCESSORS_ONLN);
}
static inline double kv_total_memory(void) {
  struct sysinfo s;
  if (sysinfo(&s) < 0) return 0;
  return (double)s.totalram * (double)s.mem_unit;
}
// which: 0 host name, 1 release of the kernel, 2 user name, 3 home directory, 4 shell
static inline int64_t kv_name(int which, uint8_t *to, size_t room) {
  struct utsname u;
  const char *s = "";
  if (which < 2) {
    if (uname(&u) < 0) return -(int64_t)errno;
    s = which ? u.release : u.nodename;
  } else {
    struct passwd *p = getpwuid(getuid());
    if (p) s = which == 2 ? p->pw_name : which == 3 ? p->pw_dir : p->pw_shell;
  }
  size_t n = strlen(s);
  if (n > room) n = room;
  memcpy(to, s, n);
  return (int64_t)n;
}
static inline int64_t kv_uid(void) { return getuid(); }
static inline int64_t kv_gid(void) { return getgid(); }
static inline double kv_monotonic_ms(void) {
  struct timespec t;
  clock_gettime(CLOCK_MONOTONIC, &t);
  return kv_ms(t);
}
static inline double kv_epoch_ms(void) {
  struct timespec t;
  clock_gettime(CLOCK_REALTIME, &t);
  return kv_ms(t);
}
static inline int64_t kv_random(uint8_t *to, size_t length) {
  size_t at = 0;
  while (at < length) {
    ssize_t n = getrandom(to + at, length - at, 0);
    if (n < 0 && errno != EINTR) return -(int64_t)errno;
    if (n > 0) at += (size_t)n;
  }
  return 0;
}
static inline int kv_signal_number(int which) {
  static const int numbers[] = {SIGHUP, SIGINT, SIGQUIT, SIGILL, SIGTRAP, SIGABRT, SIGBUS, SIGFPE, SIGKILL, SIGUSR1, SIGSEGV, SIGUSR2, SIGPIPE,
                                SIGALRM, SIGTERM, SIGCHLD, SIGCONT, SIGSTOP, SIGTSTP, SIGTTIN, SIGTTOU, SIGURG, SIGXCPU, SIGXFSZ, SIGVTALRM,
                                SIGPROF, SIGWINCH, SIGIO, SIGPWR, SIGSYS};
  return which >= 0 && which < (int)(sizeof numbers / sizeof *numbers) ? numbers[which] : 0;
}
// Makes this process's own fd 1 go where fd 2 goes, and gives the old one: a worker talks to its parent over it.
static inline int64_t kv_take_stdout(void) {
  int kept = fcntl(1, F_DUPFD_CLOEXEC, 64);
  if (kept < 0) return -(int64_t)errno;
  return dup2(2, 1) < 0 ? -(int64_t)errno : kept;
}

// ---- a program run to its end while this one waits (execSync, spawnSync)

typedef struct {
  int64_t pid;
  int status;  // as waitpid gives it, -1 when it never ran
  bool timed_out, too_much;
  uint8_t *out, *err;
  size_t out_length, err_length;
} kv_ran;

typedef struct {
  uint8_t *bytes;
  size_t length, room;
} kv_heap;

static inline bool kv_grow(kv_heap *b, const uint8_t *from, size_t n) {
  if (b->length + n > b->room) {
    size_t room = b->room ? b->room * 2 : 65536;
    while (room < b->length + n) room *= 2;
    uint8_t *bytes = (uint8_t *)realloc(b->bytes, room);
    if (!bytes) return false;
    b->bytes = bytes;
    b->room = room;
  }
  memcpy(b->bytes + b->length, from, n);
  b->length += n;
  return true;
}

typedef struct {
  const char *file, *cwd, *stdio;
  char **argv, **envp;
  // Its own process group.
  bool detached;
} kv_plan;

// The strings of a block in which each ends with NUL.
static inline char **kv_strings(const uint8_t *block, size_t count) {
  char **out = (char **)calloc(count + 1, sizeof *out);
  const char *at = (const char *)block;
  for (size_t i = 0; out && i < count; i++, at += strlen(at) + 1) out[i] = (char *)at;
  return out;
}

// The child's half of a fork: gives its streams their places and becomes the program, or says why not over `said`.
static inline void kv_become(const kv_plan *p, int in, int out, int err, int said) {
  int nothing = open("/dev/null", O_RDWR | O_CLOEXEC);
  int given[3] = {in, out, err}, from[3];
  for (int i = 0; i < 3; i++) {
    from[i] = p->stdio[i] == 'p' ? given[i] : p->stdio[i] == 'i' ? i : nothing;
    if (from[i] < 3 && from[i] != i) from[i] = fcntl(from[i], F_DUPFD_CLOEXEC, 3);
  }
  int failed = 0;
  for (int i = 0; i < 3; i++) {
    if (from[i] == i) fcntl(i, F_SETFD, 0);
    else if (dup2(from[i], i) < 0) failed = errno;
  }
  if (p->detached) setsid();
  sigset_t none;
  sigemptyset(&none);
  sigprocmask(SIG_SETMASK, &none, NULL);
  for (int i = 1; i < 32; i++)
    if (i != SIGKILL && i != SIGSTOP) signal(i, SIG_DFL);
  if (!failed && *p->cwd && chdir(p->cwd) < 0) failed = errno;
  if (!failed) {
    environ = p->envp;
    execvpe(p->file, p->argv, p->envp);
    failed = errno;
  }
  if (write(said, &failed, sizeof failed) < 0) _exit(126);
  _exit(127);
}

// Starts a program that runs beside this one. `fds` gets this side's ends of the pipes, -1 where there is none. Gives its pid.
static inline int64_t kv_spawn(const char *file, const uint8_t *args, size_t argc, const uint8_t *env, size_t envc, const char *cwd, const char *stdio,
                               bool detached, int *fds) {
  kv_plan plan = {file, cwd, stdio, kv_strings(args, argc), kv_strings(env, envc), detached};
  int pipes[4][2] = {{-1, -1}, {-1, -1}, {-1, -1}, {-1, -1}};
  int64_t result = 0;
  for (int i = 0; i < 4 && !result; i++)
    if ((i == 3 || stdio[i] == 'p') && pipe2(pipes[i], O_CLOEXEC) < 0) result = -(int64_t)errno;
  pid_t pid = result < 0 ? -1 : fork();
  if (pid == 0) kv_become(&plan, pipes[0][0], pipes[1][1], pipes[2][1], pipes[3][1]);
  if (pid < 0 && !result) result = -(int64_t)errno;
  int theirs[4] = {pipes[0][0], pipes[1][1], pipes[2][1], pipes[3][1]};
  for (int i = 0; i < 4; i++)
    if (theirs[i] >= 0) close(theirs[i]);
  fds[0] = pipes[0][1];
  fds[1] = pipes[1][0];
  fds[2] = pipes[2][0];
  int failed = 0;
  if (pid > 0) {
    result = pid;
    ssize_t n;
    while ((n = read(pipes[3][0], &failed, sizeof failed)) < 0 && errno == EINTR) {
    }
    if (n == sizeof failed) {
      result = -(int64_t)failed;
      waitpid(pid, NULL, 0);
    }
  }
  if (result < 0)
    for (int i = 0; i < 3; i++) {
      if (fds[i] >= 0) close(fds[i]);
      fds[i] = -1;
    }
  if (pipes[3][0] >= 0) close(pipes[3][0]);
  free(plan.argv);
  free(plan.envp);
  return result;
}
// Waits for its end; gives waitpid's status.
static inline int64_t kv_wait(int64_t pid) {
  int status = 0;
  while (waitpid((pid_t)pid, &status, 0) < 0)
    if (errno != EINTR) return -(int64_t)errno;
  return status;
}

// `args` and `env`: strings that each end with NUL, `argc` and `envc` of them; null `env` strings aren't possible. `stdio`: three letters,
// `p`ipe, `i`nherit or `n`othing. `cwd` empty: this process's own.
static inline int64_t kv_run(const char *file, const uint8_t *args, size_t argc, const uint8_t *env, size_t envc, const char *cwd, const char *stdio,
                             const uint8_t *input, size_t input_length, double timeout, int kill_signal, kv_ran *ran) {
  memset(ran, 0, sizeof *ran);
  ran->status = -1;
  kv_plan plan = {file, cwd, stdio, kv_strings(args, argc), kv_strings(env, envc), false};
  int in[2] = {-1, -1}, out[2] = {-1, -1}, err[2] = {-1, -1}, said[2] = {-1, -1};
  int64_t result = 0;
  if ((stdio[0] == 'p' && pipe2(in, O_CLOEXEC) < 0) || (stdio[1] == 'p' && pipe2(out, O_CLOEXEC) < 0) || (stdio[2] == 'p' && pipe2(err, O_CLOEXEC) < 0) ||
      pipe2(said, O_CLOEXEC) < 0)
    result = -(int64_t)errno;
  pid_t pid = result < 0 ? -1 : fork();
  if (pid == 0) kv_become(&plan, in[0], out[1], err[1], said[1]);
  if (pid < 0 && result == 0) result = -(int64_t)errno;
  int *close_these[] = {&in[0], &out[1], &err[1], &said[1]};
  for (int i = 0; i < 4; i++)
    if (*close_these[i] >= 0) close(*close_these[i]);
  kv_heap got[2] = {{0}};
  if (pid > 0) {
    ran->pid = pid;
    double end = timeout > 0 ? kv_monotonic_ms() + timeout : 0;
    size_t written = 0;
    if (in[1] >= 0) fcntl(in[1], F_SETFL, O_NONBLOCK);
    struct sigaction ignore, before;
    memset(&ignore, 0, sizeof ignore);
    ignore.sa_handler = SIG_IGN;
    sigaction(SIGPIPE, &ignore, &before);
    while (in[1] >= 0 || out[0] >= 0 || err[0] >= 0) {
      if (in[1] >= 0 && written == input_length) {
        close(in[1]);
        in[1] = -1;
        continue;
      }
      struct pollfd p[3] = {{in[1], POLLOUT, 0}, {out[0], POLLIN, 0}, {err[0], POLLIN, 0}};
      int wait = -1;
      if (end > 0) {
        double left = end - kv_monotonic_ms();
        wait = left > 0 ? (int)left + 1 : 0;
      }
      int ready = poll(p, 3, wait);
      if (ready == 0 && !ran->timed_out) {
        ran->timed_out = true;
        end = 0;
        kill(pid, kill_signal);
        continue;
      }
      if (ready < 0) continue;
      if (in[1] >= 0 && p[0].revents) {
        ssize_t n = write(in[1], input + written, input_length - written);
        if (n > 0) written += (size_t)n;
        else if (errno != EAGAIN && errno != EINTR) written = input_length;
      }
      for (int i = 0; i < 2; i++) {
        int *fd = i ? &err[0] : &out[0];
        if (*fd < 0 || !p[i + 1].revents) continue;
        uint8_t piece[65536];
        ssize_t n = read(*fd, piece, sizeof piece);
        if (n > 0) kv_grow(&got[i], piece, (size_t)n);
        else if (n == 0 || errno != EINTR) {
          close(*fd);
          *fd = -1;
        }
      }
    }
    sigaction(SIGPIPE, &before, NULL);
    while (end > 0 && !ran->timed_out) {
      pid_t ended = waitpid(pid, &ran->status, WNOHANG);
      if (ended == pid) break;
      if (kv_monotonic_ms() >= end) {
        ran->timed_out = true;
        kill(pid, kill_signal);
        break;
      }
      struct timespec pause = {0, 1000000};
      nanosleep(&pause, NULL);
    }
    if (ran->status == -1)
      while (waitpid(pid, &ran->status, 0) < 0 && errno == EINTR) {
      }
    int failed = 0;
    if (read(said[0], &failed, sizeof failed) == sizeof failed) result = -(int64_t)failed;
  }
  if (said[0] >= 0) close(said[0]);
  ran->out = got[0].bytes;
  ran->out_length = got[0].length;
  ran->err = got[1].bytes;
  ran->err_length = got[1].length;
  free(plan.argv);
  free(plan.envp);
  return result;
}
static inline void kv_ran_free(kv_ran *ran) {
  free(ran->out);
  free(ran->err);
  ran->out = ran->err = NULL;
}

// ---- names of hosts

// The addresses of a host, as text, one behind the other, each ended by NUL, in front of each its family (4 or 6). Gives their length.
static inline int64_t kv_lookup(const char *host, int family, uint8_t *to, size_t room) {
  struct addrinfo wish, *found = NULL;
  memset(&wish, 0, sizeof wish);
  wish.ai_family = family == 4 ? AF_INET : family == 6 ? AF_INET6 : AF_UNSPEC;
  wish.ai_socktype = SOCK_STREAM;
  if (getaddrinfo(host, NULL, &wish, &found)) return 0;
  size_t at = 0;
  for (struct addrinfo *a = found; a; a = a->ai_next) {
    char text[INET6_ADDRSTRLEN];
    const void *raw = a->ai_family == AF_INET ? (const void *)&((struct sockaddr_in *)a->ai_addr)->sin_addr
                                              : (const void *)&((struct sockaddr_in6 *)a->ai_addr)->sin6_addr;
    if (!inet_ntop(a->ai_family, raw, text, sizeof text)) continue;
    size_t n = strlen(text) + 1;
    if (at + n + 1 > room) break;
    to[at] = a->ai_family == AF_INET ? 4 : 6;
    memcpy(to + at + 1, text, n);
    at += n + 1;
  }
  freeaddrinfo(found);
  return (int64_t)at;
}

// ---- the library that is built in

// The text of a file of the library, NULL when there is none; see library.c.
const uint8_t *kv_library_find(const char *path, size_t *length);

// The line between the loop and a page whose script stands in a dialog. Such a page has its turns on a thread of its own, but the two
// never run at once: while one works, the other reads here. See src/browser/dialogs.kova. During a turn it also knows the context of
// the page and the ways out, for requests that a script waits for; see src/browser/at_once.kova.
typedef struct {
  int32_t listens;
  int asked[2];
  int answered[2];
  void *context, *ways;
  uint32_t page;
} kv_line;
static uint64_t kv_line_new(void) {
  kv_line *l = calloc(1, sizeof *l);
  return l ? (uint64_t)(uintptr_t)l : 0;
}
static void kv_line_free(uint64_t line) {
  kv_line *l = (kv_line *)(uintptr_t)line;
  if (l->asked[1]) { close(l->asked[0]); close(l->asked[1]); close(l->answered[0]); close(l->answered[1]); }
  free(l);
}
static int32_t kv_line_listen(uint64_t line, int32_t on) {
  kv_line *l = (kv_line *)(uintptr_t)line;
  if (on && !l->asked[1] && (pipe2(l->asked, O_CLOEXEC) != 0 || pipe2(l->answered, O_CLOEXEC) != 0)) return -errno;
  l->listens = on;
  return 0;
}
typedef bool (*kv_go_on)(void *context, void *ways, void *job, uint32_t page);
static void kv_line_lend(uint64_t line, uint32_t page, kv_go_on go_on, void *context, void *ways) {
  kv_line *l = (kv_line *)(uintptr_t)line;
  (void)go_on;
  if (l) l->page = page, l->context = context, l->ways = ways;
}
typedef void (*kv_options_of)(void *context, void *made);
static void kv_line_open(uint64_t line, kv_options_of options_of, void *made) {
  kv_line *l = (kv_line *)(uintptr_t)line;
  if (l && l->context) options_of(l->context, made);
}
static void kv_line_take_back(uint64_t line) {
  if (line) ((kv_line *)(uintptr_t)line)->context = NULL;
}
// These two in at_once.c.
void kv_line_load(uint64_t line, kv_go_on go_on, void *job);
// Whether this process has a socket that listens on `port`.
bool kv_listens(uint16_t port);
static int32_t kv_line_listens(uint64_t line) { return line ? ((kv_line *)(uintptr_t)line)->listens : 0; }
static int64_t kv_line_write(uint64_t line, int32_t to_page, const uint8_t *bytes, size_t n) {
  kv_line *l = (kv_line *)(uintptr_t)line;
  int fd = to_page ? l->answered[1] : l->asked[1];
  for (size_t at = 0; at < n;) {
    ssize_t w = write(fd, bytes + at, n - at);
    if (w < 0 && errno != EINTR) return -errno;
    if (w > 0) at += (size_t)w;
  }
  return (int64_t)n;
}
static int64_t kv_line_read(uint64_t line, int32_t of_page, uint8_t *bytes, size_t n) {
  kv_line *l = (kv_line *)(uintptr_t)line;
  int fd = of_page ? l->asked[0] : l->answered[0];
  for (size_t at = 0; at < n;) {
    ssize_t r = read(fd, bytes + at, n - at);
    if (r == 0 || (r < 0 && errno != EINTR)) return -EPIPE;
    if (r > 0) at += (size_t)r;
  }
  return (int64_t)n;
}
struct kv_turn { void (*run)(void *, const void *); void *stand; const void *template; };
static void *kv_run_turn(void *given) {
  struct kv_turn t = *(struct kv_turn *)given;
  free(given);
  t.run(t.stand, t.template);
  return NULL;
}
static int32_t kv_turn_on_thread(void (*run)(void *, const void *), void *stand, const void *template) {
  struct kv_turn *t = malloc(sizeof *t);
  pthread_t thread;
  pthread_attr_t how;
  *t = (struct kv_turn){run, stand, template};
  pthread_attr_init(&how);
  pthread_attr_setstacksize(&how, 16 << 20);
  pthread_attr_setdetachstate(&how, PTHREAD_CREATE_DETACHED);
  int failed = pthread_create(&thread, &how, kv_run_turn, t);
  pthread_attr_destroy(&how);
  if (failed) free(t);
  return failed;
}

// Ends the child `pid` as soon as more than `limit` bytes of memory are its own (resident, without the pages it shares). A limit
// of the system won't do: RLIMIT_DATA and RLIMIT_AS count addresses, of which each realm reserves gigabytes for its heap. So a
// thread reads what the kernel counts, twice a second far from the limit and up to a hundred times near it: nobody fills more
// than about four gigabytes in a second. It ends with the child.
struct kv_guard {
  int64_t pid;
  uint64_t limit;
  int statm, process;
};
static pthread_mutex_t kv_over_lock = PTHREAD_MUTEX_INITIALIZER;
static struct {
  int64_t pid;
  uint64_t used;
} kv_over[64];
static void *kv_run_guard(void *given) {
  struct kv_guard g = *(struct kv_guard *)given;
  uint64_t page = (uint64_t)sysconf(_SC_PAGESIZE);
  free(given);
  for (;;) {
    char text[128];
    unsigned long long size, resident, shared;
    ssize_t n = pread(g.statm, text, sizeof text - 1, 0);
    if (n <= 0) break;
    text[n] = 0;
    // A process that ended has no memory left.
    if (sscanf(text, "%llu %llu %llu", &size, &resident, &shared) != 3 || size == 0) break;
    uint64_t used = resident > shared ? (resident - shared) * page : 0;
    if (used > g.limit) {
      pthread_mutex_lock(&kv_over_lock);
      for (size_t i = 0; i < sizeof kv_over / sizeof *kv_over; i++)
        if (kv_over[i].pid == 0) {
          kv_over[i].pid = g.pid;
          kv_over[i].used = used;
          break;
        }
      pthread_mutex_unlock(&kv_over_lock);
      // The descriptor means this process and no later one of the same number.
      if (g.process < 0 || syscall(SYS_pidfd_send_signal, g.process, SIGKILL, NULL, 0) < 0) kill((pid_t)g.pid, SIGKILL);
      break;
    }
    uint64_t ms = (g.limit - used) / (4 << 20);
    ms = ms < 10 ? 10 : ms > 500 ? 500 : ms;
    struct timespec pause = {(time_t)(ms / 1000), (long)(ms % 1000) * 1000000};
    nanosleep(&pause, NULL);
  }
  close(g.statm);
  if (g.process >= 0) close(g.process);
  return NULL;
}
// A small thread of this process's own, which no signal is given to.
static bool kv_beside(void *(*run)(void *), void *given) {
  pthread_t thread;
  pthread_attr_t how;
  sigset_t all, before;
  pthread_attr_init(&how);
  pthread_attr_setstacksize(&how, 128 << 10);
  pthread_attr_setdetachstate(&how, PTHREAD_CREATE_DETACHED);
  sigfillset(&all);
  pthread_sigmask(SIG_SETMASK, &all, &before);
  int failed = pthread_create(&thread, &how, run, given);
  pthread_sigmask(SIG_SETMASK, &before, NULL);
  pthread_attr_destroy(&how);
  return !failed;
}
static inline void kv_guard_memory(int64_t pid, uint64_t limit) {
  char path[48];
  snprintf(path, sizeof path, "/proc/%lld/statm", (long long)pid);
  int statm = open(path, O_RDONLY | O_CLOEXEC);
  if (statm < 0) return;
  struct kv_guard *g = malloc(sizeof *g);
  *g = (struct kv_guard){pid, limit, statm, (int)syscall(SYS_pidfd_open, (pid_t)pid, 0)};
  if (!kv_beside(kv_run_guard, g)) {
    close(statm);
    if (g->process >= 0) close(g->process);
    free(g);
  }
}
// What a child had when its limit ended it, 0 for one that ended otherwise. Told once.
static inline uint64_t kv_over_memory(int64_t pid) {
  uint64_t used = 0;
  pthread_mutex_lock(&kv_over_lock);
  for (size_t i = 0; i < sizeof kv_over / sizeof *kv_over; i++)
    if (kv_over[i].pid == pid) {
      used = kv_over[i].used;
      kv_over[i].pid = 0;
    }
  pthread_mutex_unlock(&kv_over_lock);
  return used;
}

// Ends this process with the one that started it, also while a script of its own never ends. PR_SET_PDEATHSIG would do so too, but
// it means the thread that called fork, and needs no descriptor only as long as that thread stays.
static void *kv_run_follow(void *given) {
  struct pollfd parent = {(int)(intptr_t)given, POLLIN, 0};
  while (poll(&parent, 1, -1) < 0 && errno == EINTR) {
  }
  kill(getpid(), SIGKILL);
  return NULL;
}
static inline void kv_follow_parent(void) {
  pid_t parent = getppid();
  int fd = (int)syscall(SYS_pidfd_open, parent, 0);
  if (fd < 0 || !kv_beside(kv_run_follow, (void *)(intptr_t)fd)) prctl(PR_SET_PDEATHSIG, SIGKILL);
  // It may have ended before.
  if (getppid() != parent) kill(getpid(), SIGKILL);
}

static inline const uint8_t *kv_env(const char *name) { return (const uint8_t *)getenv(name); }

#endif
