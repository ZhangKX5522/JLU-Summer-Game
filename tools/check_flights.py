"""Locate repeated rectangular stair treads in the baked collision inputs.

Run after baking. Angled slabs and individual kerbs do not constitute a
flight. Raised entries with long plateaus have dedicated avatar tests too.
"""
import json
from pathlib import Path

import numpy as np


def flights(title, faces):
    if not (faces[:, 9] == 5).all() or len(faces) % 2:
        return
    # Batch.box and Batch.flat both emit quads as two consecutive triangles.
    surfaces = faces[:, :9].reshape((-1, 6, 3)).astype(float)
    treads = []
    for pair in surfaces:
        corners = np.unique(pair.round(4), axis=0)
        if len(corners) != 4 or np.ptp(corners[:, 2]) > .005:
            continue
        edges = corners[:, :2] - corners[0, :2]
        lengths = np.linalg.norm(edges, axis=1)
        i, j = np.argsort(lengths)[1:3]
        depth, width = lengths[i], lengths[j]
        if not .229 < depth < 1.10 or width < 2.1:
            continue
        treads.append((corners.mean(0), edges[i] / depth, width, depth))
    if len(treads) < 2:
        return
    points, axis, widths, depths = map(np.array, zip(*treads))
    # Link near neighbours with a plausible riser and a similar width.
    links = {}
    for i, p in enumerate(points):
        height = points[:, 2]-p[2]
        distance = np.linalg.norm(points[:, :2]-p[:2], axis=1)
        mask = ((height > .052) & (height < .286) & (distance < 1.15)
                & (abs(widths-widths[i]) < .45))
        choices = np.flatnonzero(mask)
        if choices.size:
            links[i] = choices[np.argmin(distance[choices])]
    for first in sorted(set(links)-set(links.values())):
        line = [first]
        while line[-1] in links:
            line.append(links[line[-1]])
        lower, upper = points[line[0]], points[line[-1]]
        length = np.linalg.norm(upper[:2]-lower[:2])
        if lower[2] > .57 or length < .01:
            continue
        along = (upper[:2]-lower[:2])/length
        if abs(along @ axis[first]) < .98:
            continue
        # Back off slightly at the top so a correctly solid door never
        # disqualifies a passage directly adjoining the highest step.
        across = np.array([along[1], -along[0]])*widths[first]*.27
        a = lower[:2] - along*(depths[first]*.5+.45)
        b = upper[:2] - along*.29
        yield [title, a.tolist(), b.tolist(), across.tolist(), len(line)]


def main():
    qa = Path(__file__).resolve().parents[1]/'qa'
    data = np.load(qa/'footways.npy')
    groups = json.loads((qa/'steps17.json').read_text())
    assert len(data) == sum(groups.values()), 'Inconsistent face counts. Rebuild the district.'
    lines = []
    start = 0
    for title, count in groups.items():
        lines.extend(flights(title, data[start:start+count]))
        start += count
    assert lines, 'No rectangular flights in the geometry.'
    (qa/'flights17.json').write_text(json.dumps(lines, ensure_ascii=False))
    print('Rectangular flights', len(lines))


if __name__ == '__main__':
    main()
