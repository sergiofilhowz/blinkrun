#!/usr/bin/env python3
"""Writes modules/UIKit/SymbolSizes.swift: how much room each of the system's symbols takes, so that what stands beside one is
where it is on an iPhone. The app in gallery (gallery/App/Measures.swift) asks Apple's simulator and writes symbols.json; no
outline leaves it. The drawings are our own, in modules/UIKit/Symbols.swift.

    python3 tools/symbols.py symbols.json
"""
import json
import os
import sys


def main():
    read = json.load(open(sys.argv[1]))
    lines = []
    for name, said in sorted(read.items()):
        big, small, bold, light, ink = said['100'], said['17'], said['17 bold'], said['17 light'], said['ink']
        parts = [*big[:3], *ink, 100 * bold[0] / small[0], 100 * bold[1] / small[1], 100 * light[0] / small[0], 100 * light[1] / small[1]]
        lines.append(' '.join([name, *(str(round(p)) for p in parts)]))
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'UIKit', 'SymbolSizes.swift')
    with open(out, 'w', encoding='utf-8') as f:
        f.write('// Written by tools/symbols.py: the room that the system\'s symbols take, as Apple\'s simulator says. A line has a name, then at 100\n'
                '// points width, height, how far the baseline is from the bottom, the\n'
                '// box of what is drawn (left, top, right, bottom), and in percent how much wider and higher it is in bold, and in light.\n\n'
                'let symbolSizes = """\n    ' + '\n    '.join(lines) + '\n    """\n')


main()
