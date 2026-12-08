#!/usr/bin/env python3
"""Regenerates the Android launcher icons from assets/icon/app_icon.png.

The Windows build uses that PNG (through windows/runner/resources/app_icon.ico),
so this script is what keeps the phone and the desktop showing the same icon.

It writes:

  android/app/src/main/res/mipmap-<density>/ic_launcher.png
      the whole icon, for launchers that do not support adaptive icons
  android/app/src/main/res/mipmap-<density>/ic_launcher_foreground.png
      the same artwork on a transparent 108dp canvas, at 92% so the glyphs stay
      inside the safe zone whatever shape the launcher masks it to. The navy
      plate behind it is the colour resource ic_launcher_background in
      values/colors.xml, which is the icon's own background colour.

Run from the project root:

    python3 tool/make_android_icons.py

Needs Pillow (`pip install pillow`). The output is committed, so this only has
to run when the artwork changes.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "icon" / "app_icon.png"
RES = ROOT / "android" / "app" / "src" / "main" / "res"

# Legacy launcher icon sizes, in pixels, for each density bucket.
LEGACY = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}

# Adaptive icon foreground: a 108dp canvas per bucket.
FOREGROUND = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}

# Fraction of the canvas the artwork fills. The launcher's mask may cut the
# outer 1/6 of each side, so anything at 0.92 leaves the glyphs untouched.
FILL = 0.92


def main() -> None:
    icon = Image.open(SOURCE).convert("RGBA")

    for density, size in LEGACY.items():
        folder = RES / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)
        icon.resize((size, size), Image.LANCZOS).save(folder / "ic_launcher.png")

    for density, size in FOREGROUND.items():
        folder = RES / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        inner = round(size * FILL)
        art = icon.resize((inner, inner), Image.LANCZOS)
        offset = (size - inner) // 2
        canvas.paste(art, (offset, offset), art)
        canvas.save(folder / "ic_launcher_foreground.png")

    print(f"wrote launcher icons for {', '.join(LEGACY)} from {SOURCE}")


if __name__ == "__main__":
    main()
