"""Blender 5.3.1 export from JLU Campus 2.2, collection 19 only."""
from io import BytesIO
from pathlib import Path
from struct import pack
import subprocess

import bpy
import numpy as np

OUT=Path(__file__).resolve().parents[1]/'game/facade/architect21.jlu'


def game(points):
    return np.asarray(points[:,[0,2,1]]*[1.,1.,-1.],dtype='<f4')


def write(stream,ob):
    mesh=ob.data
    label=ob['detail21'].encode('ascii')
    lights=game(np.array(ob.get('lamp21',[])).reshape(-1,3))
    mesh.calc_loop_triangles()
    # One indexed corner for each polygon loop. Use the same outward normals
    # and hard edges as the saved Blender mesh, including the mitres & trim.
    matrix=np.array(ob.matrix_world)
    points=np.array([v.co[:] for v in mesh.vertices])
    xyz=game(points@matrix[:3,:3].T+matrix[:3,3])
    count=len(mesh.loops)
    loops=np.empty(count,dtype='<i4')
    mesh.loops.foreach_get('vertex_index',loops)
    xyz=xyz[loops]
    index=np.array([tri.loops[::-1] for tri in mesh.loop_triangles],dtype='<i4')
    ids=np.repeat([p.material_index for p in mesh.polygons],[p.loop_total for p in mesh.polygons])
    normals=np.repeat([p.normal[:] for p in mesh.polygons],[p.loop_total for p in mesh.polygons],axis=0)
    normals=game(normals@np.linalg.inv(matrix[:3,:3]))
    normals/=np.linalg.norm(normals,axis=1,keepdims=True)
    assert np.isfinite(normals).all() and index.max()<count
    color=[]
    surface=[]
    for material in mesh.materials:
        p=material.node_tree.nodes['Principled BSDF']
        color.append([*(v**(1/2.2) for v in material.diffuse_color[:3]),material.get('kind21',0)/8])
        surface.append((p.inputs['Roughness'].default_value,p.inputs['Metallic'].default_value))
    color=np.asarray(color,dtype='<f4')[ids]
    surface=np.asarray(surface,dtype='<f4')[ids]
    glass=color[:,3]==.125
    # Facade space starts at the threshold centre for the parallax shader.
    # Other patches get a local pivot to keep precision in the full campus.
    wall=xyz[glass] if glass.any() else xyz
    pivot=(wall.min(axis=0)+wall.max(axis=0))*.5
    pivot[1]=wall[:,1].min()
    stream.write(pack('<4I',len(label),len(lights),count,index.size))
    stream.write(label)
    for field in (pivot,lights,xyz-pivot,normals,color,surface,index):
        stream.write(field.tobytes())
    print(label.decode(),'triangles',len(index),'lights',len(lights),'origin',pivot)


def export():
    parts=sorted((o for o in bpy.context.scene.objects if o.get('detail21')),key=lambda ob:ob['detail21'])
    assert len(parts)==16
    stream=BytesIO()
    stream.write(pack('<I',len(parts)))
    for ob in parts:write(stream,ob)
    data=stream.getvalue()
    OUT.write_bytes(pack('<I',len(data))+subprocess.check_output(['zstd','-q','-c','-13'],input=data))
    print('Wrote',OUT,OUT.stat().st_size,'bytes')


if __name__=='__main__':
    export()
