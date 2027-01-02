// Files with a buffer
#include "file.h"
#include <errno.h>
#include <fcntl.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#ifdef __IN_SWIFT
int __output_is_shared = 1;
// They are Swift's too, which has filled them in. Files that C opens hang on the first.
extern FILE __streams[3];
_Static_assert(sizeof(FILE) == 96, "as in __C/Streams.swift and run.kova");
#define in_file __streams[0]
#define out_file __streams[1]
#define error_file __streams[2]
#define files __streams[0]._next
#else
int __output_is_shared;
static FILE in_file = {._file = 0, ._reads = 1};
static FILE out_file = {._file = 1, ._writes = 1, ._how = -1, ._next = &in_file};
static FILE error_file = {._file = 2, ._writes = 1, ._how = 2, ._next = &out_file};
static FILE *files = &error_file;
#endif
FILE *stdin = &in_file;
FILE *stdout = &out_file;
FILE *stderr = &error_file;

static int ready(FILE *f) {
    if (f->_buffer) return 1;
    if (!f->_room) f->_room = BUFSIZ;
    f->_buffer = malloc(f->_room);
    f->_own = 1;
    f->_at = f->_end = f->_buffer;
    if (f->_how == -1) f->_how = isatty(f->_file);
    return f->_buffer != 0;
}

// A file of `funopen`: its bytes are where functions of the program put them.
#define BY_FUNCTIONS -2
struct told {
    FILE f;
    void *cookie;
    int (*get)(void *, char *, int);
    int (*put)(void *, const char *, int);
    fpos_t (*seek)(void *, fpos_t, int);
    int (*close)(void *);
};

static struct told *told(FILE *f) { return f->_file == BY_FUNCTIONS ? (struct told *)f : 0; }

static off_t seek_in(FILE *f, off_t to, int from) {
    struct told *t = told(f);
    if (!t) return lseek(f->_file, to, from);
    if (t->seek) return t->seek(t->cookie, to, from);
    errno = ESPIPE;
    return -1;
}

static long read_some(FILE *f) {
    struct told *t = told(f);
    return t ? t->get(t->cookie, (char *)f->_buffer, f->_room) : read(f->_file, f->_buffer, f->_room);
}

static long write_some(FILE *f, const unsigned char *s, size_t n) {
    struct told *t = told(f);
    if (t) return t->put(t->cookie, (const char *)s, n);
    return f->_file == 1 || f->_file == 2 ? __native_write(f->_file, s, n) : write(f->_file, s, n);
}

static int write_all(FILE *f, const unsigned char *s, size_t n) {
    while (n) {
        long k = write_some(f, s, n);
        if (k < 0) {
            f->_failed = 1;
            return EOF;
        }
        s += k;
        n -= k;
    }
    return 0;
}

// Of a file that writes, `at` is where the next byte goes.
static int empty(FILE *f) {
    if (f->_text) {
        *f->_at = 0;
        *f->_text = (char *)f->_buffer;
        *f->_size = f->_at - f->_buffer;
        return 0;
    }
    size_t n = f->_at - f->_buffer;
    f->_at = f->_buffer;
    return n ? write_all(f, f->_buffer, n) : 0;
}

int fflush(FILE *f) {
    if (!f) {
        __flush_all();
        return 0;
    }
    if (!f->_buffer) return 0;
    // One that is read and written holds what was read while there is an end to it.
    if (f->_end == f->_buffer) return f->_writes ? empty(f) : 0;
    // What was read ahead is given back.
    if (f->_at < f->_end) seek_in(f, f->_at - f->_end, SEEK_CUR);
    f->_at = f->_end = f->_buffer;
    return 0;
}

void __flush_all(void) {
    for (FILE *f = files; f; f = f->_next) {
        if (f->_writes && f->_buffer && f->_end == f->_buffer) empty(f);
    }
}

void __file_hold(FILE *f) { f->_held++; }

static void settle(FILE *f) {
    if (f->_held || !f->_buffer) return;
    if (f->_how == 2 || (f == stdout && __output_is_shared)) {
        empty(f);
    } else if (f->_how == 1) {
        unsigned char *last = memrchr(f->_buffer, '\n', f->_at - f->_buffer);
        if (!last) return;
        size_t rest = f->_at - ++last;
        f->_at = last;
        empty(f);
        memmove(f->_buffer, last, rest);
        f->_at = f->_buffer + rest;
    }
}

void __file_let(FILE *f) {
    f->_held--;
    if (f->_how || __output_is_shared) settle(f);
}

static int grow(FILE *f, size_t n) {
    size_t had = f->_at - f->_buffer;
    size_t room = f->_room;
    while (room < had + n + 1) room *= 2;
    unsigned char *to = realloc(f->_buffer, room);
    if (!to) return 0;
    f->_buffer = to;
    f->_at = to + had;
    f->_room = room;
    return 1;
}

size_t fwrite(const void *from, size_t size, size_t count, FILE *f) {
    size_t n = size * count;
    if (!n) return 0;
    if (!f->_writes || !ready(f)) {
        errno = EBADF;
        f->_failed = 1;
        return 0;
    }
    // A file that is read too: what was read ahead is given back.
    if (f->_reads && f->_end > f->_at) seek_in(f, f->_at - f->_end, SEEK_CUR);
    if (f->_reads && f->_end != f->_buffer) f->_at = f->_end = f->_buffer;
    if (f->_text) {
        if (f->_room - (f->_at - f->_buffer) <= n && !grow(f, n)) return 0;
    } else if (f->_room - (f->_at - f->_buffer) < n) {
        if (empty(f)) return 0;
        if (n >= f->_room) return write_all(f, from, n) ? 0 : count;
    }
    memcpy(f->_at, from, n);
    f->_at += n;
    if (f->_how || __output_is_shared) settle(f);
    return f->_failed ? 0 : count;
}

int fputc(int c, FILE *f) {
    if (f->_buffer && !f->_how && !f->_reads && !f->_text && !__output_is_shared &&
        f->_at < f->_buffer + f->_room) {
        *f->_at++ = (unsigned char)c;
        return (unsigned char)c;
    }
    unsigned char b = (unsigned char)c;
    return fwrite(&b, 1, 1, f) ? b : EOF;
}

int putc(int c, FILE *f) { return fputc(c, f); }
int putc_unlocked(int c, FILE *f) { return fputc(c, f); }
int putchar(int c) { return fputc(c, stdout); }
int fputs(const char *s, FILE *f) {
    size_t n = strlen(s);
    return fwrite(s, 1, n, f) == n ? 1 : EOF;
}

int puts(const char *s) {
    __file_hold(stdout);
    int n = fputs(s, stdout);
    fputc('\n', stdout);
    __file_let(stdout);
    return n;
}

void perror(const char *s) {
    if (s && *s) fprintf(stderr, "%s: ", s);
    fprintf(stderr, "%s\n", strerror(errno));
}

// ---- reading ----

static int more(FILE *f) {
    if (!f->_reads || !ready(f)) {
        errno = EBADF;
        f->_failed = 1;
        return 0;
    }
    if (f == stdin && stdout->_how == 1) fflush(stdout);
    if (f->_writes && f->_at > f->_buffer && f->_end == f->_buffer) empty(f);
    long n = read_some(f);
    f->_at = f->_end = f->_buffer;
    if (n <= 0) {
        if (n) f->_failed = 1;
        else f->_ended = 1;
        return 0;
    }
    f->_end += n;
    return 1;
}

int fgetc(FILE *f) {
    if (f->_at >= f->_end && !more(f)) return EOF;
    return *f->_at++;
}

int getc(FILE *f) { return fgetc(f); }
int getc_unlocked(FILE *f) { return fgetc(f); }
int getchar(void) { return fgetc(stdin); }

int ungetc(int c, FILE *f) {
    if (c == EOF || !ready(f)) return EOF;
    if (f->_at == f->_buffer) {
        size_t n = f->_end - f->_at;
        if (n >= f->_room) return EOF;
        memmove(f->_buffer + 1, f->_buffer, n);
        f->_at++;
        f->_end++;
    }
    *--f->_at = (unsigned char)c;
    f->_ended = 0;
    return (unsigned char)c;
}

size_t fread(void *to, size_t size, size_t count, FILE *f) {
    size_t n = size * count, had = 0;
    if (!n) return 0;
    while (had < n) {
        if (f->_at >= f->_end && !more(f)) break;
        size_t some = f->_end - f->_at;
        if (some > n - had) some = n - had;
        memcpy((char *)to + had, f->_at, some);
        f->_at += some;
        had += some;
    }
    return had / size;
}

char *fgets(char *to, int room, FILE *f) {
    int n = 0;
    while (n < room - 1) {
        int c = fgetc(f);
        if (c == EOF) break;
        to[n++] = (char)c;
        if (c == '\n') break;
    }
    if (!n || f->_failed) return 0;
    to[n] = 0;
    return to;
}

ssize_t getdelim(char **to, size_t *room, int until, FILE *f) {
    size_t n = 0;
    for (;;) {
        int c = fgetc(f);
        if (c == EOF) break;
        if (!*to || n + 2 > *room) {
            size_t want = *to && *room >= 60 ? *room * 2 : 120;
            char *larger = realloc(*to, want);
            if (!larger) return -1;
            *to = larger;
            *room = want;
        }
        (*to)[n++] = (char)c;
        if (c == until) break;
    }
    if (!n) return -1;
    (*to)[n] = 0;
    return n;
}

ssize_t getline(char **to, size_t *room, FILE *f) { return getdelim(to, room, '\n', f); }

// ---- opening ----

static FILE *add(int file, int reads, int writes) {
    FILE *f = calloc(1, file == BY_FUNCTIONS ? sizeof(struct told) : sizeof *f);
    if (!f) return 0;
    f->_file = file;
    f->_reads = reads;
    f->_writes = writes;
    f->_next = files;
    files = f;
    if (writes) __ends_with_c();
    return f;
}

static int flags_of(const char *how, int *reads, int *writes) {
    int plus = strchr(how, '+') != 0, flags;
    *reads = *how == 'r' || plus;
    *writes = *how != 'r' || plus;
    flags = plus ? O_RDWR : *how == 'r' ? O_RDONLY : O_WRONLY;
    if (*how == 'w') flags |= O_CREAT | O_TRUNC;
    if (*how == 'a') flags |= O_CREAT | O_APPEND;
    if (strchr(how, 'x')) flags |= O_EXCL;
    if (strchr(how, 'e')) flags |= O_CLOEXEC;
    return flags;
}

FILE *fopen(const char *path, const char *how) {
    int reads, writes;
    int file = open(path, flags_of(how, &reads, &writes), 0666);
    return file < 0 ? 0 : add(file, reads, writes);
}

FILE *fdopen(int file, const char *how) {
    int reads, writes;
    flags_of(how, &reads, &writes);
    return add(file, reads, writes);
}

FILE *freopen(const char *path, const char *how, FILE *f) {
    int reads, writes;
    fflush(f);
    int file = open(path, flags_of(how, &reads, &writes), 0666);
    if (file < 0) return 0;
    if (f->_file != file) {
        dup2(file, f->_file);
        close(file);
    }
    f->_reads = reads;
    f->_writes = writes;
    f->_ended = f->_failed = 0;
    return f;
}

FILE *tmpfile(void) {
    char path[] = "/tmp/file-XXXXXX";
    int file = mkstemp(path);
    if (file < 0) return 0;
    unlink(path);
    return add(file, 1, 1);
}

FILE *open_memstream(char **text, size_t *size) {
    FILE *f = add(-1, 0, 1);
    if (!f || !ready(f)) return 0;
    f->_text = text;
    f->_size = size;
    f->_own = 0;
    empty(f);
    return f;
}

FILE *funopen(const void *cookie, int (*get)(void *, char *, int), int (*put)(void *, const char *, int),
              fpos_t (*seek)(void *, fpos_t, int), int (*close)(void *)) {
    if (!get && !put) {
        errno = EINVAL;
        return 0;
    }
    struct told *t = (struct told *)add(BY_FUNCTIONS, get != 0, put != 0);
    if (!t) return 0;
    t->cookie = (void *)cookie;
    t->get = get;
    t->put = put;
    t->seek = seek;
    t->close = close;
    return &t->f;
}

int fclose(FILE *f) {
    int out = fflush(f);
    for (FILE **at = &files; *at; at = &(*at)->_next) {
        if (*at == f) {
            *at = f->_next;
            break;
        }
    }
    struct told *t = told(f);
    if (t ? t->close && t->close(t->cookie) : f->_file >= 0 && close(f->_file)) out = EOF;
    if (f->_own) free(f->_buffer);
    if (f != &in_file && f != &out_file && f != &error_file) free(f);
    return out;
}

int fileno(FILE *f) { return f->_file < 0 ? -1 : f->_file; }
int feof(FILE *f) { return f->_ended; }
int ferror(FILE *f) { return f->_failed; }
void clearerr(FILE *f) { f->_ended = f->_failed = 0; }
void flockfile(FILE *f) {}
void funlockfile(FILE *f) {}

int setvbuf(FILE *f, char *to, int how, size_t room) {
    if (f->_buffer) fflush(f);
    if (to && room) {
        if (f->_own) free(f->_buffer);
        f->_buffer = f->_at = f->_end = (unsigned char *)to;
        f->_room = room;
        f->_own = 0;
    }
    f->_how = how;
    return 0;
}

void setbuf(FILE *f, char *to) { setvbuf(f, to, to ? _IOFBF : _IONBF, BUFSIZ); }

int fseeko(FILE *f, off_t to, int from) {
    if (f->_buffer) fflush(f);
    if (seek_in(f, to, from) < 0) return -1;
    f->_ended = 0;
    return 0;
}

off_t ftello(FILE *f) {
    if (f->_text) return f->_at - f->_buffer;
    off_t at = seek_in(f, 0, SEEK_CUR);
    if (at < 0 || !f->_buffer) return at;
    if (f->_end > f->_buffer) return at - (f->_end - f->_at);
    return at + (f->_at - f->_buffer);
}

int fseek(FILE *f, long to, int from) { return fseeko(f, to, from); }
long ftell(FILE *f) { return ftello(f); }
void rewind(FILE *f) {
    fseeko(f, 0, SEEK_SET);
    clearerr(f);
}
int fgetpos(FILE *f, fpos_t *to) { return (*to = ftello(f)) < 0 ? -1 : 0; }
int fsetpos(FILE *f, const fpos_t *to) { return fseeko(f, *to, SEEK_SET); }

int remove(const char *path) {
    if (!unlink(path)) return 0;
    return errno == EISDIR || errno == EPERM ? rmdir(path) : -1;
}

// ---- scanning ----

struct in {
    const char *text;
    FILE *file;
    long count;
};

static int peek(struct in *i) {
    if (i->text) return *i->text ? (unsigned char)*i->text : EOF;
    int c = fgetc(i->file);
    if (c != EOF) ungetc(c, i->file);
    return c;
}

static int take(struct in *i) {
    int c = peek(i);
    if (c == EOF) return EOF;
    i->count++;
    if (i->text) i->text++;
    else fgetc(i->file);
    return c;
}

static int blank(int c) { return c == ' ' || (unsigned)c - '\t' < 5; }

static void store(void *to, long x, int size) {
    if (size == 8) *(long *)to = x;
    else if (size == 4) *(int *)to = (int)x;
    else if (size == 2) *(short *)to = (short)x;
    else *(signed char *)to = (signed char)x;
}

static int scan(struct in *i, const char *f, va_list to) {
    int done = 0;
    for (; *f; f++) {
        if (blank((unsigned char)*f)) {
            while (blank(peek(i))) take(i);
            continue;
        }
        if (*f != '%') {
            if (peek(i) != (unsigned char)*f) return peek(i) == EOF && !done ? EOF : done;
            take(i);
            continue;
        }
        f++;
        int quiet = *f == '*', size = 4;
        if (quiet) f++;
        long width = 0;
        while (*f >= '0' && *f <= '9') width = width * 10 + *f++ - '0';
        for (;; f++) {
            if (*f == 'h') size = size == 4 ? 2 : 1;
            else if (*f == 'l' || *f == 'z' || *f == 'j' || *f == 't' || *f == 'L') size = 8;
            else break;
        }
        char kind = *f;
        if (kind != 'c' && kind != '[' && kind != 'n' && kind != '%') {
            while (blank(peek(i))) take(i);
        }
        if (kind == 'n') {
            store(va_arg(to, void *), i->count, size);
            continue;
        }
        if (peek(i) == EOF) return done ? done : EOF;
        if (kind == '%') {
            if (peek(i) != '%') return done;
            take(i);
            continue;
        }
        if (kind == 'c' || kind == 's' || kind == '[') {
            char allowed[256];
            memset(allowed, 1, sizeof allowed);
            if (kind == '[') {
                int not = *++f == '^';
                if (not) f++;
                memset(allowed, not, sizeof allowed);
                const char *first = f;
                for (; *f && (*f != ']' || f == first); f++) {
                    int from = (unsigned char)*f, until = from;
                    if (f[1] == '-' && f[2] && f[2] != ']') {
                        until = (unsigned char)f[2];
                        f += 2;
                    }
                    for (; from <= until; from++) allowed[from] = !not;
                }
            }
            if (kind == 'c' && !width) width = 1;
            char *into = quiet ? 0 : va_arg(to, char *);
            long n = 0;
            while (!width || n < width) {
                int c = peek(i);
                if (c == EOF || (kind == 's' && blank(c)) || !allowed[c]) break;
                take(i);
                if (into) into[n] = (char)c;
                n++;
            }
            if (!n || (kind == 'c' && n < width)) return done;
            if (into && kind != 'c') into[n] = 0;
            done += !quiet;
            continue;
        }
        // A number: its text first
        char text[400];
        long n = 0;
        if (!width || width > 399) width = 399;
        int real = strchr("fFeEgGaA", kind) != 0;
        int base = kind == 'd' || kind == 'u' ? 10 : kind == 'x' || kind == 'X' || kind == 'p' ? 16
                   : kind == 'o' ? 8 : 0;
        while (n < width) {
            int c = peek(i);
            int fits = 0;
            if (c == EOF) break;
            if (c == '-' || c == '+') {
                fits = !n || (real && (text[n - 1] | 32) == 'e');
            } else if (real) {
                fits = (c >= '0' && c <= '9') || c == *__numbers()->point || ((c | 32) == 'e' && n) ||
                       strchr("infatyINFATY", c) != 0;
            } else if (c >= '0' && c <= '9') {
                fits = !base || c - '0' < base;
                if (!base && c == '0' && !n) base = 0;
            } else if ((c | 32) == 'x') {
                fits = (base == 16 || !base) && n && text[n - 1] == '0' && n <= 2;
                if (fits) base = 16;
            } else if ((unsigned)(c | 32) - 'a' < 6) {
                fits = base == 16;
            }
            if (!fits) break;
            text[n++] = (char)c;
            take(i);
        }
        text[n] = 0;
        char *end;
        if (real) {
            double x = strtod(text, &end);
            if (end == text) return done;
            if (!quiet && size == 8) *va_arg(to, double *) = x;
            else if (!quiet) *va_arg(to, float *) = (float)x;
        } else {
            unsigned long x = kind == 'd' || kind == 'i' ? (unsigned long)strtol(text, &end, base)
                                                         : strtoul(text, &end, base);
            if (end == text) return done;
            if (kind == 'p') size = 8;
            if (!quiet) store(va_arg(to, void *), x, size);
        }
        done += !quiet;
    }
    return done;
}

int vsscanf(const char *s, const char *f, va_list to) {
    struct in i = {s, 0, 0};
    return scan(&i, f, to);
}

int sscanf(const char *s, const char *f, ...) {
    va_list to;
    va_start(to, f);
    return vsscanf(s, f, to);
}

int fscanf(FILE *file, const char *f, ...) {
    va_list to;
    va_start(to, f);
    struct in i = {0, file, 0};
    return scan(&i, f, to);
}

int scanf(const char *f, ...) {
    va_list to;
    va_start(to, f);
    struct in i = {0, stdin, 0};
    return scan(&i, f, to);
}
