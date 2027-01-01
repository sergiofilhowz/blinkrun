#pragma once
#include <stdbool.h>
#include <sys/cdefs.h>
// Whether the sum (and so on) didn't fit, and what fits of it in `res`
#define os_add_overflow(a, b, res) __builtin_add_overflow((a), (b), (res))
#define os_sub_overflow(a, b, res) __builtin_sub_overflow((a), (b), (res))
#define os_mul_overflow(a, b, res) __builtin_mul_overflow((a), (b), (res))
#define os_convert_overflow(a, res) os_add_overflow((a), 0, (res))
#define os_inc_overflow(res) os_add_overflow(*(res), 1, (res))
#define os_dec_overflow(res) os_sub_overflow(*(res), 1, (res))
#define os_add3_overflow(a, b, c, res) \
    __extension__({ \
        __typeof__(*(res)) _tmp; \
        bool _s = os_add_overflow((a), (b), &_tmp), _t = os_add_overflow((c), _tmp, (res)); \
        _s | _t; \
    })
#define os_sub3_overflow(a, b, c, res) \
    __extension__({ \
        __typeof__(*(res)) _tmp; \
        bool _s = os_sub_overflow((a), (b), &_tmp), _t = os_sub_overflow(_tmp, (c), (res)); \
        _s | _t; \
    })
#define os_mul3_overflow(a, b, c, res) \
    __extension__({ \
        __typeof__(*(res)) _tmp; \
        bool _s = os_mul_overflow((a), (b), &_tmp), _t = os_mul_overflow((c), _tmp, (res)); \
        _s | _t; \
    })
#define os_add_and_mul_overflow(a, b, x, res) \
    __extension__({ \
        __typeof__(*(res)) _tmp; \
        bool _s = os_add_overflow((a), (b), &_tmp), _t = os_mul_overflow((x), _tmp, (res)); \
        _s | _t; \
    })
#define os_mul_and_add_overflow(a, x, b, res) \
    __extension__({ \
        __typeof__(*(res)) _tmp; \
        bool _s = os_mul_overflow((a), (x), &_tmp), _t = os_add_overflow((b), _tmp, (res)); \
        _s | _t; \
    })
