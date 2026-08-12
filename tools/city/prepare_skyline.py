"""Turns the skyline artwork into a tintable, transparent PNG.

The source is line art on a white background. Painted straight into the
app it would be a white rectangle across the bottom of every screen, and
it could only ever be one colour. This lifts the drawing off its
background: luminance becomes alpha, so the ink is opaque and the paper is
gone, and every pixel is left white so a single `ColorFiltered` can paint
the whole thing in whatever the current theme calls for.

Run after replacing `tools/city/skyline_source.png`:

    python tools/city/prepare_skyline.py
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "tools" / "city" / "skyline_source.png"
TARGET = ROOT / "app" / "assets" / "city" / "skyline.png"


def main() -> None:
    image = Image.open(SOURCE).convert("RGBA")
    pixels = image.load()
    width, height = image.size

    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            # Perceptual luminance: the drawing is grey in places, and a
            # plain average turns its thinner strokes into mush.
            lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255
            ink = 1 - lum
            # Everything is white; only the alpha carries the drawing.
            pixels[x, y] = (255, 255, 255, int(min(1, ink * 1.25) * a))

    TARGET.parent.mkdir(parents=True, exist_ok=True)
    image.save(TARGET)
    print(f"wrote {TARGET.relative_to(ROOT)} ({width}x{height})")


if __name__ == "__main__":
    main()
