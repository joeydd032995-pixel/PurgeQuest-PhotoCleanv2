#!/usr/bin/env python3
"""Draw the three sample cards a player sees when the app cannot open their photo library.

  python3 -I tools/ci/make_sample_cards.py ios/PurgeQuest/Assets.xcassets/SampleCards         write the asset folder
  python3 -I tools/ci/make_sample_cards.py --check ios/PurgeQuest/Assets.xcassets/SampleCards  fail if it differs

The pictures are made for the app by this script (decision F of the Phase 1.5 plan): drawn from fixed seeds, no
photographs, no people, nothing licensed and no stock art. The script writes the whole asset folder (each picture
in its own imageset, with the Contents.json Xcode reads), and the modular-assets job runs --check on what is
committed, so a changed script cannot leave stale pictures behind. The check compares pixels, not file bytes: the
PNG encoder is free to change how it compresses.

  SampleCard-1  a blurred landscape      the player deletes it    (a Blur Beast)
  SampleCard-2  a screenshot of a list   the player deletes it    (a Screenshot Specter)
  SampleCard-3  a sharp landscape        the player keeps it

Needs Pillow.
"""
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

NAMES = ["SampleCard-1", "SampleCard-2", "SampleCard-3"]

FOLDER_CONTENTS = {"info": {"author": "xcode", "version": 1}}


def imageset_contents(name: str) -> dict:
    return {"images": [{"idiom": "universal", "filename": f"{name}.png", "scale": "1x"}],
            "info": {"author": "xcode", "version": 1}}


def contents_text(contents: dict) -> str:
    return json.dumps(contents, indent=2) + "\n"


def landscape(seed: int, size=(900, 675)) -> Image.Image:
    """A layered landscape: a sky gradient, a sun, three ridges and sharp detail in the foreground."""
    rng = random.Random(seed)
    width, height = size
    top, bottom = ((28, 54, 94), (238, 178, 120)) if seed % 2 else ((20, 60, 70), (170, 214, 190))
    img = Image.new("RGB", size)
    draw = ImageDraw.Draw(img)
    for y in range(height):
        t = y / max(1, height - 1)
        draw.line([(0, y), (width, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    sun = (rng.randint(width // 4, 3 * width // 4), rng.randint(height // 6, height // 2))
    radius = rng.randint(height // 12, height // 7)
    draw.ellipse([sun[0] - radius, sun[1] - radius, sun[0] + radius, sun[1] + radius], fill=(250, 232, 190))
    for layer in range(3):
        base = height * (0.52 + 0.14 * layer)
        shade = tuple(max(0, int(c * (0.55 - 0.16 * layer))) for c in bottom)
        points = [(0, height)]
        x = 0
        while x <= width:
            points.append((x, base + rng.uniform(-1, 1) * height * 0.09))
            x += rng.randint(width // 14, width // 7)
        points += [(width, base), (width, height)]
        draw.polygon(points, fill=shade)
    for _ in range(110):   # fine, high-contrast detail, so a sharp picture is plainly sharp
        x, y = rng.randint(0, width), rng.randint(int(height * 0.72), height)
        h = rng.randint(height // 50, height // 18)
        draw.line([(x, y), (x + rng.randint(-5, 5), y - h)],
                  fill=(rng.randint(150, 235), rng.randint(150, 220), rng.randint(90, 150)), width=2)
    return img


def screenshot(size=(600, 1200)) -> Image.Image:
    """A phone screen with a status bar and a list of rows, the kind of picture people save by accident."""
    rng = random.Random(7)
    width, height = size
    img = Image.new("RGB", size, (242, 242, 247))
    draw = ImageDraw.Draw(img)
    draw.rectangle([0, 0, width, 86], fill=(250, 250, 252))             # status and title bar
    draw.rounded_rectangle([34, 30, 120, 52], radius=8, fill=(40, 40, 46))
    draw.rounded_rectangle([width - 130, 30, width - 34, 52], radius=8, fill=(40, 40, 46))
    draw.rounded_rectangle([34, 100, 300, 140], radius=10, fill=(30, 30, 36))   # a large title
    y = 176
    while y + 112 < height - 110:
        draw.rounded_rectangle([24, y, width - 24, y + 112], radius=22, fill=(255, 255, 255))
        hue = (rng.randint(70, 200), rng.randint(70, 200), rng.randint(70, 200))
        draw.ellipse([46, y + 22, 114, y + 90], fill=hue)                 # an avatar
        draw.rounded_rectangle([136, y + 26, 136 + rng.randint(180, 330), y + 46], radius=7, fill=(48, 48, 56))
        draw.rounded_rectangle([136, y + 62, 136 + rng.randint(120, 290), y + 78], radius=6, fill=(160, 160, 170))
        y += 132
    draw.rectangle([0, height - 96, width, height], fill=(250, 250, 252))     # a tab bar
    for i in range(4):
        cx = int(width * (0.125 + 0.25 * i))
        draw.ellipse([cx - 20, height - 74, cx + 20, height - 34], fill=(0, 122, 255) if i == 0 else (176, 176, 186))
    return img


def pictures() -> dict:
    return {
        "SampleCard-1": landscape(1).filter(ImageFilter.GaussianBlur(11)),
        "SampleCard-2": screenshot(),
        "SampleCard-3": landscape(2),
    }


def main(argv: list) -> int:
    if len(argv) == 3 and argv[1] == "--check":
        root = Path(argv[2])
        bad = []
        folder_contents = root / "Contents.json"
        if not folder_contents.is_file() or folder_contents.read_text() != contents_text(FOLDER_CONTENTS):
            bad.append(f"{root / 'Contents.json'} is missing or not what this script writes")
        for name, drawn in pictures().items():
            folder = root / f"{name}.imageset"
            path = folder / f"{name}.png"
            contents = folder / "Contents.json"
            if not path.is_file():
                bad.append(f"{path} is missing")
                continue
            if not contents.is_file() or contents.read_text() != contents_text(imageset_contents(name)):
                bad.append(f"{contents} is missing or not what this script writes")
            try:
                with Image.open(path) as on_disk:
                    on_disk = on_disk.convert("RGB")
            except Exception as error:   # a truncated or corrupt file is a finding, not a crash
                bad.append(f"{path} cannot be read: {error}")
                continue
            if on_disk.size != drawn.size or ImageChops.difference(on_disk, drawn).getbbox() is not None:
                bad.append(f"{path} is not what this script draws")
        for line in bad:
            print(f"error: {line}")
        if bad:
            print("Re-run: python3 -I tools/ci/make_sample_cards.py <folder>, and commit the result.")
            return 1
        print(f"sample cards ok ({len(NAMES)} pictures match the script)")
        return 0
    if len(argv) == 2 and not argv[1].startswith("-"):
        root = Path(argv[1])
        root.mkdir(parents=True, exist_ok=True)
        (root / "Contents.json").write_text(contents_text(FOLDER_CONTENTS))
        for name, picture in pictures().items():
            folder = root / f"{name}.imageset"
            folder.mkdir(exist_ok=True)
            picture.save(folder / f"{name}.png", optimize=True)
            (folder / "Contents.json").write_text(contents_text(imageset_contents(name)))
        print(f"wrote {len(NAMES)} pictures to {root}")
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
