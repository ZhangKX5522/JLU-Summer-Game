"""Blender CLI regression check for the baked road network and ground survey.

Run on the source JLU.blend with --disable-autoexec --python-exit-code 1.
The source .blend is never saved. See references/review17.md.
"""
from pathlib import Path
import subprocess
import sys

import bpy
import numpy as np


def road_cross_sections(roads):
    # Match the junction-dependent fillets used by align_routes.streets().
    from align_routes import curve
    junctions=np.array([p for _,_,line in roads for p in (line[0],line[-1])])
    for name,width,line in roads:
        pts=curve(line,23. if width>=8 else 13.,4.2,junctions)
        d=np.r_[0.,np.linalg.norm(np.diff(pts,axis=0),axis=1).cumsum()]
        u=np.arange(0.,d[-1],.25)
        center=np.column_stack([np.interp(u,d,pts[:,i]) for i in (0,1)])
        tangent=np.gradient(center,axis=0)
        normal=tangent[:,::-1]*[-1,1]/np.linalg.norm(tangent,axis=1)[:,None]
        # Avoid the uncertainty at the kerb of a 0.5 m raster.
        offset=np.linspace(-width*.5+.3,width*.5-.3,17)
        yield name,d[-1],center[:,None,:]+normal[:,None,:]*offset[None,:,None]


def main():
    root=Path(__file__).resolve().parents[1]
    sys.dont_write_bytecode=True
    sys.path[:0]=[str(root/'tools'),str(Path(bpy.data.filepath).parent/'source')]
    from align_north import remove_gate_placeholder
    from align_routes import network
    remove_gate_placeholder()
    roads=network()
    packed=root/'game/world/survey.jlu'
    raw=subprocess.check_output(['zstd','-q','-d','-c',str(packed)])
    surface=np.frombuffer(raw,'B').reshape(4096,6144,2)[:,:,1]
    length=0.
    tests=blocked=0
    for name,metres,grid in road_cross_sections(roads):
        pixel=np.rint((grid+[1792,256])*2).astype(int)
        if not ((pixel>=0)&(pixel<[6144,4096])).all():
            raise ValueError(f'{name} leaves the survey')
        h=surface[pixel[:,:,1],pixel[:,:,0]]
        hits=(h==4)|(h==6)|(h==1)
        if hits.any():
            print(name,'roof/water/grass',int(hits.sum()),'samples at',grid[hits][0].round(2),
                  '…',grid[hits][-1].round(2))
        length+=metres
        tests+=hits.size
        blocked+=int(hits.sum())
    print(f'{len(roads)} roads, {length:.1f} m, {tests} samples, {blocked} roof/water/grass hits')
    if blocked:
        raise RuntimeError('Inspect the affected cross sections and rebuild the survey')


if __name__=='__main__':
    main()
