int mach_calls(void);
#include <os/lock.h>
// Waits for a lock that Swift has, and has one that Swift waits for
int take(os_unfair_lock_t, int *);
const char *variable(const char *);
void set(const char *, const char *);
int listed(const char *);
int arguments(void);
