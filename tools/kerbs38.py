"""Unwrap the stone coping and risers together before terrain fitting.

Batch.face keeps the ordered side quads of each walk ring. The first two
vertices give its outer edge. Use the actual chainage, so a joint on a curve
continues down the vertical face and a ramp does not restart the pattern.
"""
from collections import defaultdict
from math import floor
import numpy as np


def coordinates(edges, triangles):
    """Godot XYZ in metres. U = unit number + 4, V = metres from the lip."""
    a, b = edges.astype(float).transpose(1, 0, 2)
    x, y, z = a.T
    dx, dy, dz = (b - a).T
    length = np.hypot(dx, dz)
    start = np.r_[0., np.cumsum(length)]
    # Adjust the nominal 90 cm length slightly to close each continuous run.
    breaks = np.flatnonzero(np.linalg.norm(a[1:] - b[:-1], axis=1) > .001) + 1
    boundaries = np.r_[0, breaks, len(a)]
    metres = np.diff(start[boundaries])
    scale = np.maximum(1., np.rint(metres / .9)) / np.maximum(metres, .001)
    scale = np.repeat(scale, np.diff(boundaries))
    offset = start[:-1] - np.repeat(start[boundaries[:-1]], np.diff(boundaries))

    # Blender ships with NumPy. A one-metre grid keeps the projection local
    # without a GIS dependency. The exposed stone cap is 164 mm wide.
    grid = defaultdict(list)
    for i, (ax, az, bx, bz) in enumerate(zip(x, z, b[:, 0], b[:, 2])):
        for gx in range(floor(min(ax,bx) - .24), floor(max(ax,bx) + .24) + 1):
            for gz in range(floor(min(az,bz) - .24), floor(max(az,bz) + .24) + 1):
                grid[gx, gz].append(i)

    def nearest(px, pz):
        best = None
        for i in grid[floor(px), floor(pz)]:
            u, v = px - x[i], pz - z[i]
            dot = (u*dx[i] + v*dz[i]) / max(1.e-12, length[i]**2)
            t = min(1., max(0., dot))
            d2 = (u - t*dx[i])**2 + (v - t*dz[i])**2
            if best is None or d2 < best[0]:
                best = (d2, i, t)
        return best if best is not None else (1., 0, 0.)

    points = triangles.astype(float)
    sites, inverse = np.unique(points[..., [0, 2]].reshape(-1, 2), axis=0, return_inverse=True)
    projected = np.array([nearest(px, pz) for px, pz in sites])
    d2, idx, t = projected[inverse.ravel()].reshape(-1, 3, 3).transpose(2, 0, 1)
    i = idx.astype(int)
    u = (offset[i] + length[i]*t) * scale[i]
    v = np.maximum(np.sqrt(d2), y[i] + dy[i]*t - points[..., 1])
    # Where two rings approach, or a triangle straddles the wrap at the
    # start of a ring, use one local frame. Never stretch many joints over
    # a single corner triangle.
    spans = np.linalg.norm(np.ptp(points, axis=1), axis=1)
    seam = np.ptp(u, axis=1) > 1.6*spans + .18
    # Anchor at the vertex closest to the lip. Subtract whole stones so
    # both sides of the wrap retain exactly the same joint phase.
    lead = d2[seam].argmin(axis=1, keepdims=True)
    j = np.take_along_axis(i[seam], lead, axis=1)
    along = (points[seam,:,0] - x[j])*dx[j] + (points[seam,:,2] - z[j])*dz[j]
    projected = (offset[j] + along / np.maximum(length[j], .000001))*scale[j]
    aligned = u[seam] + np.rint(projected - u[seam])
    narrow = np.ptp(aligned, axis=1) > 1.6*spans[seam] + .18
    aligned[narrow] = projected[narrow]
    u[seam] = aligned
    u -= 64.*np.floor(u.min(axis=1, keepdims=True) / 64.)
    uv = np.stack([4. + u, v], axis=2).astype('f')
    # Leave any isolated cap with no nearby riser on the normal granite shader.
    unmatched = (d2.max(axis=1) > .24**2)
    uv[unmatched] = [.79, 0.]
    print('Kerb UVs:', len(points), 'faces,', int(unmatched.sum()), 'isolated')
    return uv
