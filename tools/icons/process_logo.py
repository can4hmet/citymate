"""Turns the supplied CityMate mark ("city mate icon.jpeg") into the Android
launcher icon set.

The source is a JPEG render on a near-white background with no alpha
channel — a photo of the mark, not a design file. This script:

1. Crops two things out of the source: the pin mark on its own (for icons,
   which have no room for a wordmark) and the complete lockup — mark,
   "CityMate" and the ŞEHİR REHBERİ rule — for the launch screen, which is
   the one place the brand should appear exactly as drawn rather than
   reassembled from a raster and live type. An earlier version set the
   wordmark in Baloo 2 next to the cropped mark; it was close, but it was
   not the wordmark, and the two letterforms disagreed.
2. Keys the near-white background to transparency with a soft, distance-
   based alpha ramp rather than a hard threshold, so the JPEG's naturally
   anti-aliased edge doesn't leave a pale halo when the mark sits on a
   dark surface.
3. Emits the legacy square icon (mark composited over the brand colour)
   and the adaptive-icon foreground (transparent, mark sized to the ~66%
   safe zone every launcher mask respects) at all five mipmap densities,
   plus three masters for the app itself: the mark, a white silhouette of
   the mark for coloured surfaces, and the full lockup.
4. Emits the iOS icon set. iOS gets the mark on a light ground rather than
   the brand gradient the Android legacy icon uses, because the pin here is
   negative space and a coloured ground swallows it.

The silhouette exists because the mark's pin is *negative space* — the hole
in the C. On any surface that is not near-white the hole fills with the
surface and the pin disappears, so coloured grounds get the silhouette,
tinted to whatever that surface's on-colour is.

Requires Pillow (not part of the base toolchain — installed once for this).

Run:  python tools/icons/process_logo.py
"""

from __future__ import annotations

import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / "city mate icon.jpeg"
RES = ROOT / "app/android/app/src/main/res"
MARK_ASSET = ROOT / "app/assets/brand/mark.png"
MARK_MONO_ASSET = ROOT / "app/assets/brand/mark_mono.png"
LOCKUP_ASSET = ROOT / "app/assets/brand/logo_full.png"
IOS_ICONSET = ROOT / "app/ios/Runner/Assets.xcassets/AppIcon.appiconset"

# Sampled from the source image's corners.
BACKGROUND = (254, 254, 254)

# The mark sits in the top ~64% of the lockup.
MARK_CROP = (340, 90, 870, 805)

# The whole lockup: mark, wordmark and the rule beneath it. Generous
# bounds — trim() finds the real edges afterwards.
LOCKUP_CROP = (140, 60, 1120, 1120)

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

# iOS icons carry no alpha — Apple rejects a submission whose icon has a
# transparent pixel — so they are flattened onto a ground. It has to be a
# *light* ground: the pin in this mark is the negative space inside the C,
# and on anything darker the hole fills with the ground and the pin stops
# existing. This is the light page ground from the design system (§10), not
# plain white, so the icon belongs to the product's own palette.
IOS_BG = (0xF0, 0xF4, 0xF9)

# Every size Contents.json asks for, by the filename it asks for it under.
IOS_ICONS = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}

# iOS masks the icon into a squircle, so the mark is kept well inside the
# square to survive the corner clip.
IOS_CONTENT_FRAC = 0.64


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


def silhouette(im: Image.Image) -> Image.Image:
    """Same alpha, filled white — a shape to be tinted at draw time."""
    alpha = im.split()[3]
    white = Image.new("L", im.size, 255)
    return Image.merge("RGBA", (white, white, white, alpha))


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


def ios_icon(mark: Image.Image, size: int) -> Image.Image:
    """The mark on the light ground, flattened to RGB.

    Returned without an alpha channel on purpose: App Store Connect rejects
    an icon that has one, even where every pixel is opaque.
    """
    bg = Image.new("RGBA", (size, size), IOS_BG + (255,))
    bg.alpha_composite(square_canvas(mark, size, IOS_CONTENT_FRAC))
    return bg.convert("RGB")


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

    MARK_ASSET.parent.mkdir(parents=True, exist_ok=True)
    square_canvas(mark, 768, content_frac=0.92).save(MARK_ASSET)
    print(f"mark master: {MARK_ASSET}")

    silhouette(square_canvas(mark, 512, content_frac=0.92)).save(MARK_MONO_ASSET)
    print(f"mark silhouette: {MARK_MONO_ASSET}")

    lockup = trim(key_to_alpha(source.crop(LOCKUP_CROP)), padding_frac=0.02)
    scale = 1024 / lockup.width
    lockup.resize(
        (1024, max(1, round(lockup.height * scale))), Image.LANCZOS
    ).save(LOCKUP_ASSET)
    print(f"lockup: {LOCKUP_ASSET}")

    for filename, size in IOS_ICONS.items():
        ios_icon(mark, size).save(IOS_ICONSET / filename)
    print(f"ios icons: {len(IOS_ICONS)} files -> {IOS_ICONSET}")



if __name__ == "__main__":
    main()
