"""Check the actual tessellation, road outline and two planting layers after bake.sh."""
import json
from pathlib import Path
import numpy as np
import shapely as sh
from paving26 import planting, orchard

root=Path(__file__).resolve().parents[1]
q=root/'qa'
trees=np.fromfile(q/'aligned-trees.raw','<f4').reshape(-1,8)
xy=trees[:,[0,2]]*[1,-1]
points=np.vstack((xy,orchard()))
sites=planting()
assert len(sites)==42 and all(np.linalg.norm(xy[i]-p)<.002 for i,p in sites.items())
road=sh.from_wkb((q/'roads17.wkb').read_bytes())
expected=sh.from_wkb((q/'paving26.wkb').read_bytes())
assert expected.intersection(road).area<.01
areas=[]
for name,faces in json.loads((q/'paving26.json').read_text()):
    # Vertical stones have zero area in plan. Check the field, returns and
    # bevels together at their stored coordinates, without discarding small kerbs.
    tri=np.array([f for _,f in faces if len(f)==3])[:,:,:2]
    pieces=sh.polygons(tri)
    composed=sh.union_all(pieces)
    assert composed.is_valid and composed.area>500, name
    areas.append(composed)
assert len(areas)==15
actual=sh.union_all(areas)
miss=actual.symmetric_difference(expected).area
over=actual.intersection(road).area
margin=.80
unsafe=actual.buffer(margin,quad_segs=6)
sh.prepare(unsafe)
bad=np.flatnonzero(sh.intersects_xy(unsafe,points[:,0],points[:,1]))
print(f'{len(areas)} courts, {actual.area:.1f} m², difference {miss:.3f} m², road overlap {over:.4f} m².')
print(f'{len(xy)} trunks and {len(orchard())} flowering trees, {len(sites)} wells, roots within {margin} m: {bad.tolist()}')
# The reference was snapped to a centimetre grid before edge subdivision.
# Bound every point in both directions, so a local hole cannot be hidden
# by averaging over the 24 km combined perimeter.
tolerance=.017
assert expected.covered_by(actual.buffer(tolerance)), "unmeshed surface"
assert actual.covered_by(expected.buffer(tolerance)), "outlying triangle"
assert over<.05 and not bad.size
