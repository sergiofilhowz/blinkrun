#include "errors.h"
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <unistd.h>

int fails_in_c(void) { return open("/no/such/file", O_RDONLY); }
int seen_in_c(void) { return errno; }
void leave_in_c(int to) { errno = to; }

unsigned work(unsigned x) {
    for (int i = 0; i < 4000; i++) x = x * 1103515245u + 12345u;
    return x;
}

struct one {
    int mine;
    long lost;
    unsigned worked;
};
static void *keep(void *at) {
    struct one *me = at;
    for (int i = 0; i < 8000; i++) {
        errno = me->mine;
        me->worked = work(me->worked + i);
        if (errno != me->mine) me->lost++;
    }
    return 0;
}
long lost_in_c(void) {
    struct one all[3] = {{EBADF, 0, 1}, {EAGAIN, 0, 2}, {ENOTSUP, 0, 3}};
    pthread_t ids[3];
    errno = EDOM;
    for (int i = 0; i < 3; i++) pthread_create(&ids[i], 0, keep, &all[i]);
    long lost = 0;
    for (int i = 0; i < 3; i++) {
        pthread_join(ids[i], 0);
        lost += all[i].lost;
    }
    return errno == EDOM ? lost : -1;
}
int get_left(void) { return errno; }
void set_left(int v) { errno = v; }
