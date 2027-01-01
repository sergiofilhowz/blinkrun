#ifndef GUARDED
#define GUARDED 1
static int times_read = 1;
#else
enum { read_again = 1 };
#endif
