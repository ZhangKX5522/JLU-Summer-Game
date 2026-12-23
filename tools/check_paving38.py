"""Audit real road and paving geometry, including the narrowest end joints.

Run after bake.sh. A junction is a connected contact of a pair of road
footprints. A multi-leg node can therefore have more than one entry.
"""
import argparse
import csv
import json
from pathlib import Path
import subprocess

import numpy as np
import shapely as sh

from joints27 import parts

ROOT = Path(__file__).resolve().parents[1]


def read(q, key):
    return json.loads((q/(key + '.json')).read_text())


def surface(q, key):
    return sh.from_wkb((q/(key + '.wkb')).read_bytes())


def mesh(q, key):
    triangles = np.asarray([f for _, f in read(q, key) if len(f) == 3])
    return sh.union_all(sh.polygons(triangles[:, :, :2]), grid_size=.0001)


def clipped_paving(q, legacy):
    """Measure surviving stone directly from the source faces and cuts.

    mapdata omits sub-pixel triangles on several older meshes. Their actual
    edge geometry matters at acute crossings, even on a turf-free radar.
    """
    _, extras = read(q, 'aprons17')
    floors = {(name, i) for name, i, _ in read(q, 'levels27')}
    source = {(name, i): ring for name, i, ring in extras if (name, i) in floors}
    low = {} if legacy else {(name, i): ring for name, i, _, ring in read(q, 'edges38')}
    source.update(low)
    cuts = {(name, i): triangles for name, i, triangles in read(q, 'cut17')}
    kept = [sh.Polygon(p).buffer(0) for key, ring in source.items()
            for p in cuts.get(key, [ring])]
    return sh.union_all(kept, grid_size=.001), len(cuts.keys() & low.keys())


def contacts(roads):
    index = sh.STRtree(roads)
    for i, road in enumerate(roads):
        for j in sorted(index.query(road, predicate='dwithin', distance=.002)):
            if j >= i:
                continue
            common = road & roads[j]
            if common.is_empty:
                common = sh.shortest_line(road, roads[j])
            # Include contacts consisting of just a shared cross-section.
            for region in parts(common.buffer(.006)):
                yield j, i, region


def soil_centres(shape, survey):
    # Count cell centres INSIDE the vector outline. Never grow a single
    # empty cell to a full half metre on either side of a diagonal edge.
    x, y, u, v = shape.bounds
    col, row = round((x+1792)*2), round((y+256)*2)
    i, j = round((u+1792)*2)+1, round((v+256)*2)+1
    b, a = np.nonzero(survey[row:j, col:i] == 1)
    return int(sh.contains_xy(shape, (a+col)*.5-1792, (b+row)*.5-256).sum())


def openings(hard, walks, decks, foundations, survey):
    """Check the assembled ground layers for gaps up to 1.36 m wide.

    Include actual base slabs, boardwalks and building footprints, even if
    absent from walk17. Dismiss only the 13 mm construction tolerance before
    detecting gaps. Report a narrow return even when it spans one pixel.
    """
    contour = hard.simplify(.009).buffer(.013, quad_segs=1, join_style='mitre')
    closed = contour.buffer(.68, quad_segs=4).buffer(-.68, quad_segs=4)
    tree = sh.STRtree(walks)
    for p in parts(closed - contour):
        if p.area <= .15 or p.length <= 3.10 or p.area/p.length <= .015:
            continue
        ids = tree.query(p, predicate='dwithin', distance=1.8)
        if not len(ids):
            continue
        n = soil_centres(p, survey)
        if decks.distance(p) <= .08:
            kind = '木栈道岸带'
        elif foundations.distance(p) <= .08:
            kind = '墙基退距'
        elif not n:
            kind = '无草地采样点'
        elif n == 1 and p.area < .8:
            kind = '单格边角'
        else:
            kind = '待核查'
        yield p, sorted(ids), kind, n


def write(path, header, rows):
    with path.open('w', newline='', encoding='utf-8') as f:
        writer = csv.writer(f, lineterminator='\n')
        writer.writerow(header)
        writer.writerows(rows)


def ground(q, survey_file, layers, legacy=False):
    walks = [sh.Polygon(l[3]).buffer(0) for l in layers]
    complete = surface(q, 'roads17')
    walk = mesh(q, 'walk17')
    joints = mesh(q, 'joints27')
    data = np.load(q/'mapdata.npy')
    data = data[data[:, 7] < .35]
    packed = subprocess.check_output(['zstd', '-qdc', survey_file])
    survey = np.frombuffer(packed, np.uint8).reshape(4096, 6144, 2)[:, :, 1]

    def actual(kind, max_h=.35):
        a = data[(data[:, 6] == kind) & (data[:, 7] <= max_h)]
        tri = sh.polygons(a[:, :6].reshape(-1, 3, 2)*[1, -1])
        return sh.union_all(tri, grid_size=.0001)

    asphalt = actual(2)
    # Use actual hardscape in addition to design footprints: the bank and
    # several older gate aprons are built outside the road-construction pass.
    deck = actual(22)
    base = actual(12, 0.)
    kept, cuts = clipped_paving(q, legacy)
    print('Low paving faces cut', cuts)
    hard = sh.union_all([actual(3), actual(12), asphalt, deck, walk, complete, joints, kept,
                         surface(q, 'paving26'), mesh(q, 'sites27-faces')], grid_size=.001)
    gaps = list(openings(hard, walks, deck, base, survey))
    gaps.sort(key=lambda a: a[0].centroid.coords[0])
    return complete, walk, joints, asphalt, survey, walks, gaps


def audit(q, survey_file, out, before=None):
    layers, crossings = read(q, 'ribbons17')
    names = [l[0] for l in layers]
    roads = [sh.set_precision(sh.Polygon(l[2]).buffer(0), .001) for l in layers]
    caps = np.array(read(q, 'caps38'))
    patch = sh.union_all(sh.polygons(caps[:, :, :2]), grid_size=.001)
    source = sh.union_all(roads, grid_size=.001)
    complete, walk, joints, asphalt, survey, walks, gaps = ground(q, survey_file, layers)
    uncovered = complete.symmetric_difference(source | patch).area
    # Exclude the 12 mm perimeter of the road from the measurement. The
    # meshed asphalt comes from the unsnapped floating-point offset curves.
    missing = complete.buffer(-.012) - asphalt.buffer(.002)
    cap_loss = (patch-asphalt.buffer(.002)).area
    overlap = (complete & (walk | joints)).area
    turf = soil_centres(complete | walk | joints, survey)
    trees = np.fromfile(q/'aligned-trees.raw', '<f4').reshape(-1, 8)
    intrusions = int(sh.intersects_xy(complete | walk.buffer(-.025), trees[:,0], -trees[:,2]).sum())
    print(f'{len(layers)} routes, {len(crossings)} ramps, {len(trees)} trees, '
          f'{intrusions} trunks on road or inside walkway')
    print(f'Caps {len(caps)} triangles, {patch.area:.3f} m², '
          f'outline mismatch {uncovered:.5f}, cap loss {cap_loss:.5f}, '
          f'asphalt loss {missing.area:.5f}, walk overlap {overlap:.5f} m², turf centres {turf}')
    assert uncovered < .003 and cap_loss < .003 and missing.area < .003
    assert overlap < .003 and turf == 0 and intrusions == 0

    repairs, tips = read(q, 'seams38')
    rows, issues = [], []
    for p, ids, action, cells in gaps:
        x, y = p.centroid.coords[0]
        row = ['、'.join(names[k] for k in ids), round(x, 2), round(y, 2),
               round(p.area, 3), cells, action]
        rows.append(row)
        if action == '待核查':
            issues.append(row)
    print('Verge candidates', len(rows), 'unresolved', issues)
    # All end fillets are part of the sampled carriageway. Evaluate the
    # real contact and its surrounding approaches, not just the centre.

    count = np.zeros(len(names), dtype=int)
    junctions = []
    for a, b, contact in contacts(roads):
        count[[a, b]] += 1
        x, y = contact.centroid.coords[0]
        area = contact.buffer(12., quad_segs=8)
        patches = (area & patch).area
        junctions.append([names[a], names[b], round(x, 2), round(y, 2),
                          round(patches, 4), round((area & missing).area, 5),
                          sum(p.intersects(area) for p, _, kind, _ in gaps if kind == '待核查')])
    print('Pair contacts', len(junctions), 'isolated routes', int((count == 0).sum()),
          'road returns', sum(a > 1.e-5 for _, _, a, _ in repairs),
          'foot returns', len(tips))
    routes = []
    for i, name in enumerate(names):
        a = np.asarray(layers[i][2])
        axis = (a[:len(a)//2] + a[len(a)//2:][::-1])*.5
        routes.append([name, round(sh.LineString(axis).length, 2), int(count[i]),
                       sum(name in links and area > 1.e-5 for _, links, area, _ in repairs),
                       sum(sh.Polygon(p).distance(walks[i]) < .005 for p in tips),
                       sum(i in ids and n > 0 for _, ids, _, n in gaps)])
    if out:
        out.mkdir(exist_ok=True, parents=True)
        write(out/'roads.csv', ['工程路段','中线长度_m','相交对数','车道端部补角','步道收口','有草地采样的边缘候选'], routes)
        write(out/'junctions.csv', ['路段甲','路段乙','模型X_m','模型Y_m','周边12m沥青补角_m2','周边12m缺面_m2','待核查窄缝'], junctions)
        write(out/'verges.csv', ['路段','模型X_m','模型Y_m','轮廓差_m2','草地采样点','分类'], rows)
    assert np.all(count > 0) and not issues

    if before:
        old_layers, _ = read(before, 'ribbons17')
        *_, previous = ground(before, before/'survey.jlu', old_layers, legacy=True)
        checked = []
        for p, ids, action, cells in previous:
            if action != '待核查':
                continue
            x, y = p.centroid.coords[0]
            checked.append(['、'.join(old_layers[k][0] for k in ids), round(x, 2), round(y, 2),
                            round(p.area, 3), cells, soil_centres(p, survey)])
        if out:
            write(out/'repairs.csv', ['路段','旧模型X_m','旧模型Y_m','旧轮廓差_m2',
                                      '更新前草地采样点','更新后草地采样点'], checked)
        print('Previous gaps', len(checked), 'turf cells',
              sum(r[-2] for r in checked), '->', sum(r[-1] for r in checked))
        assert checked and not any(row[-1] for row in checked)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--qa', type=Path, default=ROOT/'qa')
    parser.add_argument('--survey', type=Path, default=ROOT/'game/world/survey.jlu')
    parser.add_argument('--out', type=Path, help='Optional output folder for CSV reports')
    parser.add_argument('--before', type=Path, help='Optional 3.7 QA snapshot including survey.jlu')
    options = parser.parse_args()
    audit(options.qa, options.survey, options.out, options.before)
