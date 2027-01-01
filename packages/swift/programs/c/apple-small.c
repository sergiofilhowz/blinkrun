// Small functions of Apple's C library, with what a Mac says of each: files, texts, numbers, lists and locks
#include <ctype.h>
#include <copyfile.h>
#include <err.h>
#include <errno.h>
#include <fcntl.h>
#include <fnmatch.h>
#include <libgen.h>
#include <libkern/OSAtomic.h>
#include <math.h>
#include <net/ethernet.h>
#include <removefile.h>
#include <search.h>
#include <semaphore.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/clonefile.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/times.h>
#include <sys/sysctl.h>
#include <syslog.h>
#include <unistd.h>
#include <utime.h>
#include <uuid/uuid.h>
#include <wchar.h>
#include <mach/mach.h>
#include <malloc/malloc.h>
struct q { struct q *n, *p; int v; };
static int with(void *t, const void *a, const void *b) { ++*(int *)t; return *(int *)a - *(int *)b; }
static int cmp(const void *a, const void *b) { return *(int *)a - *(int *)b; }
int main(void) {
    setvbuf(stdout, 0, _IOLBF, 0); dup2(1, 2); setprogname("prog");
    errno = ENOENT; warn("a %d", 1); warnx("b"); warnc(EACCES, "c %s", "x"); warn(0); warnx(0);
    openlog("me", LOG_PERROR, LOG_USER); errno = EPERM; printf("%x\n", setlogmask(LOG_UPTO(LOG_ERR)));
    uuid_t u, v; printf("%d ", uuid_parse("12345678-9abc-def0-1122-334455667788", u)); char t[40]; uuid_unparse(u, t); printf("%s ", t); uuid_unparse_lower(u, t); printf("%s ", t);
    printf("%d %d ", uuid_parse("12345678-9abc-def0-1122-33445566778", v), uuid_parse("12345678-9abc-def0-1122-3344556677889", v)); uuid_clear(v); printf("%d %d %d %d\n", uuid_is_null(v), uuid_compare(u, v), uuid_compare(v, u), uuid_compare(u, u));
    uuid_generate(v); printf("%x %x\n", v[6] >> 4, v[8] >> 6);
    const char *p[] = {"/usr/lib", "/usr/", "usr", "/", ".", "..", "", "a//b//", "//a", "//", "///", "/a", "a/b/c", "a/"};
    for (int i = 0; i < 14; i++) { char b[100]; strcpy(b, p[i]); printf("[%s] %s ", p[i], basename(b)); strcpy(b, p[i]); printf("%s\n", dirname(b)); } printf("%s %s\n", basename(0), dirname(0));
    struct { const char *f, *s; int h; } m[] = {{"*.c","a.c",0},{"*.c",".c",FNM_PERIOD},{"*.c",".c",0},{"a*b*c","aXbYbc",0},{"a/*","a/b/c",0},{"a/*","a/b/c",FNM_PATHNAME},{"a/*","a/b/c",FNM_PATHNAME|FNM_LEADING_DIR},{"[a-c]x","bx",0},{"[!a-c]x","bx",0},{"[^a-c]x","dx",0},{"[]a]","]",0},{"[a","[a",0},{"\\*","*",0},{"\\*","\\*",FNM_NOESCAPE},{"ABC","abc",FNM_CASEFOLD},{"[A-C]","b",FNM_CASEFOLD},{"?","/",FNM_PATHNAME},{"?","",0},{"","",0},{"*","",0},{"a[/]b","a/b",FNM_PATHNAME},{"[[:alpha:]]","a",0},{"[[:digit:]]x","5x",0},{"*/b",".a/b",FNM_PERIOD|FNM_PATHNAME},{"a*","a/.b",FNM_PERIOD|FNM_PATHNAME},{"a/*","a/.b",FNM_PERIOD|FNM_PATHNAME},{"a/*","a/.b",FNM_PERIOD},{"[.]a",".a",FNM_PERIOD},{"**a","bca",0},{"a\\","a\\",0},{"a","a/b",FNM_LEADING_DIR}};
    for (int i = 0; i < sizeof m / sizeof *m; i++) printf("%s~%s:%d ", m[i].f, m[i].s, fnmatch(m[i].f, m[i].s, m[i].h)); puts("");
    char d[] = "/tmp/blinkrun-net-XXXXXX"; printf("%d\n", mkdtemp(d) != 0); chdir(d);
    int f = open("a", O_CREAT | O_RDWR, 0640); write(f, "hello", 5); close(f); struct utimbuf ut = {1000, 2000}; printf("%d ", utime("a", &ut)); struct stat st; stat("a", &st); printf("%ld %ld\n", st.st_atimespec.tv_sec, st.st_mtimespec.tv_sec);
    printf("%d ", copyfile("a", "b", 0, COPYFILE_ALL)); stat("b", &st); printf("%o %lld %ld\n", st.st_mode, st.st_size, st.st_mtimespec.tv_sec); errno = 0; printf("%d ", copyfile("a", "b", 0, COPYFILE_DATA | COPYFILE_EXCL)); printf("%d ", errno); errno = 0; printf("%d ", copyfile("zz", "b", 0, COPYFILE_DATA)); printf("%d ", errno); printf("%d ", copyfile("a", "b", 0, COPYFILE_DATA)); errno = 0; printf("%d %d ", clonefile("a", "c", 0), errno); errno = 0; printf("%d ", clonefile("a", "c", 0)); printf("%d\n", errno);
    symlink("a", "l"); printf("%d ", copyfile("l", "l2", 0, COPYFILE_DATA | COPYFILE_NOFOLLOW)); lstat("l2", &st); printf("%d ", S_ISLNK(st.st_mode)); printf("%d ", copyfile("b", "moved", 0, COPYFILE_ALL | COPYFILE_MOVE)); printf("%d\n", access("b", 0));
    mkdir("dir", 0755); mkdir("dir/x", 0700); close(open("dir/x/y", O_CREAT | O_WRONLY, 0600)); errno = 0; printf("%d ", removefile("dir", 0, 0)); printf("%d ", errno); printf("%d %d ", removefile("dir", 0, REMOVEFILE_RECURSIVE | REMOVEFILE_KEEP_PARENT), access("dir/x", 0)); printf("%d ", removefile(d, 0, REMOVEFILE_RECURSIVE)); printf("%d\n", access(d, 0));
    int list[8] = {1, 2, 3}; size_t n = 3; int k = 7; printf("%d ", *(int *)lsearch(&k, list, &n, 4, cmp)); printf("%zu %d %d\n", n, lfind(&k, list, &n, 4, cmp) != 0, (k = 9, lfind(&k, list, &n, 4, cmp) != 0));
    struct q a = {0, 0, 1}, b = {0, 0, 2}, c = {0, 0, 3}; insque(&a, 0); insque(&c, &a); insque(&b, &a); printf("%d %d %d\n", a.n->v, b.n->v, c.p->v); remque(&b); printf("%d %d\n", a.n->v, c.p->v);
    const char *why; long long r; errno = 0; r = strtonum("12", 1, 20, &why); printf("%lld %s %d, ", r, why ? why : "-", errno); r = strtonum("12x", 1, 20, &why); printf("%lld %s %d, ", r, why, errno); r = strtonum("30", 1, 20, &why); printf("%lld %s %d, ", r, why, errno); errno = 0; r = strtonum("-3", 1, 20, &why); printf("%lld %s %d\n", r, why, errno);
    char so[] = "a,b=3,,c=x y,zz", *at = so, *val; char *const names[] = {"a", "b", "c", 0}; while (*at) { int i = getsubopt(&at, names, &val); printf("%d %s %s;", i, val ? val : "-", suboptarg ? suboptarg : "-"); } puts("");
    printf("%ld %ld %s %s\n", a64l("zzzzz/"), a64l("./"), l64a(12345), l64a(-1));
    double x[] = {0, 1, 123.456, -0.00123, 1e20, 9.99, 0.5, INFINITY}; int dp, sg;
    for (int i = 0; i < 8; i++) { char *s = ecvt(x[i], 4, &dp, &sg); printf("%s %d %d ", s, i == 7 ? 0 : dp, sg); s = fcvt(x[i], 2, &dp, &sg); printf("%s %d %d ", s, i == 7 ? 0 : dp, sg); char g[64]; printf("%s, ", gcvt(x[i], 5, g)); } puts("");
    int ar[] = {5, 3, 9, 1}, calls = 0; qsort_r(ar, 4, 4, &calls, with); printf("%d%d%d%d %d ", ar[0], ar[1], ar[2], ar[3], calls > 0); int ar2[] = {5, 3, 9, 1}; printf("%d ", mergesort(ar2, 4, 4, cmp)); printf("%d ", ar2[3]); errno = 0; printf("%d %d ", mergesort(ar2, 4, 2, cmp), errno); printf("%d\n", heapsort(ar2, 4, 4, cmp));
    unsigned short s3[3] = {1, 2, 3}; printf("%f ", erand48(s3)); printf("%ld ", nrand48(s3)); printf("%ld ", jrand48(s3)); unsigned short *old = seed48(s3); printf("%x %x %x %ld\n", old[0], old[1], old[2], lrand48()); srandom(1); printf("%ld %ld ", random(), random()); srandom(42); printf("%ld ", random()); printf("%ld\n", random());
    char buf[32]; memset(buf, '.', 31); buf[31] = 0; printf("%d ", (int)((char *)memccpy(buf, "abcdef", 'c', 6) - buf)); printf("%d ", memccpy(buf, "abcdef", 'z', 6) == 0); memset_pattern4(buf + 8, "1234", 10); memset_pattern8(buf + 20, "ABCDEFGH", 9); printf("%s\n", buf);
    printf("%s %d %d %d\n", strnstr("hello world", "wor", 9), strnstr("hello world", "wor", 8) == 0, timingsafe_bcmp("ab", "ab", 2), timingsafe_bcmp("ab", "ac", 2)); printf("%s %d\n", strchrnul("abc", 'b'), *strchrnul("abc", 'z'));
    int md[] = {S_IFREG | 0644, S_IFDIR | 01777, S_IFREG | 04755, S_IFLNK | 02644, S_IFSOCK, S_IFIFO | 01000}; for (int i = 0; i < 6; i++) { char o[12]; strmode(md[i], o); printf("[%s]", o); } puts("");
    printf("%d %d %d %d %d %d\n", fls(0), fls(1), fls(-1), flsl(1L << 40), flsll(8), flsl(0)); char sw[7] = {0}; swab("abcdef", sw, 6); printf("%s\n", sw);
    printf("%d %d %d %d %d %d %d\n", digittoint('7'), digittoint('f'), digittoint('G'), ishexnumber('a') != 0, isnumber('5') != 0, isrune('a') != 0, isrune(200) != 0);
    printf("%g %g %g\n", 1.5, nexttoward(1, 2) - 1, 0.0);
    sem_t sm; errno = 0; printf("%d ", sem_init(&sm, 0, 1)); printf("%d\n", errno); printf("%d %d %d ", getiopolicy_np(0, 0), setiopolicy_np(0, 1, 3), getiopolicy_np(0, 1)); errno = 0; printf("%d %d\n", setiopolicy_np(99, 0, 0), errno);
    OSSpinLock sl = 0; OSSpinLockLock(&sl); printf("%d ", OSSpinLockTry(&sl)); OSSpinLockUnlock(&sl); printf("%d\n", sl);
    struct ether_addr *ea = ether_aton("0:1a:2b:ff:4:5"); printf("%s\n", ether_ntoa(ea));
    wchar_t w[40]; wcscpy(w, L"abc"); wcscat(w, L"déf"); printf("%zu %zu ", wcslen(w), wcslcpy(w, L"abcdef", 4)); printf("%ls %zu %d %d %d\n", w, wcslcat(w, L"xy", 5), wcscmp(w, L"abcx"), wcscasecmp(L"ABc", L"abD") < 0, wcsncasecmp(L"ABc", L"abD", 2));
    printf("%zu %zu %ls %ls %ls\n", wcsspn(L"aabbc", L"ab"), wcscspn(L"aabbc", L"c"), wcspbrk(L"hello", L"lo"), wcsrchr(L"hello", 'l'), wcsstr(L"hello", L"ll"));
    wchar_t tk[] = L"a,b;;c", *rest, *to = wcstok(tk, L",;", &rest); while (to) { printf("<%ls>", to); to = wcstok(0, L",;", &rest); } wchar_t *e; printf(" %g %ls ", wcstod(L" 1.5e3x", &e), e); printf("%ld %ls ", wcstol(L"0x1fz", &e, 0), e); printf("%lu\n", wcstoul(L"77", 0, 8));
    printf("%d %d %d %d\n", wcwidth('a'), wcwidth(0), wcwidth('\n'), wcswidth(L"abc", 2)); const char *mb = "xyz"; printf("%zu ", mbsrtowcs(w, &mb, 2, 0)); printf("%s ", mb); printf("%zu ", mbsrtowcs(w, &mb, 9, 0)); printf("%d ", mb == 0); const wchar_t *wm = L"hello"; printf("%zu ", wcsrtombs(buf, &wm, 3, 0)); printf("%ls %d %d\n", wm, btowc('a'), wctob(300));
    malloc_zone_t *z = malloc_default_zone(); void *zm = malloc_zone_malloc(z, 100); printf("%d %d ", malloc_size(zm) >= 100, malloc_zone_from_ptr(zm) == z); malloc_zone_free(z, zm); printf("%d\n", malloc_zone_check(z));
    OSQueueHead qh = OS_ATOMIC_QUEUE_INIT; OSAtomicEnqueue(&qh, &a, 0); OSAtomicEnqueue(&qh, &b, 0); printf("%d ", ((struct q *)OSAtomicDequeue(&qh, 0))->v); printf("%d ", ((struct q *)OSAtomicDequeue(&qh, 0))->v); printf("%d\n", OSAtomicDequeue(&qh, 0) == 0);
    errx(3, "end %d", 1);
}
