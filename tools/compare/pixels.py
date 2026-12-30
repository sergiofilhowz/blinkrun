"""Usage: pixels.py chrome.png ours.png differ.png: counts the px that differ, and writes where they are in red."""
import sys
from PIL import Image, ImageChops

a, b = (Image.open(name).convert('RGB') for name in sys.argv[1:3])
if a.size != b.size:
    sys.exit(f'sizes: Chromium {a.size}, ours {b.size}')
most = ImageChops.difference(a, b)
most = ImageChops.lighter(ImageChops.lighter(most.getchannel(0), most.getchannel(1)), most.getchannel(2))
counts = most.histogram()
print(f'px: {counts[0]} equal, {sum(counts[1:4])} within 3 levels, {sum(counts[4:33])} within 32, {sum(counts[33:])} farther')
where = most.point(lambda v: 255 if v > 3 else 0)
Image.composite(Image.new('RGB', a.size, 'red'), Image.blend(a, Image.new('RGB', a.size, 'white'), 0.7), where).save(sys.argv[3])
