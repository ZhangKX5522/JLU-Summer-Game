"""Two local street changes, west-positive X and south-positive Y in metres.

Both Kuang and Wang have the same -100° axes. Measure the narrow passage
along the west face of Wang and intersect the existing streets exactly.
See references/roads26.md for the field of view and estimates.
"""
from math import cos, radians, sin

COURT_ROAD = '匡亚明楼东侧通路'
LAKE_STUB = '明志路西口北段'
WANG = (-702.51, 1172.05)
KUANG = (-570.56, 1151.03)
ANGLE = radians(-100)
C, S = cos(ANGLE), sin(ANGLE)
AXIS, WIDTH = 44.5, 6.6
GATE = (155., 564.)
SPHERES = (151.5, 154.5, 157.5, 160.5, 163.5, 166.5)


def local(p):
    dx, dy = p[0] - WANG[0], p[1] - WANG[1]
    return dx*C + dy*S, dy*C - dx*S


def world(u, v):
    return WANG[0] + C*u - S*v, WANG[1] + S*u + C*v


def intersection(points):
    (a, b), (c, d) = map(local, points[:2])
    t = (AXIS - b)/(d - b)
    assert 0. < t < 1.
    return world(a + t*(c - a), AXIS)


def amend(roads):
    result = list(roads)
    # Retain slot 7 so downstream offsets on other roads stay unchanged.
    # Mingzhi meets this approach, then the pedestrian plaza takes over.
    assert roads[7][0] == '湖畔西路' and tuple(roads[6][2][0]) == GATE
    result[7] = (LAKE_STUB, roads[7][1], [roads[5][2][1], GATE])
    result.append((COURT_ROAD, WIDTH, [intersection(roads[i][2]) for i in (29, 31)]))
    return result


def elbow(routes, curves, walk_widths):
    """Join the *outside* limits of Mingzhi and its narrower north leg.

    Independent square ends leave a conspicuous notch in the turn. Extend
    just the end quads to the intersection of the two offset lines. Keep the
    centreline stations, crosswalk and lamp spacing on Mingzhi untouched.
    """
    import numpy as np
    (a, na, _), (b, nb, _) = curves[6:8]
    assert tuple(a[0]) == tuple(b[-1]) == GATE
    # Intersection of offset lines n·(x-c)=-width for each approach.
    normals = np.array([na[0], nb[-1]])
    widths = np.array([routes[i][1]/2 for i in (6, 7)])
    outer = np.linalg.solve(normals, -widths)
    walk = np.linalg.solve(normals, -widths - walk_widths[6:8])
    return {6: (0, a[0]+outer, a[0]+walk), 7: (-1, b[-1]+outer, b[-1]+walk)}


def mouths():
    """Unobstructed entries, including the low apron below the Wang steps."""
    k, _ = local(KUANG)
    for a, b, c, d in ((-10.5, 10.5, 37., AXIS), (k-53., k+53., AXIS, 50.)):
        yield [world(a,c), world(b,c), world(b,d), world(a,d)]


def finish():
    import bpy
    import random
    from core import Batch, asphalt, line, mat, paving, sidewalk, plinth
    # core.Batch.ball consumes the shared RNG even for smooth spheres.
    # Preserve subsequent batches outside the two upgraded streets.
    state = random.getstate()
    random.seed(260248)
    # The exporter normally replaces generic greenery with instanced trees.
    # Retain the actual clipped hedges and memorial bed in this specific court.
    materials = bpy.data.objects['匡亚明楼'].data.materials
    for i, source in enumerate(materials):
        if source.name.startswith('绿篱'):
            leaf = source.copy()
            leaf.name = '嫩叶 · 匡亚明楼前庭 ' + str(i)
            materials[i] = leaf
    hedge = mat('嫩叶 · 匡亚明楼停车带', '29431d', .89, noise='627d36', scale=8, bump=.05)
    tip = mat('嫩叶 · 匡亚明楼绿篱梢', '435f25', .92, noise='87a242', scale=10, bump=.05)

    # Join the open court and each row of parking stalls to the new street.
    # The slab depths and stripe pitch continue the Kuang mesh in southeast.py.
    b = Batch('匡王通路 · 停车场接驳').at(*KUANG, 0., ANGLE)
    reach = local(KUANG)[1] - AXIS - WIDTH/2
    def slab(u0, u1, v0, v1, h, material):
        b.flat((u0+u1)/2, -(v0+v1)/2, h, u1-u0, v1-v0, material)

    slab(-11.45, 11.45, 64.22, reach, .096, asphalt)
    for side in (-1, 1):
        u = side*32.25
        slab(u-20.8, u+20.8, 63.1, reach, .109, sidewalk)
        # A low stone return runs down to the turf at either end of the court.
        b.box(side*52.90, -(63.1+reach)/2, .060, .30, reach-63.1, .156, paving)
        # Continue the existing 15.66 m beds, preserving the clear drive
        # between them. These two low shrubs are raised above a stone sill.
        x = side*11.56
        b.box(x, -73., .161, 1.18, 15.84, .172, plinth)
        # A trimmed flat crown with small broken leafy edges. Use the same
        # height and pigment as the existing hedges beyond the next lamp.
        b.box(x, -73., .522, 1.02, 15.66, .552, hedge)
        for j in range(105):
            v = -65.27-j*.148
            for edge in (-1,1):
                u0 = x + edge*.45
                u1 = u0 + edge*random.uniform(.08,.147)
                h = .80+random.uniform(.009,.051)
                b.face([(u0,v-.10,.765),(u1,v-.057,.747),
                        (u1,v+.037,h-.057),(u0,v+.106,h)],hedge)
                b.face([(u0,v+.10,h),(u0,v-.057,.777),
                        (x+edge*.317,v-.093,.774),(x+edge*.329,v,h-.018)],
                       tip if random.random()<.34 else hedge)
        for sign in (-1, 1):
            for i in range(21, 29):
                v = 10.22 + i*2.57
                for offset in (16.9, 3.75):
                    b.flat(u+sign*offset, -v, .128, 5.09, .083, line)
            for offset in (6.25, 14.35):
                x = u+sign*offset
                slab(x-.044, x+.044, 61.625, 82.18, .132, line)
    b.finish()

    # The line of low stone balls on the plaza marks the change from the
    # street to the tree-lined walk. Keep generous gaps for cycling.
    b = Batch('明志路 · 体育馆前石墩')
    granite = mat('灰石 · 芝麻灰挡车球', '888682', .74, noise='b0aeaa', scale=13, bump=.004)
    for x in SPHERES:
        y = 571.5 - (x-159.)*.033
        b.tube((x,y,.02), (x,y,.154), .194, granite, 16, .178)
        b.ball(x,y,.391,.302,.302,.302,granite,16,8)
        # Interior core supplies a vertical contact surface for capsule tests.
        b.tube((x,y,.215), (x,y,.567), .238, granite, 12)
    b.finish()
    random.setstate(state)
