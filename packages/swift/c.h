// What the compiler and the programs it makes need of memory: words at an address, pages, and a
// way into code. An address is a number here, as all that generated code holds lies outside of what
// Kova knows.
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdbool.h>
#include <fcntl.h>
#include <stdint.h>
#include <math.h>
#include <poll.h>
#include <link.h>
#include <sched.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>
#include <sys/eventfd.h>
#include <sys/mman.h>
#include <sys/random.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <errno.h>
#include <time.h>
#include <ucontext.h>
#if defined(__x86_64__)
#include <tmmintrin.h>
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

// Puts a word in the place of another, if that one is still there. Another process may do so to the same memory.
static inline int32_t sw_change(uint64_t at, uint32_t was, uint32_t now) {
    return __atomic_compare_exchange_n((uint32_t *)at, &was, now, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
}

static inline int32_t sw_compare(uint64_t a, uint64_t b, uint64_t bytes) {
    return memcmp((const void *)a, (const void *)b, bytes);
}

// Where the `n` bytes at `what` are among `bytes` at `at`, or all ones. Sixteen places at a time are asked whether the
// first and the last byte fit, and what is between only where they do. `how` is 1 for the last such place and 2 for
// letters of ASCII in either case, those at `what` being small.
static inline bool sw_fits(const uint8_t *t, const uint8_t *w, uint64_t n, uint64_t how) {
    if (!(how & 2)) return !memcmp(t, w, n);
    for (uint64_t k = 0; k < n; k++)
        if ((uint8_t)(t[k] - 'A' < 26u ? t[k] | 32 : t[k]) != w[k]) return false;
    return true;
}

static inline uint64_t sw_find(uint64_t at, uint64_t bytes, uint64_t what, uint64_t n, uint64_t how) {
    const uint8_t *t = (const uint8_t *)at, *w = (const uint8_t *)what;
    if (!n || n > bytes) return ~(uint64_t)0;
    uint64_t places = bytes - n + 1;
    uint8_t first = (how & 2) && w[0] - 'a' < 26u ? 32 : 0, last = (how & 2) && w[n - 1] - 'a' < 26u ? 32 : 0;
    __m128i a = _mm_set1_epi8((char)w[0]), z = _mm_set1_epi8((char)w[n - 1]);
    __m128i small_a = _mm_set1_epi8((char)first), small_z = _mm_set1_epi8((char)last);
#define SW_FITTING(i) (uint32_t)_mm_movemask_epi8(_mm_and_si128( \
        _mm_cmpeq_epi8(_mm_or_si128(_mm_loadu_si128((const __m128i *)(t + (i))), small_a), a), \
        _mm_cmpeq_epi8(_mm_or_si128(_mm_loadu_si128((const __m128i *)(t + (i) + n - 1)), small_z), z)))
    if (how & 1) {
        uint64_t left = places;
        for (; left >= 16; left -= 16)
            for (uint32_t m = SW_FITTING(left - 16); m;) {
                uint32_t k = 31 - (uint32_t)__builtin_clz(m);
                if (sw_fits(t + left - 16 + k, w, n, how)) return left - 16 + k;
                m &= ~(1u << k);
            }
        while (left--)
            if ((t[left] | first) == w[0] && sw_fits(t + left, w, n, how)) return left;
        return ~(uint64_t)0;
    }
    uint64_t i = 0;
    for (; i + 16 <= places; i += 16)
        for (uint32_t m = SW_FITTING(i); m; m &= m - 1) {
            uint32_t k = (uint32_t)__builtin_ctz(m);
            if (sw_fits(t + i + k, w, n, how)) return i + k;
        }
    for (; i < places; i++)
        if ((t[i] | first) == w[0] && sw_fits(t + i, w, n, how)) return i;
    return ~(uint64_t)0;
#undef SW_FITTING
}

// How many of the bytes are ASCII up to the first one that isn't
static inline uint64_t sw_ascii(uint64_t at, uint64_t bytes) {
    const uint8_t *t = (const uint8_t *)at;
    uint64_t i = 0;
    for (; i + 16 <= bytes; i += 16) {
        uint32_t m = (uint32_t)_mm_movemask_epi8(_mm_loadu_si128((const __m128i *)(t + i)));
        if (m) return i + (uint32_t)__builtin_ctz(m);
    }
    while (i < bytes && t[i] < 0x80) i++;
    return i;
}

// How many bytes from `at` on are surely UTF-8, up to where a character begins: all but the last few, or what is before
// something wrong, from which on each is looked at by itself. Each byte with the one before it says by three tables what
// can't be there, a bit for each kind of it; where a third or a fourth byte has to be is known by the two before those.
#if defined(__x86_64__)
__attribute__((target("ssse3"))) static inline uint64_t sw_utf8_ahead(uint64_t at, uint64_t bytes) {
    enum { SHORT = 1, LONG = 2, OVER_3 = 4, LARGE = 8, PAIR = 16, OVER_2 = 32, OVER_4 = 64, TWO = 128, ANY = SHORT | LONG | TWO };
    const __m128i high = _mm_setr_epi8(LONG, LONG, LONG, LONG, LONG, LONG, LONG, LONG, (char)TWO, (char)TWO, (char)TWO, (char)TWO,
        SHORT | OVER_2, SHORT, SHORT | OVER_3 | PAIR, SHORT | LARGE | OVER_4);
    const char beyond = (char)(ANY | LARGE | OVER_4);
    const __m128i low = _mm_setr_epi8((char)(ANY | OVER_3 | OVER_2 | OVER_4), (char)(ANY | OVER_2), (char)ANY, (char)ANY, (char)(ANY | LARGE),
        beyond, beyond, beyond, beyond, beyond, beyond, beyond, beyond, (char)(beyond | PAIR), beyond, beyond);
    const char more = (char)(LONG | OVER_2 | TWO);
    const __m128i next = _mm_setr_epi8(SHORT, SHORT, SHORT, SHORT, SHORT, SHORT, SHORT, SHORT, (char)(more | OVER_3 | OVER_4),
        (char)(more | OVER_3 | LARGE), (char)(more | PAIR | LARGE), (char)(more | PAIR | LARGE), SHORT, SHORT, SHORT, SHORT);
    const __m128i nibble = _mm_set1_epi8(15);
    const uint8_t *t = (const uint8_t *)at;
    __m128i before = _mm_setzero_si128();
    uint64_t i = 0;
    for (; i + 16 <= bytes; i += 16) {
        __m128i x = _mm_loadu_si128((const __m128i *)(t + i));
        // Nothing but ASCII, and nothing left open before it
        if (!_mm_movemask_epi8(_mm_or_si128(x, before))) {
            before = x;
            continue;
        }
        __m128i one = _mm_alignr_epi8(x, before, 15);
        __m128i wrong = _mm_and_si128(_mm_and_si128(_mm_shuffle_epi8(high, _mm_and_si128(_mm_srli_epi16(one, 4), nibble)),
            _mm_shuffle_epi8(low, _mm_and_si128(one, nibble))), _mm_shuffle_epi8(next, _mm_and_si128(_mm_srli_epi16(x, 4), nibble)));
        __m128i third = _mm_subs_epu8(_mm_alignr_epi8(x, before, 14), _mm_set1_epi8((char)(0xE0 - 0x80)));
        __m128i fourth = _mm_subs_epu8(_mm_alignr_epi8(x, before, 13), _mm_set1_epi8((char)(0xF0 - 0x80)));
        __m128i due = _mm_and_si128(_mm_or_si128(third, fourth), _mm_set1_epi8((char)0x80));
        if (_mm_movemask_epi8(_mm_cmpeq_epi8(_mm_xor_si128(due, wrong), _mm_setzero_si128())) != 0xFFFF) break;
        before = x;
    }
    // Back to where the last character begins, which may not be whole yet
    for (int back = 0; i > 0 && back < 4; back++) {
        uint8_t b = t[i - 1];
        if (b < 0x80) break;
        i--;
        if (b >= 0xC0) break;
    }
    return i;
}
static inline uint64_t sw_utf8(uint64_t at, uint64_t bytes) {
    return bytes >= 32 && __builtin_cpu_supports("ssse3") ? sw_utf8_ahead(at, bytes) : 0;
}
#else
static inline uint64_t sw_utf8(uint64_t at, uint64_t bytes) { return 0; }
#endif

static inline void sw_change_case(uint64_t at, uint64_t bytes, bool small) {
    uint8_t *t = (uint8_t *)at, first = small ? 'A' : 'a';
    uint64_t i = 0;
    // Signed bytes: what isn't ASCII is less than any letter.
    __m128i below = _mm_set1_epi8((char)(first - 1)), above = _mm_set1_epi8((char)(first + 26)), by = _mm_set1_epi8(32);
    for (; i + 16 <= bytes; i += 16) {
        __m128i x = _mm_loadu_si128((const __m128i *)(t + i));
        __m128i letter = _mm_and_si128(_mm_cmpgt_epi8(x, below), _mm_cmplt_epi8(x, above));
        _mm_storeu_si128((__m128i *)(t + i), _mm_xor_si128(x, _mm_and_si128(letter, by)));
    }
    for (; i < bytes; i++)
        if ((uint8_t)(t[i] - first) < 26) t[i] ^= 32;
}

// How many times `\r\n` is there
static inline uint64_t sw_line_ends(uint64_t at, uint64_t bytes) {
    const uint8_t *t = (const uint8_t *)at;
    uint64_t i = 0, n = 0;
    __m128i r = _mm_set1_epi8('\r'), l = _mm_set1_epi8('\n');
    for (; i + 17 <= bytes; i += 16) {
        uint32_t m = (uint32_t)_mm_movemask_epi8(_mm_cmpeq_epi8(_mm_loadu_si128((const __m128i *)(t + i)), r));
        if (m) n += (uint64_t)__builtin_popcount(m & (uint32_t)_mm_movemask_epi8(_mm_cmpeq_epi8(_mm_loadu_si128((const __m128i *)(t + i + 1)), l)));
    }
    for (; i + 1 < bytes; i++) n += t[i] == '\r' && t[i + 1] == '\n';
    return n;
}

// How many scalars begin in UTF-8, and with `pairs` what UTF-16 takes for them
static inline uint64_t sw_scalars(uint64_t at, uint64_t bytes, bool pairs) {
    const uint8_t *t = (const uint8_t *)at;
    uint64_t i = 0, n = 0;
    while (bytes - i >= 16) {
        // In each byte of a sum there is room for 127 rounds of up to 2.
        __m128i sum = _mm_setzero_si128();
        for (int k = 0; k < 127 && bytes - i >= 16; k++, i += 16) {
            __m128i x = _mm_loadu_si128((const __m128i *)(t + i));
            sum = _mm_sub_epi8(sum, _mm_cmpgt_epi8(x, _mm_set1_epi8((char)0xBF)));
            if (pairs) sum = _mm_sub_epi8(sum, _mm_cmpeq_epi8(_mm_max_epu8(x, _mm_set1_epi8((char)0xF0)), x));
        }
        sum = _mm_sad_epu8(sum, _mm_setzero_si128());
        n += (uint64_t)_mm_cvtsi128_si64(sum) + (uint64_t)_mm_cvtsi128_si64(_mm_unpackhi_epi64(sum, sum));
    }
    for (; i < bytes; i++) n += ((t[i] & 0xC0) != 0x80) + (pairs && t[i] >= 0xF0);
    return n;
}

static inline uint64_t sw_address(const uint8_t *of) { return (uint64_t)of; }

static inline uint64_t sw_page_size(void) { return (uint64_t)sysconf(_SC_PAGESIZE); }

// Where an address of this program lies in its file, or 0
static int sw_look_in_file(struct dl_phdr_info *of, size_t size, void *about) {
    uint64_t *at = about;
    (void)size;
    for (int i = 0; i < of->dlpi_phnum; i++) {
        const ElfW(Phdr) *p = &of->dlpi_phdr[i];
        uint64_t from = of->dlpi_addr + p->p_vaddr;
        if (p->p_type == PT_LOAD && !(p->p_flags & PF_W) && at[0] >= from && at[0] + at[1] <= from + p->p_filesz) {
            at[2] = at[0] - from + p->p_offset;
        }
    }
    // The first is the program itself.
    return 1;
}

// `to` has a copy of what this program's own file has in memory at `from`, and lies in a page as that does: the file's
// pages take the place of the copy's, all but what is before the first whole one and after the last. They are there once
// for all who read them, and the system may have them back at any time. Where that can't be, the copy stays.
static inline void sw_lay_own(uint64_t to, uint64_t from, uint64_t bytes) {
    uint64_t page = sw_page_size(), first = (to + page - 1) & ~(page - 1), last = (to + bytes) & ~(page - 1);
    uint64_t at[3] = {from, bytes, 0};
    if (((to ^ from) & (page - 1)) != 0 || last <= first) return;
    dl_iterate_phdr(sw_look_in_file, at);
    if (at[2] == 0) return;
    int was = errno, file = open("/proc/self/exe", O_RDONLY | O_CLOEXEC);
    if (file >= 0) {
        mmap((void *)first, last - first, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_FIXED, file, (off_t)(at[2] + (first - to)));
        close(file);
        // Nobody reads it where it was copied from.
        madvise((void *)(from + (first - to)), last - first, MADV_DONTNEED);
    }
    errno = was;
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

// ---- what one process tells another that began it ----

// Pages that a process has together with those that it begins, until it gives them back or keeps them from the next ones.
static inline uint64_t sw_common(uint64_t bytes) {
    void *at = mmap(NULL, bytes, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    return at == MAP_FAILED ? 0 : (uint64_t)at;
}

static inline void sw_keep_apart(uint64_t at, uint64_t bytes) { madvise((void *)at, bytes, MADV_DONTFORK); }

// What was written before the one is seen by whoever sees it in the other.
static inline uint64_t sw_see(uint64_t at) { return __atomic_load_n((uint64_t *)at, __ATOMIC_SEQ_CST); }

static inline void sw_show(uint64_t at, uint64_t x) { __atomic_store_n((uint64_t *)at, x, __ATOMIC_SEQ_CST); }

// A file that can be waited for until somebody rings. Its number is far above those that a program's own files have.
static inline int32_t sw_bell(void) {
    int low = eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK);
    int high = low < 0 ? low : fcntl(low, F_DUPFD_CLOEXEC, 700);
    if (high < 0) return low;
    close(low);
    return high;
}

static inline void sw_ring(int32_t bell) {
    uint64_t one = 1;
    if (write(bell, &one, 8) < 0) return;
}

static inline void sw_hush(int32_t bell) {
    uint64_t all;
    if (read(bell, &all, 8) < 0) return;
}

static inline void sw_close(int32_t file) { close(file); }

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
// Calls what is at such an address. Where the frame of who did so the last time begins is kept: what lies below it is left over from
// calls that have ended.
static uint64_t sw_caller;
static inline uint64_t sw_called_from(void) { return sw_caller; }
static inline uint64_t sw_call8(uint64_t at, uint64_t a, uint64_t b, uint64_t c, uint64_t d, uint64_t e, uint64_t f, uint64_t g,
                                uint64_t h) {
    sw_caller = (uint64_t)__builtin_frame_address(0);
    return ((sw_go8)at)(a, b, c, d, e, f, g, h);
}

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

static inline double sw_fma(double x, double y, double z) { return fma(x, y, z); }

// ---- waits that are passed over: see raw/leap.kova ----

// The hour of a program, or of an app and the test that drives it: then they share it.
#define SW_PLACES 8
#define SW_MOST_LEAPS (1 << 20)
struct sw_hour {
    _Atomic uint32_t lock;
    // By how much its clocks are ahead of the machine's; that as the test began that is on, and how far it may go in one
    _Atomic uint64_t ahead, began;
    uint64_t most;
    // How many times something began that has its own limit: a test, or what is between two
    _Atomic uint32_t parts;
    // Somebody belongs to it who has no place, or there is no more room to keep what was: then nothing is passed over any more.
    _Atomic bool over;
    // Each time that it went ahead: when, by the machine's clock, and by how much from there on. Without those that nothing came of.
    _Atomic uint32_t leaps;
    struct sw_leap { uint64_t at, ahead; } *past;
    // Times that its programs gave to files themselves: a table that is never more than half full
    _Atomic uint32_t gave;
    _Atomic uint64_t *given;
    struct sw_place {
        bool is_there, rests;
        // 0, or one more than the place of the program that this is a thread of: it goes with it.
        uint32_t of;
        uint64_t until;
        // How many messages were sent to it, and how many it has taken. They are counted before they are sent, and once they are taken.
        _Atomic uint32_t sent, taken;
        int32_t bell;
    } at[SW_PLACES];
};
static struct sw_hour sw_no_hour, *sw_hour = &sw_no_hour;
static uint32_t sw_me;
// The place of a thread of this program that works by itself, if it has one; and the bells of both in an hour that no other program
// shares: who made that hour has other files by their numbers.
static uint32_t sw_them = SW_PLACES;
static int32_t sw_bells[2] = {-1, -1};
// It has a place there; for so many things outside it is as if it hadn't; until then too, by the machine's clock
static bool sw_leaps;
static uint32_t sw_outside;
static uint64_t sw_real_until;
// The files by which the members of an hour talk, or -1
static int32_t sw_lines[SW_PLACES] = {-1, -1, -1, -1, -1, -1, -1, -1};
// Whether a file was touched since the last time that it went ahead
static bool sw_touched;

static inline uint64_t sw_machine_clock(clockid_t which) {
    struct timespec t;
    clock_gettime(which, &t);
    return (uint64_t)t.tv_sec * 1000000000 + (uint64_t)t.tv_nsec;
}

static inline uint64_t sw_ahead(void) { return atomic_load_explicit(&sw_hour->ahead, memory_order_relaxed); }

// Nanoseconds since the machine began, or since 1970
static inline uint64_t sw_clock(bool real) { return sw_machine_clock(real ? CLOCK_REALTIME : CLOCK_MONOTONIC) + sw_ahead(); }

// Somebody who was ended may have had it: then nobody gets it any more, and time goes by as it does.
static inline bool sw_hour_lock(struct sw_hour *h) {
    for (int i = 0; i < 100000; i++) {
        uint32_t nobody = 0;
        if (atomic_compare_exchange_weak(&h->lock, &nobody, 1)) return true;
        if (i > 100) sched_yield();
    }
    return false;
}
static inline void sw_hour_open(struct sw_hour *h) { atomic_store(&h->lock, 0); }
static inline int32_t sw_bell_of(uint32_t place) {
    int32_t bell = sw_hour->at[place].bell;
    return bell >= 0 ? bell : place == sw_me ? sw_bells[0] : place == sw_them ? sw_bells[1] : -1;
}

// With the lock: all clocks of the hour go on by so much.
static inline void sw_go_ahead(struct sw_hour *h, uint64_t by) {
    uint32_t n = atomic_load(&h->leaps);
    // Who shares it doesn't know what the others have touched.
    if (n && !sw_touched && sw_bell_of(sw_me) < 0) n--;
    h->past[n].at = sw_machine_clock(CLOCK_REALTIME);
    h->past[n].ahead = atomic_load(&h->ahead) + by;
    atomic_store(&h->leaps, n + 1);
    atomic_fetch_add(&h->ahead, by);
    if (n + 1 == SW_MOST_LEAPS) atomic_store(&h->over, true);
    sw_touched = false;
}

// From here on nobody waits for a time.
#define SW_FOR_EVER ((uint64_t)1 << 62)

// This one has nothing to do until then, and can hear from nobody but those of its hour.
static inline void sw_hour_rests(uint32_t me, uint64_t until) {
    if (!sw_hour_lock(sw_hour)) return;
    sw_hour->at[me].until = until;
    sw_hour->at[me].rests = true;
    sw_hour_open(sw_hour);
}
static inline void sw_hour_goes_on(uint32_t me) {
    bool has = sw_hour_lock(sw_hour);
    sw_hour->at[me].rests = false;
    if (has) sw_hour_open(sw_hour);
    uint64_t rung;
    int32_t bell = sw_bell_of(me);
    if (bell >= 0 && read(bell, &rung, 8) < 0) {}
}

// Goes to the first time that anybody of the hour waits for, if all of them rest and nothing is under way between two of them. All
// who wait for a time go on then, and look what time it is. A test that takes longer than it may is left where it waits at its limit,
// for who ends it.
static inline bool sw_hour_leap(uint32_t me) {
    struct sw_hour *h = sw_hour;
    if (!sw_hour_lock(h)) return false;
    uint64_t until = UINT64_MAX;
    bool all = true;
    for (int i = 0; i < SW_PLACES; i++) {
        struct sw_place *p = &h->at[i];
        if (!p->is_there) continue;
        all = all && p->rests && atomic_load(&p->sent) == atomic_load(&p->taken);
        if (p->until < until) until = p->until;
    }
    // Nobody may wait for a time at all.
    all = all && until < SW_FOR_EVER;
    if (all) {
        uint64_t now = sw_clock(false);
        uint64_t left = h->most - (sw_ahead() - atomic_load(&h->began));
        if (until > now) sw_go_ahead(h, until - now < left ? until - now : left);
        for (uint32_t i = 0; i < SW_PLACES; i++) {
            if (!h->at[i].is_there || (i != me && h->at[i].until >= SW_FOR_EVER)) continue;
            h->at[i].rests = false;
            if (i != me) sw_ring(sw_bell_of(i));
        }
    }
    sw_hour_open(h);
    return all;
}

// What it took since then, by the machine's clock, to get the program's functions ready was no time of the program's: its clocks
// go back by it. Only where nobody else has the hour, and no file has a time that would change with it.
static inline void sw_hour_forgets(uint64_t since) {
    struct sw_hour *h = sw_hour;
    if (!sw_leaps || sw_outside || sw_touched || !atomic_load(&h->leaps)) return;
    uint64_t took = sw_machine_clock(CLOCK_MONOTONIC) - since;
    if (!sw_hour_lock(h)) return;
    uint32_t there = 0;
    for (int i = 0; i < SW_PLACES; i++) there += h->at[i].is_there;
    uint64_t ahead = atomic_load(&h->ahead), began = atomic_load(&h->began);
    if (took > ahead) took = ahead;
    if (there == 1 && !atomic_load(&h->over)) {
        atomic_store(&h->ahead, ahead - took);
        atomic_store(&h->began, began > took ? began - took : 0);
        h->past[atomic_load(&h->leaps) - 1].ahead = ahead - took;
    }
    sw_hour_open(h);
}
static inline uint64_t sw_machine_now(void) { return sw_machine_clock(CLOCK_MONOTONIC); }

static inline bool sw_has_hour(void) { return sw_hour != &sw_no_hour; }
static inline bool sw_hour_is_on(void) {
    return !atomic_load(&sw_hour->over) && sw_ahead() - atomic_load(&sw_hour->began) < sw_hour->most;
}
// Whether time may be passed over now
static inline bool sw_may_leap(void) {
    return sw_leaps && !sw_outside && sw_hour_is_on() && (!sw_real_until || sw_machine_clock(CLOCK_MONOTONIC) >= sw_real_until);
}
// Somebody else may be at it, which takes as long as it takes: for a while nothing is passed over.
static inline void sw_wait_outside(void) { sw_real_until = sw_machine_clock(CLOCK_MONOTONIC) + 10000000; }

static inline int32_t sw_hour_bell(void) { return sw_bell_of(sw_me); }
static inline uint32_t sw_own_place(void) { return sw_me; }
static inline bool sw_is_line(int32_t file) {
    for (int i = 0; i < SW_PLACES; i++) if (sw_lines[i] == file) return true;
    return false;
}
// `was` is a file by which this one talks to another of its hour from now on, or is no more: -1 and the file, the file and -1.
static inline void sw_change_line(int32_t was, int32_t now) {
    for (int i = 0; i < SW_PLACES; i++) if (sw_lines[i] == was) { sw_lines[i] = now; return; }
    // One too many to be told from others: then it is as any other file.
}
static inline void sw_count_sent(uint32_t to) { if (to < SW_PLACES) atomic_fetch_add(&sw_hour->at[to].sent, 1); }
static inline void sw_count_taken(void) { atomic_fetch_add(&sw_hour->at[sw_me].taken, 1); }
static inline void sw_be_outside(int32_t by) { sw_outside += (uint32_t)by; }
static inline void sw_begin_part(void) {
    atomic_store(&sw_hour->began, sw_ahead());
    atomic_fetch_add(&sw_hour->parts, 1);
}

// Where such a time stands in the table, or would
static inline _Atomic uint64_t *sw_given_place(uint64_t t) {
    for (size_t i = t * 0x9E3779B97F4A7C15u >> 20;; i++) {
        _Atomic uint64_t *p = &sw_hour->given[i & (SW_MOST_LEAPS - 1)];
        uint64_t one = atomic_load(p);
        if (one == t || !one) return p;
    }
}
// What a file says of when it was touched, as the program's clocks had it then. Both since 1970
static inline uint64_t sw_file_time(uint64_t t) {
    size_t low = 0, high = atomic_load(&sw_hour->leaps);
    const struct sw_leap *past = sw_hour->past;
    if (!high || t <= past[0].at || t > sw_machine_clock(CLOCK_REALTIME) || atomic_load(sw_given_place(t)) == t) return t;
    while (low < high) {
        size_t middle = (low + high) / 2;
        if (past[middle].at < t) low = middle + 1; else high = middle;
    }
    return t + past[low - 1].ahead;
}
// The program gives a file this time, and is to find it there.
static inline void sw_give_time(uint64_t t) {
    // Before anything was passed over it is what it is.
    if (!t || t <= (atomic_load(&sw_hour->leaps) ? sw_hour->past[0].at : sw_machine_clock(CLOCK_REALTIME))) return;
    if (atomic_load(&sw_hour->gave) >= SW_MOST_LEAPS / 2) return;
    for (uint64_t nothing = 0;; nothing = 0) {
        _Atomic uint64_t *p = sw_given_place(t);
        if (atomic_load(p) == t) return;
        if (atomic_compare_exchange_strong(p, &nothing, t)) break;
    }
    atomic_fetch_add(&sw_hour->gave, 1);
}
// A file is about to be touched. The kernel has its time by a clock that only goes on every few milliseconds: what is touched after
// time was passed over mustn't have the time of before.
static inline void sw_mind_touch(int32_t file) {
    sw_touched = true;
    uint32_t n = atomic_load(&sw_hour->leaps);
    if (!n || sw_machine_clock(CLOCK_REALTIME_COARSE) > sw_hour->past[n - 1].at) return;
    struct stat about;
    if (file >= 0 && (fstat(file, &about) || !S_ISREG(about.st_mode))) return;
    while (sw_machine_clock(CLOCK_REALTIME_COARSE) <= sw_hour->past[n - 1].at) {
        struct timespec some = {0, 200000};
        nanosleep(&some, NULL);
    }
}

// For who runs programs: an hour that several can share, with bells for each, or 0. What isn't written to takes no memory.
#define SW_HOUR_SIZE (sizeof(struct sw_hour) + SW_MOST_LEAPS * (sizeof(struct sw_leap) + 8))
static inline int32_t sw_new_bell(void) {
    // Out of the way: a program counts on the numbers of the files that it opens.
    int bell = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC), high = bell < 0 ? -1 : fcntl(bell, F_DUPFD_CLOEXEC, 900);
    if (bell >= 0) close(bell);
    return high;
}
static inline uint64_t sw_new_hour(bool rings) {
    struct sw_hour *h = mmap(NULL, SW_HOUR_SIZE, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    if (h == MAP_FAILED) return 0;
    h->past = (struct sw_leap *)(h + 1);
    h->given = (_Atomic uint64_t *)(h->past + SW_MOST_LEAPS);
    for (int i = 0; i < SW_PLACES; i++) {
        h->at[i].bell = rings ? sw_new_bell() : -1;
        rings = h->at[i].bell >= 0;
    }
    return (uint64_t)(uintptr_t)h;
}
// A place for one more, who goes on from the first; `SW_PLACES` if there is none: then nothing is passed over any more.
static inline uint32_t sw_take_place(struct sw_hour *h, uint32_t of) {
    bool has = sw_hour_lock(h);
    uint32_t i = 0;
    while (i < SW_PLACES && (h->at[i].is_there || (i > 0 && !of && h->at[i].bell < 0))) i++;
    if (i < SW_PLACES) {
        h->at[i].rests = false;
        h->at[i].until = 0;
        h->at[i].of = of;
        atomic_store(&h->at[i].sent, 0);
        atomic_store(&h->at[i].taken, 0);
        h->at[i].is_there = true;
    } else atomic_store(&h->over, true);
    if (has) sw_hour_open(h);
    return i;
}
static inline uint32_t sw_join_hour(uint64_t at) { return sw_take_place((struct sw_hour *)(uintptr_t)at, 0); }
// It has ended. Who waits looks again whether anybody is left to wait for.
static inline void sw_leave_hour(uint64_t at, uint32_t place) {
    struct sw_hour *h = (struct sw_hour *)(uintptr_t)at;
    if (place >= SW_PLACES) return;
    h->at[place].is_there = false;
    for (int i = 0; i < SW_PLACES; i++) if (h->at[i].of == place + 1) h->at[i].is_there = false;
    for (int i = 0; i < SW_PLACES; i++) {
        uint64_t one = 1;
        if (h->at[i].is_there && h->at[i].bell >= 0 && write(h->at[i].bell, &one, 8) < 0) {}
    }
}
static inline void sw_end_hour(uint64_t at) {
    struct sw_hour *h = (struct sw_hour *)(uintptr_t)at;
    for (int i = 0; i < SW_PLACES; i++) if (h->at[i].bell >= 0) close(h->at[i].bell);
    munmap(h, SW_HOUR_SIZE);
}
// How much was passed over in the part that is on. Who has heard of fewer of them than there are has something to hear first: 0.
static inline uint64_t sw_passed(uint64_t at, uint32_t parts) {
    struct sw_hour *h = (struct sw_hour *)(uintptr_t)at;
    uint64_t by = atomic_load(&h->ahead) - atomic_load(&h->began);
    return atomic_load(&h->parts) == parts ? by : 0;
}
static inline bool sw_heard_all(uint64_t at, uint32_t parts) {
    struct sw_hour *h = (struct sw_hour *)(uintptr_t)at;
    return !h->most || atomic_load(&h->parts) == parts;
}
// This program is the one of that place from now on. It shares the clocks even if it has none.
static inline void sw_use_hour(uint64_t at, uint32_t place, uint64_t most) {
    sw_hour = (struct sw_hour *)(uintptr_t)at;
    sw_leaps = place < SW_PLACES;
    sw_me = sw_leaps ? place : 0;
    if (!sw_hour->most) sw_hour->most = most;
}

// What a thread of this program needs that works by itself, as the one of its web pages does: as packages/webview/c.h has it. The
// thread says itself when it rests, and what goes from one to the other is counted as between two programs.
struct sw_company {
    // By how much all clocks are ahead of the machine's
    uint64_t (*ahead)(void);
    // The thread has nothing to do for so long, or for ever: back when that is over, or sooner.
    void (*rests)(uint64_t by);
    // Something goes to the thread, or to the program; and so many of them were taken there.
    void (*sends)(bool there);
    void (*took)(bool there, uint32_t many);
};
static inline void sw_company_rests(uint64_t by) {
    struct timespec time = {(time_t)(by / 1000000000), (long)(by % 1000000000)};
    struct pollfd bell = {sw_bell_of(sw_them), POLLIN, 0};
    bool leaps = sw_hour_is_on();
    if (leaps) sw_hour_rests(sw_them, by < SW_FOR_EVER ? sw_clock(false) + by : UINT64_MAX);
    if (!leaps || !sw_hour_leap(sw_them)) ppoll(&bell, 1, by < SW_FOR_EVER ? &time : NULL, NULL);
    sw_hour_goes_on(sw_them);
}
static inline void sw_company_sends(bool there) {
    sw_count_sent(there ? sw_them : sw_me);
    if (there) sw_ring(sw_bell_of(sw_them));
}
static inline void sw_company_took(bool there, uint32_t many) { atomic_fetch_add(&sw_hour->at[there ? sw_them : sw_me].taken, many); }
// A place for the one thread of this program that there may be. Without one nothing is passed over any more, and it only hears what
// time it is.
static inline uint64_t sw_bring_company(void) {
    static const struct sw_company with = {sw_ahead, sw_company_rests, sw_company_sends, sw_company_took}, without = {sw_ahead, 0, 0, 0};
    if (sw_leaps && sw_hour->at[sw_me].bell < 0) for (int i = 0; i < 2; i++) sw_bells[i] = sw_new_bell();
    if (sw_leaps && sw_bell_of(sw_me) >= 0) sw_them = sw_take_place(sw_hour, sw_me + 1);
    if (sw_them < SW_PLACES && sw_bell_of(sw_them) >= 0) return (uint64_t)(uintptr_t)&with;
    sw_outside++;
    return (uint64_t)(uintptr_t)&without;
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
// What was in `rbp` then
static uint64_t sw_wrong_base;

static void sw_crash(int signal, siginfo_t *info, void *context) {
    ucontext_t *u = context;
    uint64_t sp = (uint64_t)u->uc_mcontext.gregs[REG_RSP];
    if (sw_watched && sp >= sw_watched[0] && sp < sw_watched[1]) {
        sw_watched[4] = (uint64_t)u->uc_mcontext.gregs[REG_RIP];
        sw_watched[5] = sp;
        sw_watched[6] = (uint64_t)info->si_addr;
        sw_watched[7] = (uint64_t)signal;
        sw_wrong_base = (uint64_t)u->uc_mcontext.gregs[REG_RBP];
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

// Somebody has asked this process to end (SIGTERM) who wants to know where the program was. Its own code is
// left at once, as if it had gone wrong there; whoever answers it, or waits for it, looks at this.
static volatile sig_atomic_t sw_to_end;

static void sw_end(int signal, siginfo_t *info, void *context) {
    uint64_t sp = (uint64_t)((ucontext_t *)context)->uc_mcontext.gregs[REG_RSP];
    if (!sw_to_end && sw_watched && sp >= sw_watched[0] && sp < sw_watched[1]) sw_crash(signal, info, context);
    sw_to_end = 1;
}

static inline void sw_mind_end(void) {
    struct sigaction act;
    memset(&act, 0, sizeof act);
    act.sa_sigaction = sw_end;
    // No SA_RESTART: a wait ends by it.
    act.sa_flags = SA_SIGINFO | SA_ONSTACK;
    sigfillset(&act.sa_mask);
    sigaction(SIGTERM, &act, NULL);
}

static inline bool sw_told_to_end(void) { return sw_to_end != 0; }

static inline uint64_t sw_base_then(void) { return sw_wrong_base; }

// ---- taking turns ----

// The stacks of a program go on one after the other where they wait. Its own code in C may never do:
// a clock that counts only what this thread works for rings every two milliseconds, and where the
// instruction is in code that was made for the program, its stack asks whose turn it is.
static uint64_t sw_turn_from, sw_turn_to, sw_turn_ask;
// How many times it rang while the library worked, which can't be left.
static volatile int sw_turn_missed;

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

static inline void sw_stop_only(uint64_t at) {
    sw_clear_stops();
    sw_stop_at(at);
}

// The functions that have such places, by their address, and the places of each. Those in C can be
// left anywhere: they are stopped where what they have called comes back to.
enum { SW_TURNING = 1 << 20, SW_TURN_PLACES = 1 << 22, SW_LOOKED_AT = 128 << 10 };
static const uint32_t SW_ANYWHERE = ~0u;
static struct { uint64_t from, to; uint32_t first, count; } sw_turning[SW_TURNING];
static uint64_t sw_turn_places[SW_TURN_PLACES];
static uint32_t sw_turning_count, sw_turn_place_count;

static inline void sw_may_turn(uint64_t from, uint64_t to) {
    if (sw_turning_count == SW_TURNING) return;
    sw_turning[sw_turning_count].from = from;
    sw_turning[sw_turning_count].to = to;
    sw_turning[sw_turning_count].first = sw_turn_place_count;
    sw_turning[sw_turning_count++].count = 0;
}

static inline void sw_may_turn_anywhere(uint64_t from, uint64_t to) {
    if (sw_turning_count == SW_TURNING) return;
    sw_may_turn(from, to);
    sw_turning[sw_turning_count - 1].count = SW_ANYWHERE;
}

static inline void sw_may_turn_at(uint64_t at) {
    if (sw_turning_count == 0 || sw_turn_place_count == SW_TURN_PLACES) return;
    sw_turn_places[sw_turn_place_count++] = at;
    sw_turning[sw_turning_count - 1].count++;
}

// Whether a call ends at `x`, by the forms of it that are made here: of a place, of a register and through one.
static inline bool sw_after_call(uint64_t x) {
    const uint8_t *p = (const uint8_t *)x;
    return p[-5] == 0xE8 || (p[-2] == 0xFF && (p[-1] & 0xF8) == 0xD0) || (p[-2] == 0xFF && (p[-1] & 0xF8) == 0x10)
        || (p[-3] == 0xFF && ((p[-2] & 0xF8) == 0x50 || p[-2] == 0x14)) || (p[-4] == 0xFF && p[-3] == 0x54)
        || (p[-6] == 0xFF && (p[-5] == 0x15 || (p[-5] & 0xF8) == 0x90)) || (p[-7] == 0xFF && (p[-6] == 0x14 || p[-6] == 0x94));
}

// The functions that are being called, as the stack from `sp` on says, are stopped at the next of
// their places. Some that were called before have left their addresses there too, which does no harm.
static inline void sw_stop_soon(uint64_t sp, uint64_t end) {
    sw_clear_stops();
    if (sw_turning_count == 0) return;
    uint64_t least = sw_turning[0].from, most = sw_turning[sw_turning_count - 1].to;
    if (end - sp > SW_LOOKED_AT) end = sp + SW_LOOKED_AT;
    for (uint64_t *at = (uint64_t *)((sp + 7) & ~(uint64_t)7); (uint64_t)at < end; at++) {
        uint64_t x = *at;
        if (x < least || x > most) continue;
        uint32_t low = 0, high = sw_turning_count;
        while (low < high) {
            uint32_t middle = (low + high) / 2;
            if (sw_turning[middle].from <= x) low = middle + 1; else high = middle;
        }
        if (low == 0 || x > sw_turning[low - 1].to) continue;
        if (sw_turning[low - 1].count == SW_ANYWHERE) {
            if (x > sw_turning[low - 1].from + 7 && sw_after_call(x)) sw_stop_at(x);
            continue;
        }
        for (uint32_t i = 0; i < sw_turning[low - 1].count; i++) sw_stop_at(sw_turn_places[sw_turning[low - 1].first + i]);
    }
}

// The clock is held while either of the two below works: if it rang while the places are changed, a stop
// would stay that nobody remembers, or a byte of one place would be written to another. Whoever asks for a
// turn may leave for another stack, and come back much later: the clock goes on before that.
static inline void sw_let_clock(void) {
    sigset_t clock;
    sigemptyset(&clock);
    sigaddset(&clock, SIGVTALRM);
    sigprocmask(SIG_UNBLOCK, &clock, NULL);
}

static void sw_turn(int signal, siginfo_t *info, void *context) {
    ucontext_t *u = context;
    uint64_t at = (uint64_t)u->uc_mcontext.gregs[REG_RIP], sp = (uint64_t)u->uc_mcontext.gregs[REG_RSP];
    if (at >= sw_turn_from && at < sw_turn_to) {
        int why = errno;
        sw_let_clock();
        ((sw_go1)sw_turn_ask)(at);
        errno = why;
        return;
    }
    sw_turn_missed++;
    // On the program's own stack it is a function that the program has called, and not who answers it.
    if (sw_watched && sp >= sw_watched[0] && sp < sw_watched[1]) sw_stop_soon(sp, sw_watched[1]);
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
    sw_let_clock();
    ((sw_go1)sw_turn_ask)(at | (uint64_t)1 << 63);
    errno = why;
}

static inline int sw_turns_missed(void) {
    int n = sw_turn_missed;
    if (n) sw_turn_missed = 0;
    return n;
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
    sigemptyset(&act.sa_mask);
    sigaddset(&act.sa_mask, SIGVTALRM);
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
