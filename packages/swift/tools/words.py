"""Writes src/syntax/words.kova: the names that the compiler knows by number, `W_X` for `x`. python3 tools/words.py"""
import os

PLAIN = """
associatedtype class deinit enum extension fileprivate func import init inout internal let operator private precedencegroup protocol public
rethrows static struct subscript typealias var break case catch continue default defer do else fallthrough for guard if in repeat return throw
switch where while Any as await false is nil self Self super throws true try
_ open actor any some async macro nonisolated isolated lazy weak unowned final override mutating nonmutating consuming borrowing __consuming __owned
__shared convenience required indirect dynamic optional prefix postfix infix left right none precedence associativity higherThan lowerThan
assignment get set willSet didSet _modify _read unsafeAddress unsafeMutableAddress yield unsafe safe package each then Type Protocol escaping
autoclosure convention Sendable MainActor available unavailable sending consume copy discard reasync distributed preconcurrency testable _exported
elseif endif selector keyPath file fileID filePath line column function dsohandle sourceLocation error warning isolation
os arch canImport targetEnvironment swift compiler hasFeature hasAttribute _runtime _endian _pointerBitWidth _compiler_version
iOS Linux macOS simulator x86_64 DEBUG setter getter obj_c objc Observable ObservationIgnored ObservationTracked resultBuilder propertyWrapper
dynamicMemberLookup dynamicCallable main globalActor frozen inlinable discardableResult wrappedValue projectedValue buildBlock buildExpression
newValue oldValue unknown of count result rawValue allCases callAsFunction shared borrow mutate objectFormat
""".split()
MARKS = [('ASSIGN', '='), ('ARROW', '->'), ('LESS', '<'), ('GREATER', '>'), ('AMP', '&'), ('QUESTION', '?'), ('BANG', '!'), ('DOT', '.'), ('STAR', '*'), ('MINUS', '-'),
         ('PLUS', '+'), ('TILDE', '~'), ('ELLIPSIS', '...'), ('HALF_OPEN', '..<'), ('AND', '&&'), ('OR', '||'), ('COALESCE', '??'), ('EQUAL', '=='), ('MATCH', '~='), ('SLASH', '/')]


def screaming(w):
    if w == '_':
        return 'WILD'
    lead = 'X' * (len(w) - len(w.lstrip('_')))
    out = ''
    for i, c in enumerate(w.strip('_')):
        if c.isupper() and i and not w.strip('_')[i - 1].isupper():
            out += '_'
        out += c
    up = out.upper()
    if w in ('Self', 'Type', 'Protocol', 'Any'):
        up = 'BIG_' + up
    return (lead + '_' if lead else '') + up


words, names = [], []
for w in dict.fromkeys(PLAIN):
    words.append(w)
    names.append(screaming(w))
for n, m in MARKS:
    words.append(m)
    names.append('OP_' + n)
assert len(set(names)) == len(names), [n for n in names if names.count(n) > 1]
out = ['// Written by tools/words.py: what the compiler knows by number.', '']
for i, (w, n) in enumerate(zip(words, names)):
    out += [f'// `{w}`', f'pub const W_{n}: u32 = {i + 1}', '']
out += [f'pub const WORD_COUNT: usize = {len(words)}', '', '// Up to this one a word is reserved: it is a name only between backticks.', f'pub const LAST_RESERVED: u32 = {words.index("_") + 1}', '',
        'const WORDS: [WORD_COUNT]String = [']
for w in words:
    out.append(f'    "{w}",')
out += [']', '']
open(os.path.join(os.path.dirname(__file__), '..', 'src', 'syntax', 'words.kova'), 'w').write('\n'.join(out))
