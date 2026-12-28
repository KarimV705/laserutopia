#!/usr/bin/env python3
"""Turn the pictures of the officials into the style of the terminal.

    python3 tools/portraits/make_portraits.py FOLDER_WITH_FACES FOLDER_WITH_BACKGROUNDS

Faces are cut out of their backgrounds, and everything is dithered to five
tones. The results:
    ui/portraits/<face>.png    the bust for the audience, transparent around it
    ui/portraits/id_<who>.png  the photo for the register and the reports
    ui/scenes/<place>.png      the place behind the bust
Sources are listed in tools/portraits/README.md.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SCENE = (256, 192)
TALL = 168        # height of a bust in a scene
WIDE = 190
ID = (71, 84)

# name: file, crop (left, top, right, bottom) in parts, how the ground is told
# from the bust ("dark", "light" or "blue"), its threshold,
# black and white points
FACES = {
    "engineer": ("engi3", (0, 0, 1, 1), "dark", 34, .10, .80),
    "engineer_grave": ("engi2", (0, 0, 1, .86), "dark", 30, .06, .80),
    "engineer_away": ("engi1", (0, 0, 1, .90), "dark", 26, .05, .95),
    "engineer_glad": ("engi4", (0, .01, 1, 1), "light", 196, .15, .92),
    "treasurer": ("kazna1", (0, 0, 1, 1), "dark", 36, .10, .78),
    "treasurer_sharp": ("kazna-2", (.05, .03, 1, .92), "dark", 50, .10, .92),
    "treasurer_calm": ("kazna3", (0, 0, 1, 1), "light", 200, .16, .90),
    "propaganda": ("propaganda1", (0, 0, 1, 1), "dark", 62, .14, .84),
    "propaganda_aside": ("propaganda2", (0, 0, 1, 1), "dark", 66, .10, .92),
    "scipio": ("scipio2", (0, .02, 1, .985), "dark", 44, .08, .92),
    "scipio_stern": ("scipio1", (0, 0, .96, 1), "light", 232, .12, .95),
    "scipio_ashamed": ("scipio3", (0, .12, 1, 1), "blue", 0, .25, 1.0),
    "supplier": ("supply3", (0, .07, 1, 1), "dark", 112, .16, .96),
    "supplier_worried": ("supply1", (0, 0, 1, .92), "dark", 46, .06, .86),
    "supplier_dark": ("supply2", (.1, .1, .95, .8), "dark", 20, .03, .62),
    "prefect": ("prefect", (.10, .10, .92, .86), "dark", 88, .16, .90),
    "theatre": ("theatre1", (.1, .05, .9, .95), "dark", 16, .03, .70),
    "comedy": ("comedy1", (0, 0, 1, .92), "dark", 26, .06, .86),
}
# A ground too much like the bust: the outline by hand, in parts of the crop.
OUTLINES = {"supply3": [(.36, .05), (.50, .035), (.68, .05), (.79, .13), (.815, .24), (.79, .36), (.755, .47), (.76, .54),
                        (.98, .585), (.985, .66), (.94, .78), (.80, .91), (.50, .985), (.22, .91), (.06, .78), (.01, .66),
                        (.015, .585), (.29, .555), (.27, .46), (.225, .36), (.21, .24), (.25, .13)]}
# Their pictures are cut off at the top: they reach the top of the scene.
FULL = ("engi1", "engi4")
# Air shows through these.
OPEN = ("engi1", "scipio3", "theatre1")
# who: face, crop of the bust for the photo (left, top, right in parts)
IDS = {
    "engineer": ("engi3", (.12, .06, .92)), "treasurer": ("kazna1", (.10, .08, .86)),
    "propaganda": ("propaganda1", (.10, .02, .92)), "scipio": ("scipio2", (.12, .03, .88)),
    "supplier": ("supply3", (.16, .09, .86)), "prefect": ("prefect", (.12, .13, .90)), "theatre": ("comedy1", (.08, .0, .92)),
}
INK = "18226b"
COLD = [INK, "3b489c", "6f86c6", "c6c4e6", "fbfaff"]
# name: file, five tones from the shadow to the light, black and white points
SCENES = {
    "engineer1": ("engenier1", [INK, "1d4f8f", "1d7a73", "58c4a4", "e2fbf0"], .0, .72),
    "engineer2": ("engineer2", [INK, "1d4f8f", "1d7a73", "58c4a4", "e2fbf0"], .08, .75),
    "engineer3": ("engineer3", [INK, "1d4f8f", "1d7a73", "8fd08c", "f2fbd2"], .0, .66),
    "treasury": ("kaznachey", [INK, "4a3f8a", "8c6aa0", "e0b878", "fff3d6"], .08, .82),
    "office": ("propaganda1", [INK, "3b489c", "8c87a6", "c6c4e6", "fbfaff"], .08, .86),
    "front": ("africa1", [INK, "5b4bb0", "c2416f", "ff9fb0", "ffe9d8"], .12, .95),
    "storm": ("africa3", [INK, "5b3a90", "c2416f", "ff9a86", "ffe9b8"], .05, .92),
    "road": ("africa2", [INK, "4a3f8a", "a8628a", "eaa890", "ffecd8"], .14, .78),
    "harbour": ("africa4", [INK, "3f5fb8", "7f9fd8", "f0b8a8", "fff0e4"], .10, .88),
    "rome": ("prefect1", ["3a2a80", "8a4fae", "e0709f", "ffb0cc", "fff4fa"], .22, .95),
    "theatre": ("teatr1", [INK, "2a3a9e", "3f86c8", "b8b4e0", "fff6e8"], .05, .86),
    "comedy": ("comedy1", [INK, "3b489c", "c2416f", "d9a8d8", "ffe9b8"], .05, .78),
    # Faces that are a scene of their own.
    "unmasked": ("theatre2", COLD, .15, .85),
    "smile": ("char-tragedy-1", ["10164a", "3a2a80", "a04aa8", "f08fd0", "fff0fa"], .06, .88),
    "tragedy": ("tragedy1", ["10164a", "3a2a80", "a04aa8", "f08fd0", "fff0fa"], .05, .84),
}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32.0


def tones(img, colours, black, white, gamma=.9):
    """Dithers a grey picture to the colours."""
    palette = np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in colours], dtype=np.uint8)
    v = np.clip((np.asarray(img.convert("L")) / 255.0 - black) / (white - black), 0, 1) ** gamma
    h, w = v.shape
    threshold = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    index = np.floor(v * (len(colours) - 1) + .5 + (threshold - .5) * .8).astype(int)
    return Image.fromarray(palette[np.clip(index, 0, len(colours) - 1)])


def ground_of(img, kind, threshold, whole):
    """Mask of the bust: the ground is what looks like it and touches the edge."""
    soft = np.asarray(img.filter(ImageFilter.GaussianBlur(1.6))).astype(int)
    grey = soft.mean(2)
    if kind == "dark":
        like = grey < threshold
    elif kind == "light":
        like = grey > threshold
    else:
        like = soft[:, :, 2] > soft[:, :, 0] + 40
    field = Image.fromarray((like * 255).astype(np.uint8)).copy()  # a copy can be painted on
    w, h = field.size
    # From the top and the sides; the shoulders may touch the bottom.
    for x, y in [(x, 0) for x in range(0, w, 2)] + [(s, y) for y in range(0, h, 2) for s in (0, w - 1)]:
        if field.getpixel((x, y)) == 255:
            ImageDraw.floodfill(field, (x, y), 128)
    mask = Image.fromarray(((np.asarray(field) != 128) * 255).astype(np.uint8))
    # Specks of the ground go.
    mask = mask.filter(ImageFilter.MedianFilter(7)).filter(ImageFilter.MinFilter(3)).copy()
    if not whole:
        return mask
    # Deep shadows look like the ground: bridge them, then fill every row
    # between the two edges of the bust.
    pad = 60
    wide = Image.new("L", (w + pad * 2, h + pad * 2), 0)
    wide.paste(mask, (pad, pad))
    wide.paste(mask.crop((0, h - 1, w, h)).resize((w, pad)), (pad, h + pad))
    for grow in (ImageFilter.MaxFilter, ImageFilter.MinFilter):
        for _ in range(3):
            wide = wide.filter(grow(13))
    solid = np.asarray(wide.crop((pad, pad, pad + w, pad + h))) | np.asarray(mask)
    out = np.zeros_like(solid)
    for y in range(h):
        xs = np.nonzero(solid[y])[0]
        if len(xs):
            out[y, xs[0]:xs[-1] + 1] = 255
    return Image.fromarray(out)


def cropped(path, crop):
    img = Image.open(path).convert("RGB")
    w, h = img.size
    return img.crop((int(crop[0] * w), int(crop[1] * h), int(crop[2] * w), int(crop[3] * h)))


def face(folder, source, crop, kind, threshold, black, white):
    img = cropped(os.path.join(folder, source + "-256.png"), crop)
    if source in OUTLINES:
        mask = Image.new("L", img.size, 0)
        ImageDraw.Draw(mask).polygon([(x * img.width, y * img.height) for x, y in OUTLINES[source]], fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(5)).point(lambda v: 255 if v > 127 else 0)
    else:
        mask = ground_of(img, kind, threshold, source not in OPEN)
    scale = min((SCENE[1] if source in FULL else TALL) / img.height, WIDE / img.width)
    size = (round(img.width * scale), round(img.height * scale))
    small = img.resize(size, Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.0, 80, 0))
    out = tones(small, COLD, black, white, .85).convert("RGBA")
    out.putalpha(mask.resize(size, Image.LANCZOS).point(lambda v: 255 if v > 127 else 0))
    return out


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    faces, places = sys.argv[1:]
    for folder in ("portraits", "scenes"):
        os.makedirs(os.path.join(ROOT, "ui", folder), exist_ok=True)
    for name, spec in FACES.items():
        face(faces, *spec).save(os.path.join(ROOT, "ui/portraits", name + ".png"))
    for who, (source, (left, top, right)) in IDS.items():
        img = Image.open(os.path.join(faces, source + "-256.png")).convert("RGB")
        bottom = top + (right - left) * img.width * ID[1] / ID[0] / img.height
        img = cropped(os.path.join(faces, source + "-256.png"), (left, top, right, min(1, bottom)))
        black, white = [f[4:] for f in FACES.values() if f[0] == source][0]
        img = img.resize(ID, Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.2, 90, 0))
        tones(img, COLD, black, white, .85).save(os.path.join(ROOT, "ui/portraits", "id_%s.png" % who))
    for name, (source, colours, black, white) in SCENES.items():
        path = os.path.join(places, source + "-256.png")
        if not os.path.exists(path):
            path = os.path.join(faces, source + "-256.png")
        img = Image.open(path).convert("RGB")
        top = (img.height - SCENE[1]) // 2
        img = img.crop((0, top, SCENE[0], top + SCENE[1]))
        tones(img, colours, black, white).save(os.path.join(ROOT, "ui/scenes", name + ".png"))
    print(len(FACES), "faces,", len(IDS), "photos,", len(SCENES), "scenes")


if __name__ == "__main__":
    main()
