// What the compiler gives to this library: see `packages/swift/src/cc/natives.kova`.
#pragma once
#include <_types.h>

long __native_system(long n, long a, long b, long c, long d, long e, long f, long unused);
// Standard output and errors: whoever runs the program may have more to write there.
long __native_write(long file, const void *from, long count);
_Noreturn void __native_exit(long code);
// Ends the program with a message, where it was, and a code
_Noreturn void __native_fail(const char *text, long code);
// The bits of the `double` (or `float`) that is nearest to a decimal number of `count` bytes
unsigned long __native_parse(const char *at, long count, long single);
// A number of two digits of 64 bits by one that is above `high`, and what is left
unsigned long __native_divide(
    unsigned long high, unsigned long low, unsigned long by, unsigned long *left);
unsigned long __native_math(long what, unsigned long a, unsigned long b, unsigned long c);

// How a language writes numbers: its point, what stands between thousands, and how many digits are between those
struct numbers { const char *names, *point, *by, *sizes; };
// That of the locale; while `__in_c` isn't 0, that of "C"
const struct numbers *__numbers(void);
extern _Thread_local int __in_c;

// One of the kernel's calls as C has them: -1, and why in `errno`
long __call(long n, long a, long b, long c, long d, long e, long f);
#define CALL0(n) __call(SYS_##n, 0, 0, 0, 0, 0, 0)
#define CALL1(n, a) __call(SYS_##n, (long)(a), 0, 0, 0, 0, 0)
#define CALL2(n, a, b) __call(SYS_##n, (long)(a), (long)(b), 0, 0, 0, 0)
#define CALL3(n, a, b, c) __call(SYS_##n, (long)(a), (long)(b), (long)(c), 0, 0, 0)
#define CALL4(n, a, b, c, d) __call(SYS_##n, (long)(a), (long)(b), (long)(c), (long)(d), 0, 0)
#define CALL5(n, a, b, c, d, e) \
    __call(SYS_##n, (long)(a), (long)(b), (long)(c), (long)(d), (long)(e), 0)
#define CALL6(n, a, b, c, d, e, f) \
    __call(SYS_##n, (long)(a), (long)(b), (long)(c), (long)(d), (long)(e), (long)(f))

// Which stack this is, by a number that is used again (0) and by one that isn't (1)
long __native_current(long which);
// What is done with stacks: one parks itself until it is woken; a time is one of `__native_time`, and
// 0 stands for none. A new one calls its first word with the second; its number that isn't used again
// comes back.
// What the program is given: `stack` is which list (0 its arguments, 1 its environment) and, 256 times, which text of it;
// `value` is where a place and its room are, and how long it is and one more comes back, or 0. A variable of the
// environment is set by `NAME=value`, and taken away by its name.
// A stack that watches a file, `stack`, for events of `poll`, `value`, is woken by them, and told what they were: 16 bits for
// each file, and then it watches none.
// How many nanoseconds of the processor the one with the number `stack`, which isn't used again, has worked
enum { NATIVE_PARK, NATIVE_WAKE, NATIVE_WAKE_AT, NATIVE_NEW, NATIVE_END, NATIVE_GIVEN, NATIVE_SET, NATIVE_WATCH, NATIVE_WATCHED, NATIVE_WORKED };
long __native_stack(long what, long stack, unsigned long value);
// Hashes, codes that prove a message, keys made of passwords and ciphers: see `digest.kova` and `cryptor.kova`.
long __native_digest(long kind, long what, void *state, const void *from, unsigned long count, void *out);
long __native_mac(long kind, long what, void *state, const void *from, unsigned long count, void *out);
long __native_derive(long kind, const void *password, unsigned long count, const void *salt, unsigned long salt_count, unsigned long rounds, void *out,
    unsigned long out_count);
long __native_cryptor(long what, void *at, unsigned long a, unsigned long b, unsigned long c, unsigned long d, unsigned long e, long unused);
// A time zone by its name, as a file of the tz database, if it isn't longer than there is room for: how long it is, or 0. `what` is 0.
unsigned long __native_zone(long what, const char *name, unsigned long count, void *to, unsigned long room);
// Where `errno` is, for C and for Swift
int *__native_errno(void);
// `CLOCK_MONOTONIC`, in nanoseconds
unsigned long __native_time(void);

// The text of a number of `errno`, or 0
const char *__error_text(int code);
// Writes everything that waits to be written.
void __flush_all(void);
void __ends_with_c(void);
// Memory of who runs this, where that isn't C by itself
void *__native_alloc(unsigned long size);
// Ends an object of Swift's that nobody has any more.
void __native_release(void *object);
void __native_free(void *at);
unsigned long __native_room(void *at);
// How much a block was asked for, or so; it is of `size` from now on.
unsigned long __native_size(void *at);
void __native_resize(void *at, unsigned long size);
// How many blocks of all are in use, of how many bytes, and how many bytes they are cut from
unsigned long __native_in_use(int what);
// What the program is called, and was called with
extern const char *__progname;
extern char **__arguments;
extern int __argument_count;
// In Swift, a text of what the program is given, and all of a list with a 0 after it: new memory
char *__given(long which, long i);
char **__all_given(long which, int *count);
