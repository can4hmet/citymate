"""Generates the onboarding city as Dart const data.

Traced from a supplied reference plan: a river entering at the top,
bending east into a broad pool and running south to the bottom edge; three
roundabouts on the arterial network; a web of arterials meeting at angles
rather than crossing squarely; parks and ponds in the gaps.

**Local streets are grown out of the arterials, not laid over them.** The
version before this generated each district as a disc of parallel lines
with its own angle, which fixed the "everything is parallel" problem and
introduced a worse one: those streets had no relationship to the main
roads. They crossed them, ignored them, and overlapped each other, so the
plan read as two unrelated drawings on the same page.

Real local streets are not independent of arterials. They hang off them:
cross-streets leave a main road at roughly a right angle and run until
something stops them, and back-streets run parallel to it a block or two
away, joining those cross-streets. So that is how they are generated here
— every local street is derived from a point on an arterial and inherits
that arterial's direction. Where two arterials meet at an angle, their
street ladders meet at that angle, which is where the variety comes from.
It is not imposed; it falls out of the skeleton.

**Streets stop at the river; arterials bridge it.** A local street that
runs into water is cut at the bank. Only the traced arterials cross, which
is what makes the river read as a river rather than as a blue line drawn
on top of the city.

Deterministic: fixed seed, so the same city comes out every run and the
committed Dart is reproducible.

Run:  python tools/city/generate_streets.py
"""

import math
import random

SEED = 20260811

ROUNDABOUTS = [
    ((0.556, 0.523), 0.028),
    ((0.777, 0.583), 0.022),
    ((0.706, 0.843), 0.024),
]

# How close a local street may come to the river centreline before it is
# cut. Slightly wider than the drawn river, so streets stop on the bank.
RIVER_CLEARANCE = 0.030


def drift(seed, amp):
    """Smooth low-frequency wander: two sines at unrelated periods."""
    rng = random.Random(seed)
    a1, p1 = rng.uniform(0.55, 1.0), rng.uniform(0, math.tau)
    a2, p2 = rng.uniform(0.2, 0.45), rng.uniform(0, math.tau)
    f1, f2 = rng.uniform(0.6, 1.2), rng.uniform(1.9, 3.2)
    return lambda t: amp * (a1 * math.sin(t * f1 * math.tau + p1)
                            + a2 * math.sin(t * f2 * math.tau + p2))


def resample(points, n):
    """Even samples along a polyline, with the local tangent at each."""
    out = []
    for i in range(n):
        t = i / (n - 1)
        pos = t * (len(points) - 1)
        k = min(int(pos), len(points) - 2)
        local = pos - k
        x0, y0 = points[k]
        x1, y1 = points[k + 1]
        dx, dy = x1 - x0, y1 - y0
        length = math.hypot(dx, dy) or 1
        out.append((x0 + dx * local, y0 + dy * local, dx / length,
                    dy / length))
    return out


def wobble(points, seed, amp=0.007, n=None):
    """Resamples a traced polyline and adds a small perpendicular wander.

    Tracing by eye produces points that are right about where a road goes
    and too clean about how it gets there.
    """
    n = n or max(len(points) * 2, 9)
    f = drift(seed, amp)
    return [(x - dy * f(i / (n - 1)), y + dx * f(i / (n - 1)))
            for i, (x, y, dx, dy) in enumerate(resample(points, n))]


def point_segment_distance(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    wx, wy = px - ax, py - ay
    denom = vx * vx + vy * vy
    t = 0.0 if denom == 0 else max(0.0, min(1.0, (wx * vx + wy * vy) / denom))
    return math.hypot(px - (ax + vx * t), py - (ay + vy * t))


def distance_to(poly, px, py):
    return min(
        point_segment_distance(px, py, poly[i][0], poly[i][1],
                               poly[i + 1][0], poly[i + 1][1])
        for i in range(len(poly) - 1)
    )


def ray(origin, direction, length, seed, water, amp=0.010, n=6):
    """Walks out from a point until it runs out of length or hits water."""
    ox, oy = origin
    dx, dy = direction
    nx, ny = -dy, dx
    f = drift(seed, amp)
    pts = []
    for i in range(n):
        t = i / (n - 1)
        d = length * t
        off = f(t) * t
        x = ox + dx * d + nx * off
        y = oy + dy * d + ny * off
        if water and distance_to(water, x, y) < RIVER_CLEARANCE:
            break
        pts.append((x, y))
    return pts if len(pts) >= 2 else None


def fmt(points, indent=8):
    pad = ' ' * indent
    return '\n'.join(f'{pad}Offset({x:.4f}, {y:.4f}),' for x, y in points)


def road(rank, points, comment=None):
    head = f'    // {comment}\n' if comment else ''
    return (f'{head}    CityRoad(\n'
            f'      rank: RoadRank.{rank},\n'
            f'      points: [\n{fmt(points)}\n'
            f'      ],\n'
            f'    ),')


# ── Arterials, traced from the reference ──────────────────────────────────
#
# Indices 0-3 cross the whole plan and carry the transit lines; `routes` in
# the Dart names them by number, so re-ordering means re-checking that.
ARTERIALS = [
    ('boulevard', [(-0.04, 0.300), (0.14, 0.288), (0.30, 0.268),
                   (0.46, 0.243), (0.62, 0.224), (0.79, 0.238),
                   (1.04, 0.222)]),
    ('boulevard', [(0.163, -0.04), (0.172, 0.16), (0.196, 0.36),
                   (0.190, 0.55), (0.205, 0.74), (0.198, 1.04)]),
    ('boulevard', [(0.862, -0.04), (0.872, 0.22), (0.884, 0.44),
                   (0.868, 0.66), (0.880, 0.86), (0.874, 1.04)]),
    ('boulevard', [(-0.04, 0.735), (0.14, 0.660), (0.30, 0.598),
                   (0.44, 0.552), (0.556, 0.523), (0.66, 0.492),
                   (0.78, 0.442), (0.90, 0.368), (1.04, 0.300)]),
    ('avenue', [(0.286, -0.04), (0.312, 0.115), (0.352, 0.238),
                (0.408, 0.352), (0.474, 0.452), (0.556, 0.523)]),
    ('avenue', [(0.556, 0.523), (0.652, 0.548), (0.777, 0.583),
                (0.880, 0.598), (1.04, 0.612)]),
    ('avenue', [(0.777, 0.583), (0.756, 0.680), (0.728, 0.772),
                (0.706, 0.843), (0.700, 0.930), (0.694, 1.04)]),
    ('avenue', [(0.706, 0.843), (0.560, 0.828), (0.410, 0.844),
                (0.262, 0.866), (0.100, 0.858), (-0.04, 0.870)]),
    ('avenue', [(0.055, 0.432), (0.146, 0.468), (0.238, 0.520),
                (0.300, 0.606), (0.318, 0.708), (0.286, 0.812)]),
    ('avenue', [(0.620, 0.224), (0.686, 0.322), (0.732, 0.428),
                (0.777, 0.583)]),
    ('avenue', [(-0.04, 0.086), (0.16, 0.072), (0.36, 0.058),
                (0.56, 0.070), (0.78, 0.052), (1.04, 0.066)]),
    ('avenue', [(0.884, 0.440), (0.940, 0.520), (0.964, 0.620),
                (0.946, 0.730), (0.900, 0.820)]),
]

RIVER = [(0.508, -0.05), (0.532, 0.062), (0.514, 0.146), (0.542, 0.222),
         (0.566, 0.286), (0.604, 0.336), (0.664, 0.378), (0.732, 0.404),
         (0.784, 0.418), (0.756, 0.462), (0.694, 0.494), (0.660, 0.544),
         (0.648, 0.610), (0.662, 0.672), (0.644, 0.734), (0.658, 0.800),
         (0.642, 0.866), (0.660, 0.936), (0.650, 1.05)]

PONDS = [
    [(0.452, 0.612), (0.492, 0.596), (0.516, 0.616), (0.500, 0.646),
     (0.462, 0.648)],
    [(0.038, 0.028), (0.086, 0.016), (0.110, 0.048), (0.082, 0.078),
     (0.040, 0.066)],
    [(0.020, 0.906), (0.076, 0.896), (0.098, 0.936), (0.062, 0.972),
     (0.018, 0.958)],
]

PARKS = [
    [(0.030, 0.470), (0.108, 0.454), (0.140, 0.512), (0.096, 0.566),
     (0.030, 0.552)],
    [(0.352, 0.598), (0.436, 0.580), (0.470, 0.634), (0.418, 0.686),
     (0.348, 0.664)],
    [(0.618, 0.062), (0.700, 0.048), (0.734, 0.104), (0.686, 0.152),
     (0.616, 0.130)],
    [(0.836, 0.660), (0.918, 0.648), (0.948, 0.706), (0.898, 0.756),
     (0.834, 0.732)],
    [(0.186, 0.892), (0.268, 0.878), (0.300, 0.930), (0.252, 0.978),
     (0.184, 0.958)],
    [(0.472, 0.286), (0.530, 0.276), (0.552, 0.318), (0.514, 0.352),
     (0.470, 0.338)],
]

# Per-arterial street grain: how far apart the cross-streets are, how far
# they run, and how many back-streets run alongside. Varying this per road
# is what gives each part of the city its own texture without any of it
# losing its connection to the road it belongs to.
GRAIN = [
    (0.075, 0.115, 2),
    (0.068, 0.125, 2),
    (0.072, 0.110, 2),
    (0.080, 0.105, 2),
    (0.064, 0.095, 1),
    (0.070, 0.100, 1),
    (0.066, 0.090, 1),
    (0.074, 0.100, 2),
    (0.062, 0.085, 1),
    (0.068, 0.088, 1),
    (0.078, 0.098, 2),
    (0.060, 0.080, 1),
]


def local_streets(rng):
    """Cross-streets and back-streets hanging off every arterial."""
    out = []
    for index, (_, spine) in enumerate(ARTERIALS):
        gap, reach, backs = GRAIN[index]
        samples = resample(spine, max(int(1.4 / gap), 8))
        for i, (x, y, dx, dy) in enumerate(samples):
            if i in (0, len(samples) - 1):
                continue
            seed = index * 1000 + i
            # Cross-streets, one or both sides, never all of them.
            for side in (1, -1):
                if rng.random() < 0.18:
                    continue
                length = reach * rng.uniform(0.55, 1.25)
                pts = ray((x, y), (-dy * side, dx * side), length,
                          seed + (0 if side > 0 else 500), RIVER)
                if pts:
                    out.append(pts)
            # Back-streets: short runs parallel to the arterial, a block
            # off it, joining the cross-streets that were just drawn.
            for b in range(1, backs + 1):
                if rng.random() < 0.42:
                    continue
                side = 1 if rng.random() < 0.5 else -1
                offset = reach * (0.34 * b) * side
                start = (x - dy * offset, y + dx * offset)
                pts = ray(start, (dx, dy), gap * rng.uniform(1.1, 2.2),
                          seed + 900 + b, RIVER)
                if pts:
                    out.append(pts)
    return out


def main():
    rng = random.Random(SEED)
    out = []
    for i, (rank, pts) in enumerate(ARTERIALS):
        comment = ('Arterials, traced from the reference. 0-3 cross the '
                   'whole plan and carry the transit lines.') if i == 0 else None
        out.append(road(rank, wobble(pts, 100 + i), comment))
    for j, pts in enumerate(local_streets(rng)):
        out.append(road('street', pts,
                        'Local streets, each grown out of the arterial it '
                        'belongs to and cut where it meets water.'
                        if j == 0 else None))

    print('  static const roads = <CityRoad>[')
    print('\n'.join(out))
    print('  ];')
    print()
    print('  static const rivers = <List<Offset>>[')
    print('    [')
    print(fmt(wobble(RIVER, 7, amp=0.006, n=34), indent=6))
    print('    ],')
    print('  ];')
    print()
    print('  static const lakes = <List<Offset>>[')
    for pond in PONDS:
        print('    [')
        print(fmt(pond, indent=6))
        print('    ],')
    print('  ];')
    print()
    print('  static const parks = <List<Offset>>[')
    for poly in PARKS:
        print('    [')
        print(fmt(poly, indent=6))
        print('    ],')
    print('  ];')
    print()
    print('  static const roundabouts = <CityRoundabout>[')
    for (cx, cy), r in ROUNDABOUTS:
        print(f'    CityRoundabout(Offset({cx}, {cy}), {r}),')
    print('  ];')


if __name__ == '__main__':
    main()
