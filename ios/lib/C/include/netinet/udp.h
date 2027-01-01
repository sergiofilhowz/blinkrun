#pragma once
#include <_types.h>
struct udphdr {
    unsigned short uh_sport;
    unsigned short uh_dport;
    unsigned short uh_ulen;
    unsigned short uh_sum;
};
#define UDP_NOCKSUM 0x01
