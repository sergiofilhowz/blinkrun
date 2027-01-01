#include <stddef.h>
#include <sys/types.h>

// Each returns what the call gave, or -errno.
long c_read(int file, void *to, size_t n);
long c_write(int file, const void *from, size_t n);
long c_receive(int file, void *to, size_t n, int all);
int c_poll(int file, int events, int time);
int c_select(int file, int millis);
int c_listen(unsigned short *port);
int c_accept(int s);
int c_connect(unsigned short port);
int c_patience(int s, int millis);
int c_blocks(int file);
int c_dont_block(int file);
int c_pipe(int ends[2]);
int c_pair(int ends[2]);
int c_dup(int file);
int c_close(int file);
int c_lock(const char *path, int wait);
long c_send_parts(int s, char *bytes, size_t n);
