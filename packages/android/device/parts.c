#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include "../c.h"
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <unistd.h>

// Built by android/tools/build.sh
static const uint8_t device[] = {
#embed "device.jar"
};
static const uint8_t shim[] = {
#embed "libkovashim.so"
};
static const uint8_t natives[] = {
#embed "libkovanatives.so"
};
static const uint8_t hello_app[] = {
#embed "hello-app.apk"
};
static const uint8_t hello_tests[] = {
#embed "hello-tests.apk"
};

const uint8_t *ba_part(uint32_t which, size_t *length) {
  static const struct { const uint8_t *at; size_t length; } parts[] = {
    {device, sizeof device}, {shim, sizeof shim}, {natives, sizeof natives}, {hello_app, sizeof hello_app}, {hello_tests, sizeof hello_tests},
  };
  if (which >= sizeof parts / sizeof *parts) return NULL;
  *length = parts[which].length;
  return parts[which].at;
}

static int address(struct sockaddr_un *a, const char *path) {
  memset(a, 0, sizeof *a);
  a->sun_family = AF_UNIX;
  if (strlen(path) >= sizeof a->sun_path) return -ENAMETOOLONG;
  strcpy(a->sun_path, path);
  return 0;
}

int32_t ba_log_open(const char *path) {
  struct sockaddr_un a;
  int bad = address(&a, path);
  if (bad) return bad;
  int fd = socket(AF_UNIX, SOCK_DGRAM | SOCK_CLOEXEC, 0);
  if (fd < 0) return -errno;
  if (bind(fd, (struct sockaddr *)&a, sizeof a) || chmod(path, 0666)) {
    int e = errno;
    close(fd);
    return -e;
  }
  return fd;
}

int32_t ba_log_file(const char *path) {
  int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
  return fd < 0 ? -errno : fd;
}

// One datagram: the log's number (1 byte), the thread (2), seconds and nanoseconds (4 each), the priority (1), the tag and the text, each
// ended by 0. The logs of events and statistics (2, 5, 6) hold numbers, not text.
void ba_log_write(int32_t log, int32_t out) {
  static const char priorities[] = " ?VDIWEFS";
  char b[65536 + 1];
  FILE *f = fdopen(out, "w");
  for (;;) {
    ssize_t n = recv(log, b, sizeof b - 1, 0);
    if (n < 0 && errno == EINTR) continue;
    if (n <= 0) break;
    if (n < 13 || !f || b[0] == 2 || b[0] == 5 || b[0] == 6) continue;
    b[n] = 0;
    uint16_t thread;
    uint32_t nanoseconds;
    memcpy(&thread, b + 1, 2);
    memcpy(&nanoseconds, b + 7, 4);
    unsigned p = (unsigned char)b[11];
    const char *tag = b + 12;
    size_t at = 12 + strlen(tag) + 1;
    fprintf(f, "%03u %u %c %s: %s\n", nanoseconds / 1000000, thread, p < 9 ? priorities[p] : '?', tag, at < (size_t)n ? b + at : "");
  }
  if (f) fclose(f);
  else close(out);
  close(log);
}

void ba_log_end(const char *path) {
  struct sockaddr_un a;
  if (address(&a, path)) return;
  int fd = socket(AF_UNIX, SOCK_DGRAM | SOCK_CLOEXEC, 0);
  if (fd < 0) return;
  sendto(fd, "", 0, 0, (struct sockaddr *)&a, sizeof a);
  close(fd);
}
