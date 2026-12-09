#!/usr/bin/env python3
"""Turns the PNG originals of the "Противоположности" pictures into the
WebP files the app bundles.

    python3 tool/prepare_opposites_art.py [originals] [out]

Defaults: tool/opposites_art/ (kept out of git) → assets/opposites/.
The originals come from the ChatGPT prompt in
docs/prototypes/opposites_one_prompt.md.

- cut-outs: cropped to what is drawn, then fitted into 640×640;
- day and night (full pictures, no transparency): 800×800.
- series (frames of one thing that must line up: tree_1…5, balloon_*,
  the puppy and its kennel): every frame is cropped to the same box and
  scaled by the same factor, so the frames stay registered. The puppy is
  cut off its kennel (flood fill from a point inside it) into a sprite of
  its own; KENNEL_BOX in lib/presentation/opposites/opposite_stages.dart
  holds the numbers printed for it.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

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


# Frames drawn on one canvas; each group is cropped to the union of its boxes.
SERIES = {
    "tree": ["tree_1", "tree_2", "tree_3", "tree_4", "tree_5"],
    "balloon": ["balloon_1", "balloon_2", "balloon_3", "balloon_white", "balloon_pop"],
    "kennel": ["puppy_walk", "puppy_peek", "kennel_puppy_out", "puppy_jump"],
    "cup": ["cup_hot", "cup_cold"],
}
# Frames with the puppy beside the kennel: a point inside the puppy, and the
# names of the empty-kennel and puppy pictures cut from them.
PUPPY_CUTS = {
    "puppy_walk": ((1000, 800), "kennel_empty", "puppy_walk"),
    "puppy_jump": ((1000, 800), None, "puppy_jump"),
}
KENNEL_FRAMES = {"puppy_peek": "kennel_peek", "kennel_puppy_out": "kennel_out"}


def alpha_box(image):
    return image.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()


def union(boxes):
    return (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))


def save(image, out, name):
    image.save(out / f"{name}.webp", "WEBP", quality=QUALITY, method=4)
    print(f"-> {name}.webp {image.size}")


def prepare_series(src, out, names):
    frames = {n: Image.open(src / f"{n}.png").convert("RGBA") for n in names}
    box = union([alpha_box(f) for f in frames.values()])
    scale = min(1.0, SIDE / max(box[2] - box[0], box[3] - box[1]))
    print(f"series box {box} scale {scale:.4f}")

    def fit(image):
        image = image.crop(box)
        return image.resize((round(image.width * scale), round(image.height * scale)), Image.LANCZOS)

    for name, frame in frames.items():
        if name in PUPPY_CUTS:
            seed, kennel_name, puppy_name = PUPPY_CUTS[name]
            mask = frame.getchannel("A").point(lambda a: 255 if a > 8 else 0)
            ImageDraw.floodfill(mask, seed, 128)
            puppy_mask = mask.point(lambda v: 255 if v == 128 else 0)
            puppy = Image.new("RGBA", frame.size)
            puppy.paste(frame, mask=puppy_mask)
            sprite_box = alpha_box(puppy)
            print(f"{puppy_name} box in the canvas {sprite_box}")
            save(fit(puppy).crop(tuple(round((v - o) * scale) for v, o in zip(sprite_box, box[:2] * 2))), out, puppy_name)
            if kennel_name:
                kennel = frame.copy()
                kennel.putalpha(Image.composite(Image.new("L", frame.size, 0), frame.getchannel("A"), puppy_mask))
                save(fit(kennel), out, kennel_name)
        elif name in KENNEL_FRAMES:
            save(fit(frame), out, KENNEL_FRAMES[name])
        else:
            save(fit(frame), out, name)


def main():
    src = Path(sys.argv[1] if len(sys.argv) > 1 else "tool/opposites_art")
    out = Path(sys.argv[2] if len(sys.argv) > 2 else "assets/opposites")
    out.mkdir(parents=True, exist_ok=True)
    in_series = {n for names in SERIES.values() for n in names}
    for names in SERIES.values():
        if all((src / f"{n}.png").exists() for n in names):
            prepare_series(src, out, names)
    for path in sorted(src.glob("*.png")):
        if path.stem not in in_series:
            prepare(path, out)


if __name__ == "__main__":
    main()
