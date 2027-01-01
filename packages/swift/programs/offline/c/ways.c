#include <arpa/inet.h>
#include <errno.h>
#include <netinet/in.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/uio.h>
#include <unistd.h>
#include "ways.h"

static const char *said(long r) { return r >= 0 ? "went" : strerror(errno); }

// Each way that C has to send something to an address
void ways_of_c(const char *to, int tcp, int udp) {
    int six = strchr(to, ':') != 0;
    struct sockaddr_in a = { .sin_len = 16, .sin_family = AF_INET };
    struct sockaddr_in6 b = { .sin6_len = 28, .sin6_family = AF_INET6 };
    inet_pton(six ? AF_INET6 : AF_INET, to, six ? (void *)&b.sin6_addr : (void *)&a.sin_addr);
    struct sockaddr *at = six ? (void *)&b : (void *)&a;
    socklen_t size = six ? sizeof b : sizeof a;
    a.sin_port = b.sin6_port = htons(tcp);
    int s = socket(at->sa_family, SOCK_STREAM, 0);
    printf("C connect %s", said(connect(s, at, size)));
    close(s);
    a.sin_port = b.sin6_port = htons(udp);
    s = socket(at->sa_family, SOCK_DGRAM, 0);
    printf(", sendto %s", said(sendto(s, "x", 1, 0, at, size)));
    struct iovec v = { "x", 1 };
    struct msghdr m = { .msg_name = at, .msg_namelen = size, .msg_iov = &v, .msg_iovlen = 1 };
    printf(", sendmsg %s", said(sendmsg(s, &m, 0)));
    long r = connect(s, at, size);
    printf(", connect for datagrams %s\n", said(r < 0 ? r : send(s, "x", 1, 0)));
    close(s);
    fflush(stdout);
}
#ifndef __IN_SWIFT
#include <stdlib.h>
int main(int n, char **w) {
    ways_of_c("127.0.0.1", atoi(w[1]), atoi(w[3]));
    ways_of_c("::1", atoi(w[2]), atoi(w[4]));
    ways_of_c(w[7], atoi(w[1]), atoi(w[3]));
}
#endif
