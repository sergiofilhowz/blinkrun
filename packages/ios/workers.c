#include "c.h"

#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#include <string.h>
#include <sys/syscall.h>

// What is freed goes back to the system at once and not when the allocator, mimalloc, next comes by:
// a picture of the screen has 12 MB, and a worker may wait for long after painting one. Nor does it
// ask for pages of 2 MB where the system has such to spare: of those much is never used, an open app
// then had 60 to 90 MB, as it came, and 2 to 3 % less work. It reads this when the program starts.
__attribute__((constructor(101))) static void tell_allocator(void) {
  setenv("MIMALLOC_PURGE_DELAY", "0", 0);
  setenv("MIMALLOC_ALLOW_THP", "0", 0);
}

// The second is the process that is to end as soon as this one is told to stop, or 0.
volatile sig_atomic_t ios_told_to_stop, ios_beside;

static void told(int signal) {
  int was = errno;
  ios_told_to_stop = signal;
  if (ios_beside > 0) kill(ios_beside, SIGKILL);
  errno = was;
}

void ios_listen(void) {
  // No SA_RESTART: a wait ends by it.
  struct sigaction how = {.sa_handler = told};
  sigaction(SIGINT, &how, NULL);
  sigaction(SIGTERM, &how, NULL);
  // The terminal was closed; `nohup` has it that this is nothing.
  struct sigaction was;
  if (sigaction(SIGHUP, NULL, &was) == 0 && was.sa_handler != SIG_IGN) sigaction(SIGHUP, &how, NULL);
}

// ---- programs of somebody else's that make macros

int32_t ios_begin_maker(ios_worker *w, int32_t *said) {
  int asked[2], answered[2], told_by[2];
  if (pipe2(asked, O_CLOEXEC) < 0) return -1;
  if (pipe2(answered, O_CLOEXEC) < 0) {
    close(asked[0]), close(asked[1]);
    return -1;
  }
  if (pipe2(told_by, O_CLOEXEC) < 0) {
    close(asked[0]), close(asked[1]), close(answered[0]), close(answered[1]);
    return -1;
  }
  pid_t parent = getpid(), pid = fork();
  if (pid < 0) {
    close(asked[0]), close(asked[1]), close(answered[0]), close(answered[1]), close(told_by[0]), close(told_by[1]);
    return -1;
  }
  if (pid == 0) {
    prctl(PR_SET_PDEATHSIG, SIGKILL);
    if (getppid() != parent) _exit(1);
    setpgid(0, 0);
    signal(SIGINT, SIG_DFL);
    signal(SIGTERM, SIG_DFL);
    signal(SIGHUP, SIG_DFL);
    // Nobody waits for what it says: what there is no room for is lost.
    fcntl(told_by[1], F_SETFL, O_NONBLOCK);
    dup2(asked[0], 0), dup2(answered[1], 1), dup2(told_by[1], 2);
    w->pid = 0, w->events = w->output = -1;
    return 0;
  }
  setpgid(pid, pid);
  close(asked[0]), close(answered[1]), close(told_by[1]);
  fcntl(told_by[0], F_SETFL, O_NONBLOCK);
  *said = told_by[0];
  fcntl(asked[1], F_SETFL, O_NONBLOCK), fcntl(answered[0], F_SETFL, O_NONBLOCK);
  w->pid = pid, w->events = asked[1], w->output = answered[0];
  return 1;
}

int32_t ios_send(int32_t file, const uint8_t *from, size_t count, int32_t ms) {
  // Who doesn't read any more is no reason to end.
  signal(SIGPIPE, SIG_IGN);
  while (count > 0) {
    ssize_t n = write(file, from, count);
    if (n > 0) {
      from += n, count -= (size_t)n;
    } else if (n < 0 && errno == EAGAIN) {
      struct pollfd room = {.fd = file, .events = POLLOUT};
      if (poll(&room, 1, ms) <= 0) return 0;
    } else if (n == 0 || errno != EINTR) {
      return 0;
    }
  }
  return 1;
}

#if defined(__x86_64__)
#define ALLOW(name) BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_##name, 0, 1), BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW)

// All that isn't named is refused. That holds for who gets around the compiler too: the kernel does it.
static int filter(void) {
  struct sock_filter all[] = {
      BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, arch)),
      BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AUDIT_ARCH_X86_64, 1, 0),
      BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS),
      BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, nr)),
      // The same calls by other numbers
      BPF_JUMP(BPF_JMP | BPF_JGE | BPF_K, 0x40000000, 0, 1),
      BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS),
      ALLOW(read), ALLOW(write), ALLOW(writev), ALLOW(close), ALLOW(dup), ALLOW(dup2), ALLOW(fstat), ALLOW(lseek), ALLOW(poll), ALLOW(ppoll),
      ALLOW(mmap), ALLOW(mprotect), ALLOW(munmap), ALLOW(mremap), ALLOW(madvise), ALLOW(brk),
      ALLOW(rt_sigaction), ALLOW(rt_sigprocmask), ALLOW(rt_sigreturn), ALLOW(sigaltstack),
      ALLOW(futex), ALLOW(sched_yield), ALLOW(nanosleep), ALLOW(clock_nanosleep), ALLOW(clock_gettime), ALLOW(gettimeofday),
      ALLOW(getpid), ALLOW(gettid), ALLOW(getrandom), ALLOW(exit), ALLOW(exit_group),
      ALLOW(pwritev2), ALLOW(pread64), ALLOW(readv),
      // Of `fcntl` only what copies a file that is open or looks at it: F_DUPFD, F_GETFD, F_SETFD, F_GETFL, F_DUPFD_CLOEXEC
      BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_fcntl, 0, 5),
      BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, args[1])),
      BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, F_DUPFD_CLOEXEC, 1, 0),
      BPF_JUMP(BPF_JMP | BPF_JGT | BPF_K, F_GETFL, 1, 0),
      BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
      BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EPERM),
      // `abort`: a signal to itself and to nobody else
      BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_tgkill, 0, 3),
      BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, args[0])),
      BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, (uint32_t)getpid(), 0, 1),
      BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
      BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EPERM),
  };
  struct sock_fprog of = {.len = sizeof all / sizeof *all, .filter = all};
  return prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &of) == 0;
}
#else
static int filter(void) { return 0; }
#endif

static int limit(int what, rlim_t most) {
  struct rlimit to = {most, most};
  return setrlimit(what, &to) == 0;
}

int32_t ios_shut_in(int32_t keep, uint64_t memory, uint32_t seconds) {
  // How much it has room for now: what is set aside and never used counts too.
  char text[64] = {0};
  int file = open("/proc/self/statm", O_RDONLY | O_CLOEXEC);
  if (file < 0) return 0;
  ssize_t n = read(file, text, sizeof text - 1);
  close(file);
  if (n <= 0) return 0;
  uint64_t now = strtoull(text, NULL, 10) * (uint64_t)sysconf(_SC_PAGESIZE);
  // What the user's environment says isn't for it.
  extern char **environ;
  for (char **one = environ; one && *one; one++) memset(*one, 0, strlen(*one));
  clearenv();
  if (close_range((unsigned)keep + 1, ~0u, 0) < 0) return 0;
  struct rusage used;
  getrusage(RUSAGE_SELF, &used);
  return limit(RLIMIT_AS, now + memory) && limit(RLIMIT_CPU, (rlim_t)used.ru_utime.tv_sec + (rlim_t)used.ru_stime.tv_sec + 1 + seconds) &&
         limit(RLIMIT_CORE, 0) && limit(RLIMIT_FSIZE, 0) && prctl(PR_SET_DUMPABLE, 0) == 0 && prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) == 0 && filter();
}
