#!/usr/bin/env python3
"""Mockups: one stance for all the officials of the audit.

    python3 mockups/audience_busts/make_busts.py FOLDER_WITH_FACES

Every head is cut out along the jaw, brought to the same size with the eyes on
the same line, and set on the same base. Then it is dithered as in the game.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "portraits"))
sys.dont_write_bytecode = True
import make_portraits as game  # noqa: E402

K = 4                      # working pixels for one of the scene
W, H = 256 * K, 192 * K
# name: middle of the face, eyes, mouth (pixels of the source), the line of the
# jaw from the left to the right (None: all of it is the head)
HEADS = {
    "engineer": (135, 138, 205, [(0, 170), (36, 172), (50, 215), (60, 262), (78, 300), (108, 326), (145, 334), (185, 315), (210, 268), (220, 205), (236, 175), (256, 170)]),
    "engineer_grave": (140, 158, 226, [(0, 150), (50, 160), (56, 205), (62, 250), (76, 298), (105, 320), (150, 322), (185, 305), (206, 262), (226, 215), (242, 170), (256, 150)]),
    "engineer_glad": (128, 100, 172, [(0, 190), (34, 205), (46, 235), (62, 252), (85, 257), (190, 257), (208, 240), (222, 212), (238, 190), (256, 185)]),
    "treasurer": (136, 138, 207, [(0, 130), (56, 160), (74, 205), (95, 233), (125, 244), (160, 245), (186, 233), (199, 200), (208, 130), (256, 120)]),
    "treasurer_sharp": (134, 112, 195, [(0, 105), (42, 130), (58, 182), (82, 220), (108, 240), (142, 245), (182, 225), (212, 185), (228, 130), (256, 100)]),
    "treasurer_calm": (130, 138, 212, [(0, 120), (28, 150), (48, 202), (74, 246), (110, 266), (146, 263), (186, 236), (203, 190), (218, 130), (256, 120)]),
    "propaganda": (125, 148, 222, [(0, 130), (33, 160), (50, 202), (74, 240), (108, 262), (146, 262), (186, 236), (207, 190), (222, 130), (256, 110)]),
    "propaganda_aside": (125, 140, 222, [(0, 130), (32, 160), (44, 212), (64, 262), (95, 273), (130, 263), (160, 246), (190, 215), (230, 165), (256, 150)]),
    "scipio": (122, 122, 188, [(0, 110), (50, 130), (60, 172), (72, 206), (100, 233), (130, 241), (160, 229), (181, 200), (190, 160), (202, 115), (256, 100)]),
    "scipio_stern": (118, 155, 235, [(0, 130), (22, 150), (36, 202), (60, 252), (90, 284), (125, 291), (160, 272), (190, 238), (208, 222), (224, 180), (256, 150)]),
    "supplier": (128, 128, 192, [(0, 110), (60, 140), (74, 190), (90, 216), (125, 227), (160, 221), (186, 190), (205, 150), (256, 120)]),
    "supplier_worried": (138, 148, 218, [(0, 160), (24, 200), (44, 256), (78, 264), (105, 270), (140, 270), (170, 252), (192, 226), (216, 190), (256, 170)]),
    "supplier_dark": (140, 155, 208, [(0, 150), (78, 170), (88, 214), (110, 229), (150, 236), (168, 226), (192, 192), (212, 165), (256, 150)]),
    "prefect": (130, 165, 224, [(0, 150), (55, 190), (74, 242), (95, 276), (125, 288), (160, 281), (187, 245), (203, 200), (218, 160), (256, 150)]),
    "theatre": (126, 122, 180, None),
    "comedy": (140, 106, 196, None),
}
MASKS = ("theatre", "comedy")
MAIN = [("scipio", "front", "Сципион"), ("engineer", "engineer1", "Инженер"), ("treasurer", "treasury", "Казначей"),
        ("supplier", "road", "Снабженец"), ("propaganda", "office", "Пропаганда"), ("prefect", "rome", "Префект"), ("theatre", "theatre", "Театр")]
OTHER = [("scipio_stern", "storm", "Сципион"), ("engineer_grave", "engineer2", "Инженер"), ("engineer_glad", "engineer1", "Инженер"),
         ("treasurer_sharp", "treasury", "Казначей"), ("treasurer_calm", "treasury", "Казначей"), ("supplier_worried", "harbour", "Снабженец"),
         ("supplier_dark", "road", "Снабженец"), ("propaganda_aside", "office", "Пропаганда"), ("comedy", "comedy", "Театр")]
FOLDER = sys.argv[1]


def blur(a, r):
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))) / 255.0


def source(name):
    """Tones 0..1 and the mask of the whole figure, in pixels of the source."""
    file, crop, kind, threshold, black, white = game.FACES[name]
    img = Image.open(os.path.join(FOLDER, file + "-256.png")).convert("RGB")
    w, h = img.size
    box = (int(crop[0] * w), int(crop[1] * h), int(crop[2] * w), int(crop[3] * h))
    part = img.crop(box)
    if file in game.OUTLINES:
        m = Image.new("L", part.size, 0)
        ImageDraw.Draw(m).polygon([(x * part.width, y * part.height) for x, y in game.OUTLINES[file]], fill=255)
    else:
        m = game.ground_of(part, kind, threshold, file not in game.OPEN)
    mask = Image.new("L", (w, h), 0)
    mask.paste(m, box[:2])
    v = np.clip((np.asarray(img.convert("L")) / 255.0 - black) / (white - black), 0, 1) ** .85
    return v, np.asarray(mask) / 255.0


def even(v, mask, middle=.56, spread=.25):
    """The same light on everybody."""
    inside = v[mask > .5]
    out = (v - inside.mean()) / max(inside.std(), .05) * spread + middle
    return np.clip(v * .35 + out * .65, 0, 1)


def placed(v, mask, scale, at, spot, stretch=1.0):
    """Puts the source so that its point `at` comes to `spot` of the scene."""
    s = 1 / (scale * K)
    data = (s / stretch, 0, at[0] - spot[0] * K * s / stretch, 0, s, at[1] - spot[1] * K * s)
    pics = [Image.fromarray((a * 255).astype(np.uint8)).transform((W, H), Image.AFFINE, data, Image.BICUBIC) for a in (v, mask)]
    return np.asarray(pics[0]) / 255.0, (blur(np.asarray(pics[1]) / 255.0, 3) > .5).astype(float)


def head(name, eyes, face):
    """The head with the eyes at height `eyes`; `face` from them to the mouth."""
    x, y0, y1, jaw = HEADS[name]
    v, mask = source(name)
    if jaw:
        cut = Image.new("L", (mask.shape[1], mask.shape[0]), 0)
        ImageDraw.Draw(cut).polygon([(0, 0)] + jaw + [(256, 0)], fill=255)
        mask = mask * (blur(np.asarray(cut) / 255.0, 3) > .5)
    return placed(even(v, mask), mask, face / (y1 - y0), (x, y0), (128, eyes))


def body(name, top, scale, stretch=1.0):
    """What is under the chin of `name`: the neck begins at height `top`."""
    x, _, _, jaw = HEADS[name]
    v, mask = source(name)
    chin = max(p[1] for p in jaw)
    cut = Image.new("L", (mask.shape[1], mask.shape[0]), 0)
    ImageDraw.Draw(cut).polygon([(0, mask.shape[0])] + jaw + [(256, mask.shape[0])], fill=255)
    low = mask * (np.asarray(cut) > 0)
    # The neck goes on upwards behind the head.
    row = min(chin + 6, mask.shape[0] - 1)
    neck = {"supplier": (92, 172), "propaganda": (72, 184)}[name]
    v, low = v.copy(), low.copy()
    v[chin - 48:row] = blur(np.tile(v[row:row + 6].mean(0), (8, 1)), 3)[0]
    low[:row] = 0
    low[chin - 48:row, neck[0]:neck[1]] = 1
    side = {"supplier": 213, "propaganda": 205}[name]  # where the shoulders begin
    keep = mask * (np.asarray(cut) > 0)
    low[side:row] = np.maximum(low[side:row], keep[side:row])
    v0, _ = source(name)
    v[side:row] = np.where(keep[side:row] > .5, v0[side:row], v[side:row])
    return placed(even(v, low, .60, .20), low, scale, (x, chin), (128, top), stretch)


def over(under, top, shadow=.5):
    """Lays one part over the other with its shadow."""
    (a, ma), (b, mb) = under, top
    dark = np.roll(blur(mb, 7 * K), 7 * K, 0)
    a = a * (1 - shadow * dark)
    return a * (1 - mb) + b * mb, np.maximum(ma, mb)


def noise(seed, size):
    small = np.random.default_rng(seed).random((H // size + 2, W // size + 2))
    return np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)) / 255.0


def shoulders(part, wide, slope):
    """The outline of the shoulders, the same for everybody."""
    v, mask = part
    y, x = np.mgrid[0:H, 0:W] / K
    far = np.abs(x - 128) / wide
    return v * (1 - .45 * np.clip(far - .55, 0, 1)), mask * ((y > 134 + slope * far ** 2.6 * 60) | (np.abs(x - 128) < 27)) * (far < 1)


def actor(eyes, face):
    """Behind a mask there is a head in the dark."""
    y, x = np.mgrid[0:H, 0:W] / K
    r = ((x - 128) / (face * 1.18)) ** 2 + ((y - eyes - face * .15) / (face * 1.55)) ** 2
    return np.clip(.16 - r * .1, 0, 1), (r < 1).astype(float)


def with_head(base, name, eyes, face, shadow=.5):
    if name in MASKS:
        base = over(base, actor(eyes, face), shadow)
    return over(base, head(name, eyes, face), .35 if name in MASKS else shadow)


def toga(name, _):
    base = shoulders(body("propaganda", 114, .80, 1.0), 96, .8)
    return with_head(base, name, 68, 35)


def marble(name, _):
    return with_head(body("supplier", 118, .53, 1.12), name, 66, 34)


def herm(name, title):
    y, x = np.mgrid[0:H, 0:W] / K
    side = (x - 128) / 46
    v = .74 - .30 * np.clip(side + .1, 0, 1) - .10 * np.clip(-side - .7, 0, 1) + (noise(3, 9) - .5) * .10 + (noise(4, 40) - .5) * .16
    block = ((np.abs(side) < 1) & (y > 120)).astype(float)
    ledge = ((np.abs(x - 128) < 52) & (y > 120) & (y < 128)).astype(float)
    v = np.where(ledge > 0, v + .14, v)
    v = np.where((y > 128) & (y < 131), v * .55, v)
    # The name is cut into the stone.
    text = Image.new("L", (W, H), 0)
    font = ImageFont.truetype(os.path.join(HERE, "vga.ttf"), 16 * K)
    ImageDraw.Draw(text).text((W // 2, 175 * K), title.upper(), font=font, fill=255, anchor="mm")
    letters = np.asarray(text) / 255.0
    lit = np.roll(np.roll(letters, K, 0), K, 1)
    v = np.clip(v + lit * .25, 0, 1) * (1 - letters) + .10 * letters
    neck = body("supplier", 110, .53)
    neck = neck[0], neck[1] * (y < 124) * (np.abs(x - 128) < 26)
    base = over((v, np.maximum(block, ledge)), neck, .3)
    return with_head(base, name, 62, 33)


def shard(name, _):
    y, x = np.mgrid[0:H, 0:W] / K
    eyes, face = 70, 37
    neck = body("supplier", eyes + face * 1.50, .62)
    edge = 150 + (noise(8, 14 * K)[40] - .5) * 24 + (noise(9, 5 * K)[40] - .5) * 9 + (x - 128) * .22
    stump = neck[1] * (y < edge) * (np.abs(x - 128) < 27)
    fresh = stump * (y > edge - 4)
    base = np.where(fresh > 0, .95, neck[0]), stump
    return with_head(base, name, eyes, face)


def close(name, _):
    eyes, face = 78, 58
    base = shoulders(body("propaganda", eyes + face * 1.42, 1.0, 1.35), 150, .3)
    return with_head(base, name, eyes, face)


def now(name, _):
    pic = Image.open(os.path.join(ROOT, "ui/portraits", name + ".png"))
    out = Image.new("RGBA", (256, 192), (0, 0, 0, 0))
    out.paste(pic, ((256 - pic.width) // 2, 192 - pic.height), pic)
    return out


VARIANTS = {"now": now, "toga": toga, "marble": marble, "herm": herm, "shard": shard, "close": close}


def finish(part):
    v, mask = part
    small = Image.fromarray((np.clip(v, 0, 1) * 255).astype(np.uint8)).resize((256, 192), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.0, 60, 0))
    out = game.tones(small, game.COLD, 0, 1, 1).convert("RGBA")
    out.putalpha(Image.fromarray((mask * 255).astype(np.uint8)).resize((256, 192), Image.BOX).point(lambda a: 255 if a > 127 else 0))
    return out


def main():
    for key, make in VARIANTS.items():
        for name, scene, title in MAIN + OTHER:
            bust = make(name, title)
            if not isinstance(bust, Image.Image):
                bust = finish(bust)
            pic = Image.open(os.path.join(ROOT, "ui/scenes", scene + ".png")).convert("RGB")
            if key == "shard":
                # It hangs in the air: the shadow falls on the ground under it.
                y, x = np.mgrid[0:192, 0:256]
                fall = ((x - 128) / 54.0) ** 2 + ((y - 182) / 7.0) ** 2
                dark = (1.1 - fall) > np.tile(game.BAYER, (48, 64))
                pic = Image.composite(Image.new("RGB", pic.size, "#18226b"), pic, Image.fromarray((dark * 255).astype(np.uint8)))
            pic.paste(bust, (0, 0), bust)
            pic.quantize(64).save(os.path.join(HERE, "img", "%s_%s.png" % (key, name)))
        print(key)


if __name__ == "__main__":
    main()
