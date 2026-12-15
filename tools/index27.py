"""Index flat triangle batches exactly, without changing winding or draw order.

Run after extract.py. A batch with bit 31 set stores the attribute arrays
followed by a uint32 index count and that many little-endian indices. Physics
retains its own unindexed stream. All floats, including UV seams, signed zero
and per-face material fields, participate in the comparison.
"""
from pathlib import Path
import struct

import numpy as np


def compact(source, target):
    before = after = indexed = 0
    with source.open('rb') as src, target.open('wb') as dst:
        def read(n):
            data = src.read(n)
            if len(data) != n:
                raise ValueError('Incomplete district')
            return data

        batches = read(4)
        dst.write(batches)
        for _ in range(int.from_bytes(batches, 'little')):
            kind, count = struct.unpack('<II', read(8))
            if kind > 7 or count % 3:
                raise ValueError('Expected triangle soup from extract.py')
            sizes = [12, 12, 16, 8] + ([8] if kind in (3, 5) else [])
            parts = [np.frombuffer(read(n * count), dtype=f'V{n}') for n in sizes]
            stride = sum(sizes)
            records = np.concatenate([v.view('B').reshape(count, -1) for v in parts], axis=1)
            # Assign by first appearance, so the GPU sees adjacent triangles
            # in their original order and vertex fetches remain sequential.
            _, first, inverse = np.unique(records.view(f'V{stride}').ravel(),
                                          return_index=True, return_inverse=True)
            before += count
            if (count - first.size) * stride <= count * 4 + 4:
                dst.write(struct.pack('<II', kind, count))
                for v in parts:
                    v.tofile(dst)
                after += count
                continue
            order = np.argsort(first)
            take = first[order]
            indices = np.argsort(order).astype('<u4')[inverse.ravel()]
            dst.write(struct.pack('<II', kind | (1 << 31), len(take)))
            for v in parts:
                unique = v[take]
                if unique[indices].tobytes() != v.tobytes():
                    raise ValueError('Attribute stream mismatch')
                unique.tofile(dst)
            dst.write(struct.pack('<I', count))
            indices.tofile(dst)
            indexed += 1
            after += len(take)
        collision = read(4)
        dst.write(collision)
        dst.write(read(12 * int.from_bytes(collision, 'little')))
        if src.read(1):
            raise ValueError('Unexpected data after collision geometry')
    print(f'Indexed {indexed} batches, {before:,} -> {after:,} vertices '
          f'({1-after/before:.1%} fewer), {source.stat().st_size:,} -> {target.stat().st_size:,} bytes')


if __name__ == '__main__':
    q = Path(__file__).resolve().parents[1] / 'qa'
    compact(q / 'campus.raw', q / 'indexed.raw')
