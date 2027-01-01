#include "locks.h"
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static struct common shared = {PTHREAD_RECURSIVE_MUTEX_INITIALIZER, PTHREAD_COND_INITIALIZER, PTHREAD_RWLOCK_INITIALIZER, 0};
struct common *common(void) {
    setvbuf(stdout, 0, _IONBF, 0);
    return &shared;
}

// Takes turns with Swift.
static void *turns(void *x) {
    for (int i = 0; i < 3; i++) {
        pthread_mutex_lock(&shared.lock);
        while (shared.turn != 1) pthread_cond_wait(&shared.changed, &shared.lock);
        printf("c %d\n", i);
        shared.turn = 0;
        pthread_cond_signal(&shared.changed);
        pthread_mutex_unlock(&shared.lock);
    }
    pthread_rwlock_wrlock(&shared.both);
    usleep(3000);
    shared.turn = 9;
    pthread_rwlock_unlock(&shared.both);
    return 0;
}
pthread_t others(void) {
    pthread_t t;
    pthread_create(&t, 0, turns, 0);
    return t;
}
int lock_of(pthread_mutex_t *m) { return pthread_mutex_trylock(m); }

static pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER, r = PTHREAD_RECURSIVE_MUTEX_INITIALIZER, e = PTHREAD_ERRORCHECK_MUTEX_INITIALIZER;
static pthread_rwlock_t l = PTHREAD_RWLOCK_INITIALIZER;
static pthread_once_t once = PTHREAD_ONCE_INIT;
static pthread_key_t key;
static int calls;
static void slow(void) {
    usleep(3000);
    calls++;
}
static void *uses(void *x) {
    pthread_once(&once, slow);
    return (void *)(long)calls;
}
static void end(void *x) { printf("end %ld\n", (long)x); }
static void *other(void *x) {
    printf("other %d %d %d\n", pthread_mutex_trylock(&m), pthread_mutex_trylock(&r), pthread_mutex_trylock(&e));
    printf("other %d %d %d\n", pthread_mutex_unlock(&m), pthread_mutex_unlock(&r), pthread_mutex_unlock(&e));
    printf("other %d %d %d\n", pthread_rwlock_tryrdlock(&l), pthread_rwlock_trywrlock(&l), pthread_rwlock_unlock(&l));
    printf("key %d %d\n", pthread_getspecific(key) == 0, pthread_setspecific(key, (void *)5));
    char name[200];
    memset(name, 'a', 199);
    name[199] = 0;
    printf("name %d ", pthread_setname_np(name));
    printf("%d ", pthread_setname_np("one with a name of its own"));
    printf("%d %s\n", pthread_getname_np(pthread_self(), name, sizeof name), name);
    return x;
}

int answers(void) {
    void *a, *b;
    pthread_t one, two;
    pthread_create(&one, 0, uses, 0);
    pthread_create(&two, 0, uses, 0);
    pthread_join(one, &a);
    pthread_join(two, &b);
    printf("once %ld %ld\n", (long)a, (long)b);

    pthread_mutex_t z;
    pthread_cond_t c;
    pthread_mutexattr_t ma;
    pthread_attr_t at;
    memset(&z, 0, sizeof z);
    memset(&c, 0, sizeof c);
    memset(&ma, 0, sizeof ma);
    memset(&at, 0, sizeof at);
    printf("zeros %d %d %d %d\n", pthread_mutex_lock(&z), pthread_mutex_unlock(&z), pthread_mutex_destroy(&z), pthread_mutex_init(&z, &ma));
    printf("zeros %d %d %d\n", pthread_cond_signal(&c), pthread_cond_destroy(&c), pthread_create(&one, &at, uses, 0));

    pthread_key_create(&key, end);
    pthread_setspecific(key, (void *)1);
    pthread_mutex_lock(&m);
    printf("again %d %d %d\n", pthread_mutex_lock(&r), pthread_mutex_lock(&r), pthread_mutex_unlock(&r));
    printf("looks %d %d\n", pthread_mutex_lock(&e), pthread_mutex_lock(&e));
    pthread_rwlock_wrlock(&l);
    pthread_create(&one, 0, other, (void *)7);
    pthread_join(one, &a);
    printf("join %ld\n", (long)a);
    printf("rw %d ", pthread_rwlock_trywrlock(&l));
    printf("%d ", pthread_rwlock_wrlock(&l));
    printf("%d ", pthread_rwlock_rdlock(&l));
    printf("%d ", pthread_rwlock_destroy(&l));
    printf("%d\n", pthread_rwlock_unlock(&l));
    printf("key %ld %d ", (long)pthread_getspecific(key), pthread_key_delete(key));
    printf("%d\n", pthread_key_delete(key));

    size_t size = 0;
    int x = 0, y = 0;
    pthread_attr_init(&at);
    pthread_attr_getstacksize(&at, &size);
    pthread_attr_getdetachstate(&at, &x);
    printf("attributes %zu %d %d %d\n", size, x, pthread_attr_setstacksize(&at, 100), pthread_attr_setdetachstate(&at, 0));
    pthread_mutexattr_init(&ma);
    pthread_mutexattr_gettype(&ma, &x);
    pthread_mutexattr_getpshared(&ma, &y);
    printf("attributes %d %d %d\n", x, y, pthread_mutexattr_settype(&ma, 9));
    return pthread_main_np();
}
