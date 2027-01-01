#pragma once
#include <_types.h>
typedef unsigned char u_char;
typedef unsigned short u_short;
typedef unsigned int u_int;
typedef unsigned long u_long;
typedef uint8_t u_int8_t;
typedef uint16_t u_int16_t;
typedef uint32_t u_int32_t;
typedef uint64_t u_int64_t;
typedef int64_t quad_t;
typedef uint64_t u_quad_t;
typedef char *caddr_t;
typedef int32_t daddr_t;
typedef uint32_t fixpt_t;
typedef int32_t segsz_t;
typedef int32_t swblk_t;
typedef uint64_t ino64_t;
typedef uint32_t in_addr_t;
typedef uint16_t in_port_t;
#define major(x) ((int32_t)(((uint32_t)(x) >> 24) & 0xff))
#define minor(x) ((int32_t)((x) & 0xffffff))
#define makedev(x, y) ((dev_t)(((x) << 24) | (y)))
#include <machine/endian.h>
#include <sys/select.h>
#include <sys/_threads.h>
typedef unsigned short ushort;
typedef unsigned int uint;
typedef quad_t *qaddr_t;
