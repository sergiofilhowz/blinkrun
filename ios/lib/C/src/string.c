// Bytes and texts. `memcpy`, `memmove`, `memset`, `memcmp` and `strlen` are the compiler's own.
#include "native.h"
#include <ctype.h>
#include <errno.h>
#include <stdlib.h>
#include <string.h>

void *memchr(const void *at, int c, size_t n) {
    const unsigned char *s = at;
    for (; n; n--, s++) {
        if (*s == (unsigned char)c) return (void *)s;
    }
    return 0;
}

void *memrchr(const void *at, int c, size_t n) {
    const unsigned char *s = at;
    while (n--) {
        if (s[n] == (unsigned char)c) return (void *)(s + n);
    }
    return 0;
}

void *rawmemchr(const void *at, int c) {
    const unsigned char *s = at;
    while (*s != (unsigned char)c) s++;
    return (void *)s;
}

void *mempcpy(void *to, const void *from, size_t n) { return (char *)memcpy(to, from, n) + n; }

void *memmem(const void *in, size_t n, const void *what, size_t k) {
    const char *s = in;
    if (!k) return (void *)s;
    for (; n >= k; n--, s++) {
        if (*s == *(const char *)what && !memcmp(s, what, k)) return (void *)s;
    }
    return 0;
}

int bcmp(const void *a, const void *b, size_t n) { return memcmp(a, b, n); }
void bcopy(const void *from, void *to, size_t n) { memmove(to, from, n); }
void bzero(void *at, size_t n) { memset(at, 0, n); }
void explicit_bzero(void *at, size_t n) { memset(at, 0, n); }

int memset_s(void *at, size_t room, int c, size_t n) {
    if (!at) return EINVAL;
    memset(at, c, n < room ? n : room);
    return n > room ? EOVERFLOW : 0;
}

size_t strnlen(const char *s, size_t n) {
    const char *end = memchr(s, 0, n);
    return end ? (size_t)(end - s) : n;
}

char *stpcpy(char *to, const char *from) {
    size_t n = strlen(from);
    memcpy(to, from, n + 1);
    return to + n;
}

char *strcpy(char *to, const char *from) {
    memcpy(to, from, strlen(from) + 1);
    return to;
}

char *stpncpy(char *to, const char *from, size_t n) {
    size_t k = strnlen(from, n);
    memcpy(to, from, k);
    memset(to + k, 0, n - k);
    return to + k;
}

char *strncpy(char *to, const char *from, size_t n) {
    stpncpy(to, from, n);
    return to;
}

char *strcat(char *to, const char *from) {
    strcpy(to + strlen(to), from);
    return to;
}

char *strncat(char *to, const char *from, size_t n) {
    size_t at = strlen(to), k = strnlen(from, n);
    memcpy(to + at, from, k);
    to[at + k] = 0;
    return to;
}

size_t strlcpy(char *to, const char *from, size_t room) {
    size_t n = strlen(from);
    if (room) {
        size_t k = n < room ? n : room - 1;
        memcpy(to, from, k);
        to[k] = 0;
    }
    return n;
}

size_t strlcat(char *to, const char *from, size_t room) {
    size_t at = strnlen(to, room);
    if (at == room) return room + strlen(from);
    return at + strlcpy(to + at, from, room - at);
}

int strcmp(const char *a, const char *b) {
    while (*a == *b && *a) a++, b++;
    return *(const unsigned char *)a - *(const unsigned char *)b;
}

int strncmp(const char *a, const char *b, size_t n) {
    for (; n && *a == *b && *a; n--) a++, b++;
    return n ? *(const unsigned char *)a - *(const unsigned char *)b : 0;
}

int strcoll(const char *a, const char *b) { return strcmp(a, b); }

size_t strxfrm(char *to, const char *from, size_t n) {
    size_t k = strlen(from);
    if (k < n) strcpy(to, from);
    return k;
}

int strcasecmp(const char *a, const char *b) {
    while (tolower((unsigned char)*a) == tolower((unsigned char)*b) && *a) a++, b++;
    return tolower((unsigned char)*a) - tolower((unsigned char)*b);
}

int strncasecmp(const char *a, const char *b, size_t n) {
    for (; n && tolower((unsigned char)*a) == tolower((unsigned char)*b) && *a; n--) a++, b++;
    return n ? tolower((unsigned char)*a) - tolower((unsigned char)*b) : 0;
}

char *strchrnul(const char *s, int c) {
    while (*s && *s != (char)c) s++;
    return (char *)s;
}

char *strchr(const char *s, int c) {
    s = strchrnul(s, c);
    return *s == (char)c ? (char *)s : 0;
}

char *strrchr(const char *s, int c) { return memrchr(s, c, strlen(s) + 1); }
char *index(const char *s, int c) { return strchr(s, c); }
char *rindex(const char *s, int c) { return strrchr(s, c); }

size_t strspn(const char *s, const char *set) {
    size_t n = 0;
    while (s[n] && strchr(set, s[n])) n++;
    return n;
}

size_t strcspn(const char *s, const char *set) {
    size_t n = 0;
    while (s[n] && !strchr(set, s[n])) n++;
    return n;
}

char *strpbrk(const char *s, const char *set) {
    s += strcspn(s, set);
    return *s ? (char *)s : 0;
}

char *strstr(const char *s, const char *what) { return memmem(s, strlen(s), what, strlen(what)); }

char *strcasestr(const char *s, const char *what) {
    size_t n = strlen(what);
    for (;; s++) {
        if (!strncasecmp(s, what, n)) return (char *)s;
        if (!*s) return 0;
    }
}

char *strtok_r(char *s, const char *set, char **rest) {
    if (!s) s = *rest;
    s += strspn(s, set);
    if (!*s) {
        *rest = s;
        return 0;
    }
    char *end = s + strcspn(s, set);
    if (*end) *end++ = 0;
    *rest = end;
    return s;
}

char *strtok(char *s, const char *set) {
    static char *rest;
    return strtok_r(s, set, &rest);
}

char *strsep(char **at, const char *set) {
    char *s = *at;
    if (!s) return 0;
    char *end = s + strcspn(s, set);
    *at = *end ? end + 1 : 0;
    *end = 0;
    return s;
}

char *strndup(const char *s, size_t n) {
    size_t k = strnlen(s, n);
    char *to = malloc(k + 1);
    if (!to) return 0;
    memcpy(to, s, k);
    to[k] = 0;
    return to;
}

char *strdup(const char *s) { return strndup(s, strlen(s)); }

int ffs(int x) { return __builtin_ffs(x); }
int ffsl(long x) { return __builtin_ffsl(x); }
int ffsll(long long x) { return __builtin_ffsll(x); }

// ---- the texts of errors ----

static const char *const texts[] = {
    [0] = "Undefined error: 0",
    [EPERM] = "Operation not permitted",
    [ENOENT] = "No such file or directory",
    [ESRCH] = "No such process",
    [EINTR] = "Interrupted system call",
    [EIO] = "Input/output error",
    [ENXIO] = "Device not configured",
    [E2BIG] = "Argument list too long",
    [ENOEXEC] = "Exec format error",
    [EBADF] = "Bad file descriptor",
    [ECHILD] = "No child processes",
    [EDEADLK] = "Resource deadlock avoided",
    [ENOMEM] = "Cannot allocate memory",
    [EACCES] = "Permission denied",
    [EFAULT] = "Bad address",
    [ENOTBLK] = "Block device required",
    [EBUSY] = "Resource busy",
    [EEXIST] = "File exists",
    [EXDEV] = "Cross-device link",
    [ENODEV] = "Operation not supported by device",
    [ENOTDIR] = "Not a directory",
    [EISDIR] = "Is a directory",
    [EINVAL] = "Invalid argument",
    [ENFILE] = "Too many open files in system",
    [EMFILE] = "Too many open files",
    [ENOTTY] = "Inappropriate ioctl for device",
    [ETXTBSY] = "Text file busy",
    [EFBIG] = "File too large",
    [ENOSPC] = "No space left on device",
    [ESPIPE] = "Illegal seek",
    [EROFS] = "Read-only file system",
    [EMLINK] = "Too many links",
    [EPIPE] = "Broken pipe",
    [EDOM] = "Numerical argument out of domain",
    [ERANGE] = "Result too large",
    [EAGAIN] = "Resource temporarily unavailable",
    [EINPROGRESS] = "Operation now in progress",
    [EALREADY] = "Operation already in progress",
    [ENOTSOCK] = "Socket operation on non-socket",
    [EDESTADDRREQ] = "Destination address required",
    [EMSGSIZE] = "Message too long",
    [EPROTOTYPE] = "Protocol wrong type for socket",
    [ENOPROTOOPT] = "Protocol not available",
    [EPROTONOSUPPORT] = "Protocol not supported",
    [ESOCKTNOSUPPORT] = "Socket type not supported",
    [ENOTSUP] = "Operation not supported",
    [EPFNOSUPPORT] = "Protocol family not supported",
    [EAFNOSUPPORT] = "Address family not supported by protocol family",
    [EADDRINUSE] = "Address already in use",
    [EADDRNOTAVAIL] = "Can't assign requested address",
    [ENETDOWN] = "Network is down",
    [ENETUNREACH] = "Network is unreachable",
    [ENETRESET] = "Network dropped connection on reset",
    [ECONNABORTED] = "Software caused connection abort",
    [ECONNRESET] = "Connection reset by peer",
    [ENOBUFS] = "No buffer space available",
    [EISCONN] = "Socket is already connected",
    [ENOTCONN] = "Socket is not connected",
    [ESHUTDOWN] = "Can't send after socket shutdown",
    [ETOOMANYREFS] = "Too many references: can't splice",
    [ETIMEDOUT] = "Operation timed out",
    [ECONNREFUSED] = "Connection refused",
    [ELOOP] = "Too many levels of symbolic links",
    [ENAMETOOLONG] = "File name too long",
    [EHOSTDOWN] = "Host is down",
    [EHOSTUNREACH] = "No route to host",
    [ENOTEMPTY] = "Directory not empty",
    [EPROCLIM] = "Too many processes",
    [EUSERS] = "Too many users",
    [EDQUOT] = "Disc quota exceeded",
    [ESTALE] = "Stale NFS file handle",
    [EREMOTE] = "Too many levels of remote in path",
    [EBADRPC] = "RPC struct is bad",
    [ERPCMISMATCH] = "RPC version wrong",
    [EPROGUNAVAIL] = "RPC prog. not avail",
    [EPROGMISMATCH] = "Program version wrong",
    [EPROCUNAVAIL] = "Bad procedure for program",
    [ENOLCK] = "No locks available",
    [ENOSYS] = "Function not implemented",
    [EFTYPE] = "Inappropriate file type or format",
    [EAUTH] = "Authentication error",
    [ENEEDAUTH] = "Need authenticator",
    [EPWROFF] = "Device power is off",
    [EDEVERR] = "Device error",
    [EOVERFLOW] = "Value too large to be stored in data type",
    [EBADEXEC] = "Bad executable (or shared library)",
    [EBADARCH] = "Bad CPU type in executable",
    [ESHLIBVERS] = "Shared library version mismatch",
    [EBADMACHO] = "Malformed Mach-o file",
    [ECANCELED] = "Operation canceled",
    [EIDRM] = "Identifier removed",
    [ENOMSG] = "No message of desired type",
    [EILSEQ] = "Illegal byte sequence",
    [ENOATTR] = "Attribute not found",
    [EBADMSG] = "Bad message",
    [EMULTIHOP] = "EMULTIHOP (Reserved)",
    [ENODATA] = "No message available on STREAM",
    [ENOLINK] = "ENOLINK (Reserved)",
    [ENOSR] = "No STREAM resources",
    [ENOSTR] = "Not a STREAM",
    [EPROTO] = "Protocol error",
    [ETIME] = "STREAM ioctl timeout",
    [EOPNOTSUPP] = "Operation not supported on socket",
    [ENOPOLICY] = "Policy not found",
    [ENOTRECOVERABLE] = "State not recoverable",
    [EOWNERDEAD] = "Previous owner died",
    [EQFULL] = "Interface output queue is full",
    [ENOTCAPABLE] = "Capabilities insufficient",
};

const char *__error_text(int code) {
    if (code < 0 || code >= (int)(sizeof texts / sizeof *texts)) return 0;
    return texts[code];
}

int strerror_r(int code, char *to, size_t room) {
    const char *text = __error_text(code);
    char number[40] = "Unknown error: ";
    if (!text) {
        char digits[12];
        int n = 0;
        unsigned x = code < 0 ? -(unsigned)code : (unsigned)code;
        do digits[n++] = (char)('0' + x % 10); while (x /= 10);
        if (code < 0) digits[n++] = '-';
        size_t at = strlen(number);
        while (n) number[at++] = digits[--n];
        number[at] = 0;
    }
    size_t had = strlcpy(to, text ? text : number, room);
    if (!text) return EINVAL;
    return had >= room ? ERANGE : 0;
}

char *strerror(int code) {
    static char room[64];
    const char *text = __error_text(code);
    if (text) return (char *)text;
    strerror_r(code, room, sizeof room);
    errno = EINVAL;
    return room;
}
