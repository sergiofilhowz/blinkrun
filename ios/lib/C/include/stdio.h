#pragma once
#include <_types.h>
#include <stdarg.h>
#define EOF (-1)
#define BUFSIZ 1024
#define FILENAME_MAX 1024
#define FOPEN_MAX 20
#define L_tmpnam 1024
#define L_ctermid 1024
#define TMP_MAX 308915776
#define SEEK_SET 0
#define SEEK_CUR 1
#define SEEK_END 2
#define SEEK_HOLE 3
#define SEEK_DATA 4
#define _IOFBF 0
#define _IOLBF 1
#define _IONBF 2
#ifndef P_tmpdir
#define P_tmpdir "/var/tmp/"
#endif

typedef struct __sFILE {
    int _file;
    // What was read and what isn't written yet: `_at` is the next byte, up to `_end`.
    unsigned char *_buffer, *_at, *_end;
    size_t _room;
    int _writes, _reads, _ended, _failed;
    // 0: written when the buffer is full, 1: with each line, 2: at once
    int _how;
    // A function writes in pieces: only its end counts for `_how`.
    int _held;
    // Its buffer is ours.
    int _own;
    // Memory that the program gets, with `open_memstream`
    char **_text;
    size_t *_size;
    struct __sFILE *_next;
} FILE;

typedef off_t fpos_t;
extern FILE *stdin;
extern FILE *stdout;
extern FILE *stderr;
#define stdin stdin
#define stdout stdout
#define stderr stderr

FILE *fopen(const char *, const char *);
FILE *freopen(const char *, const char *, FILE *);
FILE *fdopen(int, const char *);
FILE *tmpfile(void);
FILE *funopen(const void *, int (*)(void *, char *, int), int (*)(void *, const char *, int),
              fpos_t (*)(void *, fpos_t, int), int (*)(void *));
int fclose(FILE *);
int fflush(FILE *);
int fileno(FILE *);
int remove(const char *);
int rename(const char *, const char *);
#define RENAME_SECLUDE 0x00000001
#define RENAME_SWAP 0x00000002
#define RENAME_EXCL 0x00000004
int renamex_np(const char *, const char *, unsigned int);
int renameatx_np(int, const char *, int, const char *, unsigned int);
int renameat(int, const char *, int, const char *);
void setbuf(FILE *, char *);
int setvbuf(FILE *, char *, int, size_t);
int feof(FILE *);
int ferror(FILE *);
void clearerr(FILE *);
int fseek(FILE *, long, int);
long ftell(FILE *);
int fseeko(FILE *, off_t, int);
off_t ftello(FILE *);
void rewind(FILE *);
int fgetpos(FILE *, fpos_t *);
int fsetpos(FILE *, const fpos_t *);
size_t fread(void *, size_t, size_t, FILE *);
size_t fwrite(const void *, size_t, size_t, FILE *);
int fgetc(FILE *);
int getc(FILE *);
int getchar(void);
int ungetc(int, FILE *);
int fputc(int, FILE *);
int putc(int, FILE *);
int putchar(int);
char *fgets(char *, int, FILE *);
int fputs(const char *, FILE *);
int puts(const char *);
ssize_t getline(char **, size_t *, FILE *);
ssize_t getdelim(char **, size_t *, int, FILE *);
void perror(const char *);

int printf(const char *, ...) __attribute__((format(printf, 1, 2)));
int fprintf(FILE *, const char *, ...) __attribute__((format(printf, 2, 3)));
int sprintf(char *, const char *, ...) __attribute__((format(printf, 2, 3)));
int snprintf(char *, size_t, const char *, ...) __attribute__((format(printf, 3, 4)));
int dprintf(int, const char *, ...) __attribute__((format(printf, 2, 3)));
int asprintf(char **, const char *, ...) __attribute__((format(printf, 2, 3)));
int vprintf(const char *, va_list);
int vfprintf(FILE *, const char *, va_list);
int vsprintf(char *, const char *, va_list);
int vsnprintf(char *, size_t, const char *, va_list);
int vdprintf(int, const char *, va_list);
int vasprintf(char **, const char *, va_list);
int scanf(const char *, ...);
int fscanf(FILE *, const char *, ...);
int sscanf(const char *, const char *, ...);
int vsscanf(const char *, const char *, va_list);

FILE *popen(const char *, const char *);
int pclose(FILE *);
FILE *open_memstream(char **, size_t *);
FILE *fmemopen(void *, size_t, const char *);
void flockfile(FILE *);
void funlockfile(FILE *);
int getc_unlocked(FILE *);
int putc_unlocked(int, FILE *);
