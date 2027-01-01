#pragma once
#include <_types.h>
typedef __SIZE_TYPE__ size_t;
typedef __WCHAR_TYPE__ wchar_t;
#ifndef NULL
#define NULL ((void *)0)
#endif
#define EXIT_FAILURE 1
#define EXIT_SUCCESS 0
#define RAND_MAX 0x7fffffff
#define MB_CUR_MAX 4

typedef struct { int quot, rem; } div_t;
typedef struct { long quot, rem; } ldiv_t;
typedef struct { long long quot, rem; } lldiv_t;

int atoi(const char *);
long atol(const char *);
long long atoll(const char *);
double atof(const char *);
float strtof(const char *, char **);
double strtod(const char *, char **);
long double strtold(const char *, char **);
long strtol(const char *, char **, int);
unsigned long strtoul(const char *, char **, int);
long long strtoll(const char *, char **, int);
unsigned long long strtoull(const char *, char **, int);

int rand(void);
void srand(unsigned);
int rand_r(unsigned *);
long random(void);
void srandom(unsigned);
double drand48(void);
long lrand48(void);
long mrand48(void);
void srand48(long);
unsigned short *seed48(unsigned short[3]);
void lcong48(unsigned short[7]);
double erand48(unsigned short[3]);
long jrand48(unsigned short[3]);
long nrand48(unsigned short[3]);
char *initstate(unsigned, char *, size_t);
char *setstate(const char *);
void sranddev(void);
void srandomdev(void);
void arc4random_addrandom(unsigned char *, int);
void arc4random_stir(void);
unsigned arc4random(void);
unsigned arc4random_uniform(unsigned);
void arc4random_buf(void *, size_t);

void *malloc(size_t);
void *calloc(size_t, size_t);
void *realloc(void *, size_t);
void *reallocf(void *, size_t);
void free(void *);
void *aligned_alloc(size_t, size_t);
int posix_memalign(void **, size_t, size_t);
void *valloc(size_t);

_Noreturn void abort(void);
int atexit(void (*_Nonnull)(void));
_Noreturn void exit(int);
_Noreturn void _Exit(int);
_Noreturn void quick_exit(int);

char *getenv(const char *);
int setenv(const char *, const char *, int);
int unsetenv(const char *);
int putenv(char *);
int system(const char *);

void *bsearch(const void *, const void *, size_t, size_t, int (*_Nonnull)(const void *, const void *));
void qsort(void *, size_t, size_t, int (*_Nonnull)(const void *, const void *));
void qsort_r(void *, size_t, size_t, void *, int (*_Nonnull)(void *, const void *, const void *));
int heapsort(void *, size_t, size_t, int (*_Nonnull)(const void *, const void *));
int mergesort(void *, size_t, size_t, int (*_Nonnull)(const void *, const void *));
void psort(void *, size_t, size_t, int (*_Nonnull)(const void *, const void *));
int radixsort(const unsigned char **, int, const unsigned char *, unsigned);
int sradixsort(const unsigned char **, int, const unsigned char *, unsigned);

int abs(int);
long labs(long);
long long llabs(long long);
div_t div(int, int);
ldiv_t ldiv(long, long);
lldiv_t lldiv(long long, long long);

int mblen(const char *, size_t);
int mbtowc(wchar_t *, const char *, size_t);
int wctomb(char *, wchar_t);
size_t mbstowcs(wchar_t *, const char *, size_t);
size_t wcstombs(char *, const wchar_t *, size_t);

char *realpath(const char *, char *);
int mkstemp(char *);
int mkstemps(char *, int);
const char *getprogname(void);
void setprogname(const char *);
char *mkdtemp(char *);
#include <alloca.h>
long a64l(const char *);
char *l64a(long);
char *ecvt(double, int, int *, int *);
char *fcvt(double, int, int *, int *);
char *gcvt(double, int, char *);
extern char *suboptarg;
int getsubopt(char **, char *const *, char **);
long long strtonum(const char *, long long, long long, const char **);
long long strtoq(const char *, char **, int);
unsigned long long strtouq(const char *, char **, int);
int getloadavg(double[], int);
int at_quick_exit(void (*)(void));
char *mktemp(char *);
int posix_openpt(int);
int grantpt(int);
int unlockpt(int);
char *ptsname(int);
int ptsname_r(int, char *, size_t);
int daemon(int, int);
char *devname(dev_t, mode_t);
int rpmatch(const char *);
#include <sys/wait.h>
