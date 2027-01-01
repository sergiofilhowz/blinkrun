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
char **environ;

int main(int argc, char **argv, char **envp);

// The first function that is called: `argv` is followed by 0, the environment and another 0.
void __start(int argc, char **argv) {
    if (argc > 0) setprogname(argv[0]);
    environ = argv + argc + 1;
    exit(main(argc, argv, environ));
}

long __call(long n, long a, long b, long c, long d, long e, long f) {
    long out = __native_system(n, a, b, c, d, e, f, 0);
    if ((unsigned long)out > -4096UL) {
        errno = __error_of(-out);
        return -1;
    }
    return out;
}

static const char *name = "";
const char *getprogname(void) { return name; }
void setprogname(const char *to) {
    const char *end = strrchr(to, '/');
    name = end ? end + 1 : to;
}

struct at_end {
    struct at_end *next;
    void (*call)(void);
};

static struct at_end *at_ends;

int atexit(void (*call)(void)) {
    struct at_end *one = malloc(sizeof *one);
    if (!one) return -1;
    one->next = at_ends;
    one->call = call;
    at_ends = one;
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

int setenv(const char *name, const char *value, int over) {
    size_t n = name ? strlen(name) : 0;
    if (!n || strchr(name, '=')) {
        errno = EINVAL;
        return -1;
    }
    if (!over && variable(name, n)) return 0;
    char *text = malloc(n + strlen(value) + 2);
    if (!text) return -1;
    memcpy(text, name, n);
    text[n] = '=';
    strcpy(text + n + 1, value);
    return putenv(text);
}

int unsetenv(const char *name) {
    size_t n = strlen(name);
    if (!n || strchr(name, '=')) {
        errno = EINVAL;
        return -1;
    }
    char **at;
    while ((at = variable(name, n))) {
        for (; *at; at++) at[0] = at[1];
    }
    return 0;
}

void __assert_fail(const char *what, const char *file, unsigned line, const char *in) {
    __flush_all();
    fprintf(stderr, "%s:%u: %s: Assertion `%s' failed.\n", file, line, in, what);
    __native_fail("an assertion failed", 134);
}
