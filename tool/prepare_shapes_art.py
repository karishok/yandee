#!/usr/bin/env python3
"""Turns the PNG originals of the «Фигуры» pictures into the WebP files the
app bundles.

    python3 tool/prepare_shapes_art.py [originals] [out]

Defaults: tool/shapes_art/ (kept out of git) → assets/shapes/.

- bg_<picture>.png → backgrounds/<picture>.webp, 768×768, no transparency;
- icon_<shape>.png → icons/<shape>.webp, cropped to the shape, at most 128;
- the pieces (they fill their frame: a circle touches all four edges) →
  pieces/<name>.webp, as drawn, at most 480 on the long side;
- the extras that stick out from behind a piece (ears, chimney, mast…) and
  the cherry → extras/<name>.webp, cropped to what is drawn, at most 320.
"""
import sys
from pathlib import Path

from PIL import Image

QUALITY = 85
BACKGROUND_SIDE = 768
ICON_SIDE = 128
PIECE_SIDE = 480
EXTRA_SIDE = 320
EXTRAS = {
    "cherry", "chimney", "train_funnel", "rocket_fin", "bear_ear", "bear_foot",
    "mast", "clown_hair", "clown_collar",
}


def save(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, "WEBP", quality=QUALITY, method=4)


def fit(image, side):
    image = image.copy()
    image.thumbnail((side, side), Image.LANCZOS)
    return image


def cropped(image):
    box = image.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    return image.crop(box)


def prepare(src, out):
    name = src.stem
    image = Image.open(src)
    if name.startswith("bg_"):
        image = image.convert("RGB").resize((BACKGROUND_SIDE, BACKGROUND_SIDE), Image.LANCZOS)
        save(image, out / "backgrounds" / f"{name[3:]}.webp")
        return
    image = image.convert("RGBA")
    if name.startswith("icon_"):
        save(fit(cropped(image), ICON_SIDE), out / "icons" / f"{name[5:]}.webp")
    elif name in EXTRAS:
        save(fit(cropped(image), EXTRA_SIDE), out / "extras" / f"{name}.webp")
    else:
        save(fit(image, PIECE_SIDE), out / "pieces" / f"{name}.webp")


def main():
    root = Path(__file__).resolve().parent.parent
    src = Path(sys.argv[1]) if len(sys.argv) > 1 else root / "tool" / "shapes_art"
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else root / "assets" / "shapes"
    pictures = sorted(src.glob("*.png"))
    if not pictures:
        sys.exit(f"No PNG pictures in {src}")
    for picture in pictures:
        prepare(picture, out)
    print(f"{len(pictures)} pictures → {out}")


if __name__ == "__main__":
    main()
