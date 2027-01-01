#pragma once
#include <pthread.h>

// What C has and Swift uses too
struct common {
    pthread_mutex_t lock;
    pthread_cond_t changed;
    pthread_rwlock_t both;
    int turn;
};
struct common *common(void);

int answers(void);
pthread_t others(void);
int lock_of(pthread_mutex_t *);
