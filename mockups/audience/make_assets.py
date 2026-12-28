#!/usr/bin/env python3
"""Pictures for the mockups of the audience, packed into assets.js.

    python3 mockups/audience/make_assets.py FOLDER_WITH_FACES

A face keeps its smooth tones here: red is the brightness, green the soft mask,
blue how deep inside the bust a point lies. The scenes are those of the game.
"""
import base64
import io
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "portraits"))
sys.dont_write_bytecode = True
import make_portraits as game  # noqa: E402

SHOWN = [("scipio", "front", "Сципион"), ("engineer", "engineer1", "Инженер"), ("treasurer", "treasury", "Казначей"),
         ("supplier", "road", "Снабженец"), ("propaganda", "office", "Пропаганда"), ("prefect", "rome", "Префект Рима"),
         ("comedy", "comedy", "Театр"), ("scipio_ashamed", "front", "Сципион о потерях"),
         ("engineer_grave", "engineer2", "Инженер, строгий"), ("supplier_worried", "harbour", "Снабженец у застав")]
SCALE = 2


def data(img):
    out = io.BytesIO()
    img.save(out, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(out.getvalue()).decode()


def face(folder, name):
    source, crop, kind, threshold, black, white = game.FACES[name]
    img = game.cropped(os.path.join(folder, source + "-256.png"), crop)
    if source in game.OUTLINES:
        mask = Image.new("L", img.size, 0)
        ImageDraw.Draw(mask).polygon([(x * img.width, y * img.height) for x, y in game.OUTLINES[source]], fill=255)
    else:
        mask = game.ground_of(img, kind, threshold, source not in game.OPEN)
    size = (img.width * SCALE, img.height * SCALE)
    # The palette of the source leaves specks and steps: smooth them away.
    grey = img.convert("L").filter(ImageFilter.MedianFilter(3)).resize(size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.6))
    # Dark hollows open up: a painter would not leave them empty.
    g = np.asarray(grey) / 255.0
    around = np.asarray(grey.filter(ImageFilter.GaussianBlur(34))) / 255.0
    g = np.clip(g + (g - around) * .25 + (.32 - around).clip(0) * .35, 0, 1)
    v = np.clip((g - black * .35) / (white - black * .35), 0, 1) ** .72
    v = v * v * (3 - 2 * v) * .35 + v * .65
    pad = 80
    wide = Image.new("L", (size[0] + pad * 2, size[1] + pad), 0)
    smooth = mask.resize(size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(5)).point(lambda x: 255 if x > 140 else 0)
    wide.paste(smooth, (pad, pad))
    # The bust goes on below the picture.
    deep = Image.new("L", (wide.width, wide.height + pad), 0)
    deep.paste(wide, (0, 0))
    deep.paste(smooth.crop((0, size[1] - 1, size[0], size[1])).resize((size[0], pad)), (pad, wide.height))
    soft = deep.filter(ImageFilter.GaussianBlur(1.8)).crop((0, 0, wide.width, wide.height))
    depth = deep.filter(ImageFilter.GaussianBlur(26)).crop((0, 0, wide.width, wide.height))
    tone = np.zeros((wide.height, wide.width))
    tone[pad:, pad:pad + size[0]] = v
    # Spread the tones over the edge, or a dark line stays there.
    m = np.asarray(wide) / 255.0
    lit = Image.fromarray((tone * m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))
    area = wide.filter(ImageFilter.GaussianBlur(6))
    around = np.asarray(lit) / np.maximum(np.asarray(area), 1)
    tone = tone * m + around * (1 - m)
    packed = Image.merge("RGB", (Image.fromarray((np.clip(tone, 0, 1) * 255).astype(np.uint8)), soft, depth))
    return packed, pad, size


def main():
    faces = []
    for name, scene, title in SHOWN:
        packed, pad, size = face(sys.argv[1], name)
        shown = min(178 / size[1], 200 / size[0])
        faces.append(dict(id=name, scene=scene, title=title, image=data(packed), w=packed.width * shown, h=packed.height * shown))
    scenes = {}
    for _, scene, _ in SHOWN:
        scenes[scene] = dict(image=data(Image.open(os.path.join(ROOT, "ui/scenes", scene + ".png"))), tones=game.SCENES[scene][1])
    with open(os.path.join(HERE, "assets.js"), "w") as f:
        f.write("// Made by make_assets.py, do not edit by hand.\nconst FACES = %s;\nconst SCENES = %s;\n" % (
            json.dumps(faces, ensure_ascii=False), json.dumps(scenes)))
    print(len(faces), "faces,", len(scenes), "scenes")


if __name__ == "__main__":
    main()
