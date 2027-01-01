#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

// What the app prints goes into the answer, with what Swift says when it stops: whoever drives an app from outside doesn't get it.
__attribute__((constructor)) static void ask_log(void) {
    const char *out = getenv("ASK_OUT"), *name = getenv("ASK_CASES");
    if (!out || !name) return;
    char to[2048];
    snprintf(to, sizeof to, "%s/" ASKED, out);
    mkdir(to, 0755);
    snprintf(to, sizeof to, "%s/" ASKED "/%.*s.log", out, (int)strcspn(name, ","), name);
    int f = open(to, O_WRONLY | O_CREAT | O_APPEND, 0644);
    if (f < 0) return;
    dup2(f, 1);
    dup2(f, 2);
    close(f);
    setvbuf(stdout, NULL, _IOLBF, 0);
}
