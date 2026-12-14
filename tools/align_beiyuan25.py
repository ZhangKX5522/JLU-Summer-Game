"""Two paved west-facing forecourts on Dingxin East Road.

See references/beiyuan25.md. Build the stone as a single tessellated surface,
before walk17 cuts the road footprint. No layers of coplanar paint, and no
long straight faces bridging the changing crossfall near dorm 3.
"""
from math import ceil

from core import Batch, mat, steel, warm


def divisions(lo, hi, ticks):
    points = [lo, *sorted(t for t in ticks if lo < t < hi), hi]
    for a, b in zip(points, points[1:]):
        count = ceil((b - a) / 2.6)
        for i in range(count):
            yield a + (b - a) * i / count, a + (b - a) * (i + 1) / count


def court_point(x, y, u, v):
    # Fold a short strip of the paving grid into the two diagonal paths.
    # Shared vertices follow the same warp. Fade to zero before the central
    # pattern and outer edges, preserving the exact boundary at both roads.
    offset = max(-9., min(9., u)) * .68
    weight = max(0., min(1., (abs(v) - 22.) / 18., (58. - abs(v)) / 12.))
    return x + u, y + v - (offset if v > 0 else -offset) * weight, .059


def apply(root):
    stone = mat('火烧花岗岩 · 北苑浅灰板', 'a6a5a1', .79, noise='c3c3bf', scale=6, bump=.005)
    band = mat('火烧花岗岩 · 北苑青灰板', '676c72', .78, noise='82868c', scale=6, bump=.005)
    pale = mat('火烧花岗岩 · 北苑收边', 'c7c6bf', .79, noise='d5d3cb', scale=6, bump=.005)
    inlay = mat('火烧花岗岩 · 北苑嵌草格', '5a693a', .9, noise='829351', scale=2, bump=.012)

    # Door centres from align_dorm18.north. The western ends of the two
    # courts differ in width because both streets bow between the buildings.
    for label, x, y, east, west, north, south in (
        ('四', -161., 94.66, -201.5, -142., 22., 162.),
        ('三', -160., 369.08, -195.5, -139., 301., 434.),
    ):
        b = Batch('北苑' + label + '舍 · 鼎新东路石材前庭')
        # Paired stone bands turn towards the door. In the centre the
        # paving frames four slim green inlays, as in panoramas 303 and 263.
        xs = [x + s * d for s in (-1, 1) for d in (7.3, 7.68, 9., 9.35, 12., 12.26)]
        ys = [y + s * d for s in (-1, 1)
              for d in (.32, 2.38, 2.72, 4.77, 5.16, 5.46, 13.3, 13.68, 19., 19.33, 41.5, 41.77, 44.23, 44.5)]
        columns = list(divisions(east, west, xs))
        for bottom, top in divisions(north, south, ys):
            v = abs((bottom + top) / 2 - y)
            for left, right in columns:
                u = (left + right) / 2 - x
                a = abs(u)
                if 41.5 < v < 44.5 and a < 9.35:
                    surface = pale if 41.77 < v < 44.23 else band
                elif a < 7.3 and (.32 < v < 2.38 or 2.72 < v < 4.77):
                    surface = inlay
                elif a < 7.68 and v < 5.16:
                    surface = pale
                elif (5.16 < v < 5.46 or 13.3 < v < 13.68 or
                      (a < 9. and 5.46 < v < 13.3) or
                      (9. < a < 9.35 and v > 13.3)):
                    surface = band
                elif 19. < v < 19.33 or 12. < a < 12.26:
                    surface = pale
                else:
                    surface = stone
                # The original entrance stones are at 0.071 and 0.077.
                corners = ((left, bottom), (right, bottom), (right, top), (left, top))
                b.face([court_point(x, y, px - x, py - y) for px, py in corners], surface)

        # Slender square light columns on the two sides of the inlay.
        # Keep the through path clear between each pair.
        for sx in (-1, 1):
            for sy in (-1, 1):
                px, py = x + sx * 7.54, y + sy * 4.86
                b.box(px, py, 1.92, .36, .36, 3.82, steel)
                for side in (-1, 1):
                    b.box(px + side * .181, py, 3.15, .012, .071, 1.02, warm)
        b.finish()
