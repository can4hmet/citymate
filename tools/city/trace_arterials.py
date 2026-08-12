"""Traces the arterial centrelines out of the onboarding plan artwork.

The transit lines have to sit *on* the plan's yellow roads, and eyeballing
coordinates off a 612px image does not get there: the first attempt put
four lines across a map they had no relationship to. The roads are a
distinct colour, so they can be found rather than guessed.

Two steps:

1. **Mask.** The arterials are a saturated golden tan and nothing else in
   the artwork is; `r - b > 55 and r > 195 and g > 175` isolates them
   cleanly, buildings and parks included and excluded correctly.

2. **Ridge-follow.** From a seed, step forward, then look perpendicular for
   the run of road pixels around the new point and re-centre on its middle.
   Direction is carried and smoothed, so the trace goes round bends instead
   of cutting across them, which is the whole reason the lines have to be
   traced rather than drawn: a road that curves and a line that does not
   are visibly two different things.

Emits Dart-ready normalised coordinates.

Run:  python tools/city/trace_arterials.py
"""

import math
import pathlib
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
PLAN = ROOT / 'app/assets/city/plan.jpg'

STEP = 4.0        # px per step along the road
SEARCH = 13       # px to look either side when re-centring
SMOOTH = 0.72     # how much of the old direction to keep


def load_mask():
    im = Image.open(PLAN).convert('RGB')
    w, h = im.size
    px = im.load()
    mask = bytearray(w * h)
    for y in range(h):
        row = y * w
        for x in range(w):
            r, g, b = px[x, y]
            if r - b > 55 and r > 195 and g > 175:
                mask[row + x] = 1
    return mask, w, h


def at(mask, w, h, x, y):
    xi, yi = int(round(x)), int(round(y))
    if xi < 0 or yi < 0 or xi >= w or yi >= h:
        return 0
    return mask[yi * w + xi]


def recentre(mask, w, h, x, y, nx, ny):
    """Centre of the road run through (x, y), measured perpendicular."""
    if not at(mask, w, h, x, y):
        # Snap onto the nearest road pixel along the perpendicular.
        best = None
        for d in range(1, SEARCH + 1):
            for sign in (1, -1):
                px_, py = x + nx * d * sign, y + ny * d * sign
                if at(mask, w, h, px_, py):
                    best = (px_, py)
                    break
            if best:
                break
        if not best:
            return None
        x, y = best
    forward = 0
    while forward < SEARCH and at(mask, w, h, x + nx * (forward + 1),
                                  y + ny * (forward + 1)):
        forward += 1
    back = 0
    while back < SEARCH and at(mask, w, h, x - nx * (back + 1),
                               y - ny * (back + 1)):
        back += 1
    shift = (forward - back) / 2
    return x + nx * shift, y + ny * shift


def follow(mask, w, h, seed, direction, limit=400):
    """Walks one way along a road from a seed."""
    x, y = seed
    dx, dy = direction
    length = math.hypot(dx, dy)
    dx, dy = dx / length, dy / length
    out = []
    for _ in range(limit):
        nx, ny = -dy, dx
        centred = recentre(mask, w, h, x, y, nx, ny)
        if centred is None:
            break
        cx, cy = centred
        if out:
            # A jump means the follower has crossed onto another road at a
            # junction; stop rather than take the turn.
            if math.hypot(cx - out[-1][0], cy - out[-1][1]) > STEP * 2.4:
                break
        out.append((cx, cy))
        if not (-4 <= cx <= w + 4 and -4 <= cy <= h + 4):
            break
        # Look ahead a little and re-aim, so bends are followed.
        best = None
        for turn in (-0.30, -0.15, 0.0, 0.15, 0.30):
            tx = dx * math.cos(turn) - dy * math.sin(turn)
            ty = dx * math.sin(turn) + dy * math.cos(turn)
            score = sum(
                at(mask, w, h, cx + tx * STEP * k, cy + ty * STEP * k)
                for k in (1, 2, 3)
            )
            if best is None or score > best[0]:
                best = (score, tx, ty)
        if best[0] == 0:
            break
        _, tx, ty = best
        dx = dx * SMOOTH + tx * (1 - SMOOTH)
        dy = dy * SMOOTH + ty * (1 - SMOOTH)
        length = math.hypot(dx, dy) or 1
        dx, dy = dx / length, dy / length
        x, y = cx + dx * STEP, cy + dy * STEP
    return out


def trace(mask, w, h, seed, direction):
    """Both ways from a seed, joined into one polyline."""
    ahead = follow(mask, w, h, seed, direction)
    back = follow(mask, w, h, seed, (-direction[0], -direction[1]))
    return list(reversed(back)) + ahead[1:]


def simplify(points, tolerance=1.4):
    """Ramer-Douglas-Peucker, so the emitted Dart is readable."""
    if len(points) < 3:
        return points
    ax, ay = points[0]
    bx, by = points[-1]
    dx, dy = bx - ax, by - ay
    length = math.hypot(dx, dy) or 1
    worst, index = 0.0, 0
    for i in range(1, len(points) - 1):
        px_, py = points[i]
        d = abs(dy * px_ - dx * py + bx * ay - by * ax) / length
        if d > worst:
            worst, index = d, i
    if worst <= tolerance:
        return [points[0], points[-1]]
    return (simplify(points[: index + 1], tolerance)[:-1]
            + simplify(points[index:], tolerance))


def orientation(mask, w, h, x, y, reach=8):
    """The direction the road at (x, y) runs in.

    Scans a half-turn and keeps the angle whose ray stays on road longest.
    Half a turn is enough: a road has no direction, only an axis.
    """
    best = None
    for i in range(18):
        a = math.pi * i / 18
        dx, dy = math.cos(a), math.sin(a)
        score = 0
        for k in range(1, reach + 1):
            if at(mask, w, h, x + dx * k * 3, y + dy * k * 3):
                score += 1
            else:
                break
            if at(mask, w, h, x - dx * k * 3, y - dy * k * 3):
                score += 1
            else:
                break
        if best is None or score > best[0]:
            best = (score, dx, dy)
    return best[1], best[2]


def length_of(points):
    return sum(
        math.hypot(points[i + 1][0] - points[i][0],
                   points[i + 1][1] - points[i][1])
        for i in range(len(points) - 1)
    )


# How close two roads may run before they count as the same corridor, and
# how much of a line may be shared before it is rejected.
SHARE_TOLERANCE = 30
SHARE_LIMIT = 0.16

# Shortest trace that may be used as a transit line, as a fraction of
# the plan's width.
MIN_LENGTH = 0.62


def overlaps(a, b):
    """True when `a` shares a meaningful run with `b`.

    **Strict on purpose.** The first version allowed two traces to share up
    to 55% of their length before rejecting one, at a 16px tolerance. Real
    transit lines do share corridors, but on a picture the size of a phone
    screen the result was a yellow line and an orange line running down the
    same road as one thick two-tone stripe, which reads as a rendering
    fault rather than as a shared corridor. Nothing shares more than a
    junction now.
    """
    near = 0
    for px_, py in a:
        if any(math.hypot(px_ - qx, py - qy) < SHARE_TOLERANCE
               for qx, qy in b):
            near += 1
    return near > len(a) * SHARE_LIMIT


def centroid(path):
    return (sum(p[0] for p in path) / len(path),
            sum(p[1] for p in path) / len(path))


def discover(mask, w, h, wanted=4):
    """Finds long arterials that between them cover the whole plan.

    **Length alone is the wrong criterion.** Picking the four longest
    distinct roads put all four across the lower half of the map, because
    that is where this plan's longest roads happen to run, and the result
    was a city with a transit system in one corner of it.

    So the pick is greedy on length *and* spread: after the first, each
    road is scored by its length multiplied by how far its centre is from
    the roads already chosen. A slightly shorter road on the other side of
    the map beats a longer one running alongside something already taken.
    """
    found = []
    for y in range(6, h, 11):
        for x in range(6, w, 11):
            if not at(mask, w, h, x, y):
                continue
            if any(
                any(math.hypot(x - qx, y - qy) < 9 for qx, qy in path)
                for path in found
            ):
                continue
            dx, dy = orientation(mask, w, h, x, y)
            path = trace(mask, w, h, (x, y), (dx, dy))
            if len(path) < 12:
                continue
            found.append(path)
    found.sort(key=length_of, reverse=True)

    kept = []
    while found and len(kept) < wanted:
        best, best_score = None, -1
        for path in found:
            if any(overlaps(path, other) or overlaps(other, path)
                   for other in kept):
                continue
            length = length_of(path)
            # A stub is not a transit line. Pushing hard for spread turned
            # up short hooks in empty corners of the map and drew them as
            # routes; below a screen's width a trace is a fragment.
            if length < w * MIN_LENGTH:
                continue
            score = length
            if kept:
                cx, cy = centroid(path)
                nearest = min(
                    math.hypot(cx - ox, cy - oy)
                    for ox, oy in (centroid(k) for k in kept)
                )
                # The exponent decides how much spread is worth buying with
                # length. Below 1 it tips back toward the longer road, which
                # is what stops the pick chasing distance into the corners.
                score *= (nearest / (w * 0.18)) ** 0.6
            if score > best_score:
                best, best_score = path, score
        if best is None:
            break
        kept.append(best)
        found = [p for p in found if p is not best]
    return kept


MODES = ['metro', 'tram', 'bus', 'minibus']

CATEGORIES = ['pharmacy', 'cafe', 'restaurant', 'market', 'hospital',
              'barber']

# Where a pin may sit. Outside this window it lands in the blurred sides
# or the faded top and bottom, where a half-visible pin reads as a
# rendering fault rather than as depth.
PIN_WINDOW = (0.12, 0.13, 0.88, 0.73)

# The window is divided into this many cells and each takes one pin.
PIN_COLUMNS = 2
PIN_ROWS = 3


def pick_pins(paths, w, h, wanted):
    """One pin per cell of a grid over the visible plan.

    Picking by distance alone put all six along whichever roads happened
    to be nearest each other, and six businesses in one part of town is
    not a picture of a city. A cell grid guarantees the spread: each cell
    takes the road point closest to its centre, so every pin is still on a
    street and no two are ever in the same neighbourhood.
    """
    x0, y0, x1, y1 = PIN_WINDOW
    points = []
    for index, path in enumerate(paths):
        for px_, py in path:
            u, v = px_ / w, py / h
            if x0 <= u <= x1 and y0 <= v <= y1:
                points.append((index, u, v))
    if not points:
        return []

    chosen = []
    for row in range(PIN_ROWS):
        for column in range(PIN_COLUMNS):
            if len(chosen) >= wanted:
                break
            cu = x0 + (x1 - x0) * (column + 0.5) / PIN_COLUMNS
            cv = y0 + (y1 - y0) * (row + 0.5) / PIN_ROWS
            free = [
                p for p in points
                if all(math.hypot(p[1] - q[1], p[2] - q[2]) > 0.13
                       for q in chosen)
            ]
            if not free:
                continue
            chosen.append(
                min(free, key=lambda p: math.hypot(p[1] - cu, p[2] - cv))
            )
    return chosen[:wanted]


def main():
    mask, w, h = load_mask()
    paths = discover(mask, w, h, len(MODES))

    print("  /// The plan's arterials, traced from the artwork by")
    print('  /// `tools/city/trace_arterials.py`. Geometry only: the plan')
    print('  /// itself is a bitmap, and these exist so a transit line can')
    print('  /// be laid on a road that is actually there.')
    print('  static const arterials = <List<Offset>>[')
    for mode, path in zip(MODES, paths):
        pts = simplify(path)
        print(f'    // {mode}: {len(pts)} points, '
              f'{length_of(path) / w:.2f} screens')
        print('    [')
        for x, y in pts:
            print(f'      Offset({x / w:.4f}, {y / h:.4f}),')
        print('    ],')
    print('  ];')
    print()
    print('  static const pins = <CityPin>[')
    for category, (_, u, v) in zip(
        CATEGORIES, pick_pins(paths, w, h, len(CATEGORIES))
    ):
        print(f'    CityPin(BusinessCategory.{category}, '
              f'Offset({u:.4f}, {v:.4f})),')
    print('  ];')


if __name__ == '__main__':
    main()
