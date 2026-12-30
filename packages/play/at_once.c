// Requests that a script waits for, see src/browser/at_once.kova: the page goes on as far as it can, then its request goes out and
// comes back, until all of it is there.
#include "c.h"

#include <netinet/in.h>
#include <sys/socket.h>

// Of the program, see src/main.kova: Kova gives the right to I/O only to a function that C calls by its name, and exports only those
// of the program itself. Tests of this package have none, and no network either.
extern __attribute__((weak)) void blinkrun_fetch_at_once(void *job);

void kv_line_load(uint64_t line, kv_go_on go_on, void *job) {
  kv_line *l = (kv_line *)(uintptr_t)line;
  while (l && l->context && go_on(l->context, l->ways, job, l->page) && blinkrun_fetch_at_once) blinkrun_fetch_at_once(job);
}

bool kv_listens(uint16_t port) {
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
