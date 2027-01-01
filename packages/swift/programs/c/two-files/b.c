#define WIDE 1
#include <string.h>
#include "s.h"
#include <stdlib.h>
#include <stdio.h>
struct state { double d; long n; };
struct state *second_new(int n) { struct state *s = malloc(sizeof(struct state)); s->n = n; s->d = 0.5; return s; }
int second_get(state *s) { state c = *s; return (int)(c.d * 2) + s->n + (int)sizeof(*s) + (int)sizeof(state); }
int main(void) {
  struct pair p = {0}, q = {.next = &p, .in = {1, 2}, .k = TWO};
  q.of = first_new(5); p.in = q.in; *q.next = p;
  printf("%d %d %d %d\n", first_get(q.of), q.next->in.b, q.k, (int)sizeof(struct wide));
  q.of = second_new(7);
  printf("%d %ld %d\n", second_get(q.of), q.of->n, wide_size());
}
