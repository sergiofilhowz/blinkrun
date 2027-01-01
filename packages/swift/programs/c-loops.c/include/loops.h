#pragma once
#include <stdatomic.h>
#include <stdint.h>

void stop(int which);
int64_t spin_for(void);
int64_t spin_while(void);
int64_t spin_do(void);
int64_t spin_goto(void);
int64_t spin_by_table(void);
int64_t spin_down(int depth);
int64_t spin_comparing(void);
int64_t spin_copying(void);
int64_t spin_writing(void);
int64_t spin_calling(int (*more)(void *), void *what);
