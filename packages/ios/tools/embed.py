#!/usr/bin/env python3
"""Writes library.c, which builds the modules of ios/lib and ios/modules into the program. Run it when a file there was
added, renamed or removed: python3 packages/ios/tools/embed.py

They lie there as they are, 9.8 MB. Measured on 2027-01-01, each file deflated by itself: the program goes from 37.1 to
29.4 MB, but what is fetched, which is gzipped anyway, from 13.6 to 13.9 MB, and a start takes 14 ms more. As LZ4: 6.4 MB
less, 0.45 MB more to fetch, 3 ms or so.
"""
import os
import re

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IOS = os.path.normpath(os.path.join(HERE, '..', '..', 'ios'))


def files():
    for place in ('lib', 'modules'):
        for folder, inner, names in os.walk(os.path.join(IOS, place)):
            inner[:] = sorted(one for one in inner if one != 'Tests')
            for name in sorted(names):
                if name.endswith(('.swift', '.c', '.h', '.names', '.z')):
                    yield os.path.relpath(os.path.join(folder, name), IOS)


def called(name):
    """By its path and not by a number: two branches that add a file each don't touch each other's lines."""
    return re.sub(r'[^A-Za-z0-9]', '_', name)


def main():
    all_of_them = list(files())
    with open(os.path.join(HERE, 'library.c'), 'w', encoding='utf-8') as f:
        f.write('// Written by tools/embed.py: the modules in Swift and the library of C that an app finds.\n#include "c.h"\n#include <string.h>\n\n'
                '// One after the other with a line between them, as the compiler has them: it takes the pages of this file for its own. The last\n// is said first: what is static is put down from the end.\n'
                '#define IN_A_ROW __attribute__((section(".rodata.library"), aligned(1))) static const uint8_t\n\n')
        for name in reversed(all_of_them):
            f.write(f'IN_A_ROW {called(name)}[] = {{\n#embed "../../ios/{name}" suffix(,)\n10}};\n')
        f.write('\nstatic const struct {\n  const char *name;\n  const uint8_t *text;\n  size_t length;\n} files[] = {\n')
        for name in all_of_them:
            f.write(f'    {{"{name}", {called(name)}, sizeof {called(name)} - 1}},\n')
        f.write('''};

size_t ios_library_count(void) { return sizeof files / sizeof *files; }

const uint8_t *ios_library_name(size_t which, size_t *length) {
  if (which >= ios_library_count()) return NULL;
  *length = strlen(files[which].name);
  return (const uint8_t *)files[which].name;
}

uint64_t ios_library_place(size_t which) { return which < ios_library_count() ? (uint64_t)files[which].text : 0; }

const uint8_t *ios_library_text(size_t which, size_t *length) {
  if (which >= ios_library_count()) return NULL;
  *length = files[which].length;
  return files[which].text;
}
''')
    print(f'{len(all_of_them)} files')


if __name__ == '__main__':
    main()
