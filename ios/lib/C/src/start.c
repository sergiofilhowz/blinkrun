// How a program begins and ends
#include "kernel.h"
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

// What Swift calls `errno` is the same.
#ifdef __IN_SWIFT
int *__error(void) { return __native_errno(); }
#else
static int error;
int *__error(void) { return &error; }
#endif
#ifndef __IN_SWIFT
char **environ;
#endif
// What the program was called with, for `crt_externs.h`
char **__arguments;
int __argument_count;
// Of `small.c`, which is read only for its functions
char *suboptarg, *optarg;
int optind = 1, opterr = 1, optopt, optreset;

int main(int argc, char **argv, char **envp);

// The first function that is called: `argv` is followed by 0, the environment and another 0.
#ifndef __IN_SWIFT
void __start(int argc, char **argv) {
    if (argc > 0) setprogname(argv[0]);
    environ = argv + argc + 1;
    __arguments = argv;
    __argument_count = argc;
    exit(main(argc, argv, environ));
}
#endif

long __call(long n, long a, long b, long c, long d, long e, long f) {
    long out = __native_system(n, a, b, c, d, e, f, 0);
    if ((unsigned long)out > -4096UL) {
        errno = __error_of(-out);
        return -1;
    }
    return out;
}

#ifdef __IN_SWIFT
char *__given(long which, long i) {
    struct { char *to; long room; } ask = {0, 0};
    ask.room = __native_stack(NATIVE_GIVEN, which | i << 8, (unsigned long)&ask);
    if (!ask.room || !(ask.to = malloc(ask.room))) return 0;
    __native_stack(NATIVE_GIVEN, which | i << 8, (unsigned long)&ask);
    return ask.to;
}
char **__all_given(long which, int *count) {
    int n = 0, room = 16;
    char **all = malloc(room * sizeof *all);
    while (all && (all[n] = __given(which, n)))
        if (++n == room) all = realloc(all, (room *= 2) * sizeof *all);
    if (count) *count = n;
    return all;
}
#endif

const char *__progname = "";
const char *getprogname(void) {
#ifdef __IN_SWIFT
    if (!*__progname) {
        char *path = __given(0, 0);
        if (path) setprogname(path);
    }
#endif
    return __progname;
}
void setprogname(const char *to) {
    const char *end = strrchr(to, '/');
    __progname = end ? end + 1 : to;
}

struct at_end {
    struct at_end *next;
    void (*call)(void);
};

static struct at_end *at_ends;

// Swift's `exit`, and the end of a program in Swift, go by C's when there is something to do here. `AT_END` in made.kova
// is where it looks.
void __ends_with_c(void) {
#ifdef __IN_SWIFT
    *(void (**)(int))((char *)__native_errno() + 16640) = exit;
#endif
}

int atexit(void (*call)(void)) {
    struct at_end *one = malloc(sizeof *one);
    if (!one) return -1;
    one->next = at_ends;
    one->call = call;
    at_ends = one;
    __ends_with_c();
    return 0;
}

void exit(int code) {
    while (at_ends) {
        struct at_end *one = at_ends;
        at_ends = one->next;
        one->call();
    }
    __flush_all();
    __native_exit(code);
}

void _exit(int code) { __native_exit(code); }
void _Exit(int code) { __native_exit(code); }
void quick_exit(int code) { __native_exit(code); }

void abort(void) {
    __flush_all();
    __native_fail("abort() was called", 134);
}

// ---- the environment ----

#ifdef __IN_SWIFT

// It is Swift's too, and whoever runs the program keeps it. What was given out stays as long as the variable does.
struct variable {
    struct variable *next;
    size_t name;
    char text[];
};
static struct variable *variables;

char *getenv(const char *name) {
    size_t n = strlen(name);
    char some[256];
    struct { char *to; long room; } ask = {some, sizeof some};
    for (long i = 0;; i++) {
        long size = __native_stack(NATIVE_GIVEN, 1 | i << 8, (unsigned long)&ask);
        if (!size) return 0;
        if (n + 1 < sizeof some ? strncmp(some, name, n) || some[n] != '=' : 1) continue;
        char *text = size > (long)sizeof some ? __given(1, i) : some;
        struct variable *v = variables;
        while (v && (v->name != n || strcmp(v->text, text))) v = v->next;
        if (!v && (v = malloc(sizeof *v + size))) {
            v->next = variables;
            v->name = n;
            strcpy(v->text, text);
            variables = v;
        }
        if (text != some) free(text);
        return v ? v->text + n + 1 : 0;
    }
}
static int set_variable(const char *text) {
    __native_stack(NATIVE_SET, (long)text, 0);
    return 0;
}
int putenv(char *text) { return set_variable(text); }

#else

// Whether the list is ours, so that it can grow
static char **own_list;

static char **variable(const char *name, size_t n) {
    for (char **at = environ; at && *at; at++) {
        if (!strncmp(*at, name, n) && (*at)[n] == '=') return at;
    }
    return 0;
}

char *getenv(const char *name) {
    size_t n = strlen(name);
    char **at = variable(name, n);
    return at ? *at + n + 1 : 0;
}

int putenv(char *text) {
    size_t n = strcspn(text, "=");
    if (!text[n]) return unsetenv(text);
    char **at = variable(text, n);
    if (at) {
        *at = text;
        return 0;
    }
    size_t count = 0;
    while (environ && environ[count]) count++;
    char **list = malloc((count + 2) * sizeof *list);
    if (!list) return -1;
    if (count) memcpy(list, environ, count * sizeof *list);
    list[count] = text;
    list[count + 1] = 0;
    free(own_list);
    own_list = environ = list;
    return 0;
}

#endif

int setenv(const char *name, const char *value, int over) {
    size_t n = name ? strlen(name) : 0;
    if (!n || strchr(name, '=')) {
        errno = EINVAL;
        return -1;
    }
    if (!over && getenv(name)) return 0;
    char *text = malloc(n + strlen(value) + 2);
    if (!text) return -1;
    memcpy(text, name, n);
    text[n] = '=';
    strcpy(text + n + 1, value);
#ifdef __IN_SWIFT
    set_variable(text);
    free(text);
    return 0;
#else
    return putenv(text);
#endif
}

int unsetenv(const char *name) {
    size_t n = strlen(name);
    if (!n || strchr(name, '=')) {
        errno = EINVAL;
        return -1;
    }
#ifdef __IN_SWIFT
    return set_variable(name);
#else
    char **at;
    while ((at = variable(name, n))) {
        for (; *at; at++) at[0] = at[1];
    }
    return 0;
#endif
}

void __assert_fail(const char *what, const char *file, unsigned line, const char *in) {
    __flush_all();
    const char *name = strrchr(file, '/');
    fprintf(stderr, "Assertion failed: (%s), function %s, file %s, line %u.\n", what, in, name ? name + 1 : file, line);
    __native_fail("an assertion failed", 134);
}
