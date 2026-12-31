#!/usr/bin/env python3
"""A copy of an app's Swift sources that the Linux compiler takes as an iPhone's.

    adapt.py OUT NAME=SOURCES [NAME=SOURCES…]

What it changes, and nothing else:
- `os(iOS)` and `targetEnvironment(simulator)` in #if become a flag that is always set, `os(Linux)` one that never is.
- `@objc` goes, as there is no Objective-C runtime; `#selector(x)` becomes a `Selector` that knows the method itself.
- `import Foundation` becomes `import BlinkrunFoundation`, which gives Linux's Foundation and what that lacks.
- `import UIKit.Part` imports the whole: these modules have no parts.
- What an extension overrides moves into its class: only Objective-C overrides from an extension.
- `@Observable` is written out, all but each property's part: the macro reads the whole class again for each of its members,
  which takes seconds for a large one, every time a file that uses it is compiled.
- `delegate.method?(label: x)`, a call to what a delegate may not have, loses its `?`: here each such method does nothing by itself.
- `override init()` of a layer becomes `required init()`: a view makes its layer from the class alone.
- A class that overrides what one of Foundation's does (UserDefaults, URLProtocol) is said to be of no actor, as an Objective-C
  one is taken to be.
- `#Preview` goes, with all that is in it: it is for Xcode's canvas.
- `@Entry var x = v` of the environment is written out as the key that the macro would make.
- A folder of tests gets a Main__.swift that names them all, for XCTMain: there is no Objective-C runtime to ask.
- Each file starts with that import and #sourceLocation, on the line of its first line, so that errors, `#filePath` and
  failures name the original.

A file whose text stays the same is not written again: the compiler sees no change.
"""
import os
import re
import sys

CONDITION = re.compile(r'^[ \t]*#(?:if|elseif)\b[^\n]*', re.M)
FREE = ('UserDefaults', 'URLProtocol', 'NotificationCenter', 'FileManager', 'Bundle', 'Thread', 'Operation', 'OperationQueue', 'Formatter', 'DateFormatter', 'NumberFormatter', 'InputStream', 'OutputStream', 'HTTPCookieStorage', 'URLCache')
WANTED = re.compile(r'\w\?\(|@objc\b|#selector\b|@IBAction\b|@IBOutlet\b|@NSManaged\b|@Observable\b|#Preview\b|:\s*(?:' + '|'.join(FREE) + r')\b')
ENTRY = re.compile(r'@Entry[ \t]+((?:\w+[ \t]+)*)var[ \t]+(\w+)[ \t]*(?::[ \t]*([^=\n{]+?))?[ \t]*(?:=[ \t]*([^\n]+?))?[ \t]*(//[^\n]*)?$', re.M)
FOUNDATION = re.compile(r'^((?:@\w+(?:\(\w+\))?[ \t]+)*)import Foundation\b(?=[ \t]*(?:;|//|$))', re.M)
SUBMODULE = re.compile(r'^((?:@\w+(?:\(\w+\))?[ \t]+)*import \w+)\.[\w.]+', re.M)
LAYERS = {'CALayer', 'CAShapeLayer', 'CAGradientLayer', 'CATextLayer', 'CAMetalLayer', 'AVPlayerLayer', 'AVSampleBufferDisplayLayer', 'AVCaptureVideoPreviewLayer'}
LITERAL = ((re.compile(r'true|false'), 'Bool'), (re.compile(r'-?[\d_]+'), 'Int'), (re.compile(r'-?[\d_]+\.\d+'), 'Double'), (re.compile(r'"[^"]*"'), 'String'))
TYPE = re.compile(r'\b(class|struct|enum|actor|extension|protocol)\s+([A-Za-z_][\w.]*)')


def spans(text):
    """The parts of a text that are code: strings and comments left out, what stands in \\( ) kept."""
    out, start, i, n = [], 0, 0, len(text)
    stack = []  # open strings around an interpolation: (closing quote, parentheses open)

    def close(at):
        if at > start:
            out.append((start, at))

    def string(i):
        """From the opening quote (and its #s) on; gives where it goes on, and if an interpolation opened there."""
        hashes = 0
        while text[i] == '#':
            hashes, i = hashes + 1, i + 1
        # Three quotes open a text of many lines only at the end of theirs: #""""# is two quotes.
        quote = '"""' if re.compile(r'"""[ \t]*\n').match(text, i) else '"'
        return body(i + len(quote), quote + '#' * hashes, hashes)

    def body(i, end, hashes):
        escape = '\\' + '#' * hashes
        while i < n:
            if text.startswith(end, i):
                return i + len(end), None
            if text.startswith(escape, i):
                if text.startswith('(', i + len(escape)):
                    return i + len(escape) + 1, (end, hashes)
                i += len(escape) + 1
            elif end[0] == '"' and not end.startswith('"""') and text[i] == '\n':
                return i, None
            else:
                i += 1
        return n, None

    depth = 0
    while i < n:
        c = text[i]
        if c == '/' and text.startswith('//', i):
            close(i)
            i = text.find('\n', i)
            i = n if i < 0 else i
            start = i
        elif c == '/' and text.startswith('/*', i):
            close(i)
            level, i = 1, i + 2
            while i < n and level:
                if text.startswith('/*', i):
                    level, i = level + 1, i + 2
                elif text.startswith('*/', i):
                    level, i = level - 1, i + 2
                else:
                    i += 1
            start = i
        elif c == '"' or (c == '#' and re.match(r'#+"', text[i:i + 8])):
            close(i)
            i, inner = string(i)
            start = i
            if inner:
                stack.append((*inner, depth))
                depth = 0
        elif stack and c == '(':
            depth, i = depth + 1, i + 1
        elif stack and c == ')':
            if depth:
                depth, i = depth - 1, i + 1
            else:
                close(i)
                end, hashes, depth = stack.pop()
                i, inner = body(i + 1, end, hashes)
                start = i
                if inner:
                    stack.append((*inner, depth))
                    depth = 0
        else:
            i += 1
    close(n)
    return out


def bracket(text, i):
    """The place after the bracket that closes the one at i."""
    level = 0
    while True:
        if text[i] == '(':
            level += 1
        elif text[i] == ')':
            level -= 1
            if not level:
                return i + 1
        i += 1


def selector(inner, around):
    """`a.b.name(_:with:)` as Objective-C names it, and as Swift reaches the method from outside."""
    inner = re.sub(r'\s+', ' ', inner.strip())
    kind = re.match(r'(getter|setter):\s*(.*)', inner)
    cast = re.match(r'(.*?)\s+as\s+(.*)', inner)
    path = kind[2] if kind else cast[1].lstrip('(') if cast else inner
    whole = re.match(r'(.*?)(\([^()]*\))?$', path)
    owner, _, name = whole[1].rpartition('.')
    labels = [one for one in (whole[2] or '')[1:-1].split(':') if one]
    objective = name + ''.join(('' if k == 0 and one == '_' else one if k else 'With' + one[0].upper() + one[1:]) + ':' for k, one in enumerate(labels))
    if kind:
        return f'Selector("{objective}")'
    if owner in ('', 'self', 'Self'):
        owner = around or 'Self'
    return f'Selector("{objective}", {owner}.{name}{whole[2] or ""}{" as " + cast[2] if cast and cast[1][0] != "(" else ""})'


def entry(found):
    words, name, kind, value, note = found.groups()
    kind = kind or next((k for shape, k in LITERAL if value and shape.fullmatch(value)), None) or value.split('(')[0]
    return (f'{words}var {name}: {kind} {{ get {{ self[__Key_{name}.self] }} set {{ self[__Key_{name}.self] = newValue }} }}; '
            f'private enum __Key_{name}: EnvironmentKey {{ static var defaultValue: {kind} {{ {value or "nil"} }} }}{" " + note if note else ""}')


class Kind:
    """A type or an extension as it is written: `head` is the place of its first word, `open` and `close` of its braces."""
    def __init__(self, word, name, head, observed):
        self.word, self.name, self.head, self.observed = word, name, head, observed
        self.open = self.close = self.depth = -1
        self.overrides, self.above, self.free = False, None, False


MODIFIERS = {'private', 'fileprivate', 'internal', 'public', 'package', 'open', 'final', 'static', 'class', 'lazy', 'weak', 'unowned', 'nonisolated', 'override', 'required', 'convenience', 'dynamic', 'mutating'}
KINDS = {'class', 'struct', 'enum', 'actor', 'extension', 'protocol'}
WORD = re.compile(r'\w+')
MARKED = re.compile(r'[@#]\w+')
OBSERVED = ('@ObservationIgnored private let _$observationRegistrar = Observation.ObservationRegistrar(); '
            'internal nonisolated func access<_M>(keyPath: KeyPath<{0}, _M>) {{ _$observationRegistrar.access(self, keyPath: keyPath) }}; '
            'internal nonisolated func withMutation<_M, _R>(keyPath: KeyPath<{0}, _M>, _ mutation: () throws -> _R) rethrows -> _R {{ try _$observationRegistrar.withMutation(of: self, keyPath: keyPath, mutation) }}; '
            'private nonisolated func shouldNotifyObservers<_M>(_ a: _M, _ b: _M) -> Bool {{ true }}; '
            'private nonisolated func shouldNotifyObservers<_M: Equatable>(_ a: _M, _ b: _M) -> Bool {{ a != b }}; '
            'private nonisolated func shouldNotifyObservers<_M: AnyObject>(_ a: _M, _ b: _M) -> Bool {{ a !== b }}; '
            'private nonisolated func shouldNotifyObservers<_M: Equatable & AnyObject>(_ a: _M, _ b: _M) -> Bool {{ a != b }}; ')


def stored(text, i):
    """Whether the variable whose name ends at i keeps a value: it has one, or no block, or one of willSet and didSet."""
    level = 0
    while i < len(text):
        c = text[i]
        if c in '([':
            level += 1
        elif c in ')]':
            level -= 1
        elif not level and c == '{':
            return bool(re.compile(r'\{\s*(?:willSet|didSet)\b').match(text, i))
        elif not level and (c in '=;\n' or text.startswith('//', i)):
            return True
        i += 1
    return True


def labelled(inside):
    """Whether what is in brackets has a labelled argument: then what is called is a method, never a closure."""
    level, flat = 0, []
    for c in inside:
        level += c in '([{'
        flat.append(c if not level else ' ')
        level -= c in ')]}'
    return bool(re.search(r'(?:^|,)\s*\w+\s*:', ''.join(flat)))


def kinds(text, known=None, edits=None):
    """The types of a file, in order. With `edits`, also what to change in it: (from, to, new text)."""
    found, around, pending, before, observed, began = [], [], None, [], None, 0

    def change(a, b, new):
        if edits is not None:
            edits.append((a, b, new))

    for a, b in spans(text):
        i = a
        while i < b:
            c = text[i]
            if c == '{':
                if pending:
                    pending.open, pending.depth, pending.above = i, len(around), next((one for one in reversed(around) if one), None)
                    found.append(pending)
                    if pending.observed is not None:
                        head = text[pending.head:i]
                        where = re.search(r'\s+where\b', head)
                        end = pending.head + (where.start() if where else len(head.rstrip()))
                        base = re.sub(r'<[^{]*?>(?=\s*(?::|$|where))', '', head[:where.start() if where else None], count=1)
                        above = re.findall(r'\w+', base.partition(':')[2])
                        if known and not known.observed & set(above) and 'Observable' not in above:
                            change(end, end, (', ' if ':' in base else ': ') + 'nonisolated Observation.Observable')
                        change(i + 1, i + 1, ' ' + OBSERVED.format(pending.name))
                around.append(pending)
                pending, before, i = None, [], i + 1
            elif c == '}':
                if around:
                    last = around.pop()
                    if last:
                        last.close = i
                        if last.overrides and last.word == 'class' and last.free and re.match(rf'class\s+{last.name}\s*:\s*(?:{"|".join(FREE)})\b', text[last.head:]):
                            change(last.head, last.head, 'nonisolated ')
                        if last.word == '#Preview' and edits is not None:
                            edits[:] = [one for one in edits if one[0] < last.head]
                            change(last.head, i + 1, '\n' * text.count('\n', last.head, i))
                            found.remove(last)
                before, i = [], i + 1
            elif c in '@#':
                name = MARKED.match(text, i)
                word = name[0] if name else c
                if word in ('@objc', '@IBAction', '@IBOutlet', '@NSManaged'):
                    end = name.end()
                    if word == '@objc' and text[end] == '(':
                        end = bracket(text, end)
                    more = re.compile(r'[ \t]+dynamic\b').match(text, end)
                    end = more.end() if more else end
                    change(i, end, ' ' * (end - i))
                    i = end
                elif word == '#selector':
                    start = text.index('(', name.end())
                    end = bracket(text, start)
                    inside = next((one.name for one in reversed(around) if one), None)
                    change(i, end, selector(text[start + 1:end - 1], inside) + '\n' * text.count('\n', i, end))
                    i = end
                elif word == '@Observable':
                    change(i, name.end(), ' ' * len(word))
                    observed, i = i, name.end()
                elif c == '#':
                    before = []
                    if word == '#Preview':
                        pending = Kind(word, '', i, None)
                    i += len(word)
                else:
                    began = began if before else i
                    before.append(word)
                    i += len(word)
                    if c == '@' and text[i:i + 1] == '(':
                        i = bracket(text, i)
            elif c.isalpha() or c == '_':
                word = WORD.match(text, i)
                inside = around[-1] if around else None
                if word[0] in KINDS:
                    named = TYPE.match(text, i)
                    if named and named[2] not in ('func', 'var', 'let', 'subscript', 'override', 'init'):
                        pending = Kind(word[0], named[2], i, observed)
                        pending.free = not {'nonisolated', '@MainActor'} & set(before)
                        observed, before, i = None, [], named.end()
                        continue
                if inside and word[0] == 'override':
                    inside.overrides = True
                if inside and word[0] == 'init' and 'override' in before and known and inside.name in known.layers and re.compile(r'init\(\s*\)').match(text, i):
                    at = text.rindex('override', 0, i)
                    change(at, at + 8, 'required')
                if inside and inside.observed is not None and word[0] == 'var' and not {'static', 'class', '@ObservationIgnored', '@ObservationTracked'} & set(before):
                    name = re.compile(r'var\s+(\w+|`\w+`)').match(text, i)
                    if name and stored(text, name.end()):
                        at = began if before else i
                        change(at, at, '@ObservationTracked ')
                i = word.end()
                if text.startswith('?(', i) and word[0] != 'init' and (known and word[0] in known.optional and text[i + 2] != ')' or labelled(text[i + 2:bracket(text, i + 1) - 1])):
                    change(i, i + 1, '')
                if word[0] in MODIFIERS:
                    began = began if before else word.start()
                    before.append(word[0])
                    if text[i:i + 1] == '(':
                        i = bracket(text, i)
                else:
                    before = []
            else:
                if c == ';':
                    pending = None
                if not c.isspace():
                    before = []
                i += 1
    return found


def conditions(text, at):
    """What the #if around a place ask for, from the outside in."""
    held = []
    for line in re.compile(r'^[ \t]*#(if|elseif|else|endif)\b([^\n]*)', re.M).finditer(text, 0, at):
        word, asked = line[1], line[2].split('//')[0].strip()
        if word == 'if':
            held.append([asked])
        elif word == 'endif':
            held.pop()
        else:
            held[-1] = [f'!({one})' if k == len(held[-1]) - 1 else one for k, one in enumerate(held[-1])] + ([asked] if word == 'elseif' else [])
    return [one for some in held for one in some]


def gather(text, path):
    """Moves what an extension overrides into its class, when both are in the file: only Objective-C overrides from an extension."""
    if not re.search(r'^(?:\w+ )*extension ', text, re.M) or 'override' not in text:
        return text
    found = kinds(text)
    line = lambda at: text.count('\n', 0, at) + 1
    mark = lambda at: f'\n#sourceLocation(file: "{path}", line: {line(at)})\n'
    edits, added = [], {}
    for one in found:
        if one.word == 'extension' and one.overrides:
            own = next((k for k in found if k.word == 'class' and k.name == one.name), None)
            if own:
                asked, known = conditions(text, one.open), conditions(text, own.close)
                while asked and known and asked[0] == known[0]:
                    asked, known = asked[1:], known[1:]
                body = mark(one.open) + text[one.open + 1:one.close]
                added.setdefault(own.close, []).append(f'\n#if {" && ".join(f"({c})" for c in asked)}' + body + '\n#endif' if asked else body)
                edits.append((one.open + 1, one.close, '\n' * text.count('\n', one.open, one.close)))
    edits += [(at, at, ''.join(bodies) + mark(at)) for at, bodies in added.items()]
    return change(text, edits)


def tests(text, path, known):
    """What a file of tests adds at its end: the tests of its classes, written down for XCTMain, and the name of what says them."""
    if not any(name in text for name in known.tests):
        return '', None
    found, code = [one for one in kinds(text) if one.above is None and one.name in known.tests], list(spans(text))
    if not found:
        return '', None
    name = '__tests_' + re.sub(r'\W', '_', path)
    lines = [f'@MainActor func {name}(_ all: inout [XCTSuite]) {{']
    for one in found:
        # An extension of a class of another file says its own.
        if one is not next(k for k in found if k.name == one.name and (k.word == 'class' or not any(o.word == 'class' and o.name == k.name for o in found))):
            continue
        asked = conditions(text, one.open)
        lines += [f'#if {" && ".join(f"({c})" for c in asked)}'] if asked else []
        lines.append(f'do {{ var s = XCTSuite("{one.name}", {one.name}.self)')
        for body in found:
            if body.name == one.name:
                lines += own_tests(text, body, code, one.name, len(asked))
        for more in known.inherited(one.name) if one.word == 'class' else ():
            lines += [f's.add({"later: " if later else ""}"{t}") {{ try {"await " if later else ""}($0 as! {one.name}).{t}() }}' for t, later in more]
        lines.append('if !s.isEmpty { all.append(s) } }')
        lines += ['#endif'] if asked else []
    return '\n#sourceLocation()\n' + '\n'.join(lines + ['}']) + '\n', name


TEST = re.compile(r'(?:^|\n|;)([ \t]*(?:@\w+(?:\([^)\n]*\))?\s+|override\s+|final\s+|public\s+|internal\s+|nonisolated\s+)*)func (test\w*)\s*\(\s*\)\s*(async\b)?')


def own_tests(text, body, code, name, outer):
    out = []
    for m in TEST.finditer(text, body.open + 1, body.close):
        at = m.start(2)
        if not any(a <= at < b for a, b in code) or level(text, body.open + 1, at, code):
            continue
        asked = conditions(text, at)[outer:]
        line = f's.add({"later: " if m[3] else ""}"{m[2]}") {{ try {"await " if m[3] else ""}($0 as! {name}).{m[2]}() }}'
        out += [f'#if {" && ".join(f"({c})" for c in asked)}', line, '#endif'] if asked else [line]
    return out


def level(text, a, b, code):
    """How many braces are open at b that opened after a."""
    n = 0
    for x, y in code:
        if y > a and x < b:
            part = text[max(a, x):min(b, y)]
            n += part.count('{') - part.count('}')
    return n


def change(text, edits):
    for a, b, new in sorted(edits, reverse=True):
        text = text[:a] + new + text[b:]
    return text


def adapt(text, path, known):
    def condition(found):
        line = found[0]
        line = re.sub(r'\bos\(\s*iOS\s*\)|\btargetEnvironment\(\s*simulator\s*\)', 'BLINKRUN_IOS', line)
        return re.sub(r'\bos\(\s*Linux\s*\)', 'BLINKRUN_LINUX', line)

    text = SUBMODULE.sub(r'\1', FOUNDATION.sub(r'\1import BlinkrunFoundation', text))
    text = ENTRY.sub(entry, CONDITION.sub(condition, text))
    if WANTED.search(text) or known.layers and 'Layer' in text:
        edits = []
        kinds(text, known, edits)
        text = change(text, edits)
    # An object of a class whose `init()` isn't `required` is only made where the class has its name.
    text = re.sub(r'@UIApplicationDelegateAdaptor\(\s*(\w+)\.self\s*\)', r'@UIApplicationDelegateAdaptor(\1.self, make: { \1() })', text)
    text = re.sub(r'@UIApplicationDelegateAdaptor(\s+(?:\w+(?:\(set\))?\s+)*var\s+\w+\s*:\s*(\w+))', r'@UIApplicationDelegateAdaptor(\2.self, make: { \2() })\1', text)
    # The first value of a state of the view's own is made when the view shows, and not each time that the view is made.
    text = re.sub(r'@(?:SwiftUI\.)?State(\s+private\s+var\s+(\w+)\b[^=\n{]*=(?!=))', lambda m: m[0] if re.search(rf'\b_{m[2]}\b', text) else '@LateState' + m[1], text)
    if m := re.search(r'^[ \t]*@(?:main|UIApplicationMain)\s+(?:@\w+\s+|\w+\s+)*?class\s+(\w+)', text, re.M):
        text = re.sub(r'^([ \t]*)@UIApplicationMain\b', r'\1@main', text, flags=re.M) + f'\nextension {m[1]} {{ @MainActor static func main() {{ UIApplication.open({m[1]}()) }} }}\n'
    return gather(text, path)


def optional():
    """The methods that a delegate may not have, by name, where the first argument has no label: those of the modules' own
    protocols of delegates."""
    names, modules = set(), os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules')
    for folder, _, files in os.walk(modules):
        for file in files:
            if file.endswith('.swift'):
                with open(os.path.join(folder, file), encoding='utf-8') as f:
                    text = f.read()
                for m in re.finditer(r'\bprotocol \w+(?:Delegate|DataSource)\b[^{]*\{', text):
                    level, i = 1, m.end()
                    while level:
                        level += {'{': 1, '}': -1}.get(text[i], 0)
                        i += 1
                    names.update(re.findall(r'\bfunc (\w+)\(_ ', text[m.end():i]))
    return names


class Known:
    """What one file has to know of the others: which classes are layers, however far from a CALayer, and which are observed."""
    def __init__(self, texts):
        above = {}
        self.observed, self.optional = set(), optional()
        for text in texts:
            above.update(re.findall(r'^[ \t]*(?:[\w@]+ )*class (\w+)\s*:\s*(\w+)', text, re.M))
            self.observed.update(re.findall(r'@Observable\b[^{]*?\bclass (\w+)', text))

        def layer(name, seen=()):
            return name in LAYERS or name not in seen and name in above and layer(above[name], (*seen, name))
        self.layers = {name for name in above if layer(name)}
        self.above = above

        def test(name, seen=()):
            return name == 'XCTestCase' or name not in seen and name in above and test(above[name], (*seen, name))
        self.tests = {name for name in above if test(name)}
        # What a class of tests gives to those that come from it.
        self.bases = {}
        for text in texts:
            for base in self.tests & set(above.values()):
                if re.search(rf'\bclass {base}\b', text):
                    code = list(spans(text))
                    for one in kinds(text):
                        if one.name == base:
                            self.bases.setdefault(base, []).extend((m[2], bool(m[3])) for m in TEST.finditer(text, one.open, one.close) if not level(text, one.open + 1, m.start(2), code))

    def inherited(self, name):
        while (name := self.above.get(name)) and name != 'XCTestCase':
            yield self.bases.get(name, [])


def main():
    out, written, kept, seen, opens = sys.argv[1], 0, 0, set(), []

    def write(to, new):
        nonlocal written, kept
        seen.add(to)
        if os.path.exists(to):
            with open(to, encoding='utf-8') as f:
                if f.read() == new:
                    kept += 1
                    return
        os.makedirs(os.path.dirname(to), exist_ok=True)
        with open(to, 'w', encoding='utf-8') as f:
            f.write(new)
        written += 1
    for one in sys.argv[2:]:
        name, _, root = one.partition('=')
        texts = {}
        for folder, folders, files in os.walk(root):
            folders.sort()
            for file in sorted(files):
                if file.endswith('.swift'):
                    path = os.path.join(folder, file)
                    with open(path, encoding='utf-8') as f:
                        texts[path] = f.read()
        known = Known(texts.values())
        said = []
        for path, text in texts.items():
            within, path = os.path.relpath(path, root), os.path.abspath(path)
            text = adapt(text, path, known)
            more, who = tests(text, within, known) if known.tests else ('', None)
            said += [who] if who else []
            head = 'import BlinkrunFoundation; import XCTest' if who else 'import BlinkrunFoundation'
            write(os.path.join(out, name, within), f'{head}\n#sourceLocation(file: "{path}", line: 1)\n{text}{more}')
        opens += [name] if not said and any(re.search(r'^\s*@(main|UIApplicationMain)\b', text, re.M) for text in texts.values()) else []
        if said:
            write(os.path.join(out, name, 'Main__.swift'), '''import BlinkrunFoundation
import Testing
import XCTest

// Written by adapt.py: every test of XCTest there is. With `--testing-library swift-testing`, Swift Testing finds its own.
''' + ''.join(f'@_silgen_name("{app}_main") private func open_{app}(_ n: Int32, _ words: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32\n' for app in opens) + '''
@main enum Main__ {
    /// Opens the app, unless BLINKRUN_APP is "no".
    @MainActor static func open() {
        guard getenv("BLINKRUN_APP").map({ String(cString: $0) }) != "no" else { return }
''' + ''.join(f'        _ = open_{app}(CommandLine.argc, CommandLine.unsafeArgv)\n' for app in opens) + '''        print("blinkrun: the app is open")
    }
    @MainActor static func main() {
        setenv("XCTestConfigurationFilePath", "blinkrun", 0)
        setvbuf(stdout, nil, _IOLBF, 0)
        if CommandLine.arguments.contains("swift-testing") {
            if !CommandLine.arguments.contains("--list-tests") { open() }
            Task { await Testing.__swiftPMEntryPoint() as Never }
            while true { RunLoop.main.run(until: .distantFuture) }
        }
        var all: [XCTSuite] = []
''' + ''.join(f'        {who}(&all)\n' for who in said) + '        XCTMain(all, app: open)\n    }\n}\n')
        for folder, _, files in os.walk(os.path.join(out, name)):
            for file in files:
                if file.endswith('.swift') and os.path.join(folder, file) not in seen:
                    os.remove(os.path.join(folder, file))
    print(f'{written} written, {kept} unchanged')


if __name__ == '__main__':
    main()
