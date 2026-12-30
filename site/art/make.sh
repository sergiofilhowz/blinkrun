#!/bin/bash
# Makes the pictures of the landing page again: the four irises, and one page drawn by Blinkrun and by Chromium.
#   art/make.sh          wants gcc, Python with Pillow, Docker, a release build and .suites/playwright-core
set -e; cd "$(dirname "$0")/.."; R=$(cd .. && pwd); W=$(mktemp -d /var/tmp/blinkrun-art.XXXX); trap 'rm -rf "$W"' EXIT
gcc -O3 -march=native -ffast-math -fopenmp art/iris.c -o "$W/iris" -lm
for eye in glacier moss copper violet; do "$W/iris" $eye 1400 > "$W/$eye.ppm"; done
cp art/twice.spec.ts art/twice.cjs "$W/"
PLAYWRIGHT_CORE=${PLAYWRIGHT_CORE:-$(readlink -f "$R/.suites/playwright-core")} MOUNT= DOCKER_ARGS="--ipc=host -v $W:/w -v $PWD/art:/art:ro -v $R/kova-out/release/blinkrun:/usr/local/bin/blinkrun:ro" "$R/packages/play/lib/testing/container.sh" \
 bash -c '(cd /art && python3 -m http.server 4181 --bind 127.0.0.1 > /dev/null 2>&1 &); sleep .5; cd /w && blinkrun test && node twice.cjs'
python3 - "$W" <<'P'
import sys
from PIL import Image, ImageChops
w = sys.argv[1]
for eye in ['glacier', 'moss', 'copper', 'violet']:
    i = Image.open(f'{w}/{eye}.ppm'); i.save(f'img/{eye}.webp', quality=80, method=6); i.resize((112, 112), Image.LANCZOS).save(f'img/{eye}-small.webp', quality=84, method=6)
a, b = (Image.open(f'{w}/{n}.png').convert('RGB') for n in ['blinkrun', 'chromium'])
for n, i in [('blinkrun', a), ('chromium', b)]: i.save(f'img/drawn-by-{n}.webp', lossless=True, method=6)
r, g, l = ImageChops.difference(a, b).split(); h = ImageChops.lighter(ImageChops.lighter(r, g), l).histogram()
print(f'{100 * h[0] / sum(h):.2f}% of the pixels are identical, the largest difference is {max(i for i, n in enumerate(h) if n)} of 255')
P
