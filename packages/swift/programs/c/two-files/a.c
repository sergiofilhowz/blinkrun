#include "s.h"
#include <stdlib.h>
struct state { int n; char pad[20]; };
state *first_new(int n) { state *s = calloc(1, sizeof *s); s->n = n; return s; }
int first_get(state *s) { struct state copy = *s; state other; other = copy; return other.n + (int)sizeof(state); }
int wide_size(void) { struct wide w = {.a = 1}; w.me = &w; return sizeof(struct wide) + w.me->a; }
