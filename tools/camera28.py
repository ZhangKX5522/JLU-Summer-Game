"""Derive camera-only collision from the indexed district (after index27).
Uses the same NumPy, Pillow and zstd dependencies as map.py. Walking
collision omits roofs and upper floors and adds invisible water stops.
"""
from pathlib import Path
import struct
import subprocess
import zlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

WORLD = Path(__file__).resolve().parents[1] / "game/world"


def batches(palette=False):
    data = (WORLD / "district.jlu").read_bytes()
    raw = subprocess.check_output(["zstd", "-dqc"], input=data[4:])
    if len(raw) != int.from_bytes(data[:4], "little"):
        raise ValueError("Incomplete district")
    offset = 0

    def take(n, fmt="<u4"):
        nonlocal offset
        arr = np.frombuffer(raw, fmt, count=n, offset=offset)
        offset += 4 * n
        return arr

    for _ in range(int(take(1)[0])):
        flags, count = map(int, take(2))
        kind = flags & 0x7fffffff
        points = take(count * 3, "<f4").reshape(-1, 3)
        take(count * 3)  # normals
        colors = take(count * 4, "<f4").reshape(-1, 4)
        take(count * (4 if kind in (3, 5) else 2))  # UV and optional UV2
        index = take(int(take(1)[0])) if flags & 0x80000000 else None
        # Ignore waving cloth, fountain, sills and walking decks.
        # The district's level() samples stairs and boardwalks separately.
        if kind not in (0, 1, 2, 5):
            continue
        if index is not None:
            points = points[index]
            colors = colors[index]
        batch = kind, points.reshape(-1, 3, 3), np.rint(255 * colors[::3, 3]).astype(int)
        yield (*batch, colors[::3, :3]) if palette else batch


def lake_levels(triangles):
    """Scan-convert actual water meshes on the half-metre survey grid.

    One border cell covers sloping banks, narrow joins and the near plane.
    Store only changes between consecutive cells (lookup via binary search).
    """
    mask = Image.new("L", (6144, 4096))
    draw = ImageDraw.Draw(mask)
    heights = triangles[:, :, 1].max(axis=1)
    levels, codes = np.unique(np.round(heights, 4), return_inverse=True)
    if len(levels) > 255:
        raise ValueError("Expected flat water surfaces")
    xz = triangles[:, :, [0, 2]] * [1, -1] + [1792, 256]
    points = np.rint(2 * xz).astype(int).reshape(-1, 6)
    for i in np.argsort(codes):
        draw.polygon(points[i].tolist(), fill=1+int(codes[i]))
    grid = np.asarray(mask.filter(ImageFilter.MaxFilter(3))).ravel()
    # lake.gdshader wave crests are at most 21 mm above the static mesh.
    elevations = np.r_[0., levels + .022].astype("<f4")
    ends = np.r_[np.flatnonzero(grid[:-1] != grid[1:]), grid.size-1].astype("<i4")
    return ends.tobytes() + elevations[grid[ends]].tobytes()


def build():
    terrain = zlib.decompress((WORLD / "grade.jlu").read_bytes())
    datum = np.frombuffer(terrain, "<f4").reshape(833, 1153)
    faces = []
    lakes = []
    for kind, t, mat in batches():
        if kind == 2:
            lakes.append(t)
            continue
        # Drop vegetation, lettering, markings and terrain. Measure height
        # above the local North Village plateau, not the sports field datum.
        mask = ~np.isin(mat, [1, 2, 7, 13, 16, 18, 19, 29, 30, 31])
        t, mat = t[mask], mat[mask]
        x, _, z = t.mean(axis=1).T
        base = datum[np.rint(128-z).astype(int).clip(0, 832),
                     np.rint(x+704).astype(int).clip(0, 1152)]
        y = t[:, :, 1]
        height = y.max(axis=1) - base
        rise = np.ptp(y, axis=1)
        cross = np.cross(t[:, 1]-t[:, 0], t[:, 2]-t[:, 0])
        area = .5 * np.linalg.norm(cross, axis=1)
        # Keep large walls/roofs, tall narrow columns, street-level solids,
        # stand terraces and fine playing-field mesh, not every window trim.
        solid = ((area > 4) | ((rise > 4.8) & (area > .16))
                 | ((rise > 1.) & (height < 4.) & (area > .21))
                 | ((rise < .5) & (area > 1.1) & (mat != 5)) | (mat == 23))
        faces.append(t[solid & (height > .41)])
    faces = np.concatenate(faces).astype("<f4")
    # Adjacent parcels can share a triangle (including opposite winding).
    keys = np.sort(faces.view("V12").reshape(-1, 3), axis=1)
    _, first = np.unique(keys.view("V36"), return_index=True)
    mesh = faces[np.sort(first)].tobytes()
    raw = struct.pack("<I", len(mesh)) + mesh + lake_levels(np.concatenate(lakes))
    out = struct.pack("<I", len(raw)) + subprocess.check_output(["zstd", "-qc", "-12"], input=raw)
    (WORLD / "airspace.jlu").write_bytes(out)
    print(f"Camera mesh: {first.size:,} faces, {len(out):,} bytes")


if __name__ == "__main__":
    build()
