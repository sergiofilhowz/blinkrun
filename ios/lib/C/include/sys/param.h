#pragma once
#include <sys/types.h>
#include <limits.h>
#include <signal.h>
#define MAXPATHLEN PATH_MAX
#define MAXHOSTNAMELEN 256
#define MAXSYMLINKS 32
#define MAXNAMLEN NAME_MAX
#define NBBY 8
#define DEV_BSIZE 512
#define setbit(a, i) (((char *)(a))[(i) / NBBY] |= 1 << ((i) % NBBY))
#define clrbit(a, i) (((char *)(a))[(i) / NBBY] &= ~(1 << ((i) % NBBY)))
#define isset(a, i) (((char *)(a))[(i) / NBBY] & (1 << ((i) % NBBY)))
#define isclr(a, i) ((((char *)(a))[(i) / NBBY] & (1 << ((i) % NBBY))) == 0)
#define MIN(a, b) (((a) < (b)) ? (a) : (b))
#define MAX(a, b) (((a) > (b)) ? (a) : (b))
#define howmany(x, y) (((x) + ((y) - 1)) / (y))
#define roundup(x, y) ((((x) + ((y) - 1)) / (y)) * (y))
#define BSD 199506
#define BSD4_3 1
#define BSD4_4 1
#define MAXCOMLEN 16
#define MAXINTERP 64
#define MAXLOGNAME 255
#define MAXUPRC CHILD_MAX
#define NCARGS ARG_MAX
#define NGROUPS NGROUPS_MAX
#define NOFILE 256
#define NOGROUP 65535
#define MAXDOMNAMELEN 256
#define PZERO 22
#define PWAIT 32
#define PUSER 50
#define NBPW sizeof(int)
#define CMASK 022
#define CBLOCK 64
#define MAXBSIZE (256*4096)
#define MAXFRAG 8
#define FSHIFT 11
#define FSCALE (1<<FSHIFT)
#define NODEV ((dev_t)(-1))
#define powerof2(x) ((((x) - 1) & (x)) == 0)
