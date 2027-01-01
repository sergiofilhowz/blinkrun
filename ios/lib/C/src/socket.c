// The network: the kernel's calls, and addresses as text
#include "kernel.h"
#include <arpa/inet.h>
#include <errno.h>
#include <net/if.h>
#include <netdb.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/time.h>
#include <unistd.h>

const struct in6_addr in6addr_any = IN6ADDR_ANY_INIT;
const struct in6_addr in6addr_loopback = IN6ADDR_LOOPBACK_INIT;

int socket(int family, int type, int protocol) {
    return (int)CALL3(socket, OWN_FAMILY(family), type | OWN_CLOEXEC, protocol);
}
int socketpair(int family, int type, int protocol, int ends[2]) {
    return (int)CALL4(socketpair, OWN_FAMILY(family), type | OWN_CLOEXEC, protocol, ends);
}
int bind(int s, const struct sockaddr *at, socklen_t n) {
    struct own_address a;
    n = __own_address(&a, at, n);
    return (int)CALL3(bind, s, &a, n);
}
int connect(int s, const struct sockaddr *to, socklen_t n) {
    struct own_address a;
    n = __own_address(&a, to, n);
#ifdef __IN_SWIFT
    // Who waits for it waits as for a file: for the kernel it is a socket that doesn't block, as long as this takes.
    int own = (int)CALL3(fcntl, s, 3, 0);
    if (own < 0) return -1;
    if (!__file_blocks(s)) return (int)CALL3(connect, s, &a, n);
    if (!(own & OWN_NONBLOCK)) CALL3(fcntl, s, 4, own | OWN_NONBLOCK);
    int out = (int)CALL3(connect, s, &a, n);
    if (out < 0 && (errno == EINPROGRESS || errno == EALREADY)) {
        int why = EINPROGRESS;
        socklen_t size = sizeof why;
        if (__wait_most(s, POLLOUT)) getsockopt(s, SOL_SOCKET, SO_ERROR, &why, &size);
        out = why ? -1 : 0;
        if (why) errno = why;
    }
    if (!(own & OWN_NONBLOCK)) __native_system(SYS_fcntl, s, 4, own, 0, 0, 0, 0);
    return out;
#else
    return (int)CALL3(connect, s, &a, n);
#endif
}
int listen(int s, int most) { return (int)CALL2(listen, s, most); }

static int with_address(long call, int s, struct sockaddr *to, socklen_t *room) {
    struct own_address a;
    socklen_t n = sizeof a;
    int out = (int)__call(call, s, (long)&a, (long)&n, 0, 0, 0);
    if (out >= 0 && to) __give_address(&a, n, to, room);
    return out;
}
int accept(int s, struct sockaddr *who, socklen_t *n) {
    if (!__wait_turn(s, POLLIN)) return -1;
    return with_address(SYS_accept, s, who, n);
}
int getsockname(int s, struct sockaddr *to, socklen_t *n) { return with_address(SYS_getsockname, s, to, n); }
int getpeername(int s, struct sockaddr *to, socklen_t *n) { return with_address(SYS_getpeername, s, to, n); }
int shutdown(int s, int how) { return (int)CALL2(shutdown, s, how); }

// ---- options ----

// One that is a number: the kernel's level and name, and what Apple tells of one that is on
static const struct option { int level, name, own_level, own_name, on; } options[] = {
    {SOL_SOCKET, SO_REUSEADDR, 1, 2, 4},
    {SOL_SOCKET, SO_KEEPALIVE, 1, 9, 8},
    {SOL_SOCKET, SO_DONTROUTE, 1, 5, 0x10},
    {SOL_SOCKET, SO_BROADCAST, 1, 6, 0x20},
    {SOL_SOCKET, SO_OOBINLINE, 1, 10, 0x100},
    {SOL_SOCKET, SO_REUSEPORT, 1, 15, 0x200},
    {SOL_SOCKET, SO_TIMESTAMP, 1, 29, 0x400},
    {SOL_SOCKET, SO_ACCEPTCONN, 1, 30, 2},
    {SOL_SOCKET, SO_SNDBUF, 1, 7, 0},
    {SOL_SOCKET, SO_RCVBUF, 1, 8, 0},
    {SOL_SOCKET, SO_RCVLOWAT, 1, 18, 0},
    {SOL_SOCKET, SO_SNDLOWAT, 1, 19, 0},
    {SOL_SOCKET, SO_TYPE, 1, 3, 0},
    {IPPROTO_TCP, TCP_NODELAY, 6, 1, 4},
    {IPPROTO_TCP, TCP_MAXSEG, 6, 2, 0},
    {IPPROTO_TCP, TCP_NOPUSH, 6, 3, 0x1000},
    {IPPROTO_TCP, TCP_KEEPALIVE, 6, 4, 0},
    {IPPROTO_TCP, TCP_KEEPINTVL, 6, 5, 0},
    {IPPROTO_TCP, TCP_KEEPCNT, 6, 6, 0},
    {IPPROTO_TCP, TCP_FASTOPEN, 6, 23, 0},
    {IPPROTO_TCP, TCP_NOTSENT_LOWAT, 6, 25, 0},
    {IPPROTO_IP, IP_TOS, 0, 1, 0},
    {IPPROTO_IP, IP_TTL, 0, 2, 0},
    {IPPROTO_IP, IP_HDRINCL, 0, 3, 1},
    {IPPROTO_IP, IP_RECVTOS, 0, 13, 1},
    {IPPROTO_IP, IP_RECVTTL, 0, 12, 1},
    {IPPROTO_IP, IP_RECVPKTINFO, 0, 8, 1},
    {IPPROTO_IP, IP_DONTFRAG, 0, 10, 1},
    {IPPROTO_IP, IP_MULTICAST_TTL, 0, 33, 0},
    {IPPROTO_IP, IP_MULTICAST_LOOP, 0, 34, 1},
    {IPPROTO_IPV6, IPV6_V6ONLY, 41, 26, 1},
    {IPPROTO_IPV6, IPV6_UNICAST_HOPS, 41, 16, 0},
    {IPPROTO_IPV6, IPV6_MULTICAST_IF, 41, 17, 0},
    {IPPROTO_IPV6, IPV6_MULTICAST_HOPS, 41, 18, 0},
    {IPPROTO_IPV6, IPV6_MULTICAST_LOOP, 41, 19, 1},
    {IPPROTO_IPV6, IPV6_RECVPKTINFO, 41, 49, 1},
    {IPPROTO_IPV6, IPV6_RECVHOPLIMIT, 41, 51, 1},
    {IPPROTO_IPV6, IPV6_RECVTCLASS, 41, 66, 1},
    {IPPROTO_IPV6, IPV6_TCLASS, 41, 67, 0},
    {IPPROTO_IPV6, IPV6_DONTFRAG, 41, 62, 1},
};
static const struct option *option_of(int level, int name) {
    for (size_t i = 0; i < sizeof options / sizeof *options; i++) {
        if (options[i].level == level && options[i].name == name) return &options[i];
    }
    return 0;
}
// Those that are an address, which groups are joined with
static int group_of(int level, int name) {
    if (level == IPPROTO_IP) {
        return name == IP_MULTICAST_IF ? 32 : name == IP_ADD_MEMBERSHIP ? 35 : name == IP_DROP_MEMBERSHIP ? 36 : 0;
    }
    if (level == IPPROTO_IPV6) return name == IPV6_JOIN_GROUP ? 20 : name == IPV6_LEAVE_GROUP ? 21 : 0;
    return 0;
}

int setsockopt(int s, int level, int what, const void *from, socklen_t n) {
    struct { long first, second; } two;
    if (level == SOL_SOCKET && (what == SO_SNDTIMEO || what == SO_RCVTIMEO) && n >= sizeof(struct timeval)) {
        const struct timeval *t = from;
        two.first = t->tv_sec;
        two.second = t->tv_usec;
        return (int)CALL5(setsockopt, s, 1, what == SO_RCVTIMEO ? 20 : 21, &two, sizeof two);
    }
    // One of them counts hundredths of a second, and the kernel seconds.
    if (level == SOL_SOCKET && (what == SO_LINGER || what == SO_LINGER_SEC) && n >= sizeof(struct linger)) {
        struct linger l = *(const struct linger *)from;
        if (what == SO_LINGER) l.l_linger = (l.l_linger + 99) / 100;
        return (int)CALL5(setsockopt, s, 1, 13, &l, sizeof l);
    }
    // Nobody here gets a SIGPIPE.
    if (level == SOL_SOCKET && what == SO_NOSIGPIPE) return CALL3(fcntl, s, 1, 0) < 0 ? -1 : 0;
    int group = group_of(level, what);
    if (group) return (int)CALL5(setsockopt, s, level, group, from, n);
    const struct option *o = option_of(level, what);
    if (!o) __not_ready(level == SOL_SOCKET ? "setsockopt(…, SOL_SOCKET, …)" : "setsockopt", what);
    int x = n >= 4 ? *(const int *)from : n ? *(const unsigned char *)from : 0;
    if (o->on) x = x ? o->own_name == 10 && !o->own_level ? 2 : 1 : 0;
    return (int)CALL5(setsockopt, s, o->own_level, o->own_name, &x, sizeof x);
}

static int tell(const void *what, socklen_t size, void *to, socklen_t *n) {
    if (*n > size) *n = size;
    memcpy(to, what, *n);
    return 0;
}

int getsockopt(int s, int level, int what, void *to, socklen_t *n) {
    struct { long first, second; } two = {0, 0};
    int x = 0;
    socklen_t size = sizeof two;
    if (level == SOL_SOCKET && (what == SO_SNDTIMEO || what == SO_RCVTIMEO)) {
        if (CALL5(getsockopt, s, 1, what == SO_RCVTIMEO ? 20 : 21, &two, &size)) return -1;
        struct timeval t;
        memset(&t, 0, sizeof t);
        t.tv_sec = two.first;
        t.tv_usec = (suseconds_t)two.second;
        return tell(&t, sizeof t, to, n);
    }
    if (level == SOL_SOCKET && (what == SO_LINGER || what == SO_LINGER_SEC)) {
        struct linger l;
        size = sizeof l;
        if (CALL5(getsockopt, s, 1, 13, &l, &size)) return -1;
        if (what == SO_LINGER) l.l_linger *= 100;
        return tell(&l, sizeof l, to, n);
    }
    size = sizeof x;
    if (level == SOL_SOCKET && what == SO_ERROR) {
        if (CALL5(getsockopt, s, 1, 4, &x, &size)) return -1;
        x = __error_of(x);
        return tell(&x, sizeof x, to, n);
    }
    if (level == SOL_SOCKET && what == SO_NOSIGPIPE) {
        x = 1;
        return CALL3(fcntl, s, 1, 0) < 0 ? -1 : tell(&x, sizeof x, to, n);
    }
    if (level == SOL_SOCKET && (what == SO_NREAD || what == SO_NWRITE)) {
        if (CALL3(ioctl, s, what == SO_NREAD ? 0x541B : 0x5411, &x)) return -1;
        return tell(&x, sizeof x, to, n);
    }
    if (group_of(level, what) == 32) return (int)CALL5(getsockopt, s, 0, 32, to, n);
    const struct option *o = option_of(level, what);
    if (!o) __not_ready(level == SOL_SOCKET ? "getsockopt(…, SOL_SOCKET, …)" : "getsockopt", what);
    if (CALL5(getsockopt, s, o->own_level, o->own_name, &x, &size)) return -1;
    if (o->on && x) x = o->on;
    // What a socket holds is twice what it was told to hold.
    if (o->own_level == 1 && (o->own_name == 7 || o->own_name == 8)) x /= 2;
    return tell(&x, sizeof x, to, n);
}

// ---- messages ----

ssize_t sendto(int s, const void *from, size_t n, int flags, const struct sockaddr *to,
               socklen_t to_size) {
    struct own_address a;
    if (to) to_size = __own_address(&a, to, to_size);
    int own = __own_flags(flags);
#ifdef __IN_SWIFT
    // A stream that blocks takes all of it.
    size_t gone = 0;
    for (;;) {
        long got = CALL6(sendto, s, (const char *)from + gone, n - gone, own | OWN_DONTWAIT, to ? &a : 0, to ? to_size : 0);
        if (got >= 0) gone += got;
        if (got >= 0 ? gone >= n || !got : errno != EAGAIN) return gone ? (ssize_t)gone : got;
        if (flags & MSG_DONTWAIT || (got >= 0 ? !__file_blocks(s) : !__wait_again(s, POLLOUT))) return gone ? (ssize_t)gone : got;
    }
#else
    return CALL6(sendto, s, from, n, own, to ? &a : 0, to ? to_size : 0);
#endif
}
ssize_t recvfrom(int s, void *to, size_t n, int flags, struct sockaddr *who, socklen_t *who_size) {
    struct own_address a;
    socklen_t size = sizeof a;
    int own = __own_flags(flags);
#ifdef __IN_SWIFT
    ssize_t out, got = 0;
    for (;;) {
        out = CALL6(recvfrom, s, (char *)to + got, n - got, own | OWN_DONTWAIT, who ? &a : 0, who ? &size : 0);
        // All of it, for who asks for that
        if (out > 0 && flags & MSG_WAITALL && !(flags & (MSG_PEEK | MSG_DONTWAIT)) && (size_t)(got + out) < n && __file_blocks(s)) {
            got += out;
            continue;
        }
        if (out >= 0 || errno != EAGAIN || flags & MSG_DONTWAIT || !__wait_again(s, POLLIN)) break;
    }
    if (got) out = out > 0 ? out + got : got;
#else
    ssize_t out = CALL6(recvfrom, s, to, n, own, who ? &a : 0, who ? &size : 0);
#endif
    // Nobody, of a stream
    if (out >= 0 && who) __give_address(&a, size == sizeof a ? 0 : size, who, who_size);
    return out;
}
ssize_t send(int s, const void *from, size_t n, int flags) { return sendto(s, from, n, flags, 0, 0); }
ssize_t recv(int s, void *to, size_t n, int flags) { return recvfrom(s, to, n, flags, 0, 0); }

// The kernel's: what goes along has 16 bytes before each part, at multiples of 8.
struct own_message {
    void *name;
    long name_size;
    struct iovec *parts;
    size_t count;
    void *beside;
    size_t beside_size;
    long flags;
};
struct own_part { size_t size; int level, type; };
#define MOST_BESIDE 4096

static const struct { int level, type, own_level, own_type; } kinds[] = {
    {SOL_SOCKET, SCM_RIGHTS, 1, 1},       {SOL_SOCKET, SCM_TIMESTAMP, 1, 29},
    {IPPROTO_IP, IP_RECVTTL, 0, 2},       {IPPROTO_IP, IP_PKTINFO, 0, 8},
    {IPPROTO_IP, IP_RECVTOS, 0, 1},       {IPPROTO_IP, IP_TOS, 0, 1},
    {IPPROTO_IPV6, IPV6_PKTINFO, 41, 50}, {IPPROTO_IPV6, IPV6_HOPLIMIT, 41, 52},
    {IPPROTO_IPV6, IPV6_TCLASS, 41, 67},
};
#define KINDS (sizeof kinds / sizeof *kinds)

static long lay(const struct msghdr *m, char *to) {
    size_t at = 0, out = 0;
    const char *from = m->msg_control;
    while (at + sizeof(struct cmsghdr) <= m->msg_controllen) {
        const struct cmsghdr *c = (const struct cmsghdr *)(from + at);
        size_t size = c->cmsg_len - sizeof *c, k = 0;
        if (c->cmsg_len < sizeof *c || at + c->cmsg_len > m->msg_controllen || out + size + 24 > MOST_BESIDE) {
            return -1;
        }
        at += __DARWIN_ALIGN32(c->cmsg_len);
        while (k < KINDS && (kinds[k].level != c->cmsg_level || kinds[k].type != c->cmsg_type)) k++;
        if (k == KINDS) __not_ready("sendmsg with a part", c->cmsg_type);
        *(struct own_part *)(to + out) = (struct own_part){sizeof(struct own_part) + size, kinds[k].own_level, kinds[k].own_type};
        memcpy(to + out + sizeof(struct own_part), c + 1, size);
        out += sizeof(struct own_part) + ((size + 7) & ~7UL);
    }
    return (long)out;
}

static void unlay(const char *from, size_t n, struct msghdr *m) {
    size_t at = 0, out = 0, room = m->msg_control ? m->msg_controllen : 0;
    while (at + sizeof(struct own_part) <= n) {
        const struct own_part *p = (const struct own_part *)(from + at);
        const void *data = p + 1;
        size_t size = p->size - sizeof *p, k = 0;
        struct timeval t;
        at += (p->size + 7) & ~7UL;
        while (k < KINDS && (kinds[k].own_level != p->level || kinds[k].own_type != p->type)) k++;
        if (k == KINDS) continue;
        if (kinds[k].type == SCM_TIMESTAMP && p->level == 1) {
            memset(&t, 0, sizeof t);
            t.tv_sec = ((const long *)data)[0];
            t.tv_usec = (suseconds_t)((const long *)data)[1];
            data = &t;
        }
        // How many hops are left is four bytes there, and here one.
        if (!p->level && p->type == 2) size = 1;
        struct cmsghdr c = {(socklen_t)(sizeof c + size), kinds[k].level, kinds[k].type};
        size_t whole = CMSG_SPACE(size), left = room - out;
        char *to = (char *)m->msg_control + out;
        memcpy(to, &c, left < sizeof c ? left : sizeof c);
        if (left > sizeof c) memcpy(to + sizeof c, data, left - sizeof c < size ? left - sizeof c : size);
        if (whole > left) {
            m->msg_flags |= MSG_CTRUNC;
            out = room;
            break;
        }
        out += whole;
    }
    m->msg_controllen = (socklen_t)out;
}

ssize_t sendmsg(int s, const struct msghdr *m, int flags) {
    struct own_address a;
    long beside[MOST_BESIDE / 8];
    struct own_message own = {0, 0, m->msg_iov, (size_t)m->msg_iovlen, 0, 0, 0};
    if (m->msg_name) own.name = &a, own.name_size = __own_address(&a, m->msg_name, m->msg_namelen);
    if (m->msg_control && m->msg_controllen) {
        long n = lay(m, (char *)beside);
        if (n < 0) {
            errno = EINVAL;
            return -1;
        }
        if (n) own.beside = beside, own.beside_size = (size_t)n;
    }
#ifdef __IN_SWIFT
    size_t all = 0, gone = 0;
    for (int i = 0; i < m->msg_iovlen; i++) all += m->msg_iov[i].iov_len;
    long got;
    do got = CALL3(sendmsg, s, &own, __own_flags(flags) | OWN_DONTWAIT);
    while (got < 0 && errno == EAGAIN && !(flags & MSG_DONTWAIT) && __wait_again(s, POLLOUT));
    if (got <= 0 || (size_t)got >= all || flags & MSG_DONTWAIT || !__file_blocks(s)) return got;
    // The rest of a stream's, piece by piece
    gone = got;
    size_t skip = gone;
    for (int i = 0; i < m->msg_iovlen; i++) {
        size_t size = m->msg_iov[i].iov_len;
        if (skip >= size) {
            skip -= size;
            continue;
        }
        got = send(s, (const char *)m->msg_iov[i].iov_base + skip, size - skip, flags);
        if (got < 0) break;
        gone += got;
        if ((size_t)got < size - skip) break;
        skip = 0;
    }
    return (ssize_t)gone;
#else
    return CALL3(sendmsg, s, &own, __own_flags(flags));
#endif
}

ssize_t recvmsg(int s, struct msghdr *m, int flags) {
    struct own_address a;
    long beside[MOST_BESIDE / 8];
    struct own_message own = {m->msg_name ? &a : 0, sizeof a, m->msg_iov, (size_t)m->msg_iovlen, beside, sizeof beside, 0};
#ifdef __IN_SWIFT
    ssize_t out;
    do out = CALL3(recvmsg, s, &own, __own_flags(flags) | 0x40000000 | OWN_DONTWAIT);
    while (out < 0 && errno == EAGAIN && !(flags & MSG_DONTWAIT) && __wait_again(s, POLLIN));
#else
    ssize_t out = CALL3(recvmsg, s, &own, __own_flags(flags) | 0x40000000);
#endif
    if (out < 0) return out;
    if (m->msg_name) __give_address(&a, (socklen_t)own.name_size, m->msg_name, &m->msg_namelen);
    m->msg_flags = (own.flags & 1 ? MSG_OOB : 0) | (own.flags & 0x80 ? MSG_EOR : 0) |
                   (own.flags & 0x20 ? MSG_TRUNC : 0) | (own.flags & 8 ? MSG_CTRUNC : 0);
    unlay((const char *)beside, own.beside_size, m);
    return out;
}

struct cmsghdr *__cmsg_nxthdr(const struct msghdr *m, const struct cmsghdr *c) {
    if (!c) return CMSG_FIRSTHDR(m);
    const char *next = (const char *)c + __DARWIN_ALIGN32(c->cmsg_len);
    const char *end = (const char *)m->msg_control + m->msg_controllen;
    return next + __DARWIN_ALIGN32(sizeof *c) > end ? 0 : (struct cmsghdr *)next;
}

// ---- what went wrong with a name ----

int h_errno;

const char *gai_strerror(int code) {
    static const char *const texts[] = {
        0,
        "Address family for nodename not supported",
        "Temporary failure in name resolution",
        "Invalid value for ai_flags",
        "Non-recoverable failure in name resolution",
        "ai_family not supported",
        "Memory allocation failure",
        "No address associated with nodename",
        "nodename nor servname provided, or not known",
        "servname not supported for ai_socktype",
        "ai_socktype not supported",
        "System error",
        "Bad hints",
        "ai_protocol not supported",
        "argument buffer overflow",
    };
    return code > 0 && code < EAI_MAX ? texts[code] : "Unknown error";
}

const char *hstrerror(int code) {
    static const char *const texts[] = {
        "Resolver Error 0 (no error)", "Unknown host", "Host name lookup failure",
        "Unknown server error", "No address associated with name",
    };
    return code < 0 ? "Resolver internal error" : code < 5 ? texts[code] : "Unknown resolver error";
}

uint32_t (htonl)(uint32_t x) { return __builtin_bswap32(x); }
uint32_t (ntohl)(uint32_t x) { return __builtin_bswap32(x); }
uint16_t (htons)(uint16_t x) { return __builtin_bswap16(x); }
uint16_t (ntohs)(uint16_t x) { return __builtin_bswap16(x); }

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
    int s = socket(AF_INET, SOCK_DGRAM, 0);
    if (s < 0) return -1;
    int out = (int)CALL3(ioctl, s, what, r);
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
