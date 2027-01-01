#pragma once
// The words that Apple's headers, and those who write for them, have for the compiler's
#ifndef __has_attribute
#define __has_attribute(x) 0
#endif
#define __BEGIN_DECLS
#define __END_DECLS
#define __P(args) args
#define __CONCAT(x, y) x##y
#define __STRING(x) #x
#define __const const
#define __signed signed
#define __volatile volatile
#define __dead2 __attribute__((__noreturn__))
#define __pure2 __attribute__((__const__))
#define __stateful_pure __attribute__((__pure__))
#define __unused __attribute__((__unused__))
#define __used __attribute__((__used__))
#define __cold __attribute__((__cold__))
#define __returns_nonnull __attribute__((returns_nonnull))
#define __exported __attribute__((__visibility__("default")))
#define __deprecated __attribute__((__deprecated__))
#define __deprecated_msg(msg) __attribute__((__deprecated__(msg)))
#define __deprecated_enum_msg(msg) __deprecated_msg(msg)
#define __unavailable __attribute__((__unavailable__))
#define __dead
#define __pure
#define __disable_tail_calls
#define __not_tail_called
#define __result_use_check __attribute__((__warn_unused_result__))
#define __swift_unavailable(msg) __attribute__((__availability__(swift, unavailable, message = msg)))
#define __abortlike __dead2 __cold
#define __header_inline static __inline
#define __header_always_inline static __inline __attribute__((__always_inline__))
#define __unreachable_ok_push
#define __unreachable_ok_pop
#define __printflike(format, first) __attribute__((__format__(__printf__, format, first)))
#define __printf0like(format, first) __attribute__((__format__(__printf0__, format, first)))
#define __scanflike(format, first) __attribute__((__format__(__scanf__, format, first)))
#define __osloglike(format, first) __attribute__((__format__(__os_log__, format, first)))
#define __IDSTRING(name, string) static const char name[] __used = string
#define __COPYRIGHT(s) __IDSTRING(copyright, s)
#define __RCSID(s) __IDSTRING(rcsid, s)
#define __SCCSID(s) __IDSTRING(sccsid, s)
#define __PROJECT_VERSION(s) __IDSTRING(project_version, s)
#define __FBSDID(s) __IDSTRING(__freebsd_id, s)
#define __DECONST(type, var) __CAST_AWAY_QUALIFIER(var, const, type)
#define __DEVOLATILE(type, var) __CAST_AWAY_QUALIFIER(var, volatile, type)
#define __DEQUALIFY(type, var) __CAST_AWAY_QUALIFIER(var, const volatile, type)
#define __CAST_AWAY_QUALIFIER(variable, qualifier, type) ((type)((uintptr_t)(variable)))
#define __alloc_align(param) __attribute__((alloc_align(param)))
#define __alloc_size(...) __attribute__((alloc_size(__VA_ARGS__)))
// A name that the linker has another one for: there is one of each here.
#define __DARWIN_ALIAS(sym)
#define __DARWIN_ALIAS_C(sym)
#define __DARWIN_ALIAS_I(sym)
#define __DARWIN_NOCANCEL(sym)
#define __DARWIN_INODE64(sym)
#define __DARWIN_1050(sym)
#define __DARWIN_1050ALIAS(sym)
#define __DARWIN_EXTSN(sym)
#define __DARWIN_EXTSN_C(sym)
#define __DARWIN_ALIAS_STARTING(mac, iphone, x)
#define __DARWIN_ONLY_64_BIT_INO_T 1
#define __DARWIN_ONLY_UNIX_CONFORMANCE 1
#define __DARWIN_ONLY_VERS_1050 1
#define __DARWIN_UNIX03 1
#define __DARWIN_64_BIT_INO_T 1
#define __DARWIN_VERS_1050 1
#define __DARWIN_NON_CANCELABLE 0
#define __DARWIN_C_ANSI 010000L
#define __DARWIN_C_FULL 900000L
#if defined(_ANSI_SOURCE)
#define __DARWIN_C_LEVEL __DARWIN_C_ANSI
#elif defined(_POSIX_C_SOURCE) && !defined(_DARWIN_C_SOURCE)
#define __DARWIN_C_LEVEL _POSIX_C_SOURCE
#else
#define __DARWIN_C_LEVEL __DARWIN_C_FULL
#endif
#define __DARWIN_NO_LONG_LONG 0
#define _DARWIN_FEATURE_64_BIT_INODE 1
#define _DARWIN_FEATURE_ONLY_64_BIT_INODE 1
#define _DARWIN_FEATURE_ONLY_VERS_1050 1
#define _DARWIN_FEATURE_ONLY_UNIX_CONFORMANCE 1
#define _DARWIN_FEATURE_UNIX_CONFORMANCE 3
#define __compiler_barrier() __asm__ __volatile__("" ::: "memory")
#define __enum_open __attribute__((__enum_extensibility__(open)))
#define __enum_closed __attribute__((__enum_extensibility__(closed)))
#define __enum_options __attribute__((__flag_enum__))
#define __enum_decl(name, type, ...) typedef enum : type __VA_ARGS__ __enum_open name
#define __enum_closed_decl(name, type, ...) typedef enum : type __VA_ARGS__ __enum_closed name
#define __options_decl(name, type, ...) typedef enum : type __VA_ARGS__ __enum_open __enum_options name
#define __options_closed_decl(name, type, ...) typedef enum : type __VA_ARGS__ __enum_closed __enum_options name
