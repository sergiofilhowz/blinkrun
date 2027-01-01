#include "include/files.h"
#include <errno.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <poll.h>
#include <sys/file.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <sys/uio.h>
#include <unistd.h>

static long told(long out) { return out < 0 ? -errno : out; }
long c_read(int file, void *to, size_t n) { return told(read(file, to, n)); }
long c_write(int file, const void *from, size_t n) { return told(write(file, from, n)); }
long c_receive(int file, void *to, size_t n, int all) { return told(recv(file, to, n, all ? MSG_WAITALL : 0)); }
int c_poll(int file, int events, int time) {
    struct pollfd two[2] = {{-1, POLLIN, 0}, {file, (short)events, 0}};
    int out = poll(two, 2, time);
    return out < 0 ? -errno : out * 1000 + two[1].revents;
}
int c_select(int file, int millis) {
    fd_set in, out;
    FD_ZERO(&in);
    FD_ZERO(&out);
    FD_SET(file, &in);
    struct timeval t = {millis / 1000, millis % 1000 * 1000};
    int n = select(file + 1, &in, &out, 0, millis < 0 ? 0 : &t);
    return n < 0 ? -errno : n * 10 + !!FD_ISSET(file, &in);
}
int c_listen(unsigned short *port) {
    int s = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in a = {sizeof a, AF_INET, 0, {htonl(INADDR_LOOPBACK)}};
    socklen_t n = sizeof a;
    if (bind(s, (struct sockaddr *)&a, n) || listen(s, 5) || getsockname(s, (struct sockaddr *)&a, &n)) return -errno;
    *port = ntohs(a.sin_port);
    return s;
}
int c_accept(int s) { return (int)told(accept(s, 0, 0)); }
int c_connect(unsigned short port) {
    int s = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in a = {sizeof a, AF_INET, htons(port), {htonl(INADDR_LOOPBACK)}};
    return connect(s, (struct sockaddr *)&a, sizeof a) ? -errno : s;
}
int c_patience(int s, int millis) {
    struct timeval t = {millis / 1000, millis % 1000 * 1000};
    return (int)told(setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &t, sizeof t));
}
int c_blocks(int file) { return !(fcntl(file, F_GETFL) & O_NONBLOCK); }
int c_dont_block(int file) { return (int)told(fcntl(file, F_SETFL, fcntl(file, F_GETFL) | O_NONBLOCK)); }
int c_pipe(int ends[2]) { return (int)told(pipe(ends)); }
int c_pair(int ends[2]) { return (int)told(socketpair(AF_UNIX, SOCK_STREAM, 0, ends)); }
int c_dup(int file) { return (int)told(dup(file)); }
int c_close(int file) { return (int)told(close(file)); }
int c_lock(const char *path, int wait) {
    int file = open(path, O_RDWR | O_CREAT, 0600);
    return flock(file, LOCK_EX | (wait ? 0 : LOCK_NB)) ? -errno : file;
}
long c_send_parts(int s, char *bytes, size_t n) {
    struct iovec parts[3] = {{bytes, 10}, {bytes + 10, 0}, {bytes + 10, n - 10}};
    struct msghdr m = {0, 0, parts, 3};
    return told(sendmsg(s, &m, 0));
}
