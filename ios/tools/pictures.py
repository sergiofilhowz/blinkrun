#!/usr/bin/env python3
"""How far pictures are off those of a package: pictures.py <ours> <theirs> <file for the list>

Prints how many there are by size, as ios/tools/pictures.sh has it in its table: above 5%, from 1 to 5%, under 1%, of another size
in pixels, and without any to compare with. The list has each with its share, the worst first."""
import io
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageCms

SRGB = ImageCms.createProfile("sRGB")
profiles = {}


def load(path):
    """On white, and in sRGB: a phone's pictures may come in Display P3."""
    picture = Image.open(path)
    icc = picture.info.get("icc_profile")
    picture = picture.convert("RGBA")
    flat = Image.alpha_composite(Image.new("RGBA", picture.size, "white"), picture).convert("RGB")
    if not icc:
        return flat
    if icc not in profiles:
        try:
            profiles[icc] = ImageCms.buildTransform(ImageCms.ImageCmsProfile(io.BytesIO(icc)), SRGB, "RGB", "RGB")
        except ImageCms.PyCMSError:
            profiles[icc] = None
    return ImageCms.applyTransform(flat, profiles[icc]) if profiles[icc] else flat


def off(ours, theirs):
    """The share of pixels in which a colour differs by more than 25 of 255."""
    red, green, blue = ImageChops.difference(ours, theirs).split()
    counts = ImageChops.lighter(ImageChops.lighter(red, green), blue).histogram()
    return 100 * sum(counts[26:]) / sum(counts)


def main(ours, theirs, list_to):
    known = {}
    for path in Path(theirs).rglob("*.png"):
        known[path.parent.name, path.name] = path
    rows = []
    for path in sorted(Path(ours).rglob("*.png")):
        name = f"{path.parent.name}/{path.name}"
        reference = known.get((path.parent.name, path.name))
        if reference is None:
            rows.append((1001, name, "nothing to compare with"))
            continue
        a, b = load(path), load(reference)
        if a.size != b.size:
            rows.append((1000, name, f"{a.size[0]}x{a.size[1]} for {b.size[0]}x{b.size[1]}"))
        else:
            share = off(a, b)
            rows.append((share, name, f"{share:.2f}%"))
    rows.sort(key=lambda row: (-row[0], row[1]))
    Path(list_to).write_text("".join(f"{said}\t{name}\n" for _, name, said in rows))
    bands = [lambda s: 5 < s <= 100, lambda s: 1 <= s <= 5, lambda s: s < 1, lambda s: s == 1000, lambda s: s == 1001]
    print(" | ".join(str(sum(1 for share, _, _ in rows if band(share))) for band in bands))


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
