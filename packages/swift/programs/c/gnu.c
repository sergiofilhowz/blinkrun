// What GNU C has besides.
#include <alloca.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define swap(a, b) do { __typeof__(a) _t = a; a = b; b = _t; } while (0)
typedef unsigned __int128 u128;

static int lengths(int n, int m) {
    int grid[n][m];
    for (int i = 0; i < n; i++) for (int k = 0; k < m; k++) grid[i][k] = i * m + k;
    int (*row)[m] = &grid[n - 1];
    return sizeof grid / sizeof **grid + (*row)[m - 1];
}
static int rows(int n, int m, int a[n][m]) { return a[1][0] + sizeof *a; }
static char *reversed(const char *s, char *out) {
    size_t n = strlen(s);
    char *room = alloca(n + 1);
    for (size_t i = 0; i < n; i++) room[i] = s[n - 1 - i];
    room[n] = 0;
    return strcpy(out, room);
}
static void show(u128 x) { printf("%016lx%016lx\n", (unsigned long)(x >> 64), (unsigned long)x); }
__attribute__((noinline, const)) static int hidden(int x) { return x; }
struct __attribute__((packed)) Tight { char a; int b; };
struct Aligned { char a; int b __attribute__((aligned(16))); };

int main(void) {
    int x = ({ int y = 5; y * y; }), y = x ?: 1, z;
    swap(x, y);
    printf("%d %d %d\n", x, y, ({ for (z = 0; z < 7; z++) ; z; }));
    __auto_type text = "auto";
    printf("%s %d %d\n", text, lengths(3, hidden(4)), rows(2, 3, (int[2][3]){ { 1, 2, 3 }, { 4 } }));
    char room[20];
    puts(reversed("backwards", room));
    printf("%d %d %d %d\n", __builtin_popcount(0xf0f0), __builtin_clz(1), __builtin_ctzl(1ul << 40), __builtin_ffs(0));
    printf("%x %lx\n", __builtin_bswap32(0x11223344), __builtin_bswap64(0x1122334455667788));
    int out;
    long wide;
    printf("%d ", __builtin_add_overflow(INT_MAX, hidden(1), &out)), printf("%d ", out);
    printf("%d ", __builtin_mul_overflow(INT_MAX, hidden(2), &wide)), printf("%ld ", wide);
    printf("%d ", __builtin_sub_overflow(hidden(0), 1u, (unsigned *)&out)), printf("%d\n", out);
    printf("%d %d\n", __builtin_constant_p(5), __builtin_types_compatible_p(int, __typeof__(x)));
    printf("%s\n", __builtin_choose_expr(sizeof(int) == 4, "four", 4));
    u128 a = (u128)UINT64_MAX * UINT64_MAX;
    show(a), show(a + UINT64_MAX), show(a / 1000000007), show(a % 1000000007 << 70), show(-a >> 3);
    __int128 minus = -(__int128)hidden(5) * (1l << 62);
    printf("%ld %d %g\n", (long)(minus >> 60), minus < 0, (double)minus);
    printf("%zu %zu %zu\n", sizeof(struct Tight), sizeof(struct Aligned), _Alignof(struct Aligned));
    struct Tight t = { 1, 0x01020304 };
    printf("%d %x\n", ((char *)&t)[1], t.b);
    if (__builtin_expect(x > 100, 0)) __builtin_unreachable();
    extern int elsewhere __asm__("put_elsewhere");
    printf("%d\n", elsewhere);
    void *at = &&there;
    goto *at;
    puts("never");
there:
    printf("%zu %d\n", __builtin_strlen("four"), (char)0x80 < 0);
    return 0;
}
int elsewhere __asm__("put_elsewhere") = 12;
