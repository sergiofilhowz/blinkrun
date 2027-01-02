#!/usr/bin/env python3
"""Finds where each letter of a free font has to stand, and how wide and high it has to be, to come nearest to those with serifs that an iPhone draws:

    python3 packages/ios/tools/serifplaces.py ANSWER-FOLDER regular|bold|slanted|boldslanted <font.ttf> <weight> <opsz> >> packages/ios/tools/serifs.txt

The folder is an answer of Apple's simulator: sheets with every letter in a square of its own, 1.6 of the size wide, its pen at 0.3 and its foot at 1.15 from the
top, three pixels for a point, and beside them the ink and the width of each in thousandths of the size. Every letter is moved, widened and raised until no step
makes the two pictures more alike. It needs Pillow.
"""
import math
import re
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFont

FINE, SHEETS = 5, (('body', 17), ('title', 28))


class Sheet:
    def __init__(self, folder, case, size, kind):
        self.size, self.box = size, math.ceil(size * 1.6 - 1e-9) * 3
        self.image = ImageChops.invert(Image.open(f'{folder}/{case}-{kind}.png').convert('L'))
        self.said = {}
        for line in open(f'{folder}/{case}.txt', encoding='utf-8').read().split('\n'):
            p = line.split(' ')
            if len(p) == 7 and p[0] == kind:
                self.said[p[1]] = [float(v) for v in p[2:]]

    def letter(self, i):
        x, y = i % 20 * self.box, i // 20 * self.box
        return self.image.crop((x, y, x + self.box, y + self.box))


def ink(image):
    return sum(i * n for i, n in enumerate(image.histogram()))


def opened(path, px, weight, optical):
    f = ImageFont.truetype(path, px, layout_engine=ImageFont.Layout.BASIC)
    values = []
    for a in f.get_variation_axes():
        name = a['name'].decode().lower()
        v = weight if 'weight' in name else optical if 'optical' in name else a['default']
        values.append(min(a['maximum'], max(a['minimum'], v)))
    f.set_variation_by_axes(values)
    return f


def main(folder, kind, path, weight, optical):
    source = open(f'{folder}/../Question.swift', encoding='utf-8').read()
    rows = [re.search(rf'private let {n} = Array\("(.*)"\)\.map', source)[1] for n in ('plain', 'more', 'greek', 'russian')]
    letters = rows[0].replace('\\"', '"').replace('\\\\', '\\') + ''.join(rows[1:])
    sheets = [Sheet(folder, case, size, kind) for case, size in SHEETS]
    px = round(17 * 3 * FINE * 1.4)
    font, high = opened(path, px, weight, optical), opened(path, 1000, weight, optical)
    grow = 0.705 / (-high.getbbox('H', anchor='ls')[1] / 1000)
    for i, c in enumerate(letters):
        said = sheets[0].said.get(c)
        b = font.getbbox(c, anchor='ls')
        mask = Image.new('L', (b[2] - b[0] + 80, b[3] - b[1] + 80))
        ImageDraw.Draw(mask).text((40 - b[0], 40 - b[1]), c, font=font, fill=255, anchor='ls')
        q = mask.getbbox()
        if not said or not q:
            continue
        mask = mask.crop((q[0] - 1, q[1] - 1, q[2] + 1, q[3] + 1))
        own = [v / px * 1000 for v in (q[0] - 40 + b[0], -(q[3] - 40 + b[1]), q[2] - q[0], q[3] - q[1])]

        def far(box):
            total = 0
            for s in sheets:
                k, wide, side = s.size * 3 * FINE / 1000, s.said[c][4] / said[4], s.box * FINE
                left, low, w, h = box[0] * wide * k, box[1] * k, box[2] * wide * k, box[3] * k
                ux, uy = w / (mask.size[0] - 2), h / (mask.size[1] - 2)
                # Text stands on a whole pixel, and begins at a quarter of one.
                x, y = round(300 * k / FINE * 4) / 4 * FINE + left - ux, round(1150 * k / FINE) * FINE - low - h - uy
                one = mask.transform((side, side), Image.AFFINE, (1 / ux, 0, -x / ux, 0, 1 / uy, -y / uy), resample=Image.BILINEAR).resize((s.box, s.box), Image.BOX)
                theirs = s.letter(i)
                total += ink(ImageChops.difference(theirs, one)) / max(1, ink(theirs))
            return total

        # From the box that Apple's own letter has, and from the letter as its font has it, made as wide as Apple's.
        by = min(1.5, max(0.66, said[4] / (high.getlength(c) * grow))) * grow
        best = min((far(b), b) for b in (said[:4], [own[0] * by, said[1], own[2] * by, said[3]]))
        step = 16
        while step >= 2:
            moved = False
            for d in ((1, 0, -1, 0), (-1, 0, 1, 0), (0, 0, 1, 0), (0, 0, -1, 0), (1, 0, 0, 0), (-1, 0, 0, 0), (0, 0, 0, .5), (0, 0, 0, -.5), (0, .5, 0, -.5), (0, -.5, 0, .5)):
                b = [v + step * e for v, e in zip(best[1], d)]
                if b[2] < 20 or b[3] < 20 or abs(b[1] - said[1]) > 25 or abs(b[1] + b[3] - said[1] - said[3]) > 25:
                    continue
                z = far(b)
                if z < best[0] - 2e-4:
                    best, moved = (z, b), True
            if not moved:
                step /= 2
        print(kind, c, *(round(v) for v in best[1]), f'{said[4]:.1f}'.rstrip('0').rstrip('.'))


main(sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4]), float(sys.argv[5]))
