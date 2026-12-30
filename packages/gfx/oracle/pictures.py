"""Picture files as gfx and Chromium decode them, over white: pictures.py FILE..."""
import base64
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image

PACKAGE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.dirname(os.path.dirname(PACKAGE))
WORK = os.environ.setdefault("ORACLE_DIR", "/var/tmp/gfxwork")
KINDS = {b"\x89PNG": "png", b"\xff\xd8\xff": "jpeg", b"RIFF": "webp", b"GIF8": "gif"}


def main():
    jobs, seen = [], []
    for i, name in enumerate(sys.argv[1:]):
        data = open(name, "rb").read()
        kind = next((k for mark, k in KINDS.items() if data.startswith(mark)), "bmp")
        out = f"{WORK}/pictures.rgba"
        if os.path.exists(out):
            os.remove(out)
        said = subprocess.run([f"{PACKAGE}/kova-out/release/picture", name, out], text=True, capture_output=True).stdout
        if not os.path.exists(out):
            print(f"{os.path.basename(name)}: {said.strip()}")
            continue
        width, height = (int(v) for v in said.split()[0].split("x"))
        ours = np.fromfile(out, np.uint8)[:width * height * 4].reshape(height, width, 4).astype(int)
        picture = f"{WORK}/pictures-{i}.png"
        if os.path.exists(picture):
            os.remove(picture)
        # Not turned by its EXIF data, as gfx leaves it.
        html = f"<!DOCTYPE html><body style='margin:0;background:#fff'><img style='display:block;image-orientation:none' src='data:image/{kind};base64,{base64.b64encode(data).decode()}'>"
        jobs.append({"html": html, "width": width, "height": height, "png": picture})
        seen.append((name, ours[..., :3] + 255 - ours[..., 3:], picture))
    subprocess.run([f"{REPO}/tools/oracle/oracle.sh"], input="".join(json.dumps(j) + "\n" for j in jobs), text=True, capture_output=True, check=True)
    for name, ours, picture in seen:
        d = abs(ours - np.asarray(Image.open(picture).convert("RGB")).astype(int)).max(2)
        print(f"{os.path.basename(name)}: unlike px: {int((d > 0).sum())} of {d.size}, largest {int(d.max())}")
        os.remove(picture)


if __name__ == "__main__":
    main()
