"""Close the gaps between the actual end sections of adjoining road ribbons.

Layout metres. No geometry comes from the radar/survey, whose half-metre
pixels can hide both narrow cracks and the edges of planted islands.
"""
from collections import defaultdict
import json

import numpy as np
import shapely as sh

from joints27 import parts


def sections(layers):
    """Sections with the same centre meet at a common graph node.

    Different widths and tangent directions leave an open triangle between
    square ends even when their centrelines agree exactly. Form the bevel
    from the original ends, keeping the inner overlap and all road markings.
    """
    ends = defaultdict(list)
    for name, z, p, w, red in layers:
        for a, b in ((0, -1), (len(p)//2-1, len(p)//2)):
            c = tuple(np.round(np.mean([p[a], p[b]], axis=0), 3))
            ends[c].append((name, z, p[a], p[b], w[a], w[b], red))
    for centre, group in ends.items():
        if len(group) < 2:
            continue
        # A 90° turn has a square verge deliberately set aside for planting.
        # Bridge continuing chords only, with at most 45° change in tangent.
        v = np.asarray([g[2] for g in group]) - centre
        v /= np.linalg.norm(v, axis=1)[:, None]
        if (np.abs(v @ v.T) - np.eye(len(v))).max() < np.sqrt(.5):
            continue
        # Hold the centre fixed. A bevel only reaches the ends of existing
        # lane / pavement cross sections, never beyond the wider approach.
        def hull(i):
            poly = sh.MultiPoint([p for g in group for p in g[i:i+2]]).convex_hull
            return sh.set_precision(poly, .001)
        yield centre, group, hull(2), hull(4)


def ribbons(q, layers, road, walks, red, triangles):
    faces, added, outer, brick = [], [], [], []
    report = []
    for centre, group, lane, foot in sections(layers):
        patch = lane - road
        names = [g[0] for g in group]
        report.append([centre, names, patch.area, (foot-walks).area])
        if patch.area > .00001:
            added.append(patch)
            ends = sh.STRtree([sh.LineString(g[2:4]) for g in group])
            for tri in triangles(patch):
                # Interpolate the millimetre-scale level difference with the
                # two source heights on the respective sides of the bevel.
                faces.append([[x, y, group[i][1]]
                              for (x, y), i in zip(tri, ends.nearest(sh.points(tri)))])
        if foot.area > .00001:
            outer.append(foot)
            if any(g[-1] for g in group):
                brick.append(foot-walks)
    # Only widen acute V notches between existing walks. A 90 degree corner
    # has perimeter < 2.5 m at this radius and remains sharply cut.
    frame = sh.union_all([walks, *outer], grid_size=.001)
    rolled = frame.buffer(.68, quad_segs=6).buffer(-.68, quad_segs=6)
    tips = [g for g in parts(rolled-frame) if g.area > .09 and g.length > 3.10]
    for p in tips:
        if p.distance(red) < .005:
            brick.append(p)
    (q/'caps38.json').write_text(json.dumps(faces))
    (q/'seams38.json').write_text(json.dumps([report,[list(p.exterior.coords) for p in tips]],
                                            ensure_ascii=False))
    print('Road bevels', len(added), 'walk returns',len(tips),'m²',
          round(sum(p.area for p in tips),2))
    return (sh.union_all([road, *added], grid_size=.001),
            sh.union_all([frame, *tips], grid_size=.001),
            sh.union_all([red, *brick], grid_size=.001))


def approaches(q, pavement, extras):
    """Bring only low existing flagstones near the walk into the edge fitter.

    Many older plazas have a thin base slab at 12–26 mm. The previous
    36 mm threshold skipped their outside edges, leaving long soil ribbons.
    Keep the old geometry outside the short matching band.
    """
    rows = json.loads((q/'edges38.json').read_text())
    tree = sh.STRtree(list(parts(pavement)))
    levels = {}
    for name, i, h, points in rows:
        p = sh.Polygon(points).buffer(0)
        if p.area < .08 or not len(tree.query(p, predicate='dwithin', distance=1.55)):
            continue
        extras.append((name, i, points))
        levels[name, i] = h
    print('Old paving edges within approach band', len(levels))
    return levels


def gutter():
    """Gap between the 46 m NW gate drive and its paired 4 m sidewalks.

    The existing granite upstand is at |x| = 23.50. Give both its street
    and pedestrian sides a bed instead of leaving the soil visible below.
    The road union trims the ends against the skewed cross streets.
    """
    for side in (-1, 1):
        yield ('西北门排水边带', sh.box(side*23., 12., side*24., 101.), .084)


def additions():
    """Terminals beside skewed, terraced or later-built slabs.

    These surfaces cannot be detected by the horizontal slab test. Each
    landing overlaps the walk slightly, then legacy() cuts it to the actual
    kerb and fits its vertices to the adjacent crossing heights.
    """
    from shapely.affinity import rotate, translate
    from terrace import flights

    landings = list(gutter())
    # bank24._forecourt is built *after* this road pass in both exporters.
    # Use the southern edge of its 67 x 50.7 m slab as the datum.
    strip = sh.box(-23.75, 22.497, 20., 24.1)
    landings.append(('文苑路银行南缘',
                     translate(rotate(strip, -9.4, origin=(0, 0)), -411., 839.), .076))
    # Align the base of the short court flight with the slanted Mingzhi
    # walk, keeping the compensated risers and soil cut intact.
    g, n, _, _, h, end = list(flights())[1]
    u = np.asarray([-n[1], n[0]])
    pad = [np.asarray(g) + np.asarray(n)*(end + d) + u*t for d,t in
           ((-.003, -1.68), (.95, -1.68), (.95, 1.68), (-.003, 1.68))]
    landings.append(('明志路球场石阶脚', sh.Polygon(pad), h))
    for name, h, points in (
        ('敬信斜接缝', .044, [(132.08,798.88), (132.36,798.02),
                                (135.9,796.99), (136.03,798.54)]),
        ('西环路端部', .043, [(202.61,1146.28), (204.34,1144.08), (203.88,1146.78)]),
        ('清湖木栈道北阶', .087, [(119.15,570.87), (121.52,571.61),
                                    (121.42,572.11), (118.99,571.53)]),
        ('基础园南缘', .046, [(-390.76,288.92), (-386.6,290.08),
                                 (-384.25,290.32), (-390.76,290.52)]),
        ('北苑南横路端部', .045, [(-389.2,438.51), (-380.8,438.26),
                                     (-380.8,439.05), (-389.2,439.05)]),
        ('中区北侧街口', .042, [(-902.7,469.34), (-900.13,467.8), (-899.14,469.34)]),
        ('中区七路转角', .069, [(-709.65,682.64), (-707.94,684.19), (-709.13,684.82)]),
    ):
        landings.append((name, sh.Polygon(points), h))
    return landings
