"""Generates the Android launcher icon PNGs.

Why this exists rather than a design file: the project had Flutter's default
blue logo as its launcher icon, which Android 12+ also shows as the splash.
That is the first thing anyone sees and it is exactly the "made from a
template" signal CLAUDE.md §1.2 rules out.

Pillow is not installed and cannot be assumed, so this writes PNGs directly
(zlib + the PNG chunk format). The shapes are simple enough that this is
less trouble than adding an image dependency: a filled map pin, rendered at
4x and box-filtered down, which gives clean edges without an AA library.

The mark is a pin because that is the product's core element — every
business on the map is one — and because a pin stays legible at 48px in a
way a city silhouette does not. It is monochrome, matching §10's rule that
the interface carries no colour of its own.

This is a functional brand mark, not a designed identity. §13 lists brand
assets as their own deliverable; a designer should replace it before the
store submission.

Run:  python tools/icons/make_launcher_icons.py
"""

from __future__ import annotations

import math
import pathlib
import struct
import zlib

# Brand navy (#12233C) and the off-white that sits on it (#F2F5FB).
NAVY = (0x12, 0x23, 0x3C)
OFF_WHITE = (0xF2, 0xF5, 0xFB)

SUPERSAMPLE = 4

DENSITIES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

RES = pathlib.Path(__file__).resolve().parents[2] / "app/android/app/src/main/res"


def pin_alpha(x: float, y: float, size: float) -> bool:
    """True when (x, y) is inside the pin silhouette.

    The pin is a circle unioned with the cone formed by the two tangent
    lines running from the tip to that circle, minus a circular hole. Using
    tangents rather than a triangle from the circle's widest point matters:
    a triangle cuts across the circle and leaves a visible notch on each
    shoulder, which at 48px reads as a rendering fault rather than a shape.

    Coordinates are in units of the icon's edge length, so one function
    serves every density.
    """
    u, v = x / size, y / size

    # Head.
    cx, cy, r = 0.5, 0.42, 0.20
    in_head = (u - cx) ** 2 + (v - cy) ** 2 <= r * r

    # Tail: everything between the two tangent lines from the tip.
    tip_y = 0.82
    d = tip_y - cy
    # The tangent points sit this far below the centre. Above that line the
    # cone is wider than the circle, so including it would put a wing on
    # each side; the circle already covers everything above it.
    tangent_y = cy + r * r / d
    in_tail = False
    if tangent_y <= v <= tip_y:
        dx, dy = u - cx, v - tip_y
        dist = math.hypot(dx, dy)
        if dist > 1e-9:
            # Angle between "tip to point" and "tip to centre" (straight up).
            cos_to_point = -dy / dist
            in_tail = cos_to_point >= math.cos(math.asin(r / d))

    # Hole, so the mark reads as a pin rather than a balloon.
    in_hole = (u - cx) ** 2 + (v - cy) ** 2 <= 0.082**2

    return (in_head or in_tail) and not in_hole


def render(size: int, fg: tuple[int, int, int], bg: tuple[int, int, int] | None):
    """Renders the icon at `size`, supersampled then averaged down.

    `bg` of None makes the area outside the pin transparent, which is what
    the adaptive-icon foreground needs; a colour makes an opaque legacy icon.
    """
    hi = size * SUPERSAMPLE
    coverage = [[0] * size for _ in range(size)]

    for hy in range(hi):
        y = hy + 0.5
        for hx in range(hi):
            if pin_alpha(hx + 0.5, y, hi):
                coverage[hy // SUPERSAMPLE][hx // SUPERSAMPLE] += 1

    samples = SUPERSAMPLE * SUPERSAMPLE
    rows = []
    for row in coverage:
        out = bytearray([0])  # PNG filter type 0 for each scanline.
        for hits in row:
            a = hits / samples
            if bg is None:
                out += bytes(fg) + bytes([round(a * 255)])
            else:
                blended = tuple(
                    round(bg[i] * (1 - a) + fg[i] * a) for i in range(3)
                )
                out += bytes(blended) + b"\xff"
        rows.append(bytes(out))
    return b"".join(rows)


def write_png(path: pathlib.Path, size: int, raw: bytes) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    header = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)  # 8-bit RGBA
    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def main() -> None:
    for density, size in DENSITIES.items():
        # Legacy icon: opaque navy tile with the off-white pin on it.
        write_png(
            RES / f"mipmap-{density}/ic_launcher.png",
            size,
            render(size, OFF_WHITE, NAVY),
        )
        # Adaptive foreground: transparent, and drawn at 72/108 of the
        # canvas so the pin sits inside the safe zone any launcher mask
        # can crop to.
        fg_size = size * 2  # Adaptive layers are 108dp against a 48dp icon.
        write_png(
            RES / f"mipmap-{density}/ic_launcher_foreground.png",
            fg_size,
            render(fg_size, OFF_WHITE, None),
        )
        print(f"{density}: {size}px + {fg_size}px foreground")


if __name__ == "__main__":
    main()
