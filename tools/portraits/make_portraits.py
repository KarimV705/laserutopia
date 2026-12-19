#!/usr/bin/env python3
"""Turn museum photographs of Roman busts into terminal portraits.

    python3 tools/portraits/make_portraits.py FOLDER_WITH_PHOTOS

Each photo is cropped, reduced to a small raster and dithered to the five
tones of the terminal, so the official looks like a picture on an old monitor.
Results go to ui/portraits/. Sources are listed in tools/portraits/README.md.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "ui", "portraits")
SIZE = (71, 84)  # shown at 2x in the audit window

# file name, crop (left, top, right) as parts of the photo, black and white points
PORTRAITS = {
    "valerius": ("bearded.jpg", (0.12, 0.13, 0.90), 0.17, 0.86),
    "cornelius": ("laurel.jpg", (0.12, 0.13, 0.90), 0.16, 0.84),
    "tullius": ("young.jpg", (0.10, 0.10, 0.88), 0.24, 0.88),
}
# From lapis night to paper: the cold light of an audience.
TONES = np.array([[0x18, 0x22, 0x6b], [0x3b, 0x48, 0x9c], [0x6f, 0x86, 0xc6],
                  [0xc6, 0xc4, 0xe6], [0xfb, 0xfa, 0xff]], dtype=np.uint8)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32.0


def make(photo, crop, black, white):
    img = Image.open(photo).convert("L")
    w, h = img.size
    left, top, right = crop
    height = (right - left) * w * SIZE[1] / SIZE[0]
    box = (int(left * w), int(top * h), int(right * w), int(top * h + height))
    img = img.crop(box).resize(SIZE, Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.2, 90, 0))
    v = np.clip((np.asarray(img) / 255.0 - black) / (white - black), 0, 1) ** 0.85
    threshold = np.tile(BAYER, (SIZE[1] // 4 + 1, SIZE[0] // 4 + 1))[:SIZE[1], :SIZE[0]]
    steps = v * (len(TONES) - 1)
    index = np.floor(steps + 0.5 + (threshold - 0.5) * 0.8).astype(int)
    return Image.fromarray(TONES[np.clip(index, 0, len(TONES) - 1)])


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    os.makedirs(OUT, exist_ok=True)
    for name, (photo, crop, black, white) in PORTRAITS.items():
        make(os.path.join(sys.argv[1], photo), crop, black, white).save(os.path.join(OUT, name + ".png"))
        print("ui/portraits/%s.png" % name)


if __name__ == "__main__":
    main()
