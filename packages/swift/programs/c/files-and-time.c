// Files, folders, and what day it was.
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

int main(void) {
    FILE *f = tmpfile();
    for (int i = 0; i < 2000; i++) fprintf(f, "line %d\n", i);
    printf("%ld\n", ftell(f));
    rewind(f);
    char line[64];
    int count = 0, sum = 0, n;
    while (fgets(line, sizeof line, f)) count++, sum += sscanf(line, "line %d", &n) == 1 ? n : 0;
    printf("%d %d %d\n", count, sum, feof(f) != 0);
    fseek(f, -5, SEEK_END);
    printf("%d ", fgetc(f)), ungetc('#', f), printf("%c ", getc(f));
    printf("%zu %d\n", fread(line, 1, sizeof line, f), ferror(f));
    fclose(f);
    printf("%d ", fopen("/nowhere/at all", "r") == NULL), printf("%s\n", strerror(errno));
    char path[] = "/tmp/blinkrun-c-XXXXXX";
    int file = mkstemp(path);
    struct stat is;
    printf("%zd ", write(file, "0123456789", 10)), printf("%d ", fstat(file, &is)), printf("%ld\n", (long)is.st_size);
    lseek(file, 3, SEEK_SET);
    printf("%zd ", read(file, line, 4)), printf("%.4s %d\n", line, S_ISREG(is.st_mode) != 0);
    close(file);
    printf("%d ", unlink(path)), printf("%d %d\n", access(path, F_OK), open(path, O_RDONLY));
    time_t t = 1709210096;
    struct tm at;
    gmtime_r(&t, &at);
    strftime(line, sizeof line, "%Y-%m-%d %H:%M:%S %a %b %j %p %y %U", &at);
    printf("%s %ld\n", line, (long)timegm(&at));
    at = (struct tm){ .tm_year = 99, .tm_mon = 13, .tm_mday = -5 };
    printf("%ld ", (long)timegm(&at)), printf("%d %d\n", at.tm_mon, at.tm_wday);
    printf("%d %s\n", time(NULL) > 1700000000, getenv("NOBODY_SETS_THIS") ? "set" : "not set");
    setenv("SET", "here", 1);
    puts(getenv("SET"));
    fprintf(stderr, "this isn't compared\n");
    fflush(stdout);
    _exit(5);
}
