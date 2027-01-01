#pragma once
#include <_types.h>
#include <sys/uio.h>
typedef uint8_t sa_family_t;
#define SOCK_STREAM 1
#define SOCK_DGRAM 2
#define SOCK_RAW 3
#define SOCK_RDM 4
#define SOCK_SEQPACKET 5
#define SOCK_MAXADDRLEN 255
#define SOL_SOCKET 0xffff
#define SO_DEBUG 0x0001
#define SO_ACCEPTCONN 0x0002
#define SO_REUSEADDR 0x0004
#define SO_KEEPALIVE 0x0008
#define SO_DONTROUTE 0x0010
#define SO_BROADCAST 0x0020
#define SO_USELOOPBACK 0x0040
#define SO_LINGER 0x0080
#define SO_LINGER_SEC 0x1080
#define SO_OOBINLINE 0x0100
#define SO_REUSEPORT 0x0200
#define SO_TIMESTAMP 0x0400
#define SO_TIMESTAMP_MONOTONIC 0x0800
#define SO_SNDBUF 0x1001
#define SO_RCVBUF 0x1002
#define SO_SNDLOWAT 0x1003
#define SO_RCVLOWAT 0x1004
#define SO_SNDTIMEO 0x1005
#define SO_RCVTIMEO 0x1006
#define SO_ERROR 0x1007
#define SO_TYPE 0x1008
#define SO_LABEL 0x1010
#define SO_PEERLABEL 0x1011
#define SO_NREAD 0x1020
#define SO_NKE 0x1021
#define SO_NOSIGPIPE 0x1022
#define SO_NOADDRERR 0x1023
#define SO_NWRITE 0x1024
#define SO_REUSESHAREUID 0x1025
#define SO_RANDOMPORT 0x1082
#define SO_NP_EXTENSIONS 0x1083
#define SO_NUMRCVPKT 0x1112
#define SO_NET_SERVICE_TYPE 0x1116
#define SO_NETSVC_MARKING_LEVEL 0x1119
#define SO_RESOLVER_SIGNATURE 0x1131
#define PF_UNSPEC AF_UNSPEC
#define PF_LOCAL AF_LOCAL
#define PF_UNIX AF_UNIX
#define PF_INET AF_INET
#define PF_INET6 AF_INET6
#define PF_ROUTE AF_ROUTE
#define PF_LINK AF_LINK
#define PF_SYSTEM AF_SYSTEM
#define PF_VSOCK AF_VSOCK
#define AF_UNSPEC 0
#define AF_UNIX 1
#define AF_LOCAL AF_UNIX
#define AF_INET 2
#define AF_ROUTE 17
#define AF_LINK 18
#define AF_INET6 30
#define AF_SYSTEM 32
#define AF_VSOCK 40
#define SOMAXCONN 128
#define SHUT_RD 0
#define SHUT_WR 1
#define SHUT_RDWR 2
#define MSG_OOB 0x1
#define MSG_PEEK 0x2
#define MSG_DONTROUTE 0x4
#define MSG_EOR 0x8
#define MSG_TRUNC 0x10
#define MSG_CTRUNC 0x20
#define MSG_WAITALL 0x40
#define MSG_DONTWAIT 0x80
#define MSG_EOF 0x100
#define MSG_WAITSTREAM 0x200
#define MSG_FLUSH 0x400
#define MSG_HOLD 0x800
#define MSG_SEND 0x1000
#define MSG_HAVEMORE 0x2000
#define MSG_RCVMORE 0x4000
#define MSG_NEEDSA 0x10000
#define MSG_NOSIGNAL 0x80000
#define SCM_RIGHTS 0x01
#define SCM_TIMESTAMP 0x02
#define SCM_CREDS 0x03
#define SCM_TIMESTAMP_MONOTONIC 0x04

struct sockaddr {
    uint8_t sa_len;
    sa_family_t sa_family;
    char sa_data[14];
};
struct sockaddr_storage {
    uint8_t ss_len;
    sa_family_t ss_family;
    char __ss_pad1[6];
    int64_t __ss_align;
    char __ss_pad2[112];
};
struct msghdr {
    void *msg_name;
    socklen_t msg_namelen;
    struct iovec *msg_iov;
    int msg_iovlen;
    void *msg_control;
    socklen_t msg_controllen;
    int msg_flags;
};
struct cmsghdr {
    socklen_t cmsg_len;
    int cmsg_level;
    int cmsg_type;
};
struct linger {
    int l_onoff;
    int l_linger;
};
struct sf_hdtr {
    struct iovec *headers;
    int hdr_cnt;
    struct iovec *trailers;
    int trl_cnt;
};
#define __DARWIN_ALIGN32(n) (((__SIZE_TYPE__)(n) + 3) & ~(__SIZE_TYPE__)3)
#define CMSG_DATA(c) ((unsigned char *)(c) + __DARWIN_ALIGN32(sizeof(struct cmsghdr)))
#define CMSG_SPACE(len) (__DARWIN_ALIGN32(sizeof(struct cmsghdr)) + __DARWIN_ALIGN32(len))
#define CMSG_LEN(len) (__DARWIN_ALIGN32(sizeof(struct cmsghdr)) + (len))
#define CMSG_FIRSTHDR(m) \
    ((m)->msg_controllen >= sizeof(struct cmsghdr) ? (struct cmsghdr *)(m)->msg_control \
                                                   : (struct cmsghdr *)0)
#define CMSG_NXTHDR(m, c) __cmsg_nxthdr(m, c)
struct cmsghdr *__cmsg_nxthdr(const struct msghdr *, const struct cmsghdr *);

int socket(int, int, int);
int socketpair(int, int, int, int[2]);
int bind(int, const struct sockaddr *, socklen_t);
int connect(int, const struct sockaddr *, socklen_t);
int listen(int, int);
int accept(int, struct sockaddr *, socklen_t *);
int shutdown(int, int);
int getsockname(int, struct sockaddr *, socklen_t *);
int getpeername(int, struct sockaddr *, socklen_t *);
int getsockopt(int, int, int, void *, socklen_t *);
int setsockopt(int, int, int, const void *, socklen_t);
ssize_t send(int, const void *, size_t, int);
ssize_t recv(int, void *, size_t, int);
ssize_t sendto(int, const void *, size_t, int, const struct sockaddr *, socklen_t);
ssize_t recvfrom(int, void *, size_t, int, struct sockaddr *, socklen_t *);
ssize_t sendmsg(int, const struct msghdr *, int);
ssize_t recvmsg(int, struct msghdr *, int);
#define AF_IMPLINK 3
#define PF_IMPLINK AF_IMPLINK
#define AF_PUP 4
#define PF_PUP AF_PUP
#define AF_CHAOS 5
#define PF_CHAOS AF_CHAOS
#define AF_NS 6
#define PF_NS AF_NS
#define AF_ISO 7
#define PF_ISO AF_ISO
#define AF_OSI 7
#define PF_OSI AF_OSI
#define AF_ECMA 8
#define PF_ECMA AF_ECMA
#define AF_DATAKIT 9
#define PF_DATAKIT AF_DATAKIT
#define AF_CCITT 10
#define PF_CCITT AF_CCITT
#define AF_SNA 11
#define PF_SNA AF_SNA
#define AF_DECnet 12
#define PF_DECnet AF_DECnet
#define AF_DLI 13
#define PF_DLI AF_DLI
#define AF_LAT 14
#define PF_LAT AF_LAT
#define AF_HYLINK 15
#define PF_HYLINK AF_HYLINK
#define AF_APPLETALK 16
#define PF_APPLETALK AF_APPLETALK
#define AF_COIP 20
#define PF_COIP AF_COIP
#define AF_CNT 21
#define PF_CNT AF_CNT
#define AF_IPX 23
#define PF_IPX AF_IPX
#define AF_SIP 24
#define PF_SIP AF_SIP
#define AF_NDRV 27
#define PF_NDRV AF_NDRV
#define AF_ISDN 28
#define PF_ISDN AF_ISDN
#define AF_NATM 31
#define PF_NATM AF_NATM
#define AF_NETBIOS 33
#define PF_NETBIOS AF_NETBIOS
#define AF_PPP 34
#define PF_PPP AF_PPP
#define AF_UTUN 38
#define PF_UTUN AF_UTUN
#define AF_MAX 41
#define PF_MAX AF_MAX
#define NET_MAXID AF_MAX
#define NET_RT_DUMP 1
#define NET_RT_FLAGS 2
#define NET_RT_IFLIST 3
#define NET_RT_STAT 4
#define NET_RT_TRASH 5
#define NET_RT_IFLIST2 6
#define NET_RT_DUMP2 7
#define SO_DONTTRUNC 0x2000
#define SO_WANTMORE 0x4000
#define SO_WANTOOBFLAG 0x8000

struct sockproto {
    uint16_t sp_family;
    uint16_t sp_protocol;
};
struct sf_hdtr {
    struct iovec *headers;
    int hdr_cnt;
    struct iovec *trailers;
    int trl_cnt;
};
int sockatmark(int);
int sendfile(int, int, off_t, off_t *, struct sf_hdtr *, int);
