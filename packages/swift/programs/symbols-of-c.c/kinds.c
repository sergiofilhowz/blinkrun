#include "kinds.h"
/* Known to who looks for it by name, and in no header */
unsigned short KIND_TABLE = 7, KIND_LATER;
static int count = 3;
void kinds_register(void) { KIND_LATER = (unsigned short)(KIND_TABLE + count); }
int kinds_count(void) { return count; }
int kinds_twice(int n) { return 2 * n; }
