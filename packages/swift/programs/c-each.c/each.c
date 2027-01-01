#include "each.h"
#include <pthread.h>
#include <string.h>
_Thread_local unsigned long mine;
__thread int counted = 40;
static _Thread_local char name[32] = "nobody";
static _Thread_local struct { int all[4]; const char *what; } table = {{1, 2, 3, 4}, "table"};
int count(void) { return ++counted; }
const char *name_of_thread(void) { return name; }
void name_thread(const char *to) { strncpy(name, to, sizeof name - 1); }
int sum_of_table(void) { int s = (int)strlen(table.what); for (int i = 0; i < 4; i++) s += table.all[i]; return s; }
void change_table(int i, int to) { table.all[i] = to; }
int visits(void) { static _Thread_local int n = 7; n += 1; return n; }
int *own_place(void) { return &counted; }
static void *run(void *p) { count(); count(); *(int *)p = count() * 1000 + visits(); return 0; }
int spawn_and_ask(void) { pthread_t t; int out = 0; pthread_create(&t, 0, run, &out); pthread_join(t, 0); return out; }

struct shared shared = {3, 0.5};
const struct limits limits = {90, -90};
struct point point = {1, 2};
int turn_of_shared(void) { return shared.turn * 10 + point.x; }
