#pragma once
#include <_types.h>
#include <sys/fcntl.h>
typedef int sem_t;
#define SEM_VALUE_MAX ((int32_t)32767)
#define SEM_FAILED ((sem_t *)-1)
// Apple's systems have only those with a name: `sem_init` says ENOSYS.
int sem_close(sem_t *);
int sem_destroy(sem_t *) __attribute__((deprecated));
int sem_getvalue(sem_t *__restrict, int *__restrict) __attribute__((deprecated));
int sem_init(sem_t *, int, unsigned int) __attribute__((deprecated));
sem_t *sem_open(const char *, int, ...);
int sem_post(sem_t *);
int sem_trywait(sem_t *);
int sem_unlink(const char *);
int sem_wait(sem_t *);
