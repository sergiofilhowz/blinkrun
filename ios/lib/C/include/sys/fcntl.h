#pragma once
#include <fcntl.h>
#define O_RESOLVE_BENEATH 0x00001000
#define O_UNIQUE 0x00002000
#define O_CLOFORK 0x08000000
#define O_EXEC 0x40000000
#define O_SEARCH (O_EXEC|O_DIRECTORY)
#define AT_REALDEV 0x0200
#define AT_FDONLY 0x0400
#define AT_SYMLINK_NOFOLLOW_ANY 0x0800
#define AT_RESOLVE_BENEATH 0x2000
#define AT_NODELETEBUSY 0x4000
#define AT_UNIQUE 0x8000
#define F_SETLKWTIMEOUT 10
#define F_GLOBAL_NOCACHE 55
#define F_NODIRECT 62
#define F_GETPROTECTIONCLASS 63
#define F_SETPROTECTIONCLASS 64
#define F_LOG2PHYS_EXT 65
#define F_GETLKPID 66
#define F_SINGLE_WRITER 76
#define F_GETPROTECTIONLEVEL 77
#define F_OFD_SETLK 90
#define F_OFD_SETLKW 91
#define F_OFD_GETLK 92
#define F_OFD_SETLKWTIMEOUT 93
#define F_TRIM_ACTIVE_FILE 100
#define F_SPECULATIVE_READ 101
#define F_SETLEASE 106
#define F_GETLEASE 107
#define F_TRANSFEREXTENTS 110
#define F_DUPFD_CLOFORK 115
#define FD_CLOFORK 2
#define F_ALLOCATEPERSIST 0x00000008
#define CPF_OVERWRITE 0x0001
#define CPF_IGNORE_MODE 0x0002

struct flocktimeout {
    struct flock fl;
    struct timespec timeout;
};
struct log2phys {
    unsigned int l2p_flags;
    off_t l2p_contigbytes;
    off_t l2p_devoffset;
} __attribute__((packed, aligned(4)));
int open_dprotected_np(const char *, int, int, int, ...);
