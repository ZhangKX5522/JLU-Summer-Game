"""Check final kerb joints in the game mesh. No Blender or QA cache required."""
from pathlib import Path
from subprocess import check_output

import numpy as np


def kerb_faces(path):
    """Read UV and positions in the order used by the district renderer."""
    packed = path.read_bytes()
    data = check_output(['zstd', '-dqc'], input=packed[4:])
    if len(data) != int.from_bytes(packed[:4], 'little'):
        raise ValueError('Incomplete district')
    cursor = 4
    for _ in range(int.from_bytes(data[:4], 'little')):
        flags, n = map(int, np.frombuffer(data, '<u4', 2, cursor))
        cursor += 8
        kind = flags & 0x7fffffff
        xyz = np.frombuffer(data, '<f4', n*3, cursor).reshape(-1, 3)
        ids = np.frombuffer(data, '<f4', n*4, cursor + n*24)[3::4]
        uv = np.frombuffer(data, '<f4', n*2, cursor + n*40).reshape(-1, 2)
        cursor += (56 if kind in (3, 5) else 48)*n
        index = None
        if flags >> 31:
            count = int.from_bytes(data[cursor:cursor+4], 'little')
            index = np.frombuffer(data, '<u4', count, cursor+4)
            cursor += 4+4*count
        key = (np.rint(ids * 255) == 12) & (uv[:, 0] > 1.5)
        if not key.any():
            continue
        triangles = (index if index is not None else np.arange(n)).reshape(-1, 3)
        kerb = key[triangles]
        if not np.all(kerb.all(axis=1) == kerb.any(axis=1)):
            raise ValueError('A triangle mixes stone UVs and roughness')
        faces = triangles[kerb[:, 0]]
        yield xyz[faces], uv[faces]


def audit(district):
    batches = list(kerb_faces(district))
    if not batches:
        raise ValueError('No kerbs in district')
    xyz, uv = (np.concatenate(v) for v in zip(*batches))
    u, v = uv.transpose(2, 0, 1)
    if not (np.isfinite(uv).all() and 4 <= u.min() <= u.max() < 74
            and 0 <= v.min() <= v.max() < .28):
        raise ValueError('Unexpected kerb UV range')
    # Allow for quantization at the last corner before the loop closes.
    size = np.linalg.norm(np.ptp(xyz, axis=1), axis=1)
    if np.any(np.ptp(u, axis=1) > 1.6*size+.19):
        raise ValueError('A triangle wraps across non-neighbouring stones')
    # Both faces must meet even on the dropped kerb. Sort by plan position
    # to pick up an unintended vertical gap as well as a horizontal UV jump.
    lip = v < .0004
    x, y, z = xyz[lip].T
    order = np.lexsort((x, z))
    same = (np.diff(x[order]) == 0) & (np.diff(z[order]) == 0)
    if not same.any():
        raise ValueError('No shared lip vertices')
    delta = np.diff(u[lip][order])
    slip = np.abs(delta - np.rint(delta))
    raised = np.abs(np.diff(y[order]))
    bad = same & ((slip > .001) | (raised > .001))
    if bad.any():
        i = order[np.flatnonzero(bad)[0]]
        raise ValueError(f'{bad.sum()} mismatched lip vertices, first near ({x[i]}, {z[i]})')
    print('Kerb UVs:', len(xyz), 'faces,', same.sum(), 'matching lip coordinates')


if __name__ == '__main__':
    audit(Path(__file__).resolve().parents[1] / 'game/world/district.jlu')
