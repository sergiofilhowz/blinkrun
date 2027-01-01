#pragma once
#include <ctype.h>
#include <locale.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <wchar.h>
// The numbers, letters and dates of a language that is given: "C" is the one there is.
#define LC_GLOBAL_LOCALE ((locale_t)-1)
#define LC_C_LOCALE ((locale_t)0)
locale_t newlocale(int, const char *, locale_t);
locale_t duplocale(locale_t);
int freelocale(locale_t);
locale_t uselocale(locale_t);
const char *querylocale(int, locale_t);
struct lconv *localeconv_l(locale_t);
double strtod_l(const char *, char **, locale_t);
float strtof_l(const char *, char **, locale_t);
long double strtold_l(const char *, char **, locale_t);
long strtol_l(const char *, char **, int, locale_t);
long long strtoll_l(const char *, char **, int, locale_t);
unsigned long strtoul_l(const char *, char **, int, locale_t);
unsigned long long strtoull_l(const char *, char **, int, locale_t);
double atof_l(const char *, locale_t);
int atoi_l(const char *, locale_t);
long atol_l(const char *, locale_t);
int printf_l(locale_t, const char *, ...);
int fprintf_l(FILE *, locale_t, const char *, ...);
int sprintf_l(char *, locale_t, const char *, ...);
int snprintf_l(char *, size_t, locale_t, const char *, ...);
int asprintf_l(char **, locale_t, const char *, ...);
int vprintf_l(locale_t, const char *, va_list);
int vfprintf_l(FILE *, locale_t, const char *, va_list);
int vsprintf_l(char *, locale_t, const char *, va_list);
int vsnprintf_l(char *, size_t, locale_t, const char *, va_list);
int vasprintf_l(char **, locale_t, const char *, va_list);
int sscanf_l(const char *, locale_t, const char *, ...);
int vsscanf_l(const char *, locale_t, const char *, va_list);
int strcoll_l(const char *, const char *, locale_t);
size_t strxfrm_l(char *, const char *, size_t, locale_t);
int strcasecmp_l(const char *, const char *, locale_t);
int strncasecmp_l(const char *, const char *, size_t, locale_t);
char *strcasestr_l(const char *, const char *, locale_t);
size_t strftime_l(char *, size_t, const char *, const struct tm *, locale_t);
char *strptime_l(const char *, const char *, struct tm *, locale_t);
int isalnum_l(int, locale_t);
int isalpha_l(int, locale_t);
int isblank_l(int, locale_t);
int iscntrl_l(int, locale_t);
int isdigit_l(int, locale_t);
int isgraph_l(int, locale_t);
int islower_l(int, locale_t);
int isprint_l(int, locale_t);
int ispunct_l(int, locale_t);
int isspace_l(int, locale_t);
int isupper_l(int, locale_t);
int isxdigit_l(int, locale_t);
int tolower_l(int, locale_t);
int toupper_l(int, locale_t);
size_t mbstowcs_l(wchar_t *, const char *, size_t, locale_t);
size_t wcstombs_l(char *, const wchar_t *, size_t, locale_t);
int mbtowc_l(wchar_t *, const char *, size_t, locale_t);
int wctomb_l(char *, wchar_t, locale_t);
