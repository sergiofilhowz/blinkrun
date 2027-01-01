#pragma once
#include <stddef.h>
typedef unsigned int wctype_t;
typedef int wctrans_t;
int iswalpha(wint_t);
int iswdigit(wint_t);
int iswspace(wint_t);
wint_t towlower(wint_t);
wint_t towupper(wint_t);
