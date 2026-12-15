"""Bake luminaire positions from the exported lamp glass, with no manual road offsets."""
from collections import defaultdict
from pathlib import Path
from subprocess import check_output
import numpy as np

world = Path(__file__).resolve().parents[1] / 'game/world'
data = check_output(['zstd', '-dq'], input=(world / 'district.jlu').read_bytes()[4:])
cursor = 4
heads = defaultdict(list)
for _ in range(int.from_bytes(data[:4], 'little')):
    kind, n = map(int, np.frombuffer(data, '<u4', 2, cursor))
    cursor += 8
    indexed = kind >> 31
    kind &= 0x7fffffff
    points = np.frombuffer(data, '<f4', n*3, cursor).reshape((-1, 3))
    ids = np.frombuffer(data, '<f4', n*4, cursor + n*24)[3::4]
    cursor += (56 if kind in (3, 5) else 48)*n
    if indexed:
        # Extrema are unchanged by removal of bit-identical duplicates.
        cursor += 4 + 4 * int.from_bytes(data[cursor:cursor+4], 'little')
    if kind == 2:
        print('Basin', points.min(0), points.max(0))
    # The same head can straddle a batch boundary. Join by adjacent voxels.
    for p in points[np.rint(ids * 255) == 14]:
        key = tuple(np.floor(p).astype(int))
        heads[key].append(p)
lamps = []
while heads:
    key, group = heads.popitem()
    queue = [key]
    while queue:
        x, y, z = queue.pop()
        for i in range(x-1, x+2):
            for j in range(y-1, y+2):
                for k in range(z-1, z+2):
                    v = (i, j, k)
                    if v in heads:
                        group.extend(heads.pop(v))
                        queue.append(v)
    box = np.array(group)
    center = (box.min(0)+box.max(0))*.5
    if np.ptp(box, axis=0).max() < 5. and center[1] > .4:
        lamps.append(tuple(center))
print(len(lamps), 'fixtures')
np.array(sorted(lamps), dtype='<f4').tofile(world / 'lamps.jlu')
