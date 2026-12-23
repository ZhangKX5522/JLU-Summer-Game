"""Material-preserving ground cuts in world XY, followed by the raised walk."""
import json, os, subprocess
from collections import defaultdict
import bpy, bmesh, numpy as np
from mathutils import Vector
from core import Batch, sidewalk, paving, mat, asphalt, line, yellow

def apply(root):
    q=root/'qa'
    grey=mat('火烧花岗岩 · 南苑灰地砖','80898f',.86,noise='9ba3a7',scale=7,bump=.005)
    attached=[]
    branches=[]
    extras=[]
    levels=[]
    low=[]
    for ob in bpy.context.scene.objects:
        if ob.type!='MESH' or ob.name.startswith(('校园路网 · 变宽','树 ·','草叶','校园人物','长椅','篮球 ·','足球 ·')):continue
        m=ob.data
        if not m or not m.polygons:continue
        # Read planar, near-ground faces only. No roofs or riser normals.
        t=np.asarray(ob.matrix_world)
        v=np.empty((len(m.vertices),3),'f')
        m.vertices.foreach_get('co',v.ravel())
        v=v@t[:3,:3].T+t[:3,3]
        if len(v)==0 or v[:,2].min()>.35:continue
        xyz=np.empty((len(m.polygons),3),'f')
        m.polygons.foreach_get('center',xyz.ravel())
        z=xyz@t[2,:3]+t[2,3]
        for i in np.flatnonzero((z>.001)&(z<.35)):
            f=m.polygons[int(i)]
            if abs(f.normal.z)<.88 or f.area<.001:continue
            surf=m.materials[f.material_index].name
            p=v[list(f.vertices)]
            if np.ptp(p[:,2])>.0001:continue
            if (surf.startswith(('柏油','沥青路')) and f.area>10) or surf.startswith('北清湖 · 横铺防腐木'):
                attached.append(p[:,:2].tolist())
            # Thin legacy flagstones are below the general clipping band.
            # Only the edges near physical walks are retained by paving38.
            if (.010<z[i]<.028 and f.area>.08 and f.normal.z>.88
                    and surf.startswith(('火烧花岗岩','红陶步道','东区步道','学院步道','广场 ·','陶土铺装'))
                    and not ob.name.startswith(('西北门','中心运动场','明志路','外围 · ','硅谷大街','清湖桥'))):
                low.append((ob.name,int(i),round(float(z[i]),5),p[:,:2].tolist()))
            if z[i]<.028 or f.area<.004 or z[i]>.205:continue
            if not surf.startswith(('火烧花岗岩','红陶步道','东区步道','学院步道','广场 ·','五月花 · 红色石材','门墙 · 砂岩接缝','北门 · 暖灰花岗岩','陶土铺装','修剪的草地','草甸','灰石压顶','鼎新南广场','法学楼 · 铺','逸夫 · 铺')):continue
            # The two 4 x 94 m gate walks extend into the new cross streets.
            # Trim only their top slabs. Keep pillars and the island intact.
            if (ob.name.startswith('西北门 · 硅谷大街') and surf.startswith('红陶步道')
                    and .083<z[i]<.085 and abs(f.area-376.)<.05):
                extras.append((ob.name,int(i),p[:,:2].tolist()))
            # Exclude foundations, stair faces and the original gate island.
            if ob.name.startswith(('西北门','明志路 · 球场石阶','中心图书馆 · 北侧')):continue
            if (ob.name.startswith(('南苑 · 组团','南苑 · 南排连院'))
                    and surf.startswith('红陶步道') and .092<z[i]<.100):
                branches.append(p[:,:2].tolist())
            # Keep step boxes, grass, sports markings and monuments out of
            # the grade-matching pass. Their previous road clipping remains.
            if (.036<=z[i]<=.165 and f.area>.08 and surf.startswith((
                    '火烧花岗岩','红陶步道','东区步道','学院步道','广场 ·','陶土铺装','法学楼 · 铺','逸夫 · 铺'))
                    and not ob.name.startswith(('中心运动场','中心体育馆','球场','北清湖','南清湖','外围 · ','明志路','鼎新门廊','清湖桥','硅谷大街'))):
                levels.append((ob.name,int(i),round(float(z[i]),5)))
            extras.append((ob.name,int(i),p[:,:2].tolist()))
        # Collect the old garden branches before changing their material.
        # These local slots include the aprons at each staircase, connectors
        # to the road, both inner courts and the path from the blue pavilion.
        if ob.name.startswith('南苑'):
            for slot,mate in enumerate(m.materials):
                if mate.name.startswith('红陶步道') or (ob.name.endswith(' · 门廊')
                        and mate.name.startswith('火烧花岗岩')):
                    m.materials[slot]=grey
    (q/'edges38.json').write_text(json.dumps(low))
    (q/'levels27.json').write_text(json.dumps(levels))
    (q/'patios26.json').write_text(json.dumps(branches))
    (q/'aprons17.json').write_text(json.dumps([attached,extras]))
    subprocess.run([os.getenv('JLU_PYTHON','python3'),str(root/'tools/paving17.py'),str(q)],check=True)
    groups=defaultdict(list)
    for ob,i,poly in json.loads((q/'cut17.json').read_text()):groups[ob].append((i,poly))
    for name,parts in groups.items():
        ob=bpy.data.objects[name]
        mesh=ob.data
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bm.faces.ensure_lookup_table()
        inv=ob.matrix_world.inverted()
        old=[]
        items=[]
        for i,triangles in parts:
            f=bm.faces[i]
            old.append(f)
            h=(ob.matrix_world @ f.verts[0].co).z
            items.extend((tri,h,f.material_index) for tri in triangles)
        bmesh.ops.delete(bm,geom=old,context='FACES')
        for tri,h,material in items:
            f=bm.faces.new([bm.verts.new(inv @ Vector((x,y,h))) for x,y in tri])
            f.material_index=material
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
    cap=Batch('校园路网 · 变宽沥青路端部接缝')
    for tri in json.loads((q/'caps38.json').read_text()):cap.face(tri,asphalt)
    cap.finish()
    courts(q,grey)
    import nanyuan27
    nanyuan27.planting_mesh()
    fore=Batch('逸夫图书馆 · 东侧停车带与入口前场')
    ash=mat('火烧花岗岩 · 逸夫前场浅灰石','acaaa3',.82,noise='c6c5bc',scale=7,bump=.005)
    for kind,height,tri in json.loads((q/'yifu25.json').read_text()):
        fore.face([(x,y,height) for x,y in tri],(asphalt,ash,line,yellow)[kind])
    fore.finish()
    stone=mat('路缘 · 细凿花岗岩','b2aea4',.79,noise='dbd7c9',scale=7,bump=.004)
    side=mat('路缘 · 灰石立面','928f87',.82,noise='aca89e',scale=4,bump=.006)
    join=Batch('校园路网 · 铺地顺坡收口')
    band=mat('火烧花岗岩 · 收口石板','92908a',.8,noise='b2b1aa',scale=5,bump=.004)
    for k,t in json.loads((q/'joints27.json').read_text()):
        join.face(t,(band,side)[k])
    join.finish()
    b=Batch('校园路网 · 人行道与下沉式过街口')
    materials=(sidewalk,paving,stone,side)
    for k,t in json.loads((q/'walk17.json').read_text()):b.face(t,materials[k])
    b.finish()
    bpy.context.view_layer.update()


def courts(q,grey):
    """Create one mesh per site. Empty rings in the paving remain soil."""
    colors=[
        ('火烧花岗岩 · 暖粉棕石板','ae8170','caa797'),
        ('红陶步道 · 透水砖','955e52','bb806b'),
        ('火烧花岗岩 · 银灰长石','a2a09b','bebdb6'),
        ('火烧花岗岩 · 浅米分格','d1c5ac','e5dcc7'),
        ('火烧花岗岩 · 过滤砾带','76716b','92877a'),
        ('火烧花岗岩 · 磨面压边','b6ad9e','cfc8bc'),
        ('路缘 · 石材侧面','7b7467','978d7d'),
        ('火烧花岗岩 · 浅砂岩','c1aa90','d4c1a4'),
    ]
    palette=[mat(label,rgb,.83,noise=tone,scale=7,bump=.005) for label,rgb,tone in colors]
    palette.extend([grey,mat('火烧花岗岩 · 南苑灰地砖分隔带','656d74',.86,noise='868d91',scale=7,bump=.005)])
    palette.extend([mat('火烧花岗岩 · 南苑庭心错缝砖','80898f',.86,noise='9ba3a7',scale=7,bump=.005),
                    mat('火烧花岗岩 · 南苑庭心镶边','5d6871',.86,noise='818a90',scale=7,bump=.005)])
    for name,faces in json.loads((q/'paving26.json').read_text()):
        b=Batch('院落 · '+name+' · 分格铺地与收边')
        for k,points in faces:
            b.face(points,palette[k])
        b.finish()
