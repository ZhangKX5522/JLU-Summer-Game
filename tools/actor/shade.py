"""Bake short-range ambient occlusion in Blender on the saved bind pose.
A deterministic cosine-weighted hemisphere is shared by all vertices.
Original color channels are multiplied in linear space before quantization.
"""
import math,struct,sys
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
path=Path(sys.argv[sys.argv.index('--')+1]) if '--' in sys.argv else Path(__file__).resolve().parent/'test/hero.bin'
data=bytearray(path.read_bytes())
n,m,b=struct.unpack_from('<iii',data)
start=12+12*b
verts=[Vector(struct.unpack_from('<fff',data,start+48*i)) for i in range(n)]
normals=[Vector(struct.unpack_from('<fff',data,start+48*i+12)) for i in range(n)]
faces=[struct.unpack_from('<iii',data,start+48*n+12*i) for i in range(m)]
bones=[int(struct.unpack_from('<f',data,start+48*i+40)[0])%64 for i in range(n)]
rays=[]
for j in range(48):
    a=j*2.399963229728653
    r2=(j+.5)/48
    rays.append(Vector((math.cos(a)*math.sqrt(r2),math.sin(a)*math.sqrt(r2),math.sqrt(1-r2))))
for parts in [{0,1,2,3,4,5,6,7,8,10,11,12,13,14,15,18,19,20},{9,16},{17}]:
    buf=[q for q in faces if bones[q[0]] in parts]
    tree=BVHTree.FromPolygons(verts,buf,all_triangles=True)
    print('AO samples',len(rays),'faces',len(buf),flush=True)
    for i,bone in enumerate(bones):
        if bone not in parts or normals[i].length<.0001:continue
        q=Vector((0,0,1)).rotation_difference(normals[i])
        cloth=bone in {0,1,3,4,6,7,10,11,13,14,20}
        o=verts[i]+normals[i]*(.004 if cloth else .0019)
        reach=.052 if cloth else .024
        occluded=0.
        for d in rays:
            h=tree.ray_cast(o,q@d,reach)[3]
            if h is not None:occluded+=1.-(h/reach)**1.25
        k=1.-(.626 if cloth else .493)*(occluded/len(rays))
        idx=start+48*i+24
        c=struct.unpack_from('<fff',data,idx)
        struct.pack_into('<fff',data,idx,*[f*k for f in c])
path.write_bytes(data)
