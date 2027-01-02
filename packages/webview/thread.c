#include "c.h"

// Of the program, see src/main.kova: Kova gives the right to I/O only to a function that C calls by its name, and exports only those
// of the program itself.
extern __attribute__((weak)) void blinkrun_web_pages(void *line);

const struct kv_hour *kv_hour;

void kv_pages_share(uint64_t hour) { kv_hour = (const struct kv_hour *)(uintptr_t)hour; }

static void kv_sends(bool there) {
  if (kv_hour && kv_hour->sends) kv_hour->sends(there);
}

static void kv_took(bool there, uint32_t many) {
  if (kv_hour && kv_hour->took) kv_hour->took(there, many);
}

bool kv_pages_rest(double ms) {
  if (!kv_hour || !kv_hour->rests) return false;
  kv_hour->rests(ms < 1e12 ? (uint64_t)(ms * 1e6) + 1000 : UINT64_MAX);
  return true;
}

struct kv_pages {
  pthread_mutex_t lock;
  pthread_cond_t moved;
  int bell;
  bool begun, over, silent, has_answer;
  // How often they have said something, and how often of that is about to be taken
  uint32_t pictures, turn, said_times, taken_times;
  atomic_int under_way;
  uint8_t *said, *answer;
  size_t n_said, room, n_answer;
  void *line;
};

uint64_t kv_pages_new(void) {
  kv_pages *p = calloc(1, sizeof *p);
  pthread_condattr_t how;
  pthread_condattr_init(&how);
  pthread_condattr_setclock(&how, CLOCK_MONOTONIC);
  pthread_mutex_init(&p->lock, NULL);
  pthread_cond_init(&p->moved, &how);
  pthread_condattr_destroy(&how);
  p->bell = eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK);
  return (uint64_t)(uintptr_t)p;
}

static void *kv_run_pages(void *given) {
  kv_pages *p = given;
  blinkrun_web_pages(p->line);
  pthread_mutex_lock(&p->lock);
  p->over = true;
  pthread_cond_broadcast(&p->moved);
  pthread_mutex_unlock(&p->lock);
  return NULL;
}

// Scripts need a large stack; signals are for the thread of the app, which turns and measures by them.
void kv_pages_start(uint64_t pages, kv_has_line nobody, void *line) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  pthread_t thread;
  pthread_attr_t how;
  sigset_t all, before;
  p->line = line;
  if (!blinkrun_web_pages) {
    p->over = true;
    nobody(line);
    return;
  }
  pthread_attr_init(&how);
  pthread_attr_setstacksize(&how, 16 << 20);
  pthread_attr_setdetachstate(&how, PTHREAD_CREATE_DETACHED);
  sigfillset(&all);
  pthread_sigmask(SIG_SETMASK, &all, &before);
  int failed = pthread_create(&thread, &how, kv_run_pages, p);
  pthread_sigmask(SIG_SETMASK, &before, NULL);
  pthread_attr_destroy(&how);
  if (failed) {
    p->over = true;
    nobody(line);
    return;
  }
  pthread_mutex_lock(&p->lock);
  while (!p->begun) pthread_cond_wait(&p->moved, &p->lock);
  pthread_mutex_unlock(&p->lock);
}

void kv_pages_begun(uint64_t pages) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  pthread_mutex_lock(&p->lock);
  p->begun = true;
  pthread_cond_broadcast(&p->moved);
  pthread_mutex_unlock(&p->lock);
}

void kv_pages_turns(uint64_t pages, uint32_t view) { ((kv_pages *)(uintptr_t)pages)->turn = view; }

uint32_t kv_pages_turn(uint64_t pages) { return ((kv_pages *)(uintptr_t)pages)->turn; }

void kv_pages_sends(uint64_t pages) {
  atomic_fetch_add(&((kv_pages *)(uintptr_t)pages)->under_way, 1);
  kv_sends(true);
}

void kv_pages_took(uint64_t pages) {
  atomic_fetch_sub(&((kv_pages *)(uintptr_t)pages)->under_way, 1);
  kv_took(true, 1);
}

bool kv_pages_awaits(uint64_t pages) { return atomic_load(&((kv_pages *)(uintptr_t)pages)->under_way) > 0; }

void kv_pages_free(uint64_t pages) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  close(p->bell);
  free(p->said);
  free(p->answer);
  pthread_mutex_destroy(&p->lock);
  pthread_cond_destroy(&p->moved);
  free(p);
}

int32_t kv_pages_bell(uint64_t pages) { return ((kv_pages *)(uintptr_t)pages)->bell; }

void kv_pages_say(uint64_t pages, const uint8_t *bytes, size_t n, uint32_t pictures) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  pthread_mutex_lock(&p->lock);
  if (p->n_said + n > p->room) {
    p->room = (p->n_said + n) * 2;
    p->said = realloc(p->said, p->room);
  }
  if (n) memcpy(p->said + p->n_said, bytes, n);
  p->n_said += n;
  p->pictures += pictures;
  p->said_times++;
  kv_sends(false);
  pthread_mutex_unlock(&p->lock);
  uint64_t one = 1;
  // It can't be full: the app takes all at once.
  if (write(p->bell, &one, sizeof one) < 0) return;
}

size_t kv_pages_waiting(uint64_t pages, uint32_t *pictures) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  uint64_t rung;
  if (read(p->bell, &rung, sizeof rung) < 0) rung = 0;
  pthread_mutex_lock(&p->lock);
  size_t n = p->n_said;
  *pictures = p->pictures;
  p->pictures = 0;
  p->taken_times = p->said_times;
  p->said_times = 0;
  pthread_mutex_unlock(&p->lock);
  return n;
}

void kv_pages_take(uint64_t pages, uint8_t *to, size_t n) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  pthread_mutex_lock(&p->lock);
  memcpy(to, p->said, n);
  // More may have come since.
  p->n_said -= n;
  memmove(p->said, p->said + n, p->n_said);
  if (p->room > 1 << 20 && !p->n_said) {
    free(p->said);
    p->said = NULL;
    p->room = 0;
  }
  kv_took(false, p->taken_times);
  p->taken_times = 0;
  pthread_mutex_unlock(&p->lock);
}

void kv_pages_answer(uint64_t pages, const uint8_t *bytes, size_t n) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  pthread_mutex_lock(&p->lock);
  free(p->answer);
  p->answer = malloc(n + 1);
  if (n) memcpy(p->answer, bytes, n);
  p->n_answer = n;
  p->has_answer = true;
  kv_sends(true);
  pthread_cond_broadcast(&p->moved);
  pthread_mutex_unlock(&p->lock);
}

size_t kv_pages_answered(uint64_t pages) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  pthread_mutex_lock(&p->lock);
  while (!p->has_answer && !p->silent) {
    // Somebody may take long to tap a button: that is waiting too.
    pthread_mutex_unlock(&p->lock);
    bool rested = kv_pages_rest(INFINITY);
    pthread_mutex_lock(&p->lock);
    if (!rested && !p->has_answer && !p->silent) pthread_cond_wait(&p->moved, &p->lock);
  }
  if (p->has_answer) kv_took(true, 1);
  size_t n = p->has_answer ? p->n_answer : 0;
  pthread_mutex_unlock(&p->lock);
  return n;
}

void kv_pages_take_answer(uint64_t pages, uint8_t *to, size_t n) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  pthread_mutex_lock(&p->lock);
  if (n) memcpy(to, p->answer, n);
  p->has_answer = false;
  pthread_mutex_unlock(&p->lock);
}

void kv_pages_silence(uint64_t pages) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  pthread_mutex_lock(&p->lock);
  p->silent = true;
  kv_sends(true);
  pthread_cond_broadcast(&p->moved);
  pthread_mutex_unlock(&p->lock);
}

bool kv_pages_ended(uint64_t pages, int64_t within) {
  kv_pages *p = (kv_pages *)(uintptr_t)pages;
  struct timespec until;
  clock_gettime(CLOCK_MONOTONIC, &until);
  until.tv_sec += within / 1000;
  until.tv_nsec += within % 1000 * 1000000;
  if (until.tv_nsec >= 1000000000) until.tv_sec++, until.tv_nsec -= 1000000000;
  pthread_mutex_lock(&p->lock);
  while (!p->over && pthread_cond_timedwait(&p->moved, &p->lock, &until) != ETIMEDOUT) {
  }
  bool over = p->over;
  pthread_mutex_unlock(&p->lock);
  return over;
}

bool kv_pages_listens(uint16_t port) {
  DIR *all = opendir("/proc/self/fd");
  bool found = false;
  for (struct dirent *e; all && !found && (e = readdir(all));) {
    int fd = atoi(e->d_name), listens = 0;
    socklen_t n = sizeof listens;
    struct sockaddr_storage at;
    if (getsockopt(fd, SOL_SOCKET, SO_ACCEPTCONN, &listens, &n) != 0 || !listens) continue;
    n = sizeof at;
    if (getsockname(fd, (struct sockaddr *)&at, &n) != 0) continue;
    // Both have the port at the same place.
    if (at.ss_family == AF_INET || at.ss_family == AF_INET6) found = ((struct sockaddr_in *)&at)->sin_port == htons(port);
  }
  if (all) closedir(all);
  return found;
}
