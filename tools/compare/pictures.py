"""Usage: pictures.py CHROMIUM OURS [DIFFER]: two folders of PNGs, picture by picture, by the rule that a page has to keep:
no px that pixelmatch would count at Playwright's threshold of 0.2 (`seen`), and no patch of more than 40 px that lie next to each
other and differ by more than 3 levels. DIFFER: a folder for pictures of where they differ. Ends with 1 when one breaks the rule."""
import os, sys
from PIL import Image, ImageChops

LEVELS, PATCH, SEEN = 3, 40, 35215 * 0.2 * 0.2


def seen(a, b):
    """Whether pixelmatch sees a difference: the distance of two opaque colours in YIQ."""
    r, g, b = (x - y for x, y in zip(a, b))
    y = r * 0.29889531 + g * 0.58662247 + b * 0.11448223
    i = r * 0.59597799 - g * 0.2741761 - b * 0.32180189
    q = r * 0.21147017 - g * 0.52261711 + b * 0.31114694
    return 0.5053 * y * y + 0.299 * i * i + 0.1957 * q * q > SEEN


def patches(at):
    """The sizes of the patches that the places form, with their first corner, the largest first."""
    left, out = set(at), []
    while left:
        todo, box, n = [left.pop()], None, 0
        while todo:
            x, y = todo.pop()
            n += 1
            box = (min(box[0], x), min(box[1], y), max(box[2], x), max(box[3], y)) if box else (x, y, x, y)
            for near in ((x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                if near in left:
                    left.remove(near)
                    todo.append(near)
        out.append((n, box))
    return sorted(out, reverse=True)


bad = 0
for name in sorted(n for n in os.listdir(sys.argv[1]) if n.endswith('.png')):
    if not os.path.exists(os.path.join(sys.argv[2], name)):
        print(f'{name}: not there'); bad = 1
        continue
    a, b = (Image.open(os.path.join(d, name)).convert('RGB') for d in sys.argv[1:3])
    if a.size != b.size:
        print(f'{name}: Chromium {a.size}, ours {b.size}'); bad = 1
        continue
    p, q = a.load(), b.load()
    most = ImageChops.difference(a, b)
    most = ImageChops.lighter(ImageChops.lighter(most.getchannel(0), most.getchannel(1)), most.getchannel(2))
    m, places = most.load(), []
    if most.getextrema()[1]:
        places = [(x, y) for y in range(a.height) for x in range(a.width) if m[x, y] > LEVELS]
    count = sum(seen(p[at], q[at]) for at in places)
    large = [one for one in patches(places) if one[0] > PATCH]
    fails = count > 0 or bool(large)
    bad = bad or int(fails)
    where = ''.join(f', {n} px in {box[0]},{box[1]}-{box[2]},{box[3]}' for n, box in large[:5])
    print(f'{"BAD " if fails else "good"} {name}: {sum(most.histogram()[1:])} px differ, {len(places)} by more than {LEVELS}, at most {most.getextrema()[1]}, {count} seen{where}')
    if len(sys.argv) > 3 and places:
        os.makedirs(sys.argv[3], exist_ok=True)
        red = most.point(lambda v: 255 if v > LEVELS else 0)
        Image.composite(Image.new('RGB', a.size, 'red'), Image.blend(a, Image.new('RGB', a.size, 'white'), 0.7), red).save(os.path.join(sys.argv[3], name))
sys.exit(bad)
