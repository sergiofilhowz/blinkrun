// The line between an app and the thread of its web pages. What the app says goes through a channel of Kova; what the pages say
// waits here, as they also speak where nobody gave them a `std::Io`: in the middle of a script that waits for an answer.
#ifndef BLINKRUN_WEBVIEW_C_H
#define BLINKRUN_WEBVIEW_C_H

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <dirent.h>
#include <errno.h>
#include <netinet/in.h>
#include <pthread.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/eventfd.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

typedef struct kv_pages kv_pages;

uint64_t kv_pages_new(void);
// Begins the thread and waits until it has taken its end of the line (`kv_pages_begun`). Without a thread, as in the tests of this
// package, `nobody` has the line.
typedef void (*kv_has_line)(void *line);
void kv_pages_start(uint64_t pages, kv_has_line nobody, void *line);
void kv_pages_begun(uint64_t pages);
void kv_pages_free(uint64_t pages);
// Whose turn it is among the pages; only their own thread asks.
void kv_pages_turns(uint64_t pages, uint32_t view);
uint32_t kv_pages_turn(uint64_t pages);

// Counts what is under way to the pages and not taken yet: nobody can look into the channel without waiting.
void kv_pages_sends(uint64_t pages);
void kv_pages_took(uint64_t pages);
bool kv_pages_awaits(uint64_t pages);

// A descriptor that can be read from while something waits for the app.
int32_t kv_pages_bell(uint64_t pages);
// `pictures` is how many have been sent along.
void kv_pages_say(uint64_t pages, const uint8_t *bytes, size_t n, uint32_t pictures);
// All that waits: its length and the number of pictures first, then the bytes themselves.
size_t kv_pages_waiting(uint64_t pages, uint32_t *pictures);
void kv_pages_take(uint64_t pages, uint8_t *to, size_t n);

// The answer to a question, for which the pages' thread stands still. Nobody answers any more once the app ends.
void kv_pages_answer(uint64_t pages, const uint8_t *bytes, size_t n);
size_t kv_pages_answered(uint64_t pages);
void kv_pages_take_answer(uint64_t pages, uint8_t *to, size_t n);
void kv_pages_silence(uint64_t pages);

// Whether the thread has ended, or does within so many ms.
bool kv_pages_ended(uint64_t pages, int64_t within);

// By how many milliseconds the clock of who shows the pages is ahead of the machine's
static double kv_pages_ahead;
static inline void kv_pages_set_ahead(double ms) { kv_pages_ahead = ms; }

// Milliseconds since 1970.
static inline double kv_pages_now(void) {
  struct timespec t;
  clock_gettime(CLOCK_REALTIME, &t);
  return (double)t.tv_sec * 1000.0 + (double)(t.tv_nsec / 1000) / 1000.0 + kv_pages_ahead;
}

// Whether this process has a socket that waits for connections on a port.
bool kv_pages_listens(uint16_t port);

#endif
