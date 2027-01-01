"""Writes src/cc/words.kova"""
import os

# Of each group the first is what the parser asks for; the others are written `__inline` and the like for the same.
KEYWORDS = """
auto break case char const|__const|__const__ continue default do double else enum extern float for goto if inline|__inline|__inline__ int long register
restrict|__restrict|__restrict__ return short signed|__signed|__signed__ sizeof static struct switch typedef union unsigned void volatile|__volatile|__volatile__ while
_Alignas _Alignof|__alignof|__alignof__ _Atomic _Bool _Complex|__complex__ _Generic _Noreturn _Static_assert _Float16 _Thread_local|__thread
asm|__asm|__asm__ __attribute__|__attribute typeof|__typeof|__typeof__ __extension__ __int128|__int128_t __uint128_t __auto_type __label__ _Nonnull|__nonnull _Nullable|__nullable
_Null_unspecified|__null_unspecified __builtin_va_list __builtin_va_arg __builtin_offsetof|offsetof __builtin_types_compatible_p __builtin_choose_expr
""".split()
NAMES = """
define undef include include_next import ifdef ifndef elif elifdef elifndef endif error warning pragma line ident defined once pack push pop push_macro pop_macro alloca
__VA_ARGS__ __VA_OPT__ __LINE__ __FILE__ __COUNTER__ __DATE__ __TIME__ __INCLUDE_LEVEL__ __BASE_FILE__ __has_include __has_include_next __has_attribute __has_builtin
__has_feature __has_extension __has_c_attribute __has_declspec_attribute _Pragma __func__ __FUNCTION__ __PRETTY_FUNCTION__ main true false bool
packed aligned always_inline noinline noreturn constructor destructor cleanup enum_extensibility flag_enum swift_name unavailable mode NULL
__builtin_expect __builtin_constant_p __builtin_va_start __builtin_va_end __builtin_va_copy __builtin_unreachable __builtin_alloca
""".split()


def screaming(w):
    """`_Bool` is X_BOOL, `__FILE__` and `__typeof` are U_FILE and U_TYPEOF."""
    core = w.strip('_')
    out = ''
    for i, c in enumerate(core):
        if c.isupper() and i and core[i - 1].islower():
            out += '_'
        out += c
    lead = 'U_' if w.startswith('__') else 'X_' if w.startswith('_') else ''
    return lead + out.upper()


words, names, same = [], [], []
for group in KEYWORDS:
    alike = group.split('|')
    first = len(words) + 1
    for i, w in enumerate(alike):
        words.append(w)
        same.append(first)
        names.append(screaming(alike[0]) if i == 0 else '')
last_keyword = len(words)
for w in dict.fromkeys(NAMES):
    words.append(w)
    names.append(screaming(w))
used = [n for n in names if n]
assert len(set(used)) == len(used), [n for n in used if used.count(n) > 1]
out = ['// Written by tools/cwords.py: the names that the reader and the parser know by number.', '']
for i, (w, n) in enumerate(zip(words, names)):
    if n:
        out += [f'// `{w}`', f'pub const K_{n}: u32 = {i + 1}', '']
out += [f'const WORD_COUNT: usize = {len(words)}', '', '// Up to this one a name is a keyword.', f'pub const LAST_KEYWORD: u32 = {last_keyword}', '',
        '// Which one is meant by each keyword: `__inline` is `inline`.', f'const SAME: [{last_keyword + 1}]u8 = [0, ' + ', '.join(map(str, same)) + ']', '', 'const WORDS: [WORD_COUNT]String = [']
for w in words:
    out.append(f'    "{w}",')
out += [']', '']
open(os.path.join(os.path.dirname(__file__), '..', 'src/cc/words.kova'), 'w').write('\n'.join(out))
