// Whole numbers: what they are taken as, where they wrap, what shifts and divisions give.
#include <limits.h>
#include <stdint.h>
#include <stdio.h>

int zero = 0, one = 1, minus = -1;
unsigned char small = 200;
signed char low = -100;
unsigned short middle = 65535;
long large = 0x123456789abcdef0;

static int kind(int x) { return 1; }
#define KIND(x) _Generic((x), int: "int", unsigned: "unsigned", long: "long", unsigned long: "unsigned long", \
    long long: "long long", unsigned long long: "unsigned long long", char: "char", default: "other")

int main(void) {
    puts(KIND(small + small)), puts(KIND(1u + 1L)), puts(KIND(1 ? 1 : 2u)), puts(KIND('a')), puts(KIND(1L + 1ul));
    puts(KIND(0xffffffff)), puts(KIND(4294967295)), puts(KIND(2147483648)), puts(KIND(1LL)), puts(KIND(small << 1L));
    printf("%d %d %d\n", small + low, (unsigned char)(small + small), (signed char)(low + low));
    printf("%d %d\n", minus < 1u, minus < (long)1u);
    printf("%u %d %ld\n", minus + 0u, (int)4000000000u + zero, (long)(minus + 0u));
    printf("%d %d %d %d\n", -7 / (one + one), -7 % (one + one), 7 / -(one + one), 7 % -(one + one));
    printf("%u %u\n", (unsigned)-7 / (one + one), (unsigned)-7 % 10u);
    printf("%d %d\n", INT_MAX + one, INT_MIN - one);
    printf("%d %ld %lu\n", INT_MIN / (one + one), LONG_MIN + large, ULONG_MAX * large);
    printf("%d %d %x %d\n", -16 >> one, -1 >> 31 * one, 0xf0000000u >> (one + 3), one << 31);
    printf("%lx %lx %lx\n", large << 4, large >> 8, (unsigned long)-large >> 60);
    printf("%d %d %d\n", middle * middle == -131071, ~small, !small);
    small += 100, low -= 100, middle++;
    printf("%d %d %d\n", small, low, middle);
    small = 7;
    printf("%d ", small++), printf("%d ", ++small), printf("%d ", small--), printf("%d\n", --small);
    small *= 1.6, low <<= 2, large %= 1000;
    printf("%d %d %ld\n", small, low, large);
    int x = 5;
    x -= 2 - 1, x ^= x << 3, x |= 64, x &= ~4, x /= 3;
    printf("%d %d %d\n", x, x == 21 && one, zero || x - x);
    uint8_t a = 255;
    int8_t b = a;
    uint32_t c = b;
    int64_t d = c;
    uint16_t e = d;
    printf("%d %d %u %ld %d\n", a, b, c, (long)d, e);
    _Bool yes = 256, no = 0.0, part = 0.25;
    printf("%d %d %d %zu\n", yes, no, part, sizeof yes);
    yes++, no--;
    printf("%d %d\n", yes, no);
    long long sum = 0;
    for (int i = 0; i < 200; i++) sum = sum * 31 + (i % 7 - 3) * (i << i % 20);
    printf("%lld\n", sum);
    unsigned long u = 0;
    for (unsigned i = 1; i < 64; i++) u += (~0ul / i) ^ (~0ul % i << i);
    printf("%lu\n", u);
    return 0;
}
