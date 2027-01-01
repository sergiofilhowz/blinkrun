// Variables of each thread, and variables that are called as what they are of
#ifndef EACH_H
#define EACH_H
extern _Thread_local unsigned long mine;
extern __thread int counted;
static inline unsigned long get_mine(void) { return mine; }
static inline void set_mine(unsigned long to) { mine = to; }
int count(void);
const char *name_of_thread(void);
void name_thread(const char *name);
int sum_of_table(void);
void change_table(int i, int to);
int visits(void);
int *own_place(void);
int spawn_and_ask(void);

struct shared { int turn; double rate; };
extern struct shared shared;
extern const struct limits { int most; int least; } limits;
struct point { int x, y; } extern point;
int turn_of_shared(void);
#endif
