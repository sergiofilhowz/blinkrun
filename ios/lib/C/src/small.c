// Small functions that few programs ask for
#include "native.h"
#include <ctype.h>
#include <copyfile.h>
#include <err.h>
#include <errno.h>
#include <fcntl.h>
#include <fnmatch.h>
#include <fts.h>
#include <getopt.h>
#include <libgen.h>
#include <libkern/OSAtomic.h>
#include <limits.h>
#include <math.h>
#include <net/ethernet.h>
#include <pthread.h>
#include <removefile.h>
#include <search.h>
#include <semaphore.h>
#include <signal.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/clonefile.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/timeb.h>
#include <sys/times.h>
#include <sys/xattr.h>
#include <syslog.h>
#include <time.h>
#include <unistd.h>
#include <utime.h>
#include <uuid/uuid.h>
#include <wchar.h>
#include <xlocale.h>

_Noreturn void __not_ready(const char *call, long what);

// ---- err.h ----

static void complain(int with, int code, const char *form, va_list all) {
    fprintf(stderr, "%s: ", getprogname());
    if (form) vfprintf(stderr, form, all);
    if (with) fprintf(stderr, "%s%s", form ? ": " : "", strerror(code));
    fputc('\n', stderr);
}
static void (*before_exit)(int);
static _Noreturn void leave(int status) {
    if (before_exit) before_exit(status);
    exit(status);
}
void err_set_exit(void (*call)(int)) { before_exit = call; }
void vwarn(const char *form, va_list all) { complain(1, errno, form, all); }
void vwarnc(int code, const char *form, va_list all) { complain(1, code, form, all); }
void vwarnx(const char *form, va_list all) { complain(0, 0, form, all); }
void verr(int status, const char *form, va_list all) {
    complain(1, errno, form, all);
    leave(status);
}
void verrc(int status, int code, const char *form, va_list all) {
    complain(1, code, form, all);
    leave(status);
}
void verrx(int status, const char *form, va_list all) {
    complain(0, 0, form, all);
    leave(status);
}
#define REST(call)        \
    va_list all;          \
    va_start(all, form);  \
    call;                 \
    va_end(all)
void warn(const char *form, ...) { REST(vwarn(form, all)); }
void warnc(int code, const char *form, ...) { REST(vwarnc(code, form, all)); }
void warnx(const char *form, ...) { REST(vwarnx(form, all)); }
void err(int status, const char *form, ...) {
    va_list all;
    va_start(all, form);
    verr(status, form, all);
}
void errc(int status, int code, const char *form, ...) {
    va_list all;
    va_start(all, form);
    verrc(status, code, form, all);
}
void errx(int status, const char *form, ...) {
    va_list all;
    va_start(all, form);
    verrx(status, form, all);
}

// ---- syslog.h: nobody reads the system's log here, so only what goes to the errors too is seen ----

static const char *log_name;
static int log_how, log_mask = 0xff;
void openlog(const char *name, int how, int facility) {
    log_name = name;
    log_how = how;
}
void closelog(void) { log_name = 0; }
int setlogmask(int mask) {
    int had = log_mask;
    if (mask) log_mask = mask;
    return had;
}
void vsyslog(int level, const char *form, va_list all) {
    if (!(log_how & LOG_PERROR) || !(log_mask & LOG_MASK(LOG_PRI(level)))) return;
    int code = errno;
    char text[2048];
    size_t n = 0;
    // `%m` is what `errno` says.
    for (; *form && n < sizeof text - 1; form++) {
        if (form[0] == '%' && form[1] == 'm') {
            n += strlcpy(text + n, strerror(code), sizeof text - n);
            if (n >= sizeof text) n = sizeof text - 1;
            form++;
        } else {
            text[n++] = *form;
            if (form[0] == '%' && form[1] && n < sizeof text - 1) text[n++] = *++form;
        }
    }
    text[n] = 0;
    fprintf(stderr, "%s", log_name ? log_name : getprogname());
    if (log_how & LOG_PID) fprintf(stderr, "[%d]", getpid());
    fputs(": ", stderr);
    vfprintf(stderr, text, all);
    fputc('\n', stderr);
}
void syslog(int level, const char *form, ...) { REST(vsyslog(level, form, all)); }

// ---- uuid ----

void uuid_clear(uuid_t u) { memset(u, 0, 16); }
void uuid_copy(uuid_t to, const uuid_t from) { memcpy(to, from, 16); }
int uuid_is_null(const uuid_t u) { return !memcmp(u, UUID_NULL, 16); }
int uuid_compare(const uuid_t a, const uuid_t b) {
    int d = memcmp(a, b, 16);
    return d < 0 ? -1 : d > 0;
}
void uuid_generate_random(uuid_t to) {
    arc4random_buf(to, 16);
    to[6] = (to[6] & 0x0f) | 0x40;
    to[8] = (to[8] & 0x3f) | 0x80;
}
void uuid_generate(uuid_t to) { uuid_generate_random(to); }
static void write_uuid(const uuid_t u, char *to, const char *digits) {
    for (int i = 0; i < 16; i++) {
        if (i == 4 || i == 6 || i == 8 || i == 10) *to++ = '-';
        *to++ = digits[u[i] >> 4];
        *to++ = digits[u[i] & 15];
    }
    *to = 0;
}
void uuid_unparse_lower(const uuid_t u, uuid_string_t to) { write_uuid(u, to, "0123456789abcdef"); }
void uuid_unparse_upper(const uuid_t u, uuid_string_t to) { write_uuid(u, to, "0123456789ABCDEF"); }
void uuid_unparse(const uuid_t u, uuid_string_t to) { uuid_unparse_upper(u, to); }
int uuid_parse(const uuid_string_t from, uuid_t to) {
    uuid_t u;
    for (int i = 0; i < 16; i++) {
        if ((i == 4 || i == 6 || i == 8 || i == 10) && *from++ != '-') return -1;
        if (!isxdigit((unsigned char)from[0]) || !isxdigit((unsigned char)from[1])) return -1;
        u[i] = (unsigned char)(digittoint(from[0]) << 4 | digittoint(from[1]));
        from += 2;
    }
    if (*from) return -1;
    uuid_copy(to, u);
    return 0;
}

// ---- names of files ----

char *basename_r(const char *path, char *to) {
    if (!path || !*path) return strcpy(to, ".");
    const char *end = path + strlen(path);
    while (end > path + 1 && end[-1] == '/') end--;
    const char *at = end;
    if (end != path + 1 || *path != '/')
        while (at > path && at[-1] != '/') at--;
    else at = path;
    if (end - at >= PATH_MAX) {
        errno = ENAMETOOLONG;
        return 0;
    }
    memcpy(to, at, end - at);
    to[end - at] = 0;
    return to;
}
char *dirname_r(const char *path, char *to) {
    if (!path || !*path) return strcpy(to, ".");
    const char *end = path + strlen(path);
    while (end > path + 1 && end[-1] == '/') end--;
    while (end > path && end[-1] != '/') end--;
    if (end == path) return strcpy(to, ".");
    while (end > path + 1 && end[-1] == '/') end--;
    if (end - path >= PATH_MAX) {
        errno = ENAMETOOLONG;
        return 0;
    }
    memcpy(to, path, end - path);
    to[end - path] = 0;
    return to;
}
char *basename(char *path) {
    static char *last;
    if (!last && !(last = malloc(PATH_MAX))) return 0;
    return basename_r(path, last);
}
char *dirname(char *path) {
    static char *last;
    if (!last && !(last = malloc(PATH_MAX))) return 0;
    return dirname_r(path, last);
}

// What isn't written right
enum { NO_FORM = 2 };
static const struct { const char *name; int (*has)(int); } classes[] = {
    {"alnum", isalnum}, {"alpha", isalpha}, {"blank", isblank}, {"cntrl", iscntrl}, {"digit", isdigit}, {"graph", isgraph},
    {"lower", islower}, {"print", isprint}, {"punct", ispunct}, {"space", isspace}, {"upper", isupper}, {"xdigit", isxdigit},
};
// One of `[...]`: whether `c` is in it, and where it ends; -1 for one that has no end.
static int in_set(const char **form, unsigned char c, int how) {
    const char *f = *form;
    int not = *f == '!' || *f == '^', found = 0;
    if (not) f++;
    if (how & FNM_CASEFOLD) c = (unsigned char)tolower(c);
    for (int first = 1; first || *f != ']'; first = 0) {
        if (f[0] == '[' && f[1] == ':') {
            size_t n = strcspn(f += 2, ":"), i = 0;
            while (i < sizeof classes / sizeof *classes && (strlen(classes[i].name) != n || strncmp(classes[i].name, f, n))) i++;
            if (i == sizeof classes / sizeof *classes || f[n] != ':' || f[n + 1] != ']') return -1;
            f += n + 2;
            if (classes[i].has(c)) found = 1;
            continue;
        }
        unsigned char a = (unsigned char)*f++;
        if (a == '\\' && !(how & FNM_NOESCAPE)) a = (unsigned char)*f++;
        if (!a) return -1;
        if (a == '/' && how & FNM_PATHNAME) return 0;
        unsigned char b = a;
        if (*f == '-' && f[1] && f[1] != ']') {
            b = (unsigned char)*++f;
            if (b == '\\' && !(how & FNM_NOESCAPE)) b = (unsigned char)*++f;
            if (!b) return -1;
            f++;
        }
        if (how & FNM_CASEFOLD) {
            a = (unsigned char)tolower(a);
            b = (unsigned char)tolower(b);
        }
        if (a <= c && c <= b) found = 1;
    }
    *form = f + 1;
    return found != not;
}
static int match(const char *f, const char *s, const char *begin, int how) {
    for (;; s++) {
        char c = *f++;
        int dot = *s == '.' && how & FNM_PERIOD && (s == begin || (how & FNM_PATHNAME && s[-1] == '/'));
        switch (c) {
        case 0: return !*s || (how & FNM_LEADING_DIR && *s == '/') ? 0 : FNM_NOMATCH;
        case '?':
            if (!*s || dot || (*s == '/' && how & FNM_PATHNAME)) return FNM_NOMATCH;
            break;
        case '*':
            while (*f == '*') f++;
            if (dot) return FNM_NOMATCH;
            if (!*f) return !(how & FNM_PATHNAME) || how & FNM_LEADING_DIR || !strchr(s, '/') ? 0 : FNM_NOMATCH;
            for (;; s++) {
                int r = match(f, s, begin, s == begin ? how : how & ~FNM_PERIOD);
                if (r != FNM_NOMATCH) return r;
                if (!*s || (*s == '/' && how & FNM_PATHNAME)) return FNM_NOMATCH;
            }
        case '[': {
            if (!*s || dot || (*s == '/' && how & FNM_PATHNAME)) return FNM_NOMATCH;
            const char *rest = f;
            int r = in_set(&rest, (unsigned char)*s, how);
            if (r <= 0) return r ? NO_FORM : FNM_NOMATCH;
            f = rest;
            break;
        }
        case '\\':
            if (!(how & FNM_NOESCAPE) && !(c = *f++)) return NO_FORM;
        default:
            if (c != *s && !(how & FNM_CASEFOLD && tolower((unsigned char)c) == tolower((unsigned char)*s))) return FNM_NOMATCH;
            if (!*s) return FNM_NOMATCH;
        }
    }
}
int fnmatch(const char *form, const char *text, int how) { return match(form, text, text, how); }

// ---- files that are copied and removed ----

static int copy_bytes(int from, int to) {
    enum { ROOM = 65536 };
    char *some = malloc(ROOM);
    if (!some) return -1;
    ssize_t n;
    while ((n = read(from, some, ROOM)) > 0)
        for (ssize_t done = 0; done < n;) {
            ssize_t k = write(to, some + done, n - done);
            if (k < 0) {
                free(some);
                return -1;
            }
            done += k;
        }
    free(some);
    return n < 0 ? -1 : 0;
}
static int copy_attributes(int from, int to) {
    ssize_t n = flistxattr(from, 0, 0, 0);
    if (n <= 0) return 0;
    char *names = malloc(n);
    if (!names) return -1;
    n = flistxattr(from, names, n, 0);
    for (char *at = names; at < names + n; at += strlen(at) + 1) {
        ssize_t size = fgetxattr(from, at, 0, 0, 0, 0);
        char *value = size >= 0 ? malloc(size + 1) : 0;
        if (value && fgetxattr(from, at, value, size, 0, 0) == size) fsetxattr(to, at, value, size, 0, 0);
        free(value);
    }
    free(names);
    return 0;
}
int fcopyfile(int from, int to, copyfile_state_t state, copyfile_flags_t what) {
    if (state) __not_ready("copyfile with a state", what);
    struct stat of;
    if (fstat(from, &of)) return -1;
    if (what & COPYFILE_DATA && copy_bytes(from, to)) return -1;
    if (what & COPYFILE_XATTR && copy_attributes(from, to)) return -1;
    if (what & COPYFILE_STAT) {
        struct timespec times[2] = {of.st_atimespec, of.st_mtimespec};
        fchmod(to, of.st_mode & 07777);
        futimens(to, times);
    }
    return 0;
}
int copyfile(const char *from, const char *to, copyfile_state_t state, copyfile_flags_t what) {
    enum { KNOWN = COPYFILE_ALL | COPYFILE_EXCL | COPYFILE_NOFOLLOW | COPYFILE_MOVE | COPYFILE_UNLINK | COPYFILE_CLONE | COPYFILE_DATA_SPARSE };
    if (state || what & ~KNOWN) __not_ready("copyfile", what);
    // All of it is taken over, and never above what is there.
    if (what & COPYFILE_CLONE) what |= COPYFILE_ALL | COPYFILE_EXCL;
    struct stat of;
    int link = what & COPYFILE_NOFOLLOW_SRC;
    if (link ? lstat(from, &of) : stat(from, &of)) return -1;
    if (S_ISLNK(of.st_mode)) {
        char at[PATH_MAX + 1];
        ssize_t n = readlink(from, at, PATH_MAX);
        if (n < 0) return -1;
        at[n] = 0;
        if (what & COPYFILE_UNLINK) unlink(to);
        if (symlink(at, to)) return -1;
    } else if (S_ISDIR(of.st_mode)) {
        if (mkdir(to, 0777) && errno != EEXIST) return -1;
        int a = open(from, O_RDONLY), b = open(to, O_RDONLY);
        int r = a < 0 || b < 0 ? -1 : fcopyfile(a, b, 0, what & ~COPYFILE_DATA);
        if (a >= 0) close(a);
        if (b >= 0) close(b);
        if (r) return -1;
    } else {
        int a = open(from, O_RDONLY | (link ? O_NOFOLLOW : 0));
        if (a < 0) return -1;
        if (what & COPYFILE_UNLINK) unlink(to);
        int how = O_WRONLY | O_CREAT | (what & COPYFILE_EXCL ? O_EXCL : 0) | (what & COPYFILE_DATA ? O_TRUNC : 0) | (what & COPYFILE_NOFOLLOW_DST ? O_NOFOLLOW : 0);
        int b = open(to, how, of.st_mode & 0777);
        if (b < 0) {
            int why = errno;
            close(a);
            errno = why;
            return -1;
        }
        int r = fcopyfile(a, b, 0, what);
        close(a);
        if (close(b)) r = -1;
        if (r) return -1;
    }
    return what & COPYFILE_MOVE ? remove(from) : 0;
}
// A copy is what it looks like, where files don't share what they hold.
int clonefile(const char *from, const char *to, uint32_t how) {
    struct stat of;
    if (how & ~CLONE_NOFOLLOW) __not_ready("clonefile", how);
    if (lstat(from, &of)) return -1;
    if (S_ISDIR(of.st_mode)) __not_ready("clonefile of a folder", how);
    return copyfile(from, to, 0, COPYFILE_ALL | COPYFILE_EXCL | (how & CLONE_NOFOLLOW ? COPYFILE_NOFOLLOW_SRC : 0));
}

int removefile(const char *path, removefile_state_t state, removefile_flags_t how) {
    if (state) __not_ready("removefile with a state", how);
    struct stat of;
    if (lstat(path, &of)) return -1;
    // A folder stays as it is, and that isn't said.
    if (!(how & REMOVEFILE_RECURSIVE)) return S_ISDIR(of.st_mode) ? 0 : unlink(path);
    char *all[2] = {(char *)path, 0};
    FTS *tree = fts_open(all, FTS_PHYSICAL | FTS_NOCHDIR | FTS_NOSTAT, 0);
    if (!tree) return -1;
    int why = 0;
    FTSENT *one;
    while ((one = fts_read(tree))) {
        if (one->fts_info == FTS_D || (how & REMOVEFILE_KEEP_PARENT && one->fts_level == 0)) continue;
        if (remove(one->fts_accpath) && !why) why = errno;
    }
    fts_close(tree);
    if (!why) return 0;
    errno = why;
    return -1;
}

// ---- search.h ----

void *lfind(const void *key, const void *list, size_t *count, size_t size, int (*compare)(const void *, const void *)) {
    for (size_t i = 0; i < *count; i++)
        if (!compare(key, (const char *)list + i * size)) return (char *)list + i * size;
    return 0;
}
void *lsearch(const void *key, void *list, size_t *count, size_t size, int (*compare)(const void *, const void *)) {
    void *at = lfind(key, list, count, size, compare);
    return at ? at : memcpy((char *)list + (*count)++ * size, key, size);
}
struct linked {
    struct linked *next, *last;
};
void insque(void *one, void *after) {
    struct linked *a = one, *b = after;
    a->last = b;
    a->next = b ? b->next : 0;
    if (b) b->next = a;
    if (a->next) a->next->last = a;
}
void remque(void *one) {
    struct linked *a = one;
    if (a->last) a->last->next = a->next;
    if (a->next) a->next->last = a->last;
}

// ---- time ----

clock_t times(struct tms *to) {
    struct rusage used;
#define TICKS(t) ((clock_t)((t).tv_sec * 100 + (t).tv_usec / 10000))
    getrusage(RUSAGE_SELF, &used);
    to->tms_utime = TICKS(used.ru_utime);
    to->tms_stime = TICKS(used.ru_stime);
    getrusage(RUSAGE_CHILDREN, &used);
    to->tms_cutime = TICKS(used.ru_utime);
    to->tms_cstime = TICKS(used.ru_stime);
    struct timeval now;
    gettimeofday(&now, 0);
    return TICKS(now);
}
int ftime(struct timeb *to) {
    struct timeval now;
    gettimeofday(&now, 0);
    struct tm *t = localtime(&now.tv_sec);
    to->time = now.tv_sec;
    to->millitm = (unsigned short)(now.tv_usec / 1000);
    to->timezone = (short)(-(t->tm_gmtoff - (t->tm_isdst > 0 ? 3600 : 0)) / 60);
    to->dstflag = (short)t->tm_isdst;
    return 0;
}
int utime(const char *path, const struct utimbuf *to) {
    struct timespec times[2];
    if (to) {
        times[0] = (struct timespec){to->actime, 0};
        times[1] = (struct timespec){to->modtime, 0};
    }
    return utimensat(AT_FDCWD, path, to ? times : 0, 0);
}

// ---- stdlib.h ----

void *reallocf(void *at, size_t size) {
    void *to = realloc(at, size);
    if (!to && size) free(at);
    return to;
}
void sranddev(void) { srand(arc4random()); }
void srandomdev(void) { srandom(arc4random()); }
void arc4random_stir(void) {}
void arc4random_addrandom(unsigned char *with, int n) {}
long long strtoq(const char *s, char **end, int base) { return strtoll(s, end, base); }
unsigned long long strtouq(const char *s, char **end, int base) { return strtoull(s, end, base); }
long long strtonum(const char *s, long long least, long long most, const char **why) {
    char *end;
    int had = errno;
    const char *wrong = 0;
    errno = 0;
    long long x = strtoll(s, &end, 10);
    int code = 0;
    if (least > most || end == s || *end) wrong = "invalid", code = EINVAL;
    else if ((x == LLONG_MIN && errno == ERANGE) || x < least) wrong = "too small", code = ERANGE;
    else if ((x == LLONG_MAX && errno == ERANGE) || x > most) wrong = "too large", code = ERANGE;
    if (why) *why = wrong;
    errno = wrong ? code : had;
    return wrong ? 0 : x;
}
int getloadavg(double to[], int n) {
    char text[64];
    int f = open("/proc/loadavg", O_RDONLY);
    if (f < 0) return -1;
    ssize_t k = read(f, text, sizeof text - 1);
    close(f);
    text[k > 0 ? k : 0] = 0;
    char *at = text;
    if (n > 3) n = 3;
    for (int i = 0; i < n; i++) to[i] = strtod(at, &at);
    return n;
}
int getsubopt(char **at, char *const *names, char **value) {
    *value = 0;
    char *s = *at;
    if (!s || !*s) return -1;
    s += strspn(s, ", \t");
    if (!*s) {
        *at = s;
        return -1;
    }
    suboptarg = s;
    s += strcspn(s, ",= \t");
    if (*s == '=') {
        *s++ = 0;
        *value = s;
        s += strcspn(s, ", \t");
    }
    if (*s) {
        *s++ = 0;
        s += strspn(s, ", \t");
    }
    *at = s;
    for (int i = 0; names[i]; i++)
        if (!strcmp(suboptarg, names[i])) return i;
    return -1;
}

// What is left of an argument with several letters, and the ones before `optind` that are no options, for those of long
// names, which go on behind them
static const char *letters = "";
static int from, to;
static int wrong(const char *shorts, int letter, const char *format, int n, const char *what) {
    optopt = letter;
    if (opterr && *shorts != ':') {
        fprintf(stderr, "%s: ", getprogname());
        fprintf(stderr, format, n, what);
        fputc('\n', stderr);
    }
    return '?';
}
static int lacks(const char *shorts, int letter, const char *format, int n, const char *what) {
    return wrong(shorts, letter, format, n, what) && *shorts == ':' ? ':' : '?';
}
// One with a letter, of `letters`. `names` is 0 for `getopt`.
static int letter(int argc, char *const *argv, const char *shorts, const struct option *names) {
    int c = *letters++;
    const char *at = c == ':' ? 0 : strchr(shorts, c);
    if (!at) {
        if (!*letters) optind++;
        return wrong(shorts, c, names ? "invalid option -- %.*s" : "illegal option -- %.*s", 1, letters - 1);
    }
    optarg = 0;
    if (at[1] != ':') {
        if (!*letters) optind++;
        return c;
    }
    const char *own = letters - 1;
    if (*letters) optarg = (char *)letters;
    else if (at[2] != ':') {
        if (++optind >= argc) {
            letters = "";
            if (!names) optind++;
            return lacks(shorts, c, "option requires an argument -- %.*s", 1, own);
        }
        optarg = argv[optind];
    }
    letters = "";
    optind++;
    return c;
}
// One with a name, or the beginning of one that no other has; -1 if it may be a letter and is no name.
static int named(char *const *argv, const char *shorts, const struct option *names, int *which, const char *name, const char *dashes, int may_be_letter) {
    const char *value = strchr(name, '=');
    int n = value ? (int)(value - name) : (int)strlen(name), found = -1, before = (int)strlen(dashes);
    char shown[256];
    snprintf(shown, sizeof shown, "%s%s", dashes, name);
    optarg = 0;
    for (int i = 0; names[i].name; i++) {
        if (strncmp(name, names[i].name, n)) continue;
        if (strlen(names[i].name) == n) {
            found = i;
            break;
        }
        if (may_be_letter && n == 1) continue;
        found = found == -1 ? i : -2;
    }
    if (found == -2) {
        optind++;
        return wrong(shorts, 0, "option `%.*s' is ambiguous", before + n, shown);
    }
    if (found == -1) {
        if (may_be_letter) return -1;
        optind++;
        return wrong(shorts, 0, "unrecognized option `%.*s'", (int)sizeof shown, shown);
    }
    const struct option *one = &names[found];
    int letter = one->flag ? 0 : one->val;
    optind++;
    if (one->has_arg == no_argument && value) return lacks(shorts, letter, "option `%.*s' doesn't allow an argument", before + n, shown);
    if (value && one->has_arg != no_argument) optarg = (char *)value + 1;
    else if (one->has_arg == required_argument) {
        optarg = argv[optind];
        if (!optarg) return lacks(shorts, letter, "option `%.*s' requires an argument", (int)sizeof shown, shown);
        optind++;
    }
    if (which) *which = found;
    if (!one->flag) return one->val;
    *one->flag = one->val;
    return 0;
}
// Puts what has been read since before those that are no options.
static void turn(char **argv) {
    for (; to < optind; from++, to++) {
        char *one = argv[to];
        memmove(argv + from + 1, argv + from, (to - from) * sizeof *argv);
        argv[from] = one;
    }
}
static int next_option(int argc, char *const *argv, const char *shorts, const struct option *names, int *which, int only) {
    if (!optind) optind = optreset = 1;
    if (optreset) letters = "", from = to = 0;
    optreset = 0;
    int stops = *shorts == '+' || getenv("POSIXLY_CORRECT"), all = *shorts == '-';
    if (*shorts == '+' || all) shorts++;
    while (!*letters) {
        if (to > from) turn((char **)argv);
        char *one = optind < argc ? argv[optind] : 0;
        int is_end = one && !strcmp(one, "--");
        if (!one || is_end) {
            optind += is_end;
            if (to > from) {
                turn((char **)argv);
                optind = from;
            }
            from = to = 0;
            return -1;
        }
        if (*one != '-' || !one[1]) {
            if (all) {
                optarg = one;
                optind++;
                return 1;
            }
            if (stops) return -1;
            if (to == from) from = optind;
            to = ++optind;
            continue;
        }
        int is_long = one[1] == '-', may_be_letter = !is_long && one[1] != ':' && strchr(shorts, one[1]);
        if (is_long || only) {
            int c = named(argv, shorts, names, which, one + 1 + is_long, is_long ? "--" : "-", may_be_letter);
            if (c != -1) return c;
        }
        letters = one + 1;
    }
    const char *w = *letters == 'W' ? strchr(shorts, 'W') : 0;
    if (!w || w[1] != ';') return letter(argc, argv, shorts, names);
    const char *name = letters + 1;
    if (!*name) {
        if (++optind >= argc) {
            letters = "";
            return lacks(shorts, 'W', "option requires an argument -- %.*s", 1, "W");
        }
        name = argv[optind];
    }
    letters = "";
    return named(argv, shorts, names, which, name, "-W ", 0);
}
int getopt(int argc, char *const *argv, const char *shorts) {
    if (optreset || !*letters) {
        optreset = 0;
        letters = "";
        const char *one = optind < argc ? argv[optind] : 0;
        if (!one || *one != '-' || !one[1]) return -1;
        if (!strcmp(one, "--")) {
            optind++;
            return -1;
        }
        letters = one + 1;
    }
    return letter(argc, argv, shorts, 0);
}
int getopt_long(int argc, char *const *argv, const char *shorts, const struct option *names, int *which) { return next_option(argc, argv, shorts, names, which, 0); }
int getopt_long_only(int argc, char *const *argv, const char *shorts, const struct option *names, int *which) { return next_option(argc, argv, shorts, names, which, 1); }

static const char digits64[] = "./0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
long a64l(const char *s) {
    unsigned x = 0;
    for (int i = 0; i < 6 && *s; i++, s++) {
        const char *at = strchr(digits64, *s);
        if (!at) break;
        x |= (unsigned)(at - digits64) << 6 * i;
    }
    return (int)x;
}
char *l64a(long n) {
    static char text[7];
    int i = 0;
    for (; n && i < 6; n >>= 6) text[i++] = digits64[n & 63];
    text[i] = 0;
    return text;
}
// The digits alone, and where the point goes
static char *digits_of(double x, int n, int *point, int *minus, int after) {
    static char *text;
    enum { ROOM = 512 };
    if (!text && !(text = malloc(ROOM))) return 0;
    *minus = signbit(x) != 0;
    *point = 9999;
    if (!isfinite(x)) return strcpy(text, isnan(x) ? "nan" : "inf");
    if (n < 0) n = 0;
    if (n > ROOM / 4) n = ROOM / 4;
    *point = 0;
    if (!after && !n) return strcpy(text, "");
    if (after && !x) {
        memset(text, '0', n);
        text[n] = 0;
        return text;
    }
    snprintf(text, ROOM, after ? "%.*f" : "%.*e", after ? n : n - 1, fabs(x));
    char *to = text, *from = text, *e = strchr(text, 'e');
    if (after) {
        char *dot = strchr(text, '.');
        *point = (int)(dot ? dot - text : strlen(text));
        // What begins with zeros begins later.
        while (*from == '0' || *from == '.')
            if (*from++ == '0') --*point;
    } else {
        *point = x ? atoi(e + 1) + 1 : 1;
        *e = 0;
    }
    for (; *from; from++)
        if (*from != '.') *to++ = *from;
    *to = 0;
    return text;
}
char *ecvt(double x, int n, int *point, int *minus) { return digits_of(x, n, point, minus, 0); }
char *fcvt(double x, int n, int *point, int *minus) { return digits_of(x, n, point, minus, 1); }
char *gcvt(double x, int n, char *to) {
    int point, minus;
    char *digits = ecvt(x, n ? n : 1, &point, &minus), *at = to;
    if (!digits) return 0;
    size_t k = strlen(digits);
    while (k > 1 && digits[k - 1] == '0') digits[--k] = 0;
    if (minus) *at++ = '-';
    if (!x || point == 9999) return strcpy(at, x ? digits : "0"), to;
    if (point < 0 || point > n) {
        int e = point - 1;
        sprintf(at, "%c.%se%c%02d", digits[0], digits + 1, e < 0 ? '-' : '+', e < 0 ? -e : e);
    } else if (!point) sprintf(at, "0.%s", digits);
    else if (k <= (size_t)point) sprintf(at, "%s%.*s", digits, (int)(point - k), "00000000000000000000000000000000");
    else sprintf(at, "%.*s.%s", point, digits, digits + point);
    return to;
}

typedef int (*order_with)(void *, const void *, const void *);
static void merge_with(char *list, char *spare, size_t count, size_t size, void *with, order_with compare) {
    if (count < 2) return;
    size_t left = count / 2;
    char *b = list + left * size, *end = list + count * size;
    merge_with(list, spare, left, size, with, compare);
    merge_with(b, spare, count - left, size, with, compare);
    if (compare(with, b - size, b) <= 0) return;
    memcpy(spare, list, left * size);
    char *a = spare, *a_end = spare + left * size;
    for (char *to = list; a < a_end; to += size) {
        int second = b < end && compare(with, a, b) > 0;
        memcpy(to, second ? b : a, size);
        if (second) b += size;
        else a += size;
    }
}
void qsort_r(void *list, size_t count, size_t size, void *with, order_with compare) {
    if (count < 2 || !size) return;
    char *spare = malloc(count / 2 * size);
    if (!spare) abort();
    merge_with(list, spare, count, size, with, compare);
    free(spare);
}
int mergesort(void *list, size_t count, size_t size, int (*compare)(const void *, const void *)) {
    if (size < sizeof(void *) / 2) {
        errno = EINVAL;
        return -1;
    }
    qsort(list, count, size, compare);
    return 0;
}
int heapsort(void *list, size_t count, size_t size, int (*compare)(const void *, const void *)) {
    if (!size && count > 1) {
        errno = EINVAL;
        return -1;
    }
    qsort(list, count, size, compare);
    return 0;
}
void psort(void *list, size_t count, size_t size, int (*compare)(const void *, const void *)) { qsort(list, count, size, compare); }

// ---- string.h ----

void *memccpy(void *to, const void *from, int c, size_t n) {
    unsigned char *a = to;
    const unsigned char *b = from;
    while (n--)
        if ((*a++ = *b++) == (unsigned char)c) return a;
    return 0;
}
static void fill_with(void *to, const void *pattern, size_t n, size_t size) {
    for (char *at = to; n; at += size) {
        size_t k = n < size ? n : size;
        memcpy(at, pattern, k);
        n -= k;
    }
}
void memset_pattern4(void *to, const void *pattern, size_t n) { fill_with(to, pattern, n, 4); }
void memset_pattern8(void *to, const void *pattern, size_t n) { fill_with(to, pattern, n, 8); }
void memset_pattern16(void *to, const void *pattern, size_t n) { fill_with(to, pattern, n, 16); }
char *strnstr(const char *in, const char *what, size_t n) {
    size_t k = strlen(what);
    if (!k) return (char *)in;
    for (; n >= k && *in; in++, n--)
        if (*in == *what && !strncmp(in, what, k)) return (char *)in;
    return 0;
}
int timingsafe_bcmp(const void *a, const void *b, size_t n) {
    const unsigned char *x = a, *y = b;
    unsigned char differ = 0;
    while (n--) differ |= *x++ ^ *y++;
    return differ != 0;
}
void strmode(int mode, char *to) {
    switch (mode & S_IFMT) {
    case S_IFDIR: *to++ = 'd'; break;
    case S_IFCHR: *to++ = 'c'; break;
    case S_IFBLK: *to++ = 'b'; break;
    case S_IFREG: *to++ = '-'; break;
    case S_IFLNK: *to++ = 'l'; break;
    case S_IFSOCK: *to++ = 's'; break;
    case S_IFIFO: *to++ = 'p'; break;
    case S_IFWHT: *to++ = 'w'; break;
    default: *to++ = '?';
    }
    for (int i = 2; i >= 0; i--) {
        int bits = mode >> 3 * i, more = mode & (i == 2 ? S_ISUID : i == 1 ? S_ISGID : S_ISVTX);
        *to++ = bits & 4 ? 'r' : '-';
        *to++ = bits & 2 ? 'w' : '-';
        *to++ = more ? (i ? (bits & 1 ? 's' : 'S') : (bits & 1 ? 't' : 'T')) : (bits & 1 ? 'x' : '-');
    }
    *to++ = ' ';
    *to = 0;
}
int fls(int x) { return x ? 32 - __builtin_clz((unsigned)x) : 0; }
int flsl(long x) { return x ? 64 - __builtin_clzl((unsigned long)x) : 0; }
int flsll(long long x) { return flsl(x); }
void swab(const void *from, void *to, ssize_t n) {
    const char *a = from;
    char *b = to;
    for (; n > 1; n -= 2, a += 2, b += 2) {
        char c = a[0];
        b[0] = a[1];
        b[1] = c;
    }
}

// ---- ctype.h, where only "C" is spoken ----

int digittoint(int c) { return isdigit(c) ? c - '0' : isxdigit(c) ? tolower(c) - 'a' + 10 : 0; }
int ishexnumber(int c) { return isxdigit(c); }
int isnumber(int c) { return isdigit(c); }
int isrune(int c) { return c >= 0 && c < 128; }
int isideogram(int c) { return 0; }
int isphonogram(int c) { return 0; }
int isspecial(int c) { return 0; }

// ---- math.h ----

int finite(double x) { return isfinite(x); }
double drem(double a, double b) { return remainder(a, b); }
double gamma(double x) { return lgamma(x); }
double nexttoward(double x, long double to) { return nextafter(x, (double)to); }
long double nexttowardl(long double x, long double to) { return nextafter((double)x, (double)to); }
double significand(double x) { return x && isfinite(x) ? scalbn(x, -ilogb(x)) : x; }

// ---- what a process may do ----

int sem_init(sem_t *s, int shared, unsigned value) {
    errno = ENOSYS;
    return -1;
}
int sem_destroy(sem_t *s) { return sem_init(s, 0, 0); }
int sem_getvalue(sem_t *restrict s, int *restrict to) { return sem_init(s, 0, 0); }
mode_t getumask(void) {
    mode_t had = umask(0);
    umask(had);
    return had;
}
int fchownat(int folder, const char *path, uid_t user, gid_t group, int how) {
    if (folder != AT_FDCWD && *path != '/') __not_ready("fchownat", folder);
    return how & AT_SYMLINK_NOFOLLOW ? lchown(path, user, group) : chown(path, user, group);
}
static int io_policy[8][3];
int setiopolicy_np(int kind, int of, int to) {
    if (kind < 0 || kind > 7 || of < 0 || of > 2 || to < 0 || to > 5) {
        errno = EINVAL;
        return -1;
    }
    io_policy[kind][of] = to;
    return 0;
}
int getiopolicy_np(int kind, int of) {
    if (kind < 0 || kind > 7 || of < 0 || of > 2) {
        errno = EINVAL;
        return -1;
    }
    return io_policy[kind][of];
}
bool OSSpinLockTry(volatile OSSpinLock *l) {
    if (*l) return 0;
    *l = -1;
    return 1;
}
void OSSpinLockLock(volatile OSSpinLock *l) {
    while (!OSSpinLockTry(l)) sched_yield();
}
void OSSpinLockUnlock(volatile OSSpinLock *l) { *l = 0; }
int sighold(int s) {
    sigset_t one;
    sigemptyset(&one);
    if (sigaddset(&one, s)) return -1;
    return sigprocmask(SIG_BLOCK, &one, 0);
}
int sigrelse(int s) {
    sigset_t one;
    sigemptyset(&one);
    if (sigaddset(&one, s)) return -1;
    return sigprocmask(SIG_UNBLOCK, &one, 0);
}
int sigignore(int s) { return signal(s, SIG_IGN) == SIG_ERR ? -1 : 0; }
void (*bsd_signal(int s, void (*call)(int)))(int) { return signal(s, call); }

char *ether_ntoa(const struct ether_addr *a) {
    static char text[18];
    const unsigned char *b = (const unsigned char *)a;
    snprintf(text, sizeof text, "%x:%x:%x:%x:%x:%x", b[0], b[1], b[2], b[3], b[4], b[5]);
    return text;
}
struct ether_addr *ether_aton(const char *s) {
    static struct ether_addr to;
    unsigned b[6];
    if (sscanf(s, "%x:%x:%x:%x:%x:%x", &b[0], &b[1], &b[2], &b[3], &b[4], &b[5]) != 6) return 0;
    for (int i = 0; i < 6; i++) ((unsigned char *)&to)[i] = (unsigned char)b[i];
    return &to;
}

// ---- wchar.h ----

size_t wcsnlen(const wchar_t *s, size_t n) {
    size_t i = 0;
    while (i < n && s[i]) i++;
    return i;
}
wchar_t *wmemchr(const wchar_t *s, wchar_t c, size_t n) {
    for (; n; n--, s++)
        if (*s == c) return (wchar_t *)s;
    return 0;
}
int wmemcmp(const wchar_t *a, const wchar_t *b, size_t n) {
    for (; n; n--, a++, b++)
        if (*a != *b) return *a > *b ? 1 : -1;
    return 0;
}
wchar_t *wmemmove(wchar_t *to, const wchar_t *from, size_t n) { return memmove(to, from, n * sizeof *to); }
wchar_t *wcpcpy(wchar_t *to, const wchar_t *from) {
    size_t n = wcslen(from);
    wmemcpy(to, from, n + 1);
    return to + n;
}
wchar_t *wcpncpy(wchar_t *to, const wchar_t *from, size_t n) {
    size_t k = wcsnlen(from, n);
    wmemcpy(to, from, k);
    wmemset(to + k, 0, n - k);
    return to + k;
}
wchar_t *wcsncpy(wchar_t *to, const wchar_t *from, size_t n) {
    wcpncpy(to, from, n);
    return to;
}
wchar_t *wcscat(wchar_t *to, const wchar_t *from) {
    wcscpy(to + wcslen(to), from);
    return to;
}
wchar_t *wcsncat(wchar_t *to, const wchar_t *from, size_t n) {
    wchar_t *at = to + wcslen(to);
    size_t k = wcsnlen(from, n);
    wmemcpy(at, from, k);
    at[k] = 0;
    return to;
}
size_t wcslcpy(wchar_t *to, const wchar_t *from, size_t room) {
    size_t n = wcslen(from);
    if (room) {
        size_t k = n < room ? n : room - 1;
        wmemcpy(to, from, k);
        to[k] = 0;
    }
    return n;
}
size_t wcslcat(wchar_t *to, const wchar_t *from, size_t room) {
    size_t n = wcsnlen(to, room);
    return n + (n < room ? wcslcpy(to + n, from, room - n) : wcslen(from));
}
wchar_t *wcsdup(const wchar_t *s) {
    size_t n = (wcslen(s) + 1) * sizeof *s;
    wchar_t *to = malloc(n);
    return to ? memcpy(to, s, n) : 0;
}
int wcscoll(const wchar_t *a, const wchar_t *b) { return wcscmp(a, b); }
size_t wcsxfrm(wchar_t *to, const wchar_t *from, size_t n) { return wcslcpy(to, from, n); }
static wchar_t lower(wchar_t c) { return c < 128 ? tolower(c) : c; }
int wcsncasecmp(const wchar_t *a, const wchar_t *b, size_t n) {
    for (; n; n--, a++, b++) {
        if (*a >= 128 || *b >= 128) __not_ready("letters of any language, large or small", *a);
        if (lower(*a) != lower(*b)) return lower(*a) - lower(*b);
        if (!*a) break;
    }
    return 0;
}
int wcscasecmp(const wchar_t *a, const wchar_t *b) { return wcsncasecmp(a, b, (size_t)-1); }
size_t wcsspn(const wchar_t *s, const wchar_t *set) {
    size_t n = 0;
    while (s[n] && wcschr(set, s[n])) n++;
    return n;
}
size_t wcscspn(const wchar_t *s, const wchar_t *set) {
    size_t n = 0;
    while (s[n] && !wcschr(set, s[n])) n++;
    return n;
}
wchar_t *wcspbrk(const wchar_t *s, const wchar_t *set) {
    s += wcscspn(s, set);
    return *s ? (wchar_t *)s : 0;
}
wchar_t *wcsrchr(const wchar_t *s, wchar_t c) {
    for (size_t n = wcslen(s) + 1; n--;)
        if (s[n] == c) return (wchar_t *)s + n;
    return 0;
}
wchar_t *wcsstr(const wchar_t *in, const wchar_t *what) {
    size_t n = wcslen(what);
    for (;; in++) {
        if (!wcsncmp(in, what, n)) return (wchar_t *)in;
        if (!*in) return 0;
    }
}
wchar_t *wcstok(wchar_t *s, const wchar_t *set, wchar_t **rest) {
    if (!s && !(s = *rest)) return 0;
    s += wcsspn(s, set);
    if (!*s) {
        *rest = 0;
        return 0;
    }
    wchar_t *end = wcspbrk(s, set);
    if (end) *end++ = 0;
    *rest = end;
    return s;
}
int wcwidth(wchar_t c) {
    if (c >= 127) __not_ready("the width of a letter", c);
    return !c ? 0 : c < 32 ? -1 : 1;
}
int wcswidth(const wchar_t *s, size_t n) {
    int all = 0;
    for (; n && *s; n--, s++) {
        int k = wcwidth(*s);
        if (k < 0) return -1;
        all += k;
    }
    return all;
}
wint_t btowc(int c) { return c >= 0 && c < 128 ? c : WEOF; }
int wctob(wint_t c) { return c >= 0 && c < 128 ? c : EOF; }
int mbsinit(const mbstate_t *state) { return 1; }
size_t mbsnrtowcs(wchar_t *to, const char **from, size_t bytes, size_t n, mbstate_t *state) {
    const char *s = *from;
    size_t done = 0;
    while ((!to || done < n) && bytes) {
        wchar_t c;
        int k = mbtowc(&c, s, bytes);
        if (k < 0) {
            if (to) *from = s;
            return (size_t)-1;
        }
        if (to) to[done] = c;
        if (!k) {
            if (to) *from = 0;
            return done;
        }
        s += k;
        bytes -= k;
        done++;
    }
    if (to) *from = s;
    return done;
}
size_t mbsrtowcs(wchar_t *to, const char **from, size_t n, mbstate_t *state) { return mbsnrtowcs(to, from, (size_t)-1, n, state); }
size_t wcsnrtombs(char *to, const wchar_t **from, size_t letters, size_t n, mbstate_t *state) {
    const wchar_t *s = *from;
    size_t done = 0;
    for (; letters; letters--, s++) {
        char some[4];
        int k = *s ? wctomb(some, *s) : 1;
        if (k < 0) {
            if (to) *from = s;
            return (size_t)-1;
        }
        if (to && done + k > n) break;
        if (!*s) {
            if (to) {
                to[done] = 0;
                *from = 0;
            }
            return done;
        }
        if (to) memcpy(to + done, some, k);
        done += k;
    }
    if (to) *from = s;
    return done;
}
size_t wcsrtombs(char *to, const wchar_t **from, size_t n, mbstate_t *state) { return wcsnrtombs(to, from, (size_t)-1, n, state); }

// A number is written in letters of one byte: as many of them as there are, for what reads a `char *`
static char *narrow(const wchar_t *s, char *to, size_t room) {
    size_t n = 0;
    while (n < room - 1 && s[n] && s[n] < 128) to[n] = (char)s[n], n++;
    if (n == room - 1) __not_ready("a number of so many letters", (long)n);
    to[n] = 0;
    return to;
}
#define NUMBER(kind, name, by)                          \
    kind name {                                         \
        char text[512], *last;                          \
        kind x = by;                                    \
        if (end) *end = (wchar_t *)s + (last - text);   \
        return x;                                       \
    }
NUMBER(double, wcstod(const wchar_t *s, wchar_t **end), strtod(narrow(s, text, sizeof text), &last))
NUMBER(float, wcstof(const wchar_t *s, wchar_t **end), strtof(narrow(s, text, sizeof text), &last))
long double wcstold(const wchar_t *s, wchar_t **end) { return wcstod(s, end); }
NUMBER(long, wcstol(const wchar_t *s, wchar_t **end, int base), strtol(narrow(s, text, sizeof text), &last, base))
NUMBER(unsigned long, wcstoul(const wchar_t *s, wchar_t **end, int base), strtoul(narrow(s, text, sizeof text), &last, base))
long long wcstoll(const wchar_t *s, wchar_t **end, int base) { return wcstol(s, end, base); }
unsigned long long wcstoull(const wchar_t *s, wchar_t **end, int base) { return wcstoul(s, end, base); }

// ---- xlocale.h: whatever is given is "C", since no other can be made ----

#define AS_IN_C(type, call) { __in_c++; type given = call; __in_c--; return given; }

static const char the_locale;
#define THE_LOCALE ((locale_t)&the_locale)
locale_t newlocale(int which, const char *name, locale_t from) {
    if (!name || !*name || !strcmp(name, "C") || !strcmp(name, "POSIX")) return from ? from : THE_LOCALE;
    errno = ENOENT;
    return 0;
}
locale_t duplocale(locale_t from) { return THE_LOCALE; }
int freelocale(locale_t which) { return 0; }
static locale_t used = LC_GLOBAL_LOCALE;
locale_t uselocale(locale_t to) {
    locale_t had = used;
    if (to) used = to;
    return had;
}
const char *querylocale(int which, locale_t of) { return "C"; }
struct lconv *localeconv_l(locale_t of) AS_IN_C(struct lconv *, localeconv())
double strtod_l(const char *s, char **end, locale_t of) AS_IN_C(double, strtod(s, end))
float strtof_l(const char *s, char **end, locale_t of) AS_IN_C(float, strtof(s, end))
long double strtold_l(const char *s, char **end, locale_t of) AS_IN_C(long double, strtold(s, end))
long strtol_l(const char *s, char **end, int base, locale_t of) { return strtol(s, end, base); }
long long strtoll_l(const char *s, char **end, int base, locale_t of) { return strtoll(s, end, base); }
unsigned long strtoul_l(const char *s, char **end, int base, locale_t of) { return strtoul(s, end, base); }
unsigned long long strtoull_l(const char *s, char **end, int base, locale_t of) { return strtoull(s, end, base); }
double atof_l(const char *s, locale_t of) AS_IN_C(double, atof(s))
int atoi_l(const char *s, locale_t of) { return atoi(s); }
long atol_l(const char *s, locale_t of) { return atol(s); }
int vprintf_l(locale_t of, const char *form, va_list all) AS_IN_C(int, vprintf(form, all))
int vfprintf_l(FILE *f, locale_t of, const char *form, va_list all) AS_IN_C(int, vfprintf(f, form, all))
int vsprintf_l(char *to, locale_t of, const char *form, va_list all) AS_IN_C(int, vsprintf(to, form, all))
int vsnprintf_l(char *to, size_t n, locale_t of, const char *form, va_list all) AS_IN_C(int, vsnprintf(to, n, form, all))
int vasprintf_l(char **to, locale_t of, const char *form, va_list all) AS_IN_C(int, vasprintf(to, form, all))
int vsscanf_l(const char *s, locale_t of, const char *form, va_list all) AS_IN_C(int, vsscanf(s, form, all))
#define GIVES(call)                \
    va_list all;                   \
    va_start(all, form);           \
    int given = call;              \
    va_end(all);                   \
    return given
int printf_l(locale_t of, const char *form, ...) { GIVES(vprintf_l(of, form, all)); }
int fprintf_l(FILE *f, locale_t of, const char *form, ...) { GIVES(vfprintf_l(f, of, form, all)); }
int sprintf_l(char *to, locale_t of, const char *form, ...) { GIVES(vsprintf_l(to, of, form, all)); }
int snprintf_l(char *to, size_t n, locale_t of, const char *form, ...) { GIVES(vsnprintf_l(to, n, of, form, all)); }
int asprintf_l(char **to, locale_t of, const char *form, ...) { GIVES(vasprintf_l(to, of, form, all)); }
int sscanf_l(const char *s, locale_t of, const char *form, ...) { GIVES(vsscanf_l(s, of, form, all)); }
int strcoll_l(const char *a, const char *b, locale_t of) { return strcoll(a, b); }
size_t strxfrm_l(char *to, const char *s, size_t n, locale_t of) { return strxfrm(to, s, n); }
int strcasecmp_l(const char *a, const char *b, locale_t of) { return strcasecmp(a, b); }
int strncasecmp_l(const char *a, const char *b, size_t n, locale_t of) { return strncasecmp(a, b, n); }
char *strcasestr_l(const char *in, const char *what, locale_t of) { return strcasestr(in, what); }
size_t strftime_l(char *to, size_t n, const char *form, const struct tm *t, locale_t of) { return strftime(to, n, form, t); }

// What `strptime` has found so far
struct reading {
    struct tm *to;
    int century, year, week, first_day, has_month, has_day, has_weekday, has_yearday, is_gmt;
};
// A number of so many digits at most, in a range
static const char *digits(const char *s, int most, int low, int high, int *to) {
    int n = 0;
    if (!isdigit((unsigned char)*s)) return 0;
    for (; most > 0 && isdigit((unsigned char)*s); most--) n = n * 10 + *s++ - '0';
    *to = n;
    return n < low || n > high ? 0 : s;
}
// A year may have a sign, and no more than that.
static const char *signed_digits(const char *s, int most, int *to) {
    int minus = *s == '-', n = 0;
    if (*s == '-' || *s == '+') s++, most--;
    else if (!isdigit((unsigned char)*s)) return 0;
    for (; most > 0 && isdigit((unsigned char)*s); most--) n = n * 10 + *s++ - '0';
    *to = minus ? -n : n;
    return s;
}
// A day or a month by its whole name or the short one
static const char *name_of(const char *s, int count, int *to) {
    for (int whole = 1; whole >= 0; whole--)
        for (int i = 0; i < count; i++) {
            struct tm t = {.tm_wday = i, .tm_mon = i};
            char name[16];
            size_t n = strftime(name, sizeof name, count == 7 ? whole ? "%A" : "%a" : whole ? "%B" : "%b", &t);
            if (!strncasecmp(s, name, n)) {
                *to = i;
                return s + n;
            }
        }
    return 0;
}
static const char *read_time(const char *s, const char *form, struct reading *r) {
    struct tm *t = r->to;
    while (s && *form) {
        char c = *form++;
        if (isspace((unsigned char)c)) {
            while (isspace((unsigned char)*s)) s++;
            continue;
        }
        if (c != '%') {
            if (*s++ != c) return 0;
            continue;
        }
        while (*form == 'E' || *form == 'O' || isdigit((unsigned char)*form)) form++;
        int n = 0;
        switch (c = *form ? *form++ : 0) {
        case '%':
            if (*s++ != '%') return 0;
            break;
        case 'n': case 't':
            while (isspace((unsigned char)*s)) s++;
            break;
        case '+': s = read_time(s, "%a %b %e %H:%M:%S %Z %Y", r); break;
        case 'c': s = read_time(s, "%a %b %e %H:%M:%S %Y", r); break;
        case 'D': case 'x': s = read_time(s, "%m/%d/%y", r); break;
        case 'F': s = read_time(s, "%Y-%m-%d", r); break;
        case 'R': s = read_time(s, "%H:%M", r); break;
        case 'r': s = read_time(s, "%I:%M:%S %p", r); break;
        case 'T': case 'X': s = read_time(s, "%H:%M:%S", r); break;
        case 'A': case 'a':
            s = name_of(s, 7, &t->tm_wday);
            r->has_weekday = 1;
            break;
        case 'B': case 'b': case 'h':
            s = name_of(s, 12, &t->tm_mon);
            r->has_month = 1;
            break;
        case 'C': s = signed_digits(s, 2, &r->century); break;
        case 'Y':
            if (!*s || isspace((unsigned char)*s)) break;
            if ((s = signed_digits(s, 4, &n))) r->century = n / 100, r->year = n % 100;
            break;
        case 'y':
            if (!*s || isspace((unsigned char)*s)) break;
            if ((s = signed_digits(s, 2, &n))) r->year = n < 0 ? n + 100 : n;
            if (n < 0) r->century = 19;
            break;
        case 'd': case 'e':
            s = digits(s, 2, 0, 31, &t->tm_mday);
            r->has_day = 1;
            break;
        case 'H': case 'k': s = digits(s, 2, 0, 23, &t->tm_hour); break;
        case 'I': case 'l': s = digits(s, 2, 0, 12, &t->tm_hour); break;
        case 'j':
            if ((s = digits(s, 3, 1, 366, &n))) t->tm_yday = n - 1;
            r->has_yearday = 1;
            break;
        case 'M': s = digits(s, 2, 0, 59, &t->tm_min); break;
        case 'm':
            if ((s = digits(s, 2, 1, 12, &n))) t->tm_mon = n - 1;
            r->has_month = 1;
            break;
        case 'p':
            if (strncasecmp(s, "AM", 2) && strncasecmp(s, "PM", 2) || t->tm_hour > 12) return 0;
            if (*s == 'p' || *s == 'P') t->tm_hour += t->tm_hour == 12 ? 0 : 12;
            else if (t->tm_hour == 12) t->tm_hour = 0;
            s += 2;
            break;
        case 'S': s = digits(s, 2, 0, 60, &t->tm_sec); break;
        case 's': {
            char *end;
            int before = errno;
            errno = 0;
            time_t at = strtol(s, &end, 10);
            if (errno == ERANGE) return 0;
            errno = before;
            s = end;
            gmtime_r(&at, t);
            r->century = (t->tm_year + 1900) / 100, r->year = t->tm_year % 100;
            r->has_month = r->has_day = r->has_weekday = r->has_yearday = r->is_gmt = 1;
            break;
        }
        case 'U': case 'W':
            s = digits(s, 2, 0, 53, &r->week);
            r->first_day = c == 'W';
            break;
        case 'u': case 'w':
            if ((s = digits(s, 1, c == 'u', c == 'u' ? 7 : 6, &n))) t->tm_wday = n % 7;
            r->has_weekday = 1;
            break;
        case 'V': s = digits(s, 2, 1, 53, &n); break;
        case 'Z': {
            while (isupper((unsigned char)s[n])) n++;
            int summer = n && strlen(tzname[1]) == n && !strncmp(s, tzname[1], n);
            if (n == 3 && !strncmp(s, "GMT", 3)) r->is_gmt = 1;
            else if (n && strlen(tzname[0]) == n && !strncmp(s, tzname[0], n)) t->tm_isdst = 0;
            else if (summer) t->tm_isdst = 1;
            else return 0;
            s += n;
            break;
        }
        case 'z': {
            int sign = *s == '-' ? -1 : 1;
            if (*s != '-' && *s != '+') return 0;
            for (int i = 1; i <= 4; i++)
                if (!isdigit((unsigned char)s[i])) return 0;
            digits(s + 1, 4, 0, 9999, &n);
            s += 5;
            t->tm_hour -= sign * (n / 100);
            t->tm_min -= sign * (n % 100);
            r->is_gmt = 1;
            break;
        }
        default: return 0;
        }
    }
    return s;
}
static int is_leap(int year) { return year % 4 == 0 && year % 100 != 0 || year % 400 == 0; }
// The weekday with which a year begins
static int first_of(int year) { return ((year - 1) * 365L + (year - 1) / 4 - (year - 1) / 100 + (year - 1) / 400 + 1) % 7; }
char *strptime(const char *s, const char *form, struct tm *to) {
    static const short before[2][13] = {{0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334, 365}, {0, 31, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335, 366}};
    const int none = -100000;
    struct reading r = {to, none, none, -1};
    tzset();
    s = read_time(s, form, &r);
    if (!s) return 0;
    if (r.century != none || r.year != none) {
        int y = r.year == none ? 0 : r.year;
        to->tm_year = r.century == none ? y < 69 ? y + 100 : y : r.century * 100 + y - 1900;
        int year = to->tm_year + 1900;
        const short *days = before[is_leap(year)];
        if (!r.has_yearday && r.has_month && r.has_day) {
            to->tm_yday = days[to->tm_mon] + to->tm_mday - 1;
            r.has_yearday = 1;
        } else if (!r.has_yearday && r.week >= 0) {
            if (!r.has_weekday) to->tm_wday = r.first_day;
            to->tm_yday = (7 - first_of(year) + r.first_day) % 7 + (r.week - 1) * 7 + (to->tm_wday - r.first_day + 7) % 7;
            if (to->tm_yday < 0) return 0;
            r.has_yearday = r.has_weekday = 1;
        }
        if (r.has_yearday) {
            int m = 0;
            while (m < 11 && to->tm_yday >= days[m + 1]) m++;
            if (!r.has_month) to->tm_mon = m;
            if (!r.has_day) to->tm_mday = to->tm_yday - days[to->tm_mon] + 1;
            if (!r.has_weekday) to->tm_wday = (first_of(year) + to->tm_yday) % 7;
        }
    }
    if (r.is_gmt) {
        time_t at = timegm(to);
        localtime_r(&at, to);
    }
    return (char *)s;
}
char *strptime_l(const char *s, const char *form, struct tm *to, locale_t of) { return strptime(s, form, to); }
int isalnum_l(int c, locale_t of) { return isalnum(c); }
int isalpha_l(int c, locale_t of) { return isalpha(c); }
int isblank_l(int c, locale_t of) { return isblank(c); }
int iscntrl_l(int c, locale_t of) { return iscntrl(c); }
int isdigit_l(int c, locale_t of) { return isdigit(c); }
int isgraph_l(int c, locale_t of) { return isgraph(c); }
int islower_l(int c, locale_t of) { return islower(c); }
int isprint_l(int c, locale_t of) { return isprint(c); }
int ispunct_l(int c, locale_t of) { return ispunct(c); }
int isspace_l(int c, locale_t of) { return isspace(c); }
int isupper_l(int c, locale_t of) { return isupper(c); }
int isxdigit_l(int c, locale_t of) { return isxdigit(c); }
int tolower_l(int c, locale_t of) { return tolower(c); }
int toupper_l(int c, locale_t of) { return toupper(c); }
size_t mbstowcs_l(wchar_t *to, const char *s, size_t n, locale_t of) { return mbstowcs(to, s, n); }
size_t wcstombs_l(char *to, const wchar_t *s, size_t n, locale_t of) { return wcstombs(to, s, n); }
int mbtowc_l(wchar_t *to, const char *s, size_t n, locale_t of) { return mbtowc(to, s, n); }
int wctomb_l(char *to, wchar_t c, locale_t of) { return wctomb(to, c); }
