// One `errno` for C and Swift, and for each thread one of its own
int fails_in_c(void);
int seen_in_c(void);
void leave_in_c(int);
// How often two threads in C that never wait found another number than the one they had left
long lost_in_c(void);
// The same number as a variable of Swift's
__attribute__((swift_name("getter:left_in_c()"))) int get_left(void);
__attribute__((swift_name("setter:left_in_c(_:)"))) void set_left(int);
// Works for a while, in the program's own C
unsigned work(unsigned);
