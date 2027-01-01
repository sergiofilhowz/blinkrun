// One `errno` for C and Swift, and for each thread one of its own
int fails_in_c(void);
int seen_in_c(void);
void leave_in_c(int);
// How often two threads in C that never wait found another number than the one they had left
long lost_in_c(void);
// Works for a while, in the program's own C
unsigned work(unsigned);
