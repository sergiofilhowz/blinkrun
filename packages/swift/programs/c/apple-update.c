#include <stdio.h>
#include <sys/stat.h>
#include <unistd.h>
#include <stdlib.h>
static void show(const char *p) { FILE *f = fopen(p, "r"); int c; printf("<"); while ((c = getc(f)) != EOF) putchar(c == '\n' ? '/' : c); printf(">\n"); fclose(f); }
int main(void) {
    char path[300]; snprintf(path, 300, "%s/u-%d", getenv("TMPDIR") ? getenv("TMPDIR") : "/tmp", getpid());
    FILE *f = fopen(path, "w"); fputs("one\ntwo\nthree\n4", f); fclose(f);
    f = fopen(path, "r+");
    char line[64];
    while (fgets(line, 64, f)) ;
    show(path);
    printf("%d", fseek(f, 4, SEEK_SET)); printf(" %d", getc(f)); printf(" %d", ungetc(33, f)); printf(" %d\n", getc(f));
    show(path);
    rewind(f);
    show(path);
    printf("%s", fgets(line, 64, f));
    fclose(f);
    show(path);
    // Writing after reading, at the place where it was
    f = fopen(path, "r+"); printf("%d %d\n", getc(f), getc(f)); fseek(f, 0, SEEK_CUR); fputs("XY", f); fflush(f); show(path); printf("%d\n", getc(f)); fclose(f); show(path);
    f = fopen(path, "r+"); ungetc('Q', f); printf("%d %ld\n", getc(f), ftell(f)); fclose(f); show(path);
    f = fopen(path, "r+"); getc(f); ungetc('Q', f); ungetc('R', f); printf("%ld %d %d %d\n", ftell(f), getc(f), getc(f), getc(f)); fclose(f); show(path);
    f = fopen(path, "a+"); fseek(f, 0, SEEK_SET); printf("%d\n", getc(f)); fseek(f, 0, SEEK_CUR); fputs("end", f); fclose(f); show(path);
    f = fopen(path, "w+"); fputs("abcdef", f); rewind(f); printf("%d %ld\n", getc(f), ftell(f)); fseek(f, 0, SEEK_CUR); putc('Z', f); rewind(f); printf("%s\n", fgets(line, 64, f)); fclose(f);
    unlink(path);
}
