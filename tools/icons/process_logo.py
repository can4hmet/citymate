"""Turns the supplied CityMate mark ("city mate icon.jpeg") into the Android
launcher icon set.

The source is a JPEG render on a near-white background with no alpha
channel — a photo of the mark, not a design file. This script:

1. Crops the pin/checkmark mark out of the full lockup (the wordmark below
   it is set live in Flutter with the app's own fonts instead of being
   baked into a raster, so it stays crisp and themeable).
2. Keys the near-white background to transparency with a soft, distance-
   based alpha ramp rather than a hard threshold, so the JPEG's naturally
   anti-aliased edge doesn't leave a pale halo when the mark sits on a
   dark surface.
3. Emits the legacy square icon (mark composited over the brand colour)
   and the adaptive-icon foreground (transparent, mark sized to the ~66%
   safe zone every launcher mask respects) at all five mipmap densities,
   plus one large master PNG for the splash-screen animation.

Requires Pillow (not part of the base toolchain — installed once for this).

Run:  python tools/icons/process_logo.py
"""

from __future__ import annotations

import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / "city mate icon.jpeg"
RES = ROOT / "app/android/app/src/main/res"
SPLASH_ASSET = ROOT / "app/assets/brand/mark.png"

# Sampled from the source image's corners.
BACKGROUND = (254, 254, 254)

# The mark sits in the top ~64% of the lockup; the wordmark and tagline
# below it are excluded here and set live in Flutter instead.
MARK_CROP = (340, 90, 870, 805)

DENSITIES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

# Brand navy-to-blue gradient stops (see tools/palette/oklch.py output),
# used only for the legacy icon's square background.
LEGACY_BG_TOP = (0x54, 0xAC, 0xF4)
LEGACY_BG_BOTTOM = (0x20, 0x43, 0xCD)


def key_to_alpha(im: Image.Image) -> Image.Image:
    """Backgrounds near-white pixels out to transparent.

    A pixel's alpha is driven by its distance from the sampled background
    colour: pixels far from it (the saturated mark) stay opaque, pixels
    close to it fade out, and the ramp between the two follows the JPEG's
    own anti-aliasing instead of cutting a hard, jagged edge.
    """
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, _ = px[x, y]
            dist = max(abs(r - BACKGROUND[0]), abs(g - BACKGROUND[1]), abs(b - BACKGROUND[2]))
            # Fully transparent within 6 levels of background, fully
            # opaque past 40, linear in between.
            alpha = max(0, min(255, round((dist - 6) * 255 / (40 - 6))))
            px[x, y] = (r, g, b, alpha)
    return im


def trim(im: Image.Image, padding_frac: float = 0.05) -> Image.Image:
    bbox = im.getbbox()
    if bbox is None:
        return im
    left, top, right, bottom = bbox
    w, h = right - left, bottom - top
    pad = round(max(w, h) * padding_frac)
    left, top = max(0, left - pad), max(0, top - pad)
    right, bottom = min(im.width, right + pad), min(im.height, bottom + pad)
    return im.crop((left, top, right, bottom))


def square_canvas(im: Image.Image, size: int, content_frac: float) -> Image.Image:
    """Centres `im` on a transparent square canvas at `size`, scaled so its
    longest side is `content_frac` of the canvas."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    scale = (size * content_frac) / max(im.width, im.height)
    resized = im.resize(
        (max(1, round(im.width * scale)), max(1, round(im.height * scale))),
        Image.LANCZOS,
    )
    offset = ((size - resized.width) // 2, (size - resized.height) // 2)
    canvas.alpha_composite(resized, offset)
    return canvas


def legacy_icon(mark: Image.Image, size: int) -> Image.Image:
    bg = Image.new("RGBA", (size, size), (0, 0, 0, 255))
    for y in range(size):
        t = y / (size - 1)
        row_colour = tuple(
            round(LEGACY_BG_TOP[i] * (1 - t) + LEGACY_BG_BOTTOM[i] * t) for i in range(3)
        ) + (255,)
        for x in range(size):
            bg.putpixel((x, y), row_colour)
    composed = square_canvas(mark, size, content_frac=0.62)
    bg.alpha_composite(composed)
    return bg


def main() -> None:
    source = Image.open(SOURCE).convert("RGB")
    mark = trim(key_to_alpha(source.crop(MARK_CROP)))

    for density, size in DENSITIES.items():
        legacy_icon(mark, size).save(RES / f"mipmap-{density}/ic_launcher.png")
        fg_size = size * 2
        square_canvas(mark, fg_size, content_frac=0.60).save(
            RES / f"mipmap-{density}/ic_launcher_foreground.png"
        )
        print(f"{density}: {size}px legacy + {fg_size}px foreground")

    SPLASH_ASSET.parent.mkdir(parents=True, exist_ok=True)
    square_canvas(mark, 768, content_frac=0.92).save(SPLASH_ASSET)
    print(f"splash master: {SPLASH_ASSET}")


if __name__ == "__main__":
    main()
