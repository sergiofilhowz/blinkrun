#include "c.h"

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
