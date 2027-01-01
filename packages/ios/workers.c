#include "c.h"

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
