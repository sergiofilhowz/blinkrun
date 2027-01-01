// What the compiler and the programs it makes need of memory: words at an address, pages, and a
// way into code. An address is a number here, as all that generated code holds lies outside of what
// Kova knows.
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdbool.h>
#include <stdint.h>
#include <math.h>
#include <signal.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/random.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <errno.h>
#include <time.h>
#include <ucontext.h>
#if defined(__x86_64__)
#include <wmmintrin.h>
#endif

static inline uint64_t sw_get64(uint64_t at) {
    uint64_t x;
    memcpy(&x, (const void *)at, 8);
    return x;
}

static inline uint32_t sw_get32(uint64_t at) {
    uint32_t x;
    memcpy(&x, (const void *)at, 4);
    return x;
}

static inline uint16_t sw_get16(uint64_t at) {
    uint16_t x;
    memcpy(&x, (const void *)at, 2);
    return x;
}

static inline uint8_t sw_get8(uint64_t at) { return *(const uint8_t *)at; }

static inline void sw_set64(uint64_t at, uint64_t x) { memcpy((void *)at, &x, 8); }

static inline void sw_set32(uint64_t at, uint32_t x) { memcpy((void *)at, &x, 4); }

static inline void sw_set16(uint64_t at, uint16_t x) { memcpy((void *)at, &x, 2); }

static inline void sw_set8(uint64_t at, uint8_t x) { *(uint8_t *)at = x; }

static inline void sw_move(uint64_t to, uint64_t from, uint64_t bytes) {
    memmove((void *)to, (const void *)from, bytes);
}

static inline void sw_fill(uint64_t at, uint8_t byte, uint64_t bytes) {
    memset((void *)at, byte, bytes);
}

static inline int32_t sw_compare(uint64_t a, uint64_t b, uint64_t bytes) {
    return memcmp((const void *)a, (const void *)b, bytes);
}

// From Kova's memory to an address, and back
static inline void sw_put(uint64_t to, const uint8_t *from, uint64_t bytes) {
    memcpy((void *)to, from, bytes);
}

static inline void sw_take(uint8_t *to, uint64_t from, uint64_t bytes) {
    memcpy(to, (const void *)from, bytes);
}

// Pages that take no memory until they are written; 0 if there are none.
static inline uint64_t sw_pages(uint64_t bytes, bool code) {
    int kind = PROT_READ | PROT_WRITE | (code ? PROT_EXEC : 0);
    void *at = mmap(NULL, bytes, kind, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    return at == MAP_FAILED ? 0 : (uint64_t)at;
}

static inline void sw_give_pages(uint64_t at, uint64_t bytes) { munmap((void *)at, bytes); }

// Pages that nobody may touch, as those below a stack
static inline void sw_guard(uint64_t at, uint64_t bytes) {
    mprotect((void *)at, bytes, PROT_NONE);
}

static inline uint64_t sw_enter(uint64_t code, uint64_t a, uint64_t b) {
    return ((uint64_t(*)(uint64_t, uint64_t))code)(a, b);
}

static inline uint32_t sw_f32_bits(double x) {
    float y = (float)x;
    uint32_t bits;
    memcpy(&bits, &y, 4);
    return bits;
}

static inline double sw_f64(uint64_t bits) {
    double x;
    memcpy(&x, &bits, 8);
    return x;
}

static inline uint64_t sw_bits(double x) {
    uint64_t bits;
    memcpy(&bits, &x, 8);
    return bits;
}

// Where the state of the program that this thread runs is, for what the program calls.
static _Thread_local uint64_t sw_state;

static inline uint64_t sw_here(void) { return sw_state; }

static inline void sw_be_here(uint64_t at) { sw_state = at; }

// Pages whose bytes nobody needs any more; they are zeros when they are read again.
static inline void sw_forget(uint64_t at, uint64_t bytes) {
    madvise((void *)at, bytes, MADV_DONTNEED);
}

// The addresses of functions that generated code calls
typedef uint64_t (*sw_go1)(uint64_t);
typedef uint64_t (*sw_go2)(uint64_t, uint64_t);
typedef uint64_t (*sw_go3)(uint64_t, uint64_t, uint64_t);
typedef uint64_t (*sw_go4)(uint64_t, uint64_t, uint64_t, uint64_t);
typedef uint64_t (*sw_go5)(uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
typedef uint64_t (*sw_go6)(uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
typedef uint64_t (*sw_go8)(uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t,
                           uint64_t);

static inline uint64_t sw_at1(sw_go1 f) { return (uint64_t)f; }

static inline uint64_t sw_at2(sw_go2 f) { return (uint64_t)f; }

static inline uint64_t sw_at3(sw_go3 f) { return (uint64_t)f; }

static inline uint64_t sw_at4(sw_go4 f) { return (uint64_t)f; }

static inline uint64_t sw_at5(sw_go5 f) { return (uint64_t)f; }

static inline uint64_t sw_at6(sw_go6 f) { return (uint64_t)f; }

static inline uint64_t sw_at8(sw_go8 f) { return (uint64_t)f; }

// ---- numbers and clocks ----

static inline double sw_f64_of(uint32_t bits) {
    float x;
    memcpy(&x, &bits, 4);
    return x;
}

static inline double sw_scale(double x, int64_t by) {
    int n = by > 5000 ? 5000 : by < -5000 ? -5000 : (int)by;
    return scalbn(x, n);
}

static inline double sw_fmod(double x, double y) { return fmod(x, y); }

static inline double sw_remainder(double x, double y) { return remainder(x, y); }

static inline double sw_fma(double x, double y, double z) { return fma(x, y, z); }

// Nanoseconds since the machine began, or since 1970
static inline uint64_t sw_clock(bool real) {
    struct timespec t;
    clock_gettime(real ? CLOCK_REALTIME : CLOCK_MONOTONIC, &t);
    return (uint64_t)t.tv_sec * 1000000000 + (uint64_t)t.tv_nsec;
}

static inline uint64_t sw_chance(void) {
    uint64_t x = 0;
    if (getrandom(&x, 8, 0) != 8) x = sw_clock(true);
    return x;
}

// One of the kernel's own calls: what it gives, or the number of what went wrong below zero.
static inline uint64_t sw_system(uint64_t n, uint64_t a, uint64_t b, uint64_t c, uint64_t d,
                                 uint64_t e, uint64_t f) {
    long out = syscall((long)n, a, b, c, d, e, f);
    return out == -1 ? (uint64_t)(-(int64_t)errno) : (uint64_t)out;
}

// ---- a program that goes wrong ----

// Eight words: where the stack that runs begins and ends, where to go on, with which stack; then
// what was found: the instruction, the stack, the address that isn't there, the signal.
static uint64_t *sw_watched;

static void sw_crash(int signal, siginfo_t *info, void *context) {
    ucontext_t *u = context;
    uint64_t sp = (uint64_t)u->uc_mcontext.gregs[REG_RSP];
    if (sw_watched && sp >= sw_watched[0] && sp < sw_watched[1]) {
        sw_watched[4] = (uint64_t)u->uc_mcontext.gregs[REG_RIP];
        sw_watched[5] = sp;
        sw_watched[6] = (uint64_t)info->si_addr;
        sw_watched[7] = (uint64_t)signal;
        u->uc_mcontext.gregs[REG_RIP] = (int64_t)sw_watched[2];
        u->uc_mcontext.gregs[REG_RSP] = (int64_t)sw_watched[3];
        return;
    }
    // Not the program's: it happens again, and ends the process.
    struct sigaction plain;
    memset(&plain, 0, sizeof plain);
    plain.sa_handler = SIG_DFL;
    sigaction(signal, &plain, NULL);
}

// ---- taking turns ----

// The stacks of a program go on one after the other where they wait. Its own code in C may never do:
// a clock that counts only what this thread works for rings every two milliseconds, and where the
// instruction is in code that was made for the program, its stack asks whose turn it is.
static uint64_t sw_turn_from, sw_turn_to, sw_turn_ask;

static void sw_turn(int signal, siginfo_t *info, void *context) {
    ucontext_t *u = context;
    uint64_t at = (uint64_t)u->uc_mcontext.gregs[REG_RIP];
    if (at < sw_turn_from || at >= sw_turn_to) return;
    int why = errno;
    ((sw_go1)sw_turn_ask)(at);
    errno = why;
}

// Code in Swift can't be left anywhere: an object may be between two that keep it. It is stopped
// where it comes to one of some places, by an instruction that stops it, for one turn.
static struct { uint64_t at; uint8_t was; } sw_stops[512];
static int sw_stop_count;

static inline void sw_clear_stops(void) {
    while (sw_stop_count > 0) {
        sw_stop_count--;
        *(volatile uint8_t *)sw_stops[sw_stop_count].at = sw_stops[sw_stop_count].was;
    }
}

static inline void sw_stop_at(uint64_t at) {
    volatile uint8_t *to = (volatile uint8_t *)at;
    if (*to == 0xCC || sw_stop_count == 512) return;
    sw_stops[sw_stop_count].at = at;
    sw_stops[sw_stop_count].was = *to;
    sw_stop_count++;
    *to = 0xCC;
}

static void sw_stopped(int signal, siginfo_t *info, void *context) {
    ucontext_t *u = context;
    uint64_t at = (uint64_t)u->uc_mcontext.gregs[REG_RIP] - 1;
    int i = 0;
    while (i < sw_stop_count && sw_stops[i].at != at) i++;
    if (i == sw_stop_count) {
        sw_crash(signal, info, context);
        return;
    }
    sw_clear_stops();
    u->uc_mcontext.gregs[REG_RIP] = (int64_t)at;
    int why = errno;
    ((sw_go1)sw_turn_ask)(at | (uint64_t)1 << 63);
    errno = why;
}

// Begins with it, in this process.
static inline void sw_take_turns(uint64_t from, uint64_t to, uint64_t ask) {
    sw_turn_from = from;
    sw_turn_to = to;
    sw_turn_ask = ask;
    struct sigaction act;
    memset(&act, 0, sizeof act);
    act.sa_sigaction = sw_turn;
    act.sa_flags = SA_SIGINFO | SA_RESTART | SA_NODEFER;
    sigaction(SIGVTALRM, &act, NULL);
    act.sa_sigaction = sw_stopped;
    sigaction(SIGTRAP, &act, NULL);
    struct sigevent how;
    memset(&how, 0, sizeof how);
    how.sigev_notify = SIGEV_THREAD_ID;
    how.sigev_signo = SIGVTALRM;
    how._sigev_un._tid = (int)syscall(SYS_gettid);
    timer_t timer;
    if (timer_create(CLOCK_THREAD_CPUTIME_ID, &how, &timer) != 0) return;
    struct itimerspec every = {{0, 2000000}, {0, 2000000}};
    timer_settime(timer, 0, &every, NULL);
}

// ---- where the time goes ----

// Every millisecond that this thread works leaves a sample: how many words follow, the instruction, or the number of what
// the program has asked for where that isn't the program's, and the addresses on the program's stack that come after a call in its code. Most are of functions that
// are being called; some that were called before have left theirs there too.
enum { SW_SAMPLES = 24 << 20, SW_SAMPLE = 400, SW_SAMPLED = 1 << 18 };
static uint64_t *sw_samples, sw_sampled, sw_sample_from, sw_sample_to, sw_sample_stack, sw_sample_asked;
static timer_t sw_sample_timer;

static void sw_sample(int signal, siginfo_t *info, void *context) {
    ucontext_t *u = context;
    if (!sw_watched || sw_sampled + SW_SAMPLE + 2 > SW_SAMPLES) return;
    uint64_t *to = sw_samples + sw_sampled, n = 1;
    uint64_t at = (uint64_t)u->uc_mcontext.gregs[REG_RIP], sp = (uint64_t)u->uc_mcontext.gregs[REG_RSP];
    to[1] = at;
    if (sp < sw_watched[0] || sp >= sw_watched[1]) {
        // Somebody works for it, and it waits where it has asked.
        to[1] = *(uint64_t *)sw_sample_asked;
        sp = *(uint64_t *)sw_sample_stack;
    }
    uint64_t end = sw_watched[1];
    if (sp < sw_watched[0] || sp >= end) end = sp;
    if (end - sp > SW_SAMPLED) end = sp + SW_SAMPLED;
    for (uint64_t a = (sp + 7) & ~(uint64_t)7; a + 8 <= end && n < SW_SAMPLE; a += 8) {
        uint64_t x = *(uint64_t *)a;
        if (x < sw_sample_from + 8 || x >= sw_sample_to) continue;
        const uint8_t *b = (const uint8_t *)x;
        if (b[-5] == 0xE8 || b[-2] == 0xFF || b[-3] == 0xFF || b[-4] == 0xFF || b[-6] == 0xFF || b[-7] == 0xFF) to[++n] = x;
    }
    to[0] = n;
    sw_sampled += n + 1;
}

// Begins with it; `stack` is where the address of a stack is kept whose program waits, and `asked` where what it waits for is.
static inline bool sw_take_samples(uint64_t from, uint64_t to, uint64_t stack, uint64_t asked) {
    void *room = mmap(NULL, (size_t)SW_SAMPLES * 8, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    if (room == MAP_FAILED) return false;
    sw_samples = room;
    sw_sampled = 0;
    sw_sample_from = from;
    sw_sample_to = to;
    sw_sample_stack = stack;
    sw_sample_asked = asked;
    struct sigaction act;
    memset(&act, 0, sizeof act);
    act.sa_sigaction = sw_sample;
    act.sa_flags = SA_SIGINFO | SA_RESTART;
    sigaction(SIGPROF, &act, NULL);
    struct sigevent how;
    memset(&how, 0, sizeof how);
    how.sigev_notify = SIGEV_THREAD_ID;
    how.sigev_signo = SIGPROF;
    how._sigev_un._tid = (int)syscall(SYS_gettid);
    if (timer_create(CLOCK_THREAD_CPUTIME_ID, &how, &sw_sample_timer) != 0) return false;
    struct itimerspec every = {{0, 1000000}, {0, 1000000}};
    return timer_settime(sw_sample_timer, 0, &every, NULL) == 0;
}

// Ends it, and gives how many words there are and where.
static inline uint64_t sw_end_samples(uint64_t *at) {
    timer_delete(sw_sample_timer);
    *at = (uint64_t)sw_samples;
    return sw_sampled;
}

static inline void sw_watch(uint64_t words) {
    static char room[65536];
    static const int all[5] = {SIGSEGV, SIGBUS, SIGILL, SIGFPE, SIGTRAP};
    stack_t stack;
    memset(&stack, 0, sizeof stack);
    stack.ss_sp = room;
    stack.ss_size = sizeof room;
    sigaltstack(&stack, NULL);
    sw_watched = (uint64_t *)words;
    struct sigaction act;
    memset(&act, 0, sizeof act);
    act.sa_sigaction = sw_crash;
    act.sa_flags = SA_SIGINFO | SA_ONSTACK;
    for (int i = 0; i < 5; i++) sigaction(all[i], &act, NULL);
}

static inline uint64_t sw_place(uint8_t *at) { return (uint64_t)at; }

// AES by the processor's own instructions, for whole blocks: 0 each by itself, 1 that back, 2 CBC,
// 3 that back, 4 the blocks that a counter of 64 bits gives. `keys` has the 16 bytes of each round. False if
// the processor has none of them. `to` may be where `from` is.
#if defined(__x86_64__)
__attribute__((target("aes,sse2"))) static inline bool sw_aes_blocks(
    const uint8_t *keys, uint64_t rounds, uint64_t what, uint64_t chain, uint64_t from, uint64_t to, uint64_t count) {
    __m128i k[15];
    const __m128i *in = (const __m128i *)from, *given = (const __m128i *)keys;
    __m128i *out = (__m128i *)to, last = _mm_setzero_si128();
    uint64_t n = rounds - 1, i = 0;
    bool back = what == 1 || what == 3;
    for (uint64_t r = 0; r <= n; r++) k[r] = _mm_loadu_si128(given + (back ? n - r : r));
    if (back) for (uint64_t r = 1; r < n; r++) k[r] = _mm_aesimc_si128(k[r]);
    if (what > 1) last = _mm_loadu_si128((const __m128i *)chain);
    if (what == 2) {
        for (; i < count; i++) {
            last = _mm_xor_si128(_mm_xor_si128(last, _mm_loadu_si128(in + i)), k[0]);
            for (uint64_t r = 1; r < n; r++) last = _mm_aesenc_si128(last, k[r]);
            last = _mm_aesenclast_si128(last, k[n]);
            _mm_storeu_si128(out + i, last);
        }
        _mm_storeu_si128((__m128i *)chain, last);
        return true;
    }
    uint64_t high = 0, low = 0;
    if (what == 4) {
        high = __builtin_bswap64(sw_get64(chain));
        low = __builtin_bswap64(sw_get64(chain + 8));
    }
    while (i < count) {
        uint64_t some = count - i < 8 ? count - i : 8;
        __m128i was[8], x[8];
        for (uint64_t j = 0; j < some; j++) {
            if (what == 4) {
                was[j] = _mm_set_epi64x((int64_t)__builtin_bswap64(low), (int64_t)__builtin_bswap64(high));
                low++;
            } else {
                was[j] = _mm_loadu_si128(in + i + j);
            }
            x[j] = _mm_xor_si128(was[j], k[0]);
        }
        for (uint64_t r = 1; r < n; r++)
            for (uint64_t j = 0; j < some; j++) x[j] = back ? _mm_aesdec_si128(x[j], k[r]) : _mm_aesenc_si128(x[j], k[r]);
        for (uint64_t j = 0; j < some; j++) {
            x[j] = back ? _mm_aesdeclast_si128(x[j], k[n]) : _mm_aesenclast_si128(x[j], k[n]);
            if (what == 3) {
                x[j] = _mm_xor_si128(x[j], last);
                last = was[j];
            }
            if (what == 4) x[j] = _mm_xor_si128(x[j], _mm_loadu_si128(in + i + j));
            _mm_storeu_si128(out + i + j, x[j]);
        }
        i += some;
    }
    if (what == 3) _mm_storeu_si128((__m128i *)chain, last);
    if (what == 4) sw_set64(chain + 8, __builtin_bswap64(low));
    return true;
}
// The keys of all rounds, out of one of `n` words
__attribute__((target("aes,sse2"))) static inline void sw_aes_keys(const uint8_t *key, uint64_t n, uint8_t *out) {
    uint32_t w[60], constant = 1;
    memcpy(w, key, 4 * n);
    for (uint64_t i = n; i < 4 * (n + 7); i++) {
        uint32_t x = w[i - 1];
        if (i % n == 0 || (n > 6 && i % n == 4)) {
            // It gives a word with each byte put for another, among others.
            x = (uint32_t)_mm_cvtsi128_si32(_mm_aeskeygenassist_si128(_mm_set1_epi32((int32_t)x), 0));
            if (i % n == 0) {
                x = ((x >> 8) | (x << 24)) ^ constant;
                constant = (constant << 1) ^ ((constant >> 7) * 0x11b);
            }
        }
        w[i] = w[i - n] ^ x;
    }
    memcpy(out, w, 16 * (n + 7));
}
static inline bool sw_has_aes(void) { return __builtin_cpu_supports("aes"); }
#else
static inline void sw_aes_keys(const uint8_t *key, uint64_t n, uint8_t *out) {}
static inline bool sw_aes_blocks(const uint8_t *keys, uint64_t rounds, uint64_t what, uint64_t chain, uint64_t from, uint64_t to, uint64_t count) {
    return false;
}
static inline bool sw_has_aes(void) { return false; }
#endif
