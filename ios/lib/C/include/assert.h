// It may be included again, after `NDEBUG` changed.
#undef assert
#ifdef NDEBUG
#define assert(cond) ((void)0)
#else
#define assert(cond) ((cond) ? (void)0 : __assert_fail(#cond, __FILE__, __LINE__, __func__))
#endif
#undef static_assert
#define static_assert _Static_assert
_Noreturn void __assert_fail(const char *, const char *, unsigned, const char *);
