"""Export only Blender's new 2.0 exterior batches. See references/architecture20.md."""
from io import BytesIO
from pathlib import Path
from struct import pack
import subprocess

import bpy
import numpy as np

OUT=Path(__file__).resolve().parents[1]/'game/facade/architect20.jlu'


def game(points):
    # Same handedness, with a clockwise front face in Godot.
    return np.asarray((points[:,[0,2,1]]*[1.,1.,-1.]),dtype='<f4')


def write(stream,ob):
    mesh=ob.data
    label=ob['campus_batch'].encode('ascii')
    lamps=np.array(ob.get('campus_lamps',[])).reshape(-1,3)
    stream.write(pack('<3I',len(label),int(ob['campus_range']),len(lamps)))
    stream.write(label)
    stream.write(game(lamps).tobytes())

    # Flat splits are intentional. They retain the thin cap profiles and
    # avoid averaging the dark frame normals with their bright outside edge.
    points=np.array([v.co[:] for v in mesh.vertices])
    tx=np.array(ob.matrix_world)
    xyz=game(points@tx[:3,:3].T+tx[:3,3])
    mesh.calc_loop_triangles()
    faces=np.array([t.vertices[:] for t in mesh.loop_triangles])
    mat_ids=np.array([t.material_index for t in mesh.loop_triangles])
    normals=game(np.array([t.normal[:] for t in mesh.loop_triangles])@np.linalg.inv(tx[:3,:3]))
    normals/=np.linalg.norm(normals,axis=1,keepdims=True)
    assert np.isfinite(normals).all()
    tower=label.startswith(b'Tower')
    colors=[]
    surface=[]
    for material in mesh.materials:
        shade=material.node_tree.nodes['Principled BSDF']
        c=material.diffuse_color[:3]
        kind=255
        if tower:
            # Reuse district's photo-aware glass, stone and brick shading.
            name=material.name
            if '玻璃' in name:kind=5
            elif '陶砖' in name:kind=4
            elif any(s in name for s in ['砂岩','石材','石帽','退缝']):kind=12
            else:kind=15
        colors.append([*(v**(1./2.2) for v in c),kind/255.])
        rough=shade.inputs['Roughness'].default_value
        metal=shade.inputs['Metallic'].default_value
        surface.append((rough,2. if material.get('campus_lens') else metal))
    stream.write(pack('<I',faces.size))
    stream.write(xyz[faces[:,::-1]].tobytes())
    stream.write(normals.repeat(3,axis=0).tobytes())
    color=np.array(colors,dtype='<f4')[mat_ids]
    uv=np.array(surface,dtype='<f4')[mat_ids]
    if tower:
        glass=np.rint(color[:,3]*255.)==5
        # The tower's windows all share X/up axes. Match reveals.panes.
        corners=xyz[faces[glass,::-1],:2].copy()
        corners[:,:,0]*=np.sign(normals[glass,2,None])
        span=np.ptp(corners,axis=1)
        uv[glass]=span
        uv2=np.zeros((len(faces),3,2),dtype='<f4')
        uv2[glass]=(corners-corners.min(axis=1)[:,None,:])/span[:,None,:]
        assert np.isfinite(uv2).all() and glass.sum()==98
    stream.write(color.repeat(3,axis=0).tobytes())
    stream.write(uv.repeat(3,axis=0).tobytes())
    if tower:stream.write(uv2.tobytes())
    print(label.decode(),'triangles',len(faces),'lamps',len(lamps))


def export():
    objects=sorted([o for o in bpy.context.scene.objects if o.get('campus_batch')],
                   key=lambda o:o['campus_batch'])
    assert len(objects)==8
    stream=BytesIO()
    stream.write(pack('<I',len(objects)))
    for ob in objects:
        write(stream,ob)
    raw=stream.getvalue()
    data=subprocess.check_output(['zstd','-c','-q','-13'],input=raw)
    OUT.write_bytes(pack('<I',len(raw))+data)
    print('Wrote',OUT,len(data)+4,'bytes')


if __name__=='__main__':
    export()
