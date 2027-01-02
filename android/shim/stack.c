// The thread a page runs on. On a device it is the main one of a process of its own, with a stack of 8 MB, and the page's engine counts on most of 1 MB; within the app's
// process it gets Android's 1 MB, and a page that calls itself without end would end the process before the engine says "too much recursion".
#include <dlfcn.h>
#include <pthread.h>
#include <string.h>

__attribute__((visibility("default"))) int pthread_create(pthread_t *t, const pthread_attr_t *a, void *(*run)(void *), void *with) {
    static int (*real)(pthread_t *, const pthread_attr_t *, void *(*)(void *), void *); if (!real) real = (int (*)(pthread_t *, const pthread_attr_t *, void *(*)(void *), void *))dlsym(RTLD_NEXT, "pthread_create");
    pthread_attr_t usual, own; size_t is = 0, size; pthread_attr_init(&usual); pthread_attr_getstacksize(&usual, &size); if (a) pthread_attr_getstacksize(a, &is); Dl_info from;
    if ((a && is != size) || !dladdr(__builtin_return_address(0), &from) || !from.dli_fname || !strstr(from.dli_fname, "/TrichromeLibrary")) return real(t, a, run, with);
    own = a ? *a : usual; pthread_attr_setstacksize(&own, 8 << 20); return real(t, &own, run, with);
}
