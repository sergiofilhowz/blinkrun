#include "c.h"

// What is freed goes back to the system at once and not when the allocator, mimalloc, next comes by:
// a picture of the screen has 12 MB, and a worker may wait for long after painting one. It reads
// this when the program starts.
__attribute__((constructor(101))) static void give_back_at_once(void) {
  setenv("MIMALLOC_PURGE_DELAY", "0", 0);
}

volatile sig_atomic_t ios_told_to_stop;

static void told(int signal) {
  (void)signal;
  ios_told_to_stop = 1;
}

void ios_listen(void) {
  // No SA_RESTART: a wait ends by it.
  struct sigaction how = {.sa_handler = told};
  sigaction(SIGINT, &how, NULL);
  sigaction(SIGTERM, &how, NULL);
}
