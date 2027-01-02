#include "symbols.h"

// Names that no header says, but the program has
int tally = 41;
static int hidden = 7;
const char *const greeting = "hello from C";
int add_up(int a, int b) { return a + b + hidden - 7; }
int tally_now(void) { return tally; }
