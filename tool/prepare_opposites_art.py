#!/usr/bin/env python3
"""Turns the PNG originals of the "Противоположности" pictures into the
WebP files the app bundles.

    python3 tool/prepare_opposites_art.py [originals] [out]

Defaults: tool/opposites_art/ (kept out of git) → assets/opposites/.
The originals come from the ChatGPT prompt in
docs/prototypes/opposites_one_prompt.md.

- cut-outs: cropped to what is drawn, then fitted into 640×640;
- day and night (full pictures, no transparency): 800×800.
"""
import sys
from pathlib import Path

from PIL import Image

SIDE = 640
SCENE_SIDE = 800
QUALITY = 85
SCENES = ("day", "night")


def prepare(src, out):
    name = src.stem
    image = Image.open(src)
    if name in SCENES:
        image = image.convert("RGB")
        image.thumbnail((SCENE_SIDE, SCENE_SIDE), Image.LANCZOS)
    else:
        image = image.convert("RGBA")
        box = image.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
        image = image.crop(box)
        image.thumbnail((SIDE, SIDE), Image.LANCZOS)
    image.save(out / f"{name}.webp", "WEBP", quality=QUALITY, method=4)
    print(f"{src.name} -> {name}.webp {image.size}")


def main():
    src = Path(sys.argv[1] if len(sys.argv) > 1 else "tool/opposites_art")
    out = Path(sys.argv[2] if len(sys.argv) > 2 else "assets/opposites")
    out.mkdir(parents=True, exist_ok=True)
    for path in sorted(src.glob("*.png")):
        prepare(path, out)


if __name__ == "__main__":
    main()
