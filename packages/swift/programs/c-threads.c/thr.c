#include "include/thr.h"
#include <errno.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t more, room;
static int items[2], count, sum;
static pthread_key_t key;
static int ends;
static void end(void *x) { ends += *(int *)x; free(x); }

static void *make(void *n) {
    int *own = malloc(sizeof *own);
    *own = 100;
    pthread_setspecific(key, own);
    for (int i = 1; i <= (int)(long)n; i++) {
        pthread_mutex_lock(&lock);
        while (count == 2) pthread_cond_wait(&room, &lock);
        items[count++] = i;
        pthread_cond_signal(&more);
        pthread_mutex_unlock(&lock);
    }
    return (void *)(long)(*(int *)pthread_getspecific(key) + 1);
}
static void *take(void *n) {
    for (int i = 0; i < (int)(long)n; i++) {
        pthread_mutex_lock(&lock);
        while (!count) pthread_cond_wait(&more, &lock);
        sum += items[--count];
        pthread_cond_signal(&room);
        pthread_mutex_unlock(&lock);
    }
    if (pthread_getspecific(key)) puts("it isn't its own");
    pthread_exit((void *)7);
}
static long long now(void) {
    struct timespec t;
    clock_gettime(CLOCK_REALTIME, &t);
    return t.tv_sec * 1000000000LL + t.tv_nsec;
}
int run_threads(void) {
    pthread_t a, b;
    void *x, *y;
    pthread_cond_init(&more, 0);
    pthread_cond_init(&room, 0);
    pthread_key_create(&key, end);
    if (pthread_create(&a, 0, make, (void *)10) || pthread_create(&b, 0, take, (void *)10)) return 1;
    printf("%d %d %d\n", pthread_equal(a, b), pthread_equal(a, a), pthread_equal(a, pthread_self()));
    pthread_join(a, &x);
    pthread_join(b, &y);
    printf("%d %ld %ld %d\n", sum, (long)x, (long)y, ends);
    long long start = now();
    struct timespec until = {(start + 20000000) / 1000000000, (start + 20000000) % 1000000000};
    pthread_mutex_lock(&lock);
    int why = pthread_cond_timedwait(&more, &lock, &until);
    pthread_mutex_unlock(&lock);
    long long took = now() - start;
    printf("%s %d\n", why == ETIMEDOUT ? "late" : "told", took >= 20000000 && took < 200000000);
    fflush(stdout);
    return 0;
}
