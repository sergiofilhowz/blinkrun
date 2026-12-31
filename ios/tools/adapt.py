#!/usr/bin/env python3
"""A copy of an app's Swift sources that the Linux compiler takes as an iPhone's.

    adapt.py OUT NAME=SOURCES [NAME=SOURCES…]

What it changes, and nothing else:
- `os(iOS)` and `targetEnvironment(simulator)` in #if become a flag that is always set, `os(Linux)` one that never is.
- `@objc` goes, as there is no Objective-C runtime; `#selector(x)` becomes a `Selector` that knows the method itself.
- `import Foundation` becomes `import BlinkrunFoundation`, which gives Linux's Foundation and what that lacks.
- An extension that overrides, right after its class, joins the class: only Objective-C overrides from an extension.
- `@Entry var x = v` of the environment is written out as the key that the macro would make.
- Each file starts with that import and #sourceLocation, on the line of its first line, so that errors, `#filePath` and
  failures name the original.

A file whose text stays the same is not written again: the compiler sees no change.
"""
import os
import re
import sys

CONDITION = re.compile(r'^[ \t]*#(?:if|elseif)\b[^\n]*', re.M)
WANTED = re.compile(r'@objc\b|#selector\b|@IBAction\b|@IBOutlet\b|@NSManaged\b')
ENTRY = re.compile(r'@Entry[ \t]+((?:\w+[ \t]+)*)var[ \t]+(\w+)[ \t]*(?::[ \t]*([^=\n{]+?))?[ \t]*(?:=[ \t]*([^\n]+?))?[ \t]*(//[^\n]*)?$', re.M)
FOUNDATION = re.compile(r'^((?:@\w+(?:\(\w+\))?[ \t]+)*)import Foundation\b(?=[ \t]*(?:;|//|$))', re.M)
JOINS = re.compile(r'^\}(\s*)extension (\w+) \{(?=\s*(?:(?:public|open|internal) )?override )', re.M)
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
        quote = '"""' if text.startswith('"""', i) else '"'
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


def join(found):
    before = found.string[:found.start()]
    last = [m for m in re.finditer(r'^(?:[\w@() ]+ )?(?:class|extension) (\w+)[^\n]*\{[ \t]*$', before, re.M)]
    same = last and last[-1][1] == found[2] and not re.search(r'^\}', before[last[-1].end():], re.M)
    return found[1] if same else found[0]


def adapt(text):
    def condition(found):
        line = found[0]
        line = re.sub(r'\bos\(\s*iOS\s*\)|\btargetEnvironment\(\s*simulator\s*\)', 'BLINKRUN_IOS', line)
        return re.sub(r'\bos\(\s*Linux\s*\)', 'BLINKRUN_LINUX', line)

    text = JOINS.sub(join, FOUNDATION.sub(r'\1import BlinkrunFoundation', text))
    text = ENTRY.sub(entry, CONDITION.sub(condition, text))
    if not WANTED.search(text):
        return text
    # the types around each place: where a brace opens after `class X`, until it closes
    edits, around, pending = [], [], None
    for a, b in spans(text):
        i = a
        while i < b:
            c = text[i]
            if c == '{':
                around.append(pending)
                pending = None
                i += 1
            elif c == '}':
                if around:
                    around.pop()
                i += 1
            elif c in '@#':
                name = re.compile(r'[@#]\w+').match(text, i)
                word = name[0] if name else c
                if word in ('@objc', '@IBAction', '@IBOutlet', '@NSManaged'):
                    end = name.end()
                    if word == '@objc' and text[end] == '(':
                        end = bracket(text, end)
                    more = re.compile(r'[ \t]+dynamic\b').match(text, end)
                    end = more.end() if more else end
                    edits.append((i, end, ' ' * (end - i)))
                    i = end
                elif word == '#selector':
                    start = text.index('(', name.end())
                    end = bracket(text, start)
                    inside = next((one for one in reversed(around) if one), None)
                    edits.append((i, end, selector(text[start + 1:end - 1], inside) + '\n' * text.count('\n', i, end)))
                    i = end
                else:
                    i += len(word)
            elif c.isalpha() or c == '_':
                word = re.compile(r'\w+').match(text, i)
                if word[0] in ('class', 'struct', 'enum', 'actor', 'extension', 'protocol'):
                    found = TYPE.match(text, i)
                    if found and found[2] not in ('func', 'var', 'let', 'subscript', 'override'):
                        pending = found[2]
                        i = found.end()
                        continue
                i = word.end()
            elif c == ';':
                pending = None
                i += 1
            else:
                i += 1
    for a, b, new in reversed(edits):
        text = text[:a] + new + text[b:]
    return text


def main():
    out, written, kept, seen = sys.argv[1], 0, 0, set()
    for one in sys.argv[2:]:
        name, _, root = one.partition('=')
        for folder, folders, files in os.walk(root):
            folders.sort()
            for file in sorted(files):
                if not file.endswith('.swift'):
                    continue
                path = os.path.join(folder, file)
                to = os.path.join(out, name, os.path.relpath(path, root))
                seen.add(to)
                with open(path, encoding='utf-8') as f:
                    text = f.read()
                new = f'import BlinkrunFoundation\n#sourceLocation(file: "{os.path.abspath(path)}", line: 1)\n' + adapt(text)
                if os.path.exists(to):
                    with open(to, encoding='utf-8') as f:
                        if f.read() == new:
                            kept += 1
                            continue
                os.makedirs(os.path.dirname(to), exist_ok=True)
                with open(to, 'w', encoding='utf-8') as f:
                    f.write(new)
                written += 1
        for folder, _, files in os.walk(os.path.join(out, name)):
            for file in files:
                if file.endswith('.swift') and os.path.join(folder, file) not in seen:
                    os.remove(os.path.join(folder, file))
    print(f'{written} written, {kept} unchanged')


if __name__ == '__main__':
    main()
