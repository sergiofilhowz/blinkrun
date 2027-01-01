#ifndef S_H
#define S_H
#include <stddef.h>
typedef struct state state;
struct pair { struct pair *next; state *of; struct { int a, b; } in; enum { ONE = 1, TWO } k; };
state *first_new(int n); int first_get(state *s);
struct state *second_new(int n); int second_get(struct state *s);
#ifdef WIDE
struct wide { long a; };
#else
struct wide { int a; struct wide *me; };
#endif
int wide_size(void);
#endif
