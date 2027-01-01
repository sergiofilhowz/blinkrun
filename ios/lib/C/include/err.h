#pragma once
#include <stdarg.h>
#include <sys/cdefs.h>
void err(int, const char *, ...) __dead2 __printflike(2, 3);
void verr(int, const char *, va_list) __dead2;
void errc(int, int, const char *, ...) __dead2 __printflike(3, 4);
void verrc(int, int, const char *, va_list) __dead2;
void errx(int, const char *, ...) __dead2 __printflike(2, 3);
void verrx(int, const char *, va_list) __dead2;
void warn(const char *, ...) __printflike(1, 2);
void vwarn(const char *, va_list);
void warnc(int, const char *, ...) __printflike(2, 3);
void vwarnc(int, const char *, va_list);
void warnx(const char *, ...) __printflike(1, 2);
void vwarnx(const char *, va_list);
void err_set_file(void *);
void err_set_exit(void (*)(int));
