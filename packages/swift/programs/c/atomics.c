// Atomic variables, as C11 and as GNU C have them.
#include <stdatomic.h>
#include <stdbool.h>
#include <stdio.h>

_Atomic int count = 5;
atomic_uint_fast64_t large = 1;
atomic_flag flag = ATOMIC_FLAG_INIT;
static _Atomic(struct Pair { int a, b; } *) pair;
short plain = 3;

int main(void) {
    printf("%d ", atomic_fetch_add(&count, 3)), printf("%d ", atomic_load(&count)), printf("%d\n", atomic_exchange(&count, 1));
    count++, count += 4, count ^= 3;
    printf("%d\n", count);
    int expected = 4;
    bool done = atomic_compare_exchange_strong(&count, &expected, 9);
    printf("%d %d %d\n", done, expected, count);
    done = atomic_compare_exchange_strong_explicit(&count, &expected, 9, memory_order_acq_rel, memory_order_relaxed);
    printf("%d %d\n", done, count);
    atomic_store_explicit(&large, ~0ul, memory_order_release);
    printf("%lu ", atomic_fetch_sub(&large, 2)), printf("%lu\n", atomic_fetch_and(&large, 0xff));
    printf("%lu ", atomic_fetch_or(&large, 0xf00)), printf("%lu\n", atomic_load_explicit(&large, memory_order_acquire));
    printf("%d ", atomic_flag_test_and_set(&flag)), printf("%d\n", atomic_flag_test_and_set(&flag));
    atomic_flag_clear(&flag);
    struct Pair one = { 1, 2 };
    atomic_store(&pair, &one);
    printf("%d\n", atomic_load(&pair)->b);
    printf("%d ", __sync_fetch_and_add(&plain, 4)), printf("%d\n", __sync_add_and_fetch(&plain, 1));
    printf("%d ", __sync_bool_compare_and_swap(&plain, 8, 20)), printf("%d\n", __sync_val_compare_and_swap(&plain, 8, 30));
    printf("%d ", __atomic_load_n(&plain, __ATOMIC_SEQ_CST)), printf("%d\n", __atomic_exchange_n(&plain, 1, __ATOMIC_RELAXED));
    atomic_thread_fence(memory_order_seq_cst);
    printf("%d %d\n", plain, atomic_is_lock_free(&count));
    return 0;
}
