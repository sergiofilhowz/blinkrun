#pragma once
#include <sys/ipc.h>
#define SHM_RDONLY 010000
#define SHM_RND 020000
#define SHMLBA 4096
typedef unsigned short shmatt_t;
#pragma pack(push, 4)
struct __shmid_ds_new {
    struct ipc_perm shm_perm;
    size_t shm_segsz;
    pid_t shm_lpid;
    pid_t shm_cpid;
    shmatt_t shm_nattch;
    time_t shm_atime;
    time_t shm_dtime;
    time_t shm_ctime;
    void *shm_internal;
};
#pragma pack(pop)
void *shmat(int, const void *, int);
#define shmid_ds __shmid_ds_new
int shmctl(int, int, struct __shmid_ds_new *);
int shmdt(const void *);
int shmget(key_t, size_t, int);
