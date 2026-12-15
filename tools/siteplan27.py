"""Build continuous inlaid surfaces for the west court and the gym garden.

Coordinates in survey metres. See references/sites27.md for orientation.
Run with JLU_PYTHON, using the same Shapely interpreter as paving17.
"""
import json
from pathlib import Path
import sys

import numpy as np
from shapely import STRtree, segmentize, unary_union
from shapely.geometry import LineString, Point, Polygon, box

from paving17 import polygons, triangles


def curve(*points):
    """Uniform Catmull-Rom with shared endpoints, sampled every ~1.3 m."""
    p = np.array([points[0], *points, points[-1]], float)
    knots = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        n = max(3, round(np.linalg.norm(c - b) / 1.3))
        for t in np.arange(n) / n:
            knots.append(b + .5*t*((c-a) + t*((2*a-5*b+4*c-d) + t*(-a+3*b-3*c+d))))
    return LineString([*knots, p[-1]])


def paths(lines=False):
    # The pale upper walk divides at the Qiushi entrance and rejoins at the
    # south of the little island. Keep the tight bend beside the gym apron.
    fork = (-509, 905)
    junction = (-529, 948)
    east = (-550, 920)
    upper = [
        curve((-507, 893), (-506, 899), fork, (-505, 909), (-508, 915),
              (-513, 920), (-512, 929), (-510, 936), (-515, 940),
              (-523, 941), junction, (-534, 954), (-544, 955),
              (-549, 958), (-558, 951), (-562, 946)),
        curve(fork, (-516, 910), (-524, 907), (-535, 907), (-547, 910),
              (-554, 912), (-557, 908), (-559, 900)),
        curve((-522, 941), (-520, 933), (-525, 924), (-524, 915), (-524, 907)),
        curve(junction, (-536, 940), (-537, 931), (-541, 924), east,
              (-554, 912)),
        curve((-549, 958), (-547, 952), (-551, 944), (-555, 935), east),
        curve((-510, 936), (-503, 934), (-498, 927), (-491, 924)),
        curve(junction, (-525, 957), (-525, 969)),
    ]
    # The side entrance of the gym is slightly south of the drawn roof.
    # Land on its apron and terminate at the inner edge of the sidewalk.
    side = LineString([(-505.5, 965.1), (-561.1, 975.8)])
    lower = [
        curve((-512, 966.35), (-517, 977), (-519, 987), (-522, 993),
              (-517, 1001), (-516, 1011), (-504, 1018), (-492, 1028)),
        curve((-556.8, 975), (-550, 984), (-546, 991), (-533, 991.5),
              (-522, 993)),
        curve((-533, 991.5), (-538, 1004), (-537, 1014), (-544, 1021),
              (-552, 1027)),
        curve((-537, 1014), (-529, 1012), (-516, 1011)),
    ]
    if lines:
        return [*upper, side, *lower]
    pale = unary_union([c.buffer(1.03, quad_segs=4) for c in upper])
    red = unary_union([c.buffer(.94, quad_segs=4) for c in lower])
    link = side.buffer(2.07, cap_style='flat')
    return pale, red, link


def channels():
    # The blue tracery is visible on the university map, but its seasonal
    # water level isn't documented. Use a shallow, blue-grey gravel bed.
    return [
        curve((-510, 912), (-515, 917), (-518, 926), (-517, 933), (-519, 937)),
        curve((-532, 956), (-539, 958), (-544, 960), (-552, 963)),
        curve((-558, 935), (-557, 943), (-558, 947)),
    ]


def surfaces(walk):
    # Each top surface is partitioned before triangulation. There are no
    # overlapping path strips, no cracks at branch points or crossings.
    garden = paths()
    edges = unary_union(garden).buffer(.16, quad_segs=3)
    gravel = unary_union([c.buffer(.89, quad_segs=3) for c in channels()])
    layers = []
    def put(geom, paint, height):
        layers.append((paint, height, geom))

    def clipped(poly):
        # Different XY roundings on a road/kerb seam can leave a 2 mm
        # fragment in the carriageway. Keep only the connected footprints.
        return unary_union([p for p in polygons(poly.difference(walk)) if p.area > .5])

    free = clipped(edges)
    rim = free.difference(edges.buffer(-.07, quad_segs=2))
    put(rim, 7, .087)
    free = free.difference(rim)
    for i, lane in ((2, garden[2]), (0, garden[0]), (1, garden[1])):
        put(free.intersection(lane), i, .087)
        free = free.difference(lane)
    put(free, 3, .087)
    put(gravel.difference(edges).difference(walk), 4, .046)
    # The existing grey apron ends at x=133. The entire west block from
    # the front steps to Dingxin West Road is paved, without the old lawn.
    plaza = clipped(box(120.8, 189, 171.1, 259))
    outer = plaza.difference(box(119., 189.16, 172., 258.84))
    put(outer, 7, .122)
    plaza = plaza.difference(outer)
    inner = plaza.difference(box(119., 189.37, 172., 258.63))
    put(inner, 3, .122)
    plaza = plaza.difference(inner)
    field = box(120.8, 208, 162, 240)
    bands = unary_union([box(120, y-.21, 163, y+.21) for y in (208, 211, 237, 240)]
                        + [box(x-.21, 208, x+.21, 240) for x in (134, 159, 162)])
    bays = unary_union([box(135, y, 172, y+13) for y in (193, 242)])
    for paint, area in ((3, bands), (6, bays), (5, field)):
        put(plaza.intersection(area), paint, .122)
        plaza = plaza.difference(area)
    put(plaza, 2, .122)
    return layers



# Stable grove IDs for trees displaced by the auditorium and the garden walks.
TREES = {
    '3301': [-544.03, 949.35, 0.999, 1.05, 0.999, 2],
    '3306': [-553.18, 907.65, 1.005, 1.05, 0.984, 0],
    '3316': [-553.42, 969.3, 1.061, 1.05, 0.914, 1],
    '3325': [-555.92, 917.23, 0.776, 0.842, 0.867, 0],
    '3332': [-546.53, 917.41, 0.788, 0.878, 0.954, 1],
    '3348': [-539.17, 911.93, 1.156, 1.05, 0.923, 3],
    '3354': [-535.8, 946.37, 1.005, 1.05, 1.026, 1],
    '3362': [-540.57, 962.87, 0.998, 1.05, 0.923, 3],
    '3371': [-532.35, 965.36, 0.764, 0.8, 0.796, 2],
    '3384': [-529.96, 912.87, 0.896, 0.874, 0.787, 3],
    '3391': [-540.77, 997.89, 1.013, 1.05, 0.971, 3],
    '3404': [-527.86, 1015.39, 0.994, 1.05, 1.119, 1],
    '3412': [-520.09, 914.34, 0.857, 0.955, 0.86, 0],
    '3424': [-528.77, 957.38, 0.696, 0.667, 0.628, 0],
    '3425': [-528.7, 925.1, 0.732, 0.676, 0.73, 1],
    '3440': [-536.88, 920.55, 1.042, 1.05, 0.934, 3],
    '3450': [-519.3, 904.3, 0.964, 1.05, 0.979, 0],
    '3456': [-513.45, 902.47, 1.163, 1.05, 0.933, 0],
    '3468': [-523.92, 933.38, 0.959, 0.939, 1.049, 2],
    '3470': [-521.5, 922.42, 1.106, 1.05, 1.158, 1],
    '3481': [-521.66, 944.69, 0.891, 0.836, 0.864, 1],
    '3490': [-526.02, 902.68, 1.127, 1.05, 1.107, 0],
    '3495': [-498.94, 944.04, 0.932, 0.922, 1.019, 3],
    '3499': [-512.81, 961.4, 1.045, 0.936, 0.835, 2],
    '3502': [-505.52, 917.93, 0.738, 0.687, 0.616, 2],
    '3507': [-513.66, 978.83, 0.861, 0.925, 1.035, 2],
    '3514': [-500.63, 909.81, 0.819, 0.748, 0.81, 0],
    '3546': [-495.34, 929.98, 1.004, 0.949, 1.072, 0],
    '3574': [-495.87, 1016.37, 1.129, 1.05, 1.193, 2],
    '5397': [-527.95, 974.27, 1.149, 1.05, 1.185, 0],
    '5399': [-522.91, 982.4, 1.124, 1.02, 0.907, 2],
    '5400': [-508.51, 1001.17, 1.138, 1.05, 1.12, 0],
    '5749': [-521.8, 1006.61, 1.127, 1.05, 1.081, 1],
    '5753': [-513.01, 990.94, 0.898, 0.847, 0.914, 2],
    '5754': [-531.56, 937.83, 0.857, 0.833, 0.772, 0],
    '5757': [-515.48, 1021.04, 0.887, 0.879, 0.929, 1],
    '5760': [-504.57, 1009.43, 1.202, 1.05, 1.041, 3],
    '5763': [-498.51, 1003.03, 0.883, 0.87, 0.98, 0],
    '5764': [-540.4, 936.77, 0.85, 0.863, 0.875, 1],
    '5767': [-527.33, 998.14, 0.939, 0.902, 0.808, 3],
}


def contours(layers, walk, caps):
    """Match the actual drop kerb at each approach and close exposed sides."""
    index = STRtree([LineString([a[:2], b[:2]]) for a, b in caps])
    shoulder = walk.buffer(1.12, quad_segs=2)
    exposed = {}
    faces = []

    def vertex(xy, z):
        p = Point(xy)
        k = index.nearest(p)
        edge = index.geometries[k]
        fade = max(0., 1.-edge.distance(p)/1.12)
        a, b = caps[k]
        h = a[2]+(b[2]-a[2])*edge.project(p, normalized=True)
        return [*xy, round(z+(h-z)*fade, 5)]

    for i, z, poly in layers:
        # Splitting at the limit of the grade keeps the rest of each
        # plaza level. Remove internal edges in pairs before capping.
        for region in [poly.intersection(shoulder), poly.difference(shoulder)]:
            for tri in triangles(segmentize(region, 3.5)):
                pts = [vertex(xy, z) for xy in tri]
                faces.append((i, pts))
                for a, b in zip(pts, pts[1:]+pts[:1]):
                    key = tuple(sorted([tuple(a[:2]), tuple(b[:2])]))
                    if key in exposed:
                        del exposed[key]
                    else:
                        exposed[key] = (a, b)
    for a, b in exposed.values():
        # The original sidewalk has its own side faces. Do not stack
        # quads across the same vertical plane or create a collision lip.
        if walk.distance(Point((a[0]+b[0])/2, (a[1]+b[1])/2)) > .009:
            faces.append((8, [a, [*a[:2], -.03], [*b[:2], -.03], b]))
    return faces


def run(q):
    (q/'sites27.json').write_text(json.dumps(TREES))
    roads, _ = json.loads((q/'ribbons17.json').read_text())
    area = unary_union([box(-584, 878, -476, 1051), box(94, 162, 190, 282)])
    polygons = [Polygon(poly).buffer(0) for _, _, poly, *_ in roads if area.intersects(Polygon(poly))]
    caps = []
    for name, i, p in json.loads((q/'aprons17.json').read_text())[1]:
        if name.startswith('中心体育馆 · 悬挑银顶') and i in (0, 2):
            polygons.append(Polygon(p))
            for a, b in zip(p, p[1:]+p[:1]):
                caps.append(([*a, .062], [*b, .062]))
    for k, p in json.loads((q/'walk17.json').read_text()):
        x, y, z = p[0]
        if 100 < x < 185 and 170 < y < 280 or -580 < x < -480 and 880 < y < 1050:
            if k == 3:
                caps.append(p[:2])
            else:
                polygons.append(Polygon([v[:2] for v in p]))
    # Snap the source masks together once. Rounding each narrow inlay
    # separately would produce overlaps on curved joints.
    walk = unary_union(polygons, grid_size=.001)
    layers = surfaces(walk)
    faces = contours(layers, walk, caps)
    routes = [list(p.coords) for p in paths(lines=True)]
    (q/'sites27-routes.json').write_text(json.dumps(routes))
    (q/'sites27-faces.json').write_text(json.dumps(faces))
    planting(q, walk, layers)


def planting(q, walk, layers):
    # Preserve open views through the branches at the two path junctions.
    groups = [
        (-562, 908), (-558, 914), (-546, 912), (-542, 921),
        (-531, 903), (-523, 917), (-503, 913), (-512, 904),
        (-555, 927), (-528, 938), (-546, 947), (-553, 957),
        (-519, 947), (-503, 938), (-535, 962), (-509, 956),
        (-537, 979), (-525, 988), (-542, 985), (-515, 995),
        (-528, 1009), (-544, 1008), (-520, 1020), (-539, 1023),
    ]
    occupied = unary_union([walk, *(p for _, _, p in layers)])
    beds = []
    rng = np.random.default_rng(27224)
    for x, y in groups:
        for dx, dy in [(0., 0.), (1.15, .69), (-.89, -.88), (1.35, -.73), (-1.41, .62)]:
            u = x + dx
            v = y + dy
            r = rng.uniform(.54, 1.02)
            if occupied.distance(Point(u, v)) > 1.12*r:
                beds.append((u, v, round(r, 2)))
    stones = []
    for path in channels():
        for d in np.arange(0, path.length, .55):
            p = path.interpolate(d)
            a = path.interpolate(d+.2)
            t = np.arctan2(a.y-p.y, a.x-p.x)
            offset = rng.uniform(.65, .93)*rng.choice([-1., 1.])
            u, v = p.x-offset*np.sin(t), p.y+offset*np.cos(t)
            if all(poly.distance(Point(u, v)) > .45 for _, _, poly in layers[:5]):
                stones.append((round(u, 2), round(v, 2)))
    (q/'sites27-planting.json').write_text(json.dumps([beds, stones]))


if __name__ == '__main__':
    run(Path(sys.argv[1]))
