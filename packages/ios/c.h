#ifndef BLINKRUN_IOS_C_H
#define BLINKRUN_IOS_C_H
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <sys/file.h>
#include <sys/mman.h>
#include <sys/prctl.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

// The font files that come with the program: 0 the one with proportions, 1 the one without. NULL past the last.
const uint8_t *ios_font(uint32_t which, size_t *length);

// What is known of the system's symbols, packed by tools/symbols.py
const uint8_t *ios_symbols(size_t *length);

// A number of up to 4 bytes of it, little-endian; 0 past the end
static inline uint32_t ios_symbols_get(size_t at, size_t bytes) {
  size_t length = 0;
  const uint8_t *from = ios_symbols(&length);
  uint32_t x = 0;
  if (bytes > 4 || at > length || bytes > length - at) return 0;
  for (size_t i = 0; i < bytes; i++) x |= (uint32_t)from[at + i] << 8 * i;
  return x;
}

// So many bytes of it from there on; NULL past the end
static inline const uint8_t *ios_symbols_part(size_t at, size_t bytes) {
  size_t length = 0;
  const uint8_t *from = ios_symbols(&length);
  return at > length || bytes > length - at ? NULL : from + at;
}

// The page that `run` shows the screen on
const uint8_t *ios_page(size_t *length);

// The files of the library in Swift that is built in, by number: where each lies in ios/, and its text. See tools/embed.py.
size_t ios_library_count(void);
const uint8_t *ios_library_name(size_t which, size_t *length);
const uint8_t *ios_library_text(size_t which, size_t *length);
uint64_t ios_library_place(size_t which);

// The colours of a film's frames: see colours.c.
void ios_colours(const uint8_t *asked, size_t count);

extern volatile sig_atomic_t ios_told_to_stop, ios_beside;

// ---- workers: copies of this program that go on with what it has read

// What a worker tells of comes out of `events`, what its program prints out of `output`.
typedef struct {
  int32_t pid, events, output;
} ios_worker;

// Starts one. Gives 1 to who goes on as before, 0 to the worker, whose `events` is where it tells, and -1 when there is no room.
// A worker works in a folder of its own, and ends with the program that started it.
static inline int32_t ios_begin(ios_worker *w, const char *folder) {
  int events[2], output[2];
  if (pipe2(events, O_CLOEXEC) < 0) return -1;
  if (pipe2(output, O_CLOEXEC) < 0) {
    close(events[0]), close(events[1]);
    return -1;
  }
  pid_t parent = getpid(), pid = fork();
  if (pid < 0) {
    close(events[0]), close(events[1]), close(output[0]), close(output[1]);
    return -1;
  }
  if (pid == 0) {
    prctl(PR_SET_PDEATHSIG, SIGKILL);
    if (getppid() != parent) _exit(1);
    setpgid(0, 0);
    signal(SIGINT, SIG_DFL);
    signal(SIGTERM, SIG_DFL);
    signal(SIGHUP, SIG_DFL);
    int nothing = open("/dev/null", O_RDONLY);
    dup2(nothing, 0), dup2(output[1], 1), dup2(output[1], 2);
    w->pid = 0, w->events = fcntl(events[1], F_DUPFD, 3), w->output = -1;
    if (chdir(folder) < 0) _exit(1);
    return 0;
  }
  setpgid(pid, pid);
  close(events[1]), close(output[1]);
  fcntl(events[0], F_SETFL, O_NONBLOCK), fcntl(output[0], F_SETFL, O_NONBLOCK);
  w->pid = pid, w->events = events[0], w->output = output[0];
  return 1;
}

// Starts one that makes macros: what is asked goes into `events`, and what it answers comes out of `output`, in the worker its files 0
// and 1. What it says besides comes out of `said`. As `ios_begin`.
int32_t ios_begin_maker(ios_worker *w, int32_t *said);

// Shuts this process in, for good, before somebody else's code runs in it: from here on it can read and write the files that it has
// open, which are `keep` and those before it, and has `memory` bytes more and `seconds` of the processor. It can't open a file or a
// socket, start a program or a process, or end one. 0 when that can't be had: then nothing of it may run.
int32_t ios_shut_in(int32_t keep, uint64_t memory, uint32_t seconds);

// Writes all of it, or fails once `ms` have passed without room. Whether it did.
int32_t ios_send(int32_t file, const uint8_t *from, size_t count, int32_t ms);

// Waits until one of the files has something, or until `ms` have passed. How many have.
static inline int32_t ios_wait(const int32_t *files, size_t count, int32_t ms) {
  struct pollfd all[1024];
  if (count > 1024) count = 1024;
  for (size_t i = 0; i < count; i++) all[i] = (struct pollfd){.fd = files[i], .events = POLLIN};
  return poll(all, count, ms);
}

// Reads what there is: how many bytes, 0 at the end, -1 when there is nothing yet.
static inline int64_t ios_read(int32_t file, uint8_t *to, size_t most) {
  for (;;) {
    ssize_t n = read(file, to, most);
    if (n >= 0) return n;
    if (errno == EAGAIN) return -1;
    if (errno != EINTR) return 0;
  }
}

static inline void ios_write(int32_t file, const uint8_t *from, size_t count) {
  while (count > 0) {
    ssize_t n = write(file, from, count);
    if (n <= 0) {
      if (n < 0 && errno == EINTR) continue;
      return;
    }
    from += n, count -= (size_t)n;
  }
}

static inline void ios_close(int32_t file) { close(file); }

// Ends a worker and all that it started. Its number can't be another's: it is a child of this program, which
// has it until `ios_ended`.
static inline void ios_kill(int32_t pid) { kill(-pid, SIGKILL); }

// Asks a worker alone to end, for which it may say something first.
static inline void ios_ask_to_end(int32_t pid) { kill(pid, SIGTERM); }

// How a worker ended: its exit code, or 256 and its signal. Its processor time in ms, and the most memory it had in KB.
static inline int32_t ios_ended(int32_t pid, int64_t *ms, int64_t *memory) {
  int status = 0;
  struct rusage used;
  while (wait4(pid, &status, 0, &used) < 0)
    if (errno != EINTR) return 256;
  *ms = (used.ru_utime.tv_sec + used.ru_stime.tv_sec) * 1000 + (used.ru_utime.tv_usec + used.ru_stime.tv_usec) / 1000;
  *memory = used.ru_maxrss;
  return WIFSIGNALED(status) ? 256 + WTERMSIG(status) : WEXITSTATUS(status);
}

// Words that this program and all its workers see, each 0 at first: where the first one is, or 0. They are there until the end.
static inline uint64_t ios_words(size_t count) {
  void *at = mmap(NULL, count * 4, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
  return at == MAP_FAILED ? 0 : (uint64_t)(uintptr_t)at;
}

// Puts one in the place of another, if that one is still there. Whether it did.
static inline int32_t ios_change(uint64_t at, uint32_t was, uint32_t now) {
  return __atomic_compare_exchange_n((uint32_t *)(uintptr_t)at, &was, now, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
}

static inline void ios_exit(int32_t code) { _exit(code); }

// Holds a file for as long as this program runs: 1, or 0 when another program has it. With `wait`,
// once that one lets it go. -1 where files can't be held.
static inline int32_t ios_hold(const char *path, int32_t wait) {
  int file = open(path, O_RDWR | O_CREAT | O_CLOEXEC, 0644);
  if (file < 0) return -1;
  int out;
  do out = flock(file, LOCK_EX | (wait ? 0 : LOCK_NB));
  while (out < 0 && errno == EINTR);
  if (out == 0) return 1;
  int busy = errno == EWOULDBLOCK;
  close(file);
  return busy ? 0 : -1;
}

// Whether there is a process of this number, whosever it is.
static inline int32_t ios_lives(int32_t pid) { return pid <= 0 || kill(pid, 0) == 0 || errno != ESRCH; }

// Holds a folder of this user's until the file that it gives is closed here and in all copies of this program, or -1: it is no
// folder but a link, say, it is somebody else's, or somebody holds it. Who can't be seen from here, as in a container with the same
// /tmp, is still known by that.
static inline int32_t ios_claim(const char *path) {
  int file = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
  if (file < 0) return -1;
  struct stat is;
  if (fstat(file, &is) == 0 && is.st_uid == geteuid() && flock(file, LOCK_EX | LOCK_NB) == 0) return file;
  close(file);
  return -1;
}

// Makes a folder that wasn't there. 0 when something was, or it can't be made.
static inline int32_t ios_new_folder(const char *path) { return mkdir(path, 0755) == 0; }

// Goes on as two: 0 in the one that does the work, and in the other its number. That one has nothing to do but to wait for the end
// of the first, which ends with it.
static inline int32_t ios_part(void) {
  pid_t parent = getpid(), pid = fork();
  if (pid != 0) return pid;
  prctl(PR_SET_PDEATHSIG, SIGKILL);
  if (getppid() != parent) _exit(1);
  signal(SIGINT, SIG_DFL);
  signal(SIGTERM, SIG_DFL);
  signal(SIGHUP, SIG_DFL);
  return 0;
}

// Waits for the end of that one, which is made to end once this program is told to stop. As `ios_ended`.
static inline int32_t ios_wait_for(int32_t pid) {
  ios_beside = pid;
  if (ios_told_to_stop) kill(pid, SIGKILL);
  siginfo_t how;
  // Its number is another's as soon as it is let go: by then no signal may end it any more.
  while (waitid(P_PID, (id_t)pid, &how, WEXITED | WNOWAIT) < 0 && errno == EINTR) {}
  ios_beside = 0;
  int status = 0;
  while (waitpid(pid, &status, 0) < 0)
    if (errno != EINTR) return 256;
  return WIFSIGNALED(status) ? 256 + WTERMSIG(status) : WEXITSTATUS(status);
}

// Whether two rows of px are the same.
static inline bool ios_alike(const uint32_t *a, const uint32_t *b, size_t count) {
  return a == b || __builtin_memcmp(a, b, count * sizeof *a) == 0;
}

// How many px are the same from the start of both on.
static inline size_t ios_alike_for(const uint32_t *a, const uint32_t *b, size_t count) {
  size_t i = 0;
  while (i + 8 <= count && __builtin_memcmp(a + i, b + i, 32) == 0) i += 8;
  while (i < count && a[i] == b[i]) i++;
  return i;
}

// A number for a row of px, mostly another for another row. Four at once, as none waits for the one before.
static inline uint64_t ios_sum(const uint32_t *px, size_t count) {
  const uint64_t by = 0x9E3779B97F4A7C15u;
  uint64_t s[4] = {1, 2, 3, 4}, last = count;
  size_t i = 0;
  for (; i + 8 <= count; i += 8)
    for (int k = 0; k < 4; k++) {
      uint64_t two;
      __builtin_memcpy(&two, px + i + 2 * k, 8);
      s[k] = (s[k] ^ two) * by;
      s[k] ^= s[k] >> 29;
    }
  for (; i < count; i++) last = (last ^ px[i]) * by;
  for (int k = 0; k < 4; k++) last = ((last ^ s[k]) * by) ^ (last >> 31);
  return last;
}

// Two ends of a pipe: where an app hears of fingers and keys, and where it is told of them.
static inline int32_t ios_ears(int32_t *tell) {
  int ends[2];
  if (pipe2(ends, O_CLOEXEC) < 0) return -1;
  fcntl(ends[1], F_SETPIPE_SZ, 1 << 20);
  fcntl(ends[1], F_SETFL, O_NONBLOCK);
  *tell = ends[1];
  return ends[0];
}

// Tells an app something, all of it or nothing: one that has listened to nobody for long misses it.
static inline void ios_tell(int32_t file, const uint8_t *from, size_t count) {
  size_t told = 0;
  for (int turns = 0; told < count && turns < 100;) {
    ssize_t n = write(file, from + told, count - told);
    if (n > 0) {
      told += (size_t)n;
    } else if (errno == EAGAIN) {
      if (told == 0) return;
      struct pollfd room = {.fd = file, .events = POLLOUT};
      poll(&room, 1, 20), turns++;
    } else if (errno != EINTR) {
      return;
    }
  }
}

static inline int32_t ios_own_id(void) { return getpid(); }

// Once `ios_listen` was called: the signal by which somebody asked this program to stop, or 0.
void ios_listen(void);
static inline int32_t ios_stopped(void) { return ios_told_to_stop; }

#endif
