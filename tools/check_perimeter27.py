"""Check the baked perimeter against the 2.7 layout, without opening Blender."""
from pathlib import Path
import subprocess

import numpy as np
from shapely import LineString, Polygon, affinity

from perimeter27 import STREETS, WALLS, BLOCKS


def main():
    root = Path(__file__).resolve().parents[1]
    raw = subprocess.check_output(['zstd','-qdc',str(root/'game/world/survey.jlu')])
    field = np.frombuffer(raw,'B').reshape(4096,6144,2)[:,:,1]
    count = misses = 0

    def check(points, label, expected):
        nonlocal count, misses
        pixel = np.rint((points+[1792,256])*2).astype(int)
        # The far ends of the two southern avenues continue past the player
        # boundary, outside the half-metre ground survey.
        inside = ((pixel>=0)&(pixel<[6144,4096])).all(axis=1)
        pixel = pixel[inside]
        values = field[pixel[:,1],pixel[:,0]]
        bad = ~np.isin(values,expected)
        if bad.any():
            p = points[inside][bad]
            print(label,len(p),'unexpected surfaces',p[0].round(2),'...',p[-1].round(2))
        count += len(values)
        misses += int(bad.sum())

    streets = []
    for name,width,_,path in STREETS:
        streets.append(LineString(path).buffer(width*.5,cap_style='flat',join_style='mitre'))
        for a,b in zip(path,path[1:]):
            vector = np.subtract(b,a)
            length = np.linalg.norm(vector)
            centers = np.linspace(a,b,int(length*4)+1)
            radius = np.full(len(centers),width/2)
            if name=='星河街':
                radius = np.interp(centers[:,1],[1283.,1298.],[3.45,5.7])
            normal = vector[::-1]*[-1,1]/length
            # Avoid edge pixels where a half-metre cell straddles the kerb.
            cross = normal*np.linspace(-1,1,17)[:,None]
            points = centers[:,None,:] + cross*(radius-1.)[:,None,None]
            check(points.reshape(-1,2),name,[2,3])

    for i,path in enumerate(WALLS):
        for a,b in zip(path,path[1:]):
            length = np.linalg.norm(np.subtract(b,a))
            points = np.linspace(a,b,int(length*4)+1)
            check(points,f'wall {i}',[3])

    blocks = []
    for x,y,w,d,n,a,palette in BLOCKS:
        box = Polygon([(x+u*w/2,y+v*d/2) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))])
        block = affinity.rotate(box,a)
        if any(block.intersects(other) for other in blocks+streets):
            raise ValueError(f'Overlapping street or building at {x}, {y}')
        blocks.append(block)
    print(f'{len(STREETS)} street runs, {len(WALLS)} fence runs, {len(blocks)} blocks, '
          f'{count} checks, {misses} surface discrepancies')
    if misses:
        raise RuntimeError('Inspect perimeter raster and exposed road widths')


if __name__=='__main__':
    main()
