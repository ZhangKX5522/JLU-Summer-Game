"""Move roadside candidates onto the verge, keeping their seating/bike IDs.
The live game additionally checks trees, clearance and nearby intersections.
"""
from pathlib import Path
from math import atan2
import numpy as np
import shapely as sh
from shapely.ops import nearest_points
import subprocess

p=Path('game/street/stops.jlu')
raw=p.read_bytes()
sites=np.frombuffer(raw,'<f').reshape(-1,4).copy()
mask=sh.from_wkb(Path('qa/roads17.wkb').read_bytes())
survey=np.frombuffer(subprocess.check_output(['zstd','-qdc','game/world/survey.jlu']),'B').reshape(4096,6144,2)
verge=mask.buffer(2.65)
keepout=mask.buffer(2.35)
paths=sh.union_all([sh.LineString(np.fromfile('qa/'+path+'.xy','<f').reshape(-1,2)).buffer(2.8) for path in ('boardwalk','southwalk')])
moved=0
for i,(x,y,angle,bike) in enumerate(sites):
    if not keepout.contains(sh.Point(x,y)):continue
    pt=nearest_points(verge.boundary,sh.Point(x,y))[0]
    # Search along and across the verge. Do not choose a water or roof cell.
    v=np.array([pt.x-x,pt.y-y])
    v/=np.linalg.norm(v)
    found=False
    for side in [0,1,-1,2,-2,3,-3,4,-4]:
        for t in (0,.4,.8,1.2,1.6,2.,3.):
            new=np.array([pt.x,pt.y])+t*v+np.array([-v[1],v[0]])*side
            a,b=np.rint(2*(new+[1792,256])).astype(int)
            if paths.contains(sh.Point(new)):continue
            if survey[b,a,1] not in (1,3) or keepout.contains(sh.Point(new)):continue
            if np.linalg.norm(np.delete(sites[:,:2],i,axis=0)-new,axis=1).min()<3.:continue
            sites[i]=(*new,atan2(v[1],v[0]) if bike else atan2(v[0],-v[1]),bike)
            moved+=1
            found=True
            break
        if found:break
if sites.tobytes()!=raw:p.write_bytes(sites.tobytes())
print('Fittings moved off carriageways',moved)
