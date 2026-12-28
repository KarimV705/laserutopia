#!/usr/bin/env python3
"""The busts of the audience, all of one size and with the eyes on one line.

    python3 tools/portraits/make_busts.py FOLDER_WITH_FACES

Every head is cut out by hand (outlines.py), brought to the same size and set
on the base that was chosen for it (CHOICE). The result is dithered to the
tones of the terminal; its edge crumbles into pixels of the scene behind it.
Writes ui/portraits/<face>.png, 256x192 like the scene, and shadow.png, which
lies under those that hang in the air.

The page mockups/audience_busts shows every face on every base:
    python3 tools/portraits/make_busts.py FOLDER_WITH_FACES mockups
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import make_portraits as game  # noqa: E402
import outlines  # noqa: E402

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
FOLDER = sys.argv[1] if len(sys.argv) > 1 else sys.exit(__doc__)
# The base of every face, chosen by the author on the page of the mockups.
CHOICE = {
    "scipio": "shard", "scipio_stern": "marble", "engineer": "toga", "engineer_grave": "marble", "engineer_glad": "shard",
    "treasurer": "shard", "treasurer_sharp": "shard", "treasurer_calm": "toga", "supplier": "shard", "supplier_worried": "toga",
    "supplier_dark": "marble", "propaganda": "shard", "propaganda_aside": "marble", "prefect": "toga",
    "theatre": "mask", "comedy": "mask",
}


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


def traced(points, size):
    big = Image.new("L", (size[0] * 4, size[1] * 4), 0)
    ImageDraw.Draw(big).polygon([(x * 4 + 2, y * 4 + 2) for x, y in outlines.smooth(points)], fill=255)
    return (np.asarray(big.resize(size, Image.BOX)) > 127).astype(float)


def trimmed(v, mask, deep=4, like=.10):
    """Takes off what is left of the ground between the locks at the edge."""
    for _ in range(deep):
        out = 1 - mask
        around = blur(v * out, 6) / np.maximum(blur(out, 6), .02)
        edge = mask * (np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))) < 128)
        mask = mask * (1 - edge * (np.abs(v - around) < like))
    return (blur(mask, 1.2) > .5).astype(float)


def cutout(name):
    v, mask = source(name)
    if name in outlines.HEADS:
        mask = traced(outlines.HEADS[name], (mask.shape[1], mask.shape[0]))
    mask = trimmed(v, mask)
    if name in MASKS:
        # The eyes and the mouth are holes: the place is seen through them.
        dark = Image.fromarray(((blur(v, 1) < .07) * mask * 255).astype(np.uint8))
        holes = np.asarray(dark.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.MaxFilter(9))) / 255.0
        mask = mask * (holes < .5)
    return v, mask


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
    return np.asarray(pics[0]) / 255.0, (blur(np.asarray(pics[1]) / 255.0, 4) > .5).astype(float)


def head(name, eyes, face):
    """The head with the eyes at height `eyes`; `face` from them to the mouth."""
    x, y0, y1, _ = HEADS[name]
    v, mask = cutout(name)
    return placed(even(v, mask), mask, face / (y1 - y0), (x, y0), (128, eyes))


def body(name, top, scale, stretch=1.0):
    """What is under the chin of `name`: the neck begins at height `top`."""
    x, _, _, jaw = HEADS[name]
    v, mask = source(name)
    if name == "supplier":
        mask = trimmed(v, traced(outlines.MARBLE, (mask.shape[1], mask.shape[0])), 3)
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


def with_head(base, name, eyes, face, shadow=.5):
    return over(base, head(name, eyes, face), shadow)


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
    font = ImageFont.truetype(os.path.join(ROOT, "ui/fonts/PxPlus_IBM_VGA_8x16.ttf"), 16 * K)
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


def mask(name, _):
    """Only the mask, nobody behind it."""
    return head(name, 80, 43)


def close(name, _):
    eyes, face = 78, 58
    base = shoulders(body("propaganda", eyes + face * 1.42, 1.0, 1.35), 150, .3)
    return with_head(base, name, eyes, face)


VARIANTS = {"mask": mask, "toga": toga, "marble": marble, "herm": herm, "shard": shard, "close": close}


# Poses of their own: they stay as they are, only the edge is new.
POSES = [("scipio_ashamed", "front"), ("engineer_away", "engineer3")]


def pose(name):
    pic = game.face(FOLDER, *game.FACES[name])
    out = Image.new("RGBA", (256, 192), (0, 0, 0, 0))
    out.paste(pic, (256 - pic.width if name == "engineer_away" else (256 - pic.width) // 2, 192 - pic.height), pic)
    return np.asarray(out.convert("L")) / 255.0, np.asarray(out.getchannel("A")) / 255.0


def tiled(a, h=192, w=256):
    return np.tile(a, (h // a.shape[0] + 1, w // a.shape[1] + 1))[:h, :w]


def crumbled(part, scene):
    """The dithered bust. Its edge crumbles into pixels, and the last ones take
    the colours of the place."""
    v, mask = part
    if v.shape != (192, 256):
        small = Image.fromarray((np.clip(v, 0, 1) * 255).astype(np.uint8)).resize((256, 192), Image.LANCZOS)
        small = small.filter(ImageFilter.UnsharpMask(1.0, 60, 0))
        mask = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).resize((256, 192), Image.BOX)) / 255.0
        v = np.asarray(small) / 255.0
    # The picture goes on below and beside the frame.
    wide = np.pad(mask, 12, mode="edge")
    soft = blur(wide, 1.7)[12:-12, 12:-12]
    far = blur(wide, 3.4)[12:-12, 12:-12]
    # Beyond the edge the tones of the edge go on, not those of the old ground.
    core = (mask > .5).astype(float)
    v = np.where(core > 0, v, np.clip(blur(v * core, 2.5) / np.maximum(blur(core, 2.5), .02), 0, 1))
    rng = np.random.default_rng(5)
    grain = np.kron(rng.random((96, 128)), np.ones((2, 2)))
    bayer = tiled(game.BAYER)
    inside = soft > .5 + (.55 * bayer + .45 * grain - .5) * .72
    # Specks that have come off.
    loose = np.kron(rng.random((96, 128)) > .90, np.ones((2, 2))) > 0
    inside |= loose & (far > .16) & (far < .5)
    level = np.clip(np.floor(v * 4 + .5 + (bayer - .5) * .8), 0, 4).astype(int)
    tone = lambda colours: np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in colours], dtype=np.uint8)[level]  # noqa: E731
    out = np.zeros((192, 256, 4), dtype=np.uint8)
    own = far > .52 + bayer * .34
    out[..., :3] = np.where(own[..., None], tone(game.COLD), tone(game.SCENES[scene][1]))
    out[..., 3] = inside * 255
    out[~inside] = 0
    return Image.fromarray(out)


def shadow():
    """On the ground under what hangs in the air."""
    y, x = np.mgrid[0:192, 0:256]
    dark = 1.1 - ((x - 128) / 54.0) ** 2 - ((y - 182) / 7.0) ** 2 > tiled(game.BAYER)
    out = np.zeros((192, 256, 4), dtype=np.uint8)
    out[dark] = (0x18, 0x22, 0x6b, 255)
    return Image.fromarray(out)


def mockups():
    for name, scene, title in MAIN + OTHER + [(n, s, None) for n, s in POSES]:
        for key in ["pose"] if title is None else (["mask"] if name in MASKS else [k for k in VARIANTS if k != "mask"]):
            pic = Image.open(os.path.join(ROOT, "ui/scenes", scene + ".png")).convert("RGB")
            layers = [shadow()] if key in ("shard", "mask") else []
            for layer in layers + [crumbled(pose(name) if key == "pose" else VARIANTS[key](name, title), scene)]:
                pic.paste(layer, (0, 0), layer)
            pic.quantize(64).save(os.path.join(ROOT, "mockups/audience_busts/img", "%s_%s.png" % (key, name)))


def main():
    if sys.argv[2:] == ["mockups"]:
        mockups()
        return
    out = os.path.join(ROOT, "ui/portraits")
    for name, scene, title in MAIN + OTHER:
        crumbled(VARIANTS[CHOICE[name]](name, title), scene).save(os.path.join(out, name + ".png"))
    for name, scene in POSES:
        crumbled(pose(name), scene).save(os.path.join(out, name + ".png"))
    shadow().save(os.path.join(out, "shadow.png"))
    print(len(CHOICE) + len(POSES), "busts")


if __name__ == "__main__":
    main()
