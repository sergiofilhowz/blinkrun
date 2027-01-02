// The one thing `web` asks of the system by itself: what time it is. `Date` and `performance` need it in the middle of a script, where no
// `std::Io` can reach.
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static double blinkrun_clock_ahead;
static inline void blinkrun_set_clock_ahead(double by) { blinkrun_clock_ahead = by; }
static inline double blinkrun_clock_ms(void) {
    struct timespec now;
    clock_gettime(CLOCK_REALTIME, &now);
    return (double)now.tv_sec * 1000.0 + (double)(now.tv_nsec / 1000) / 1000.0 + blinkrun_clock_ahead;
}

// For the programs in `cmd/`, which play the server: a script that waits for a file waits in the middle of a turn, where no `std::Io`
// can reach either. `path` lies under the directory that `blinkrun_serve_from` named.
static inline void blinkrun_serve_from(const char *root) {
    setenv("BLINKRUN_SERVES", root, 1);
}

// Copies at most `size` bytes of a file; how long it is, or -1.
static inline int64_t blinkrun_served(const char *path, uint8_t *out, size_t size) {
    char place[4096];
    const char *root = getenv("BLINKRUN_SERVES");
    if (root == NULL || snprintf(place, sizeof place, "%s%s", root, path) >= (int)sizeof place) {
        return -1;
    }
    int file = open(place, O_RDONLY);
    struct stat about;
    if (file < 0) {
        return -1;
    }
    if (fstat(file, &about) != 0 || !S_ISREG(about.st_mode)) {
        close(file);
        return -1;
    }
    size_t done = 0;
    while (done < size) {
        ssize_t got = read(file, out + done, size - done);
        if (got <= 0) {
            break;
        }
        done += (size_t)got;
    }
    close(file);
    return about.st_size;
}
