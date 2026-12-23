"""Approximate blocked diffuse sky at four heights from the ungraded roof survey.

One metre cells follow the terrain grid. A horizontal Lambert receiver sees
sin^2(horizon elevation) occluded irradiance for each solid azimuth slice.
There is no baked sun or tree cover. Both still move with time and season.
"""
from pathlib import Path
import math
import subprocess
import numpy as np
from PIL import Image, ImageDraw

SIZE = (3072, 2048)
LEVELS = (0., 4., 11., 23.)
RANGES = (1, 2, 3, 4, 6, 8, 11, 15, 21, 29, 40, 55, 72)


def roof_grid(data):
    roof = data[data[:, 7] > 3.45]
    image = Image.new('F', SIZE)
    draw = ImageDraw.Draw(image)
    for row in roof[roof[:, 7].argsort()]:
        poly = row[:6].reshape(3, 2) * [1, -1] + [1792, 256]
        draw.polygon(np.rint(poly).astype(int).ravel().tolist(), fill=float(row[7]))
    return np.asarray(image)


def integrate(heights, count=16):
    # Use small row blocks to keep all four slices and ray taps in cache.
    pad = RANGES[-1]
    roof = np.pad(heights, pad)
    height, width = heights.shape
    result = np.zeros((height, width, len(LEVELS)), dtype='u1')
    angles = np.arange(count) * (2 * np.pi / count)
    for start in range(0, height, 128):
        rows = min(128, height - start)
        patch = roof[start:start+rows+2*pad]
        active = np.where(patch.max(axis=0) > 0)[0]
        if not active.size:
            continue
        left, right = max(0, active[0]-2*pad), min(width, active[-1]+1)
        for i, h in enumerate(LEVELS):
            field = np.zeros((rows, right-left), 'f')
            slope = np.empty_like(field)
            tap = np.empty_like(field)
            for theta in angles:
                slope.fill(0.)
                for r in RANGES:
                    dx, dy = round(r*math.cos(theta)), round(r*math.sin(theta))
                    z = patch[pad+dy:pad+dy+rows, pad+dx+left:pad+dx+right]
                    np.subtract(z, h, out=tap)
                    tap *= 1/math.hypot(dx, dy)
                    np.maximum(tap, slope, out=slope)
                slope *= slope
                field += slope / (1+slope)
            result[start:start+rows, left:right, i] = np.rint(field*(255/count))
    assert (result[:, :, 1:] <= result[:, :, :-1]).all()
    return result


if __name__ == '__main__':
    grid = roof_grid(np.load('qa/mapdata.npy'))
    field = integrate(grid)
    output = Path('game/world/skylight.jlu')
    output.write_bytes(subprocess.check_output(['zstd', '-q', '-10', '-c'], input=field.tobytes()))
    print('Skylight', int((grid > 0).sum()), 'roof cells, shaded open ground (>10%)',
          int(((grid == 0) & (field[:, :, 0] > 25)).sum()), 'm², bytes', output.stat().st_size)
