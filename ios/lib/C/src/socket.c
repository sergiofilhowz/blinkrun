// The network: the kernel's calls, and addresses as text
#include "native.h"
#include <arpa/inet.h>
#include <errno.h>
#include <net/if.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/syscall.h>
#include <unistd.h>

const struct in6_addr in6addr_any = IN6ADDR_ANY_INIT;
const struct in6_addr in6addr_loopback = IN6ADDR_LOOPBACK_INIT;

int socket(int family, int type, int protocol) { return (int)CALL3(socket, family, type, protocol); }
int socketpair(int family, int type, int protocol, int ends[2]) {
    return (int)CALL4(socketpair, family, type, protocol, ends);
}
int bind(int s, const struct sockaddr *at, socklen_t n) { return (int)CALL3(bind, s, at, n); }
int connect(int s, const struct sockaddr *to, socklen_t n) { return (int)CALL3(connect, s, to, n); }
int listen(int s, int most) { return (int)CALL2(listen, s, most); }
int accept(int s, struct sockaddr *who, socklen_t *n) { return (int)CALL3(accept, s, who, n); }
int accept4(int s, struct sockaddr *who, socklen_t *n, int flags) {
    return (int)CALL4(accept4, s, who, n, flags);
}
int shutdown(int s, int how) { return (int)CALL2(shutdown, s, how); }
int getsockname(int s, struct sockaddr *to, socklen_t *n) {
    return (int)CALL3(getsockname, s, to, n);
}
int getpeername(int s, struct sockaddr *to, socklen_t *n) {
    return (int)CALL3(getpeername, s, to, n);
}
int getsockopt(int s, int level, int what, void *to, socklen_t *n) {
    return (int)CALL5(getsockopt, s, level, what, to, n);
}
int setsockopt(int s, int level, int what, const void *from, socklen_t n) {
    return (int)CALL5(setsockopt, s, level, what, from, n);
}
ssize_t sendto(int s, const void *from, size_t n, int flags, const struct sockaddr *to,
               socklen_t to_size) {
    return CALL6(sendto, s, from, n, flags, to, to_size);
}
ssize_t recvfrom(int s, void *to, size_t n, int flags, struct sockaddr *who, socklen_t *who_size) {
    return CALL6(recvfrom, s, to, n, flags, who, who_size);
}
ssize_t send(int s, const void *from, size_t n, int flags) { return sendto(s, from, n, flags, 0, 0); }
ssize_t recv(int s, void *to, size_t n, int flags) { return recvfrom(s, to, n, flags, 0, 0); }
ssize_t sendmsg(int s, const struct msghdr *m, int flags) { return CALL3(sendmsg, s, m, flags); }
ssize_t recvmsg(int s, struct msghdr *m, int flags) { return CALL3(recvmsg, s, m, flags); }
int sendmmsg(int s, struct mmsghdr *m, unsigned n, int flags) {
    return (int)CALL4(sendmmsg, s, m, n, flags);
}
int recvmmsg(int s, struct mmsghdr *m, unsigned n, int flags, struct timespec *time) {
    return (int)CALL5(recvmmsg, s, m, n, flags, time);
}

struct cmsghdr *__cmsg_nxthdr(struct msghdr *m, struct cmsghdr *c) {
    if (c->cmsg_len < sizeof *c) return 0;
    char *next = (char *)c + CMSG_ALIGN(c->cmsg_len);
    char *end = (char *)m->msg_control + m->msg_controllen;
    if (next + sizeof *c > end) return 0;
    if (next + CMSG_ALIGN(((struct cmsghdr *)next)->cmsg_len) > end) return 0;
    return (struct cmsghdr *)next;
}

uint32_t htonl(uint32_t x) { return __builtin_bswap32(x); }
uint32_t ntohl(uint32_t x) { return __builtin_bswap32(x); }
uint16_t htons(uint16_t x) { return __builtin_bswap16(x); }
uint16_t ntohs(uint16_t x) { return __builtin_bswap16(x); }

// ---- addresses as text ----

static int four(const char *s, uint8_t *to) {
    for (int i = 0; i < 4; i++) {
        int n = 0, x = 0;
        for (; *s >= '0' && *s <= '9' && n < 3; n++) x = x * 10 + *s++ - '0';
        if (!n || x > 255) return 0;
        to[i] = (uint8_t)x;
        if (*s++ != (i < 3 ? '.' : 0)) return 0;
    }
    return 1;
}

int inet_pton(int family, const char *s, void *to) {
    if (family == AF_INET) return four(s, to);
    if (family != AF_INET6) {
        errno = EAFNOSUPPORT;
        return -1;
    }
    uint8_t out[16] = {0};
    int n = 0, gap = -1;
    if (*s == ':' && *++s != ':') return 0;
    while (*s) {
        if (*s == ':') {
            if (gap >= 0) return 0;
            gap = n;
            if (!*++s) break;
        }
        const char *from = s;
        unsigned x = 0;
        int k = 0;
        for (;; s++, k++) {
            int c = *s | 32;
            if (*s >= '0' && *s <= '9') x = x << 4 | (unsigned)(*s - '0');
            else if (c >= 'a' && c <= 'f') x = x << 4 | (unsigned)(c - 'a' + 10);
            else break;
        }
        if (*s == '.' && n <= 12) {
            if (!four(from, out + n)) return 0;
            n += 4;
            break;
        }
        if (!k || k > 4 || n > 14) return 0;
        out[n++] = (uint8_t)(x >> 8);
        out[n++] = (uint8_t)x;
        if (*s == ':' && !*++s) return 0;
        else if (*s && s[-1] != ':') return 0;
    }
    if (gap >= 0) {
        if (n == 16) return 0;
        memmove(out + 16 - (n - gap), out + gap, n - gap);
        memset(out + gap, 0, 16 - n);
    } else if (n != 16) {
        return 0;
    }
    memcpy(to, out, 16);
    return 1;
}

const char *inet_ntop(int family, const void *from, char *to, socklen_t room) {
    const uint8_t *b = from;
    char text[INET6_ADDRSTRLEN + 8];
    if (family == AF_INET) {
        sprintf(text, "%d.%d.%d.%d", b[0], b[1], b[2], b[3]);
    } else if (family == AF_INET6) {
        // The longest row of zeros, of two at least, is left out.
        int from_group = -1, most = 1;
        for (int i = 0; i < 8; i++) {
            int k = i;
            while (k < 8 && !b[2 * k] && !b[2 * k + 1]) k++;
            if (k - i > most) most = k - i, from_group = i;
        }
        char *at = text;
        for (int i = 0; i < 8; i++) {
            if (i == from_group) {
                *at++ = ':';
                i += most - 1;
                if (i == 7) *at++ = ':';
                continue;
            }
            if (i) *at++ = ':';
            if (i == 6 && from_group == 0 && (most == 6 || (most == 5 && b[10] == 255 && b[11] == 255))) {
                at += sprintf(at, "%d.%d.%d.%d", b[12], b[13], b[14], b[15]);
                break;
            }
            at += sprintf(at, "%x", b[2 * i] << 8 | b[2 * i + 1]);
        }
        *at = 0;
    } else {
        errno = EAFNOSUPPORT;
        return 0;
    }
    if (strlen(text) >= room) {
        errno = ENOSPC;
        return 0;
    }
    return strcpy(to, text);
}

int inet_aton(const char *s, struct in_addr *to) { return four(s, (uint8_t *)to); }
in_addr_t inet_addr(const char *s) {
    struct in_addr a;
    return inet_aton(s, &a) ? a.s_addr : INADDR_NONE;
}
char *inet_ntoa(struct in_addr a) {
    static char text[INET_ADDRSTRLEN];
    return (char *)inet_ntop(AF_INET, &a, text, sizeof text);
}

struct request {
    char name[IF_NAMESIZE];
    union { int index; char rest[24]; } of;
};

static int ask(unsigned long what, struct request *r) {
    int s = socket(AF_INET, SOCK_DGRAM | SOCK_CLOEXEC, 0);
    if (s < 0) return -1;
    int out = ioctl(s, what, r);
    close(s);
    return out;
}

unsigned if_nametoindex(const char *name) {
    struct request r = {{0}};
    strncpy(r.name, name, IF_NAMESIZE - 1);
    return ask(0x8933, &r) ? 0 : (unsigned)r.of.index;
}

char *if_indextoname(unsigned index, char *to) {
    struct request r = {{0}};
    r.of.index = (int)index;
    return ask(0x8910, &r) ? 0 : strcpy(to, r.name);
}
