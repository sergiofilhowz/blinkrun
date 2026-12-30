#include <math.h>
#include <stdio.h>
#include <time.h>

// Reads a file of at most `room` bytes; -1 when there is none.
static inline long jslib_read_file(const char *path, unsigned char *out, size_t room) {
    FILE *f = fopen(path, "rb");
    if (!f) {
        return -1;
    }
    size_t n = fread(out, 1, room, f);
    fclose(f);
    return (long)n;
}

// The C library's own, as V8 calls it.
static inline double jslib_pow(double x, double y) {
    return pow(x, y);
}

// For `cmd/run`: milliseconds since 1970, and a line for people.
static inline double jslib_clock(void) {
    struct timespec t;
    clock_gettime(CLOCK_REALTIME, &t);
    return (double)t.tv_sec * 1000.0 + (double)t.tv_nsec / 1e6;
}

static inline void jslib_say(const unsigned char *text, size_t length) {
    fwrite(text, 1, length, stdout);
    fputc('\n', stdout);
    fflush(stdout);
}
