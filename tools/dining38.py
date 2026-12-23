"""Dining hall exterior details for align_dining. Coordinates follow the
campus survey (+X west, +Y south). See references/dining38.md for sources.
"""
from math import pi
from random import Random

from core import (Batch, asphalt, bark, glass, glass2, line,
                  mat, paving, plinth, sidewalk, silver, steel, stone, warm)
from align_beiyuan import parked_car


def pulls(f, pairs, leaf, face, strip=None):
    """Double-leaf doors, two through-fixings per handle, safety decals."""
    chrome = mat('门廊 · 拉丝不锈钢扶手', 'dde2e2', .22, .54)
    for i in range(pairs):
        centre = (2*i+1-pairs)*leaf
        for s in (-1, 1):
            x = centre+s*.145
            f.b.tube(f.p(x, face+.182, 1.048), f.p(x, face+.182, 1.934),
                     .033, chrome, 10)
            for z in (1.16, 1.82):
                f.line(x, face, z, x, face+.174, z, .025, chrome)
                f.line(x, face, z, x, face+.025, z, .054, steel)
            u = centre+s*leaf*.5
            if strip:
                f.sheet(u, face+.014, 1.55, leaf-.117, .115, strip)
            else:
                for z in (1.51, 1.59):
                    f.sheet(u, face+.014, z, leaf-.124, .018, silver)
            for j in range(-4, 5):
                f.sheet(u+j*.086, face+.02, 1.55, .042, .034, chrome)


def west(f, ivory, liner, panes):
    """Jichuyuan. Set the clear two-storey hall behind the white portal."""
    f.box(0, .51, 9.25, 41.2, 1.29, 1.37, ivory)
    f.box(0, 1.16, 8.62, 41.23, .08, .074, silver)
    for k in range(-10, 11):
        f.sheet(k * 1.96, 1.16, 9.29, .018, 1.24, liner)
    for s in (-1, 1):
        for u in (5.95, 12.96, 19.93):
            f.box(s*u, .49, 4.45, .98, 1.16, 8.55, ivory)
            f.box(s*u, .54, .38, 1.02, 1.12, .65, plinth)
            for k in range(1, 7):
                f.sheet(s*u, 1.077, .7+1.11*k, .983, .015, liner)
        for i in range(2):
            u = s*(9.45+6.98*i)
            f.curtain(u, 5.98, .72, 7.84, 5, 4, glass, .18, silver)
            for j in range(5):
                f.sheet(u+(j-2)*1.196, .206, 6.60, 1.125, 3.76,
                        panes[(10 if s > 0 else 0)+5*i+j])
            f.box(u, .227, 4.66, 6.08, .195, .19, steel)
            f.box(u, .113, .56, 6.05, .32, .33, plinth)
    f.curtain(0, 10.94, 4.39, 4.17, 9, 2, glass, .17, silver)
    # A continuous bar joins the separate triangular brackets under the
    # free-standing letters. No signboard or temporary welcoming banner.
    f.box(0, 3.112, 5.07, 8.66, .075, .066, steel)
    for x in (-4.87, 4.87):
        for z in (1.22, 2.39, 3.57):
            f.sheet(x, 3.439, z, .905, .014, liner)


def side_door(f, count, casing):
    """A shallow unsigned entrance with one or two pairs of glass leaves."""
    w = count*1.18
    f.curtain(0, w, .33, 2.96, count, 1, glass2, .19, steel)
    f.box(0, .268, 2.62, w+.06, .08, .091, steel)
    for j in range(count//2):
        x = (2*j+1-count*.5)*1.18
        for s in (-1, 1):
            f.box(x+s*.126, .328, 1.42, .046, .052, .63, silver)
            f.sheet(x+s*.59, .236, 1.62, 1.08, .042, silver)
    f.box(0, .259, .416, w+.05, .072, .156, steel)
    for s in (-1, 1):
        f.box(s*(w*.5+.15), .157, 1.8, .232, .388, 3.15, casing)
        f.line(s*(w*.5+.13), .17, 3.99,
               s*(w*.5+.13), 1.22, 3.45, .024, steel)
    f.box(0, .71, 3.389, w+.84, 1.56, .155, steel)
    f.box(0, 1.48, 3.429, w+.85, .048, .091, silver)
    f.box(0, .92, 3.299, 1.21, .096, .055, warm)
    # Matching tread widths in steps17.Walking.standard.
    f.box(0, .68, .175, w+.92, 1.45, .346, plinth)
    for i in range(3):
        f.box(0, 1.87-.165*i, .087+.105*i, w+.92, 1.1-.33*i, .117, stone)


def north(f, smoke, liner):
    """Honghu. Link the north porch to the footway on its east side."""
    # The generic hedge meshes are replaced by the campus vegetation bake.
    # These shrubs belong to the entrance, including the potted crowns.
    leaf = mat('嫩叶 · 鸿鹄盆栽', '26441e', .78, noise='658237', scale=6, bump=.025)
    tip = mat('嫩叶 · 鸿鹄小叶黄杨', '314d1c', .8, noise='839f44', scale=7, bump=.025)
    rng = Random(283)
    # The pre-existing stone platform ends 2.275 m beyond the north wall.
    # Clip the outer edge against the east walk (approximately X=-479).
    f.b.face([f.p(u, v, .078) for u, v in (
        (-14.62, 2.275), (-12.5, 15.8), (10.84, 15.8), (10.84, 2.275))], paving)
    for s in (-1, 1):
        f.box(s*4.83, 8.56, .083, .19, 13.45, .012, smoke)
        # Potted shrubs flank the recessed glass doors.
        p = s*3.32
        f.b.tube(f.p(p, 2.83, .342), f.p(p, 2.83, .813), .208, steel, 12, .282)
        f.b.tube(f.p(p, 2.83, .776), f.p(p, 2.83, .858), .29, liner, 12)
        f.line(p, 2.83, .82, p, 2.83, 1.65, .043, bark)
        for dx, dy, z in ((-.15, .07, 1.32), (.143, -.095, 1.43), (0, 0, 1.72)):
            f.b.ball(*f.p(p+dx, 2.83+dy, z), .283, .272, .39, leaf)
            for _ in range(8):
                f.b.ball(*f.p(p+dx+rng.uniform(-.19,.19), 2.83+dy+rng.uniform(-.18,.18),
                              z+rng.uniform(-.23,.30)), .15, .135, .185, tip, 6, 4)
        # Clipped hedge around each side of the landing. Stop it short
        # of both the step nosings and the route to the east footway.
        f.box(s*5.52, 3.84, .132, 1.13, 5.84, .17, plinth)
        for j in range(11):
            f.b.ball(*f.p(s*5.52, 1.32+j*.51, .486), .56, .53, .338+.025*(j%3), leaf)
            for dx in (-.28, .04, .31):
                f.b.ball(*f.p(s*5.52+dx, 1.32+j*.51+rng.uniform(-.09,.09),
                              .673+rng.uniform(-.03,.04)), .244, .342, .18, tip, 7, 4)
        f.box(s*2.21, 3.09, 4.544, .76, .167, .067, warm)


def parking():
    """Two rows of bays around a 6.1 m aisle, with a pedestrian opening.

    The grove bake keeps trees on the unpaved islands. Vehicles are copied
    from the same measured source bays used elsewhere in Beiyuan.
    """
    b = Batch('基础园西门 · 林荫步道与停车场')
    curb = mat('基础园 · 预制水泥挡轮石', '797875', .82)
    tint = mat('基础园 · 挡轮石反光黄', 'd5ab51', .64)
    cars = Batch('基础园西门 · 停放车辆')
    rng = Random(3801)
    models = [(41.4, 135.8), (41.4, 139.4), (61.9, 121.4),
              (-41.4, 132.2), (-46.6, 117.8), (-61.9, 125.)]

    def pad(x1, x2, y1, y2, z, material):
        b.flat((x1+x2)*.5, (y1+y2)*.5, z, x2-x1, y2-y1, material)

    # Keep two planted strips, interrupted only at the crossing. The
    # rotated hall and service wing overlap the pavement by a small margin.
    pad(-303.6, -284.6, 216.5, 222.4, .062, paving)
    pad(-284.6, -267.4, 216.5, 220.2, .062, paving)
    pad(-303.6, -297.4, 222.4, 283., .066, sidewalk)
    pad(-294.6, -289.6, 222.4, 283., .063, paving)
    for a, c in ((-297.4, -294.6), (-289.6, -284.6)):
        pad(a, c, 242.1, 251.8, .064, paving)
        for start, end in ((222.4, 242.1), (251.8, 281.6)):
            for x in (a+.08, c-.08):
                b.box(x, (start+end)*.5, .091, .164, end-start, .111, plinth)
            for y in (start+.08, end-.08):
                b.box((a+c)*.5, y, .091, c-a-.31, .156, .111, plinth)

    # Low asphalt opens into both streets under their dropped kerbs.
    pad(-284.6, -267.4, 220.2, 281.6, .035, asphalt)
    pad(-267.4, -265.95, 242.1, 251.8, .035, asphalt)
    # The footway narrows north and south of the opening. Leave the
    # final cut at its back edge and the crossfall to the kerb fitter.
    for begin, end in ((220.2, 242.1), (251.8, 281.6)):
        pad(-267.4, -265.95, begin, end, .064, paving)
    pad(-279.4, -272.6, 281.6, 283.05, .035, asphalt)
    # Align both ends with the clear route between the planted strips
    # and the opposite dropped kerb, not the centre of the parking aisle.
    for j in range(17):
        pad(-284.5+1.03*j, -283.98+1.03*j, 245.7, 248.3, .046, line)
    for x in (-281.65, -270.35):
        s = -1 if x < -276 else 1
        for start, count, occupied in (
            (224., 6, (0, 1, 4) if s == -1 else (1, 3, 5)),
            (253., 8, (0, 3, 4, 7) if s == -1 else (1, 4, 6))):
            for dx in (-2.6, 2.6):
                pad(x+dx-.043, x+dx+.043, start, start+2.8*count, .044, line)
            for j in range(count+1):
                y = start+j*2.8
                pad(x-2.64, x+2.64, y-.043, y+.043, .046, line)
                if j == count:
                    break
                for dy in (-.68, .68):
                    b.box(x+s*1.79, y+1.4+dy, .098, .14, .55, .133, curb)
                    b.flat(x+s*1.79, y+1.4+dy, .167, .132, .194, tint)
                if j in occupied:
                    cars.at(x-s*.084, y+1.4+rng.uniform(-.097, .097), .036,
                            (pi if s > 0 else 0)+rng.uniform(-.013, .013))
                    for part in parked_car(*rng.choice(models)):
                        cars.geom(*part)
    b.finish()
    cars.finish()
