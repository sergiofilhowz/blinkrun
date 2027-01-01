#pragma once
#include <sys/socket.h>
struct sockaddr_un {
    unsigned char sun_len;
    sa_family_t sun_family;
    char sun_path[104];
};
#define SUN_LEN(su) \
    (sizeof(*(su)) - sizeof((su)->sun_path) + __builtin_strlen((su)->sun_path))
#define SOL_LOCAL 0
#define LOCAL_PEERCRED 0x001
#define LOCAL_PEERPID 0x002
