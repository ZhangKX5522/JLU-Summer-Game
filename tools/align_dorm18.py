"""Residence entrances in campus metres. See references/dorm18.md and doors26.md.

Anchor the retrofit to the actual roof slab of each vestibule, not to
the displaced roof icons on the oblique map. b's outward normal is -Y.
"""
from math import atan2, cos, sin, radians, pi
from functools import lru_cache
import bpy
import bmesh
import numpy as np
from core import Batch, mat, glass, glass2, steel, silver, warm, paving, plinth, trim, brick

NUM="零一二三四五六七八九"


@lru_cache(None)
def glyph(letter):
    curve=bpy.data.curves.new("公寓楼名字模","CURVE")
    curve.dimensions='2D'
    curve.fill_mode='BOTH'
    curve.extrude=.023
    for contour in OUTLINES[letter]:
        path=curve.splines.new('POLY')
        path.points.add(len(contour)-1)
        path.use_cyclic_u=True
        for point,(x,y) in zip(path.points,contour):
            point.co=(x*.001-.5,.5-y*.001,0.,1.)
    ob=bpy.data.objects.new("公寓楼名字模",curve)
    bpy.context.collection.objects.link(ob)
    ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh=ev.to_mesh()
    xyz=np.array([v.co[:] for v in mesh.vertices])
    faces=[tuple(f.vertices) for f in mesh.polygons]
    lo,hi=xyz.min(0),xyz.max(0)
    # Keep the short strokes of 一 and 二 in the middle of their em.
    xyz=(xyz-(hi+lo)*.5)/max(hi-lo)
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob,do_unlink=True)
    bpy.data.curves.remove(curve)
    return xyz,faces


def portal(b,title,group,number,style):
    gold,bronze,brown,blue,sand,gray,ivory,aqua,light,blush,stone=style
    south=group=='南'
    wen=group=='文'
    north=group=='北'
    # Keep the pull bars behind the top tread plus the avatar's radius.
    depth=-1.14 if south else (-.46 if wen else -1.04)
    w=7.92 if south else (5.8 if wen else 10.14)
    wide=north or (south and number==7)
    if south and number==7: w=10.38
    height=3.58 if south else (3.30 if wen else 3.72)
    glass_span=5.16 if south else (4.62 if wen else 6.12)
    face=1.64 if south else (1.58 if wen else 2.33)
    wall=stone if wide else (blush if wen else ivory)
    if north:
        # Slab and plinth in a single shallow rise above the approach.
        b.box(0,.22,.059,w+.48,4.98,.138,plinth)
        for s in (-1,1):
            b.box(s*4.08,-.36,1.90,2.02,.94,3.76,wall)
            b.box(s*4.08,-.87,.30,2.09,.18,.54,gray)
            b.box(s*4.08,-.592,2.38,.42,.73,1.44,light)
            b.box(s*4.08,-.95,2.38,.56,.087,1.61,bronze)
            b.box(s*4.08,-1.01,2.38,.34,.067,1.49,light)
            b.box(s*4.44,-1.74,1.91,.40,.40,3.64,sand)
            b.box(s*4.44,-1.74,.35,.48,.48,.45,gray)
        b.box(0,-.22,3.68,w,4.37,.43,sand)
    elif wen:
        b.box(0,-.07,3.224,w,2.97,.362,brown)
        for s in (-1,1):
            b.box(s*2.675,0,1.53,.61,1.05,3.02,wall)
            b.box(s*2.675,-.563,1.53,.132,.17,3.03,bronze)
            b.box(s*2.646,-.32,.42,.65,.47,.39,gray)
            # Paired drainpipes on a warm, rendered wall.
            b.tube((s*6.58, .706,.27),(s*6.58,.706,19.80),.074,ivory)
            for z in range(1,20,4):
                b.tube((s*6.58,.706,z),(s*6.58,.706,z+.059),.09,bronze)
    elif south and number==7:
        # The two-storey central return within the grey courtyard.
        b.box(0,0,3.735,11.16,3.48,.38,wall)
        b.box(0,1.15,5.19,12.27,1.89,3.09,wall)
        b.box(0,1.14,6.77,12.48,2.07,.124,sand)
        b.box(0,.15,5.25,3.48,.14,1.37,ivory)
        b.box(0,.05,5.25,3.28,.12,1.215,glass)
        for x in (-.79,0,.79):b.box(x,-.04,5.25,.087,.08,1.23,silver)
        for s in (-1,1):
            b.box(s*4.89,.45,1.84,2.54,2.21,3.62,wall)
    # Recessed entrance, transom, anodized casements and accessible handles.
    base=.44 if not north else .13
    top=2.717 if wen else 2.81
    b.box(0,-depth+.01,(height+base)*.5,glass_span+.10,.16,height-base,steel)
    b.box(0,-depth-.115,(top+height-.31)*.5,glass_span-.09,.046,height-.31-top,glass2)
    count=6 if north else 4
    pitch=glass_span/count
    for i in range(count):
        x=(i+.5-count/2)*pitch
        b.box(x,-depth-.116,(base+top)*.5,pitch-.114,.054,top-base-.112,glass if i%3 else glass2)
        b.box(x,-depth-.154,base+.91,pitch-.114,.019,.088,aqua)
        b.box(x,-depth-.161,base+.063,pitch-.111,.034,.102,silver)
        if i in (count//2-1,count//2):
            u=x+(-1 if x>0 else 1)*(pitch*.5-.185)
            b.tube((u,-depth-.251,base+.745),(u,-depth-.251,base+1.475),.022,silver,8)
            for z in (base+.805,base+1.40):
                b.tube((u,-depth-.159,z),(u,-depth-.251,z),.019,silver,7)
    for i in range(count+1):
        b.box((i-count/2)*pitch,-depth-.145,(height+base-.31)*.5,.079,.116,height-base-.31,bronze)
    b.box(0,-depth-.151,top,glass_span,.103,.074,silver)
    # Letter rail, folded drip lip and downlights. Keep the existing treads.
    pale=wen and number in (4,7)
    ink=(sand if pale else brown) if wen else (gray if number==7 and south else bronze)
    if pale:
        # Light folded canopy, deep bronze castings and an offset wall plaque.
        gold=mat('文苑 · 古铜字','795023',.31,.48)
        b.box(0,-.26,3.,w-.09,2.42,.127,ivory)
        b.box(2.669,-.73,2.51,.593,.09,.359,blue)
        b.box(2.67,-.78,2.51,.505,.027,.031,ivory)
        for x in (-4.625,4.625):
            for j in range(2):
                z=4.42+j*3.38
                b.box(x,.774,z,1.029,.58,.711,ivory)
                for k in range(8):b.box(x,.476,z+.245-k*.069,.878,.028,.032,gray)
                for s in (-1,1):b.box(x+s*.365,.715,z-.38,.047,.71,.062,steel)
                b.tube((x+.421,.65,z+.297),(x+.533,.824,z+.75),.026,ivory)

    b.box(0,-face+.07,height,w,.31,.681,ink)
    b.box(0,-face-.093,height+.347,w+.071,.10,.046,silver)
    b.box(0,-face-.10,height-.336,w+.062,.109,.035,bronze)
    for x in (-.39*w,-.29*w,.29*w,.39*w):
        b.box(x,-face-.088,height,.014,.009,.62,steel)
    for x in (-.30*w,0,.30*w):
        b.tube((x,-face+.50,height-.319),(x,-face+.50,height-.358),.123,bronze,8)
        b.tube((x,-face+.50,height-.355),(x,-face+.50,height-.362),.089,light,8)
    for i,ch in enumerate(title):
        xyz,faces=glyph(ch)
        v=xyz*.487
        b.geom(np.column_stack((v[:,0]+(i-2)*.64,-face-.121-v[:,2],v[:,1]+height)),faces,gold)
    # Blue enamel address plate with a satin reveal, reader and notice case.
    if not wen:
        u=glass_span*.5+.34
        b.box(u,-depth-.056,1.85,.58,.077,.377,silver)
        b.box(u,-depth-.108,1.85,.539,.046,.332,blue)
        xyz,faces=glyph(NUM[number])
        v=xyz*.222
        b.geom(np.column_stack((v[:,0]+u,-depth-.146-v[:,2],v[:,1]+1.85)),faces,ivory)
        b.box(u,-depth-.115,1.32,.205,.092,.338,steel)
        b.box(u,-depth-.168,1.37,.149,.017,.093,aqua)
        b.box(-u,-depth-.076,1.774,.488,.088,.72,gray)
        b.box(-u,-depth-.128,1.774,.438,.026,.65,ivory)
        for j in range(6):
            b.box(-u,-depth-.146,1.971-j*.073,.328 if j else .221,.009,.016,gray)


def north_blocks(style):
    gold,bronze,brown,blue,sand,gray,ivory,aqua,light,blush,stone=style
    # Match campus.campus_blocks exactly. Entrance of low wings faces the
    # forecourt to the south. Tall towers open onto Dingxin East Road.
    for number,(x,y,w,d,a) in enumerate(((-349.2,363.3,74.,136.,-1.7),
            (-354.,82.3,74.9,122.3,0.),(-233.,368.3,78.5,136.3,1.1),
            (-240.2,95.7,81.8,142.3,-1.4)),1):
        title='北苑'+NUM[number]+'公寓'
        b=Batch(title+' · 北苑外墙与南庭')
        a=radians(a)
        b.at(x,y,0,a)
        high=number>2
        if not high:
            # Cross wing between the two wells, including the PV roof.
            b.box(0,0,8.64,w-33.92,15.66,17.28,brick)
            b.box(0,0,17.32,w-33.82,16.05,.53,sand)
            for s in (-1,1):
                for i in range(5):
                    for j in range(11):
                        b.box((j-5)*3.37,7.841*s,1.85+3.45*i,1.81,.12,1.87,glass2)
                        b.box((j-5)*3.37,7.936*s,1.85+3.45*i,.099,.09,1.87,trim)
            for s in (-1,0,1):
                for k in range(-6,7):
                    b.box(2.73*k,s*(d/2-8.4),17.67,2.595,12.1,.112,glass2)
            b.flat(0,d*.5+6.22,.096,w-18.,12.51,paving)
            p=b.tr(0,d*.5+1.60)
            rotation=a+pi
        else:
            p=b.tr(w*.5+1.6,0)
            rotation=a+pi*.5
        # Pilasters between the original bays keep the lower windows visible.
        for s in (-1,1):
            bays=int(d/3.68)
            for i in range(0,bays+1,3):
                v=-d/2+d*i/bays
                b.box(s*(w/2+.112),v,3.42,.34,.42,6.84,sand)
                if high:b.box(s*(w/2+.086),v,23.64,.28,.32,33.53,brown)
            b.box(s*(w/2+.207),0,6.94,.26,d,.205,sand)
            for z in range(12 if high else 6):
                b.box(s*(w/2+.128),0,z*3.46+.78,.29,d,.101,trim)
            for t in (-1,1):
                b.box(s*(w/2+.04),t*(d/2-.53),3.47,.38,1.105,6.94,sand)
        b.at(*p,rotation)
        b.flat(0,-5.61,.071,8.80,11.38,paving)
        for k in (-1,1):b.flat(k*4.068,-5.61,.077,.129,11.38,gray)
        portal(b,title,'北',number,style)
        b.finish()


# (building number, roof centre, outward XY normal, length to the public walk).
# Positions are campus metres. Map Y increases south. Geometry anchors are
# checked against these numbers again after the original wing recipe runs.
NANYUAN = {
    1: (-312.69, 974.87, -.168, -.986, 8.6),
    2: (-203.94, 954.42, -.134, -.991, 14.1),
    3: (-296.82, 1071.25, -.197, -.980, 15.1),
    4: (-171.39, 1050.87, -.182, -.983, 12.3),
    5: (-271.59, 1161.70, -.174, -.985, 6.5),
    6: (153.33, 1021.58, -.514, -.858, 19.4),
    7: (-68.54, 994.78, .345, .939, 9.4),
    8: (-69.86, 1013.61, -.215, -.977, 5.3),
    9: (22.66, 979.89, -.230, -.973, 11.4),
}


def on_approach(x, y):
    """Leave room for pedestrians and for reading the sign across the road."""
    for a,b,u,v,length in NANYUAN.values():
        dx,dy=x-a,y-b
        if -1.<dx*u+dy*v<max(12.,length+1.) and abs(dx*v-dy*u)<3.25:
            return True
    return False


def rebuild_nanyuan(south):
    """Re-run the original mitred wings, retaining exactly one door per hall.

    Choosing the vestibule at window-generation time fills all former door
    openings and suppresses windows at the new positions. The assembly also
    regenerates its canopy, landing, lamps and three collision-indexed steps.
    Preserve the already realigned streets, auxiliary blocks and mesh owners.
    """
    import gym
    import re

    # gym._wing uses a stable seed for each distinct run of walls.
    # Each item maps a wing seed to the span index and exposed side of it.
    entrances={1:{0:1}, 4:{0:-1}, 6:{0:1}, 8:{0:1},
               9:{1:1}, 10:{1:1}, 11:{1:1}, 12:{1:1}, 14:{1:1}}
    original=gym._wing

    def revised(batch,*args,**kwargs):
        if batch.name.split(' · ')[1] in south:
            kwargs['vestib']=entrances.get(kwargs['seed'],{})
        original(batch,*args,**kwargs)

    materials={m.name:m for m in bpy.data.materials}
    try:
        gym._wing=revised
        rebuilt=gym.dorms()
    finally:
        gym._wing=original
    replaced=set()
    for obj in rebuilt:
        name=re.sub(r'\.\d{3}$','',obj.name)
        key=name.split(' · ')[1]
        if key in south:
            owner=bpy.data.objects[name]
            assert owner!=obj and key not in replaced,name
            old=owner.data
            for i,m in enumerate(obj.data.materials):
                obj.data.materials[i]=materials[re.sub(r'\.\d{3}$','',m.name)]
            owner.data=obj.data
            if old.users==0:bpy.data.meshes.remove(old)
            owner.data.name=name
            replaced.add(key)
        mesh=obj.data
        bpy.data.objects.remove(obj,do_unlink=True)
        if mesh.users==0:bpy.data.meshes.remove(mesh)
    assert replaced==set(south),replaced
    bpy.context.view_layer.update()


def panelled_facade(bm,mesh):
    """Dark ground floor and ash-grey panels on Nanyuan 7–9.

    Split only the solid wall faces, including the sawtooth returns. Windows,
    mullions, reflective glass, gutters and the roof seals stay independent.
    No coplanar skin over the old finish and no change to the footprints.
    """
    wallids={i for i,m in enumerate(mesh.materials)
             if m.name.startswith(('宿舍白釉砖','宿舍细灰缝'))}
    trim={i for i,m in enumerate(mesh.materials) if m.name.startswith('宿舍白釉砖')}
    cement={i for i,m in enumerate(mesh.materials) if m.name.startswith('水泥面')}
    upper=len(mesh.materials)
    mesh.materials.append(PANELS[0])
    mesh.materials.append(PANELS[1])
    walls=[]
    for f in bm.faces:
        if f.material_index in cement and f.normal.z>.99 and f.calc_area()>60.:
            # The exposed plinth is below the knee, not as high as the sill.
            if abs(f.calc_center_median().z-1.02)<.001:
                for v in f.verts:v.co.z=.44
        if f.material_index not in wallids or abs(f.normal.z)>.01:continue
        z=[v.co.z for v in f.verts]
        if min(z)>.26 or max(z)<6.5 or f.calc_area()<5.:continue
        f.material_index=upper
        walls.append(f)
    assert walls,mesh.name
    edges={e for f in walls for e in f.edges}
    bmesh.ops.bisect_plane(bm,geom=walls+sorted(edges,key=lambda e:e.index),dist=.0001,
                           plane_co=(0.,0.,3.14),plane_no=(0.,0.,1.))
    for f in bm.faces:
        if f.material_index==upper and f.calc_center_median().z<3.14:
            f.material_index=upper+1
        elif f.material_index in trim:
            # The original recipe also used the old glazed brick for jambs,
            # parapets and narrow window trim. Finish the deep door reveals
            # to match the dark plinth, and keep the other returns light.
            dark=f.calc_center_median().z<3.26 and f.calc_area()>4.
            f.material_index=upper+int(dark)


def existing(group,idx,ob,style):
    gold,bronze,brown,blue,sand,gray,ivory,aqua,light,blush,stone=style
    m=ob.data
    south=group=='南'
    target=7.921*3.151 if south else 5.66*2.83
    z=3.679 if south else 3.39
    count=0
    if south:
        old=np.empty((len(m.vertices),3),np.float32)
        m.vertices.foreach_get('co',old.ravel())
        remove=[]
    for f in m.polygons:
        # New brickwork follows both faces of every wing. Retire the
        # redundant 2.86 m concrete strips (the old top was 1–3 mm below
        # the brick surface). Both faces of each box use distinct vertices.
        if south and abs(f.normal.z)>.99 and (.025<f.center.z<.027 or .085<f.center.z<.087):
            if m.materials[f.material_index].name.startswith('火烧花岗岩'):
                remove.extend(f.vertices)
                continue
        if f.normal.z<.98 or abs(f.center.z-z)>.012 or abs(f.area-target)>.05:continue
        x,y,_=f.center
        if not south and idx==9 and y<840:continue
        num=idx if south or idx==9 or x < -548 else idx+4  # between the two realigned rows
        label=group+'苑'+NUM[num]+'公寓'
        q,r=[m.vertices[j].co for j in f.vertices[:2]]
        a=atan2(r.y-q.y,r.x-q.x)
        for sign in (-1,1):
            n=(sin(a)*sign,-cos(a)*sign)
            if ob.ray_cast((x,y,2.),(*n,0.),distance=2.)[0]:
                a=atan2(-n[1],-n[0])+pi*.5
                break
        else:raise RuntimeError('Door not found in '+ob.name)
        b=Batch(label+' · 门廊').at(x,y,0,a)
        if south:
            # Original gym._wing model has five glass panels, each with a
            # frame and handle. Remove all 15 boxes before mounting four
            # larger leaves in the same opening. Preserve lintel and lamps.
            dx,dy,h=(old-b.origin).T
            u=dx*b.c+dy*b.s
            v=dy*b.c-dx*b.s
            gone=np.flatnonzero((abs(u)<2.58)&(v>.91)&(v<1.19)&(h>.24)&(h<2.96))
            if len(gone)!=120:raise RuntimeError('Check original door geometry: '+label)
            remove.extend(gone.tolist())
            px,py,nx,ny,length=NANYUAN[num]
            assert abs(x-px)<.015 and abs(y-py)<.015,(label,x,y)
            assert abs(sin(a)-nx)<.002 and abs(-cos(a)-ny)<.002,(label,a)
        if group=='文':
            b.flat(0,-5.44,.091,8.26,11.65,paving)
            for s in (-1,1):
                b.flat(s*3.14,-5.74,.095,.116,10.92,gray)
                b.box(s*3.79,-4.17,.18,.491,6.84,.22,stone)
                for j in range(5):
                    v=-1.41-1.33*j
                    b.tube((s*3.79,v,.27),(s*3.79,v,.56),.141,brown,8,.193)
                    b.ball(s*3.79,v,.59,.219,.197,.124,blush if j%2 else gold,7,3)
        elif south and num not in (6,9):
            # Six and nine meet the new continuous brick courts directly.
            # Leave the original red apron and the high treads untouched.
            # walk17 clips the flat connector back to the road edge.
            b.flat(0,-(4.53+length)*.5,.103,5.20,length-4.53,paving)
        portal(b,label,group,num,style)
        b.finish()
        count+=1
    if south and remove:
        bm=bmesh.new()
        bm.from_mesh(m)
        bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm,geom=[bm.verts[i] for i in remove],context='VERTS')
        if idx in (7,8,9):
            bm.edges.index_update()
            panelled_facade(bm,m)
        bm.to_mesh(m)
        bm.free()
        m.update()
    return count


def apply(root):
    global PANELS
    PANELS=(mat('南苑 · 银灰石立板','d0cec5',.74,noise='e1dfd6',scale=8,bump=.003),
            mat('南苑 · 深灰石立板','616164',.65,noise='737477',scale=8,bump=.003))
    style=(mat('公寓 · 铜字','f4ce85',.29,.52),mat('公寓 · 深古铜铝板','514338',.37,.45),
           mat('公寓 · 绛色门楣','692825',.44,.30),mat('公寓 · 蓝色搪瓷','1b3658',.48),
           mat('公寓 · 暖色砂岩','d7c6aa',.73,0,'f9e5cb',4,.008),
           mat('公寓 · 深灰石材','534f50',.68,0,'726b66',6,.009),
           mat('公寓 · 白灰搪瓷','ede9de',.43,.15),mat('公寓 · 防撞带','368e89',.41),
           warm,mat('公寓 · 陶土涂料','c87853',.72,0,'e39a76',2,.013),
           mat('公寓 · 斧剁石材','676260',.71,0,'938e87',3,.015))
    north_blocks(style)
    south={'六公寓':6,'双院公寓':9,'围合公寓':8,'北侧灰楼':7,'南排连院':5,
           '组团 1':2,'组团 2':1,'组团 3':4,'组团 4':3}
    rebuild_nanyuan(south)
    total=0
    for obj in list(bpy.context.scene.objects):
        if obj.name.startswith('南苑 · ') and obj.name.split(' · ')[1] in south:
            count=existing('南',south[obj.name.split(' · ')[1]],obj,style)
            assert count==1,obj.name
            total+=count
        elif obj.name.startswith('中区 · 生活组团 '):
            total+=existing('文',int(obj.name[-1]),obj,style)
        elif obj.name.startswith('中区 · 南排宿舍'):
            total+=existing('文',9,obj,style)
    assert total==18,total
    print('Residence portals:',total+4,'buildings: 22')

# Custom Wei stele outlines. 1000 units per square, clockwise Y down.
OUTLINES={
    "一":[[(70, 500), (110, 590), (170, 570), (810, 520), (920, 530), (940, 460), (880, 420), (840, 440), (130, 490), (90, 480)]],
    "二":[[(90, 850), (150, 830), (810, 790), (920, 800), (940, 730), (880, 690), (840, 710), (110, 750), (70, 740), (50, 760)], [(240, 360), (300, 340), (650, 290), (760, 300), (780, 240), (720, 200), (680, 220), (260, 270), (220, 260), (200, 280)]],
    "三":[[(160, 850), (820, 800), (930, 810), (950, 750), (890, 710), (850, 730), (120, 780), (80, 770), (60, 790), (100, 870)], [(200, 260), (260, 240), (700, 200), (810, 210), (830, 160), (770, 120), (730, 140), (220, 180), (180, 170), (160, 190)], [(330, 530), (630, 490), (740, 500), (760, 440), (700, 400), (660, 420), (290, 460), (250, 450), (230, 470), (270, 550)]],
    "四":[[(910, 170), (850, 130), (810, 150), (194, 188), (120, 160), (90, 170), (100, 280), (110, 880), (154, 900), (184, 859), (240, 840), (740, 810), (829, 818), (830, 860), (874, 880), (910, 830), (900, 230), (920, 180), (908, 175)], [(200, 250), (340, 240), (340, 380), (300, 510), (220, 630), (200, 680), (300, 620), (390, 530), (420, 390), (440, 233), (530, 227), (530, 590), (580, 630), (720, 630), (780, 610), (790, 550), (760, 390), (700, 540), (630, 540), (610, 500), (629, 220), (780, 210), (815, 213), (820, 270), (828, 742), (810, 730), (770, 750), (200, 780), (189, 777), (180, 257)]],
    "五":[[(260, 220), (390, 211), (390, 290), (354, 432), (240, 440), (200, 430), (180, 450), (220, 520), (280, 500), (338, 495), (257, 814), (100, 820), (60, 810), (40, 830), (80, 910), (140, 890), (830, 860), (940, 870), (960, 810), (900, 770), (860, 790), (724, 795), (780, 430), (768, 429), (710, 390), (670, 410), (446, 426), (497, 204), (700, 190), (810, 200), (830, 150), (770, 110), (730, 130), (220, 160), (180, 150), (160, 170), (200, 240)], [(640, 470), (663, 472), (623, 799), (357, 810), (432, 487)]],
    "六":[[(150, 450), (810, 410), (920, 420), (940, 360), (880, 320), (840, 340), (110, 380), (70, 370), (50, 390), (90, 470)], [(660, 748), (761, 910), (930, 892), (940, 870), (779, 794), (686, 680), (610, 530), (570, 520), (580, 580)], [(565, 238), (590, 162), (489, 70), (400, 60), (489, 250)], [(180, 772), (90, 860), (80, 890), (135, 868), (242, 742), (390, 610), (440, 580), (420, 550), (330, 520), (290, 627)]],
    "七":[[(120, 580), (210, 540), (354, 505), (350, 790), (390, 860), (460, 880), (800, 880), (870, 840), (910, 790), (850, 700), (820, 530), (760, 750), (710, 780), (490, 780), (450, 720), (459, 480), (830, 390), (930, 390), (940, 340), (840, 300), (790, 330), (462, 401), (470, 170), (500, 100), (400, 60), (360, 90), (355, 424), (140, 470), (60, 470)]],
    "八":[[(550, 280), (630, 560), (720, 740), (800, 820), (960, 810), (980, 780), (830, 650), (710, 500), (630, 320), (570, 120), (520, 130)], [(260, 520), (140, 710), (50, 820), (60, 840), (190, 760), (320, 580), (390, 400), (440, 350), (430, 310), (320, 280)]],
    "九":[[(150, 420), (210, 400), (321, 388), (270, 590), (190, 760), (50, 900), (50, 930), (180, 880), (290, 770), (360, 630), (410, 460), (419, 377), (570, 360), (598, 363), (570, 780), (590, 840), (640, 880), (850, 880), (940, 840), (950, 790), (900, 730), (870, 580), (800, 780), (700, 780), (670, 730), (710, 400), (740, 350), (680, 290), (667, 298), (640, 280), (600, 300), (426, 316), (440, 190), (480, 90), (360, 60), (336, 325), (170, 340), (130, 330), (110, 350)]],
    "公":[[(648, 330), (771, 500), (960, 482), (970, 458), (792, 378), (680, 258), (580, 100), (540, 90), (550, 150)], [(210, 760), (140, 790), (190, 890), (370, 840), (705, 786), (780, 910), (850, 880), (850, 780), (780, 690), (630, 580), (570, 570), (672, 733), (290, 760), (530, 470), (540, 440), (420, 400), (330, 610)], [(142, 375), (40, 470), (30, 500), (92, 477), (212, 344), (370, 200), (420, 170), (400, 140), (310, 110), (270, 223)]],
    "北":[[(850, 370), (910, 320), (800, 250), (770, 290), (621, 432), (630, 180), (660, 110), (570, 70), (540, 90), (520, 810), (540, 870), (620, 900), (820, 900), (910, 870), (950, 810), (900, 740), (860, 550), (790, 790), (640, 790), (610, 730), (618, 504)], [(110, 490), (270, 440), (343, 447), (346, 606), (140, 740), (50, 770), (120, 890), (160, 840), (347, 671), (350, 910), (394, 930), (430, 880), (420, 170), (440, 120), (360, 90), (330, 100), (340, 210), (342, 361), (300, 380), (130, 410), (90, 400), (70, 420)]],
    "文":[[(170, 360), (244, 356), (250, 390), (415, 633), (100, 880), (90, 910), (209, 875), (442, 673), (669, 910), (960, 889), (970, 854), (708, 740), (522, 588), (690, 410), (740, 380), (720, 350), (678, 336), (800, 330), (910, 340), (930, 280), (870, 240), (830, 260), (130, 290), (90, 280), (70, 300), (110, 380)], [(626, 338), (590, 491), (497, 566), (294, 354)], [(545, 207), (568, 135), (473, 50), (390, 40), (473, 218)]],
    "南":[[(443, 217), (450, 327), (218, 339), (150, 310), (120, 320), (130, 430), (140, 940), (178, 960), (210, 910), (200, 403), (240, 390), (730, 360), (780, 365), (780, 860), (760, 870), (680, 860), (790, 960), (840, 930), (860, 870), (870, 320), (849, 322), (800, 290), (760, 310), (505, 324), (520, 300), (515, 214), (780, 200), (890, 210), (910, 160), (850, 120), (810, 140), (512, 154), (510, 120), (530, 70), (460, 40), (430, 50), (440, 157), (160, 170), (120, 160), (100, 180), (140, 250), (200, 230)], [(443, 578), (451, 666), (310, 680), (270, 670), (250, 690), (290, 750), (350, 730), (453, 717), (460, 880), (498, 900), (530, 850), (524, 707), (580, 700), (690, 710), (710, 670), (650, 630), (610, 650), (522, 659), (520, 610), (538, 566), (580, 560), (690, 570), (710, 530), (650, 490), (610, 510), (310, 540), (270, 530), (250, 550), (290, 610), (350, 590)], [(470, 510), (492, 503), (535, 462), (630, 480), (680, 450), (660, 420), (570, 390), (530, 425), (510, 472), (480, 480)], [(355, 420), (300, 410), (355, 528), (403, 521), (418, 473)]],
    "苑":[[(770, 424), (770, 590), (750, 600), (670, 590), (780, 690), (830, 660), (850, 600), (860, 370), (834, 373), (800, 350), (760, 370), (594, 399), (550, 390), (546, 394), (510, 390), (500, 810), (530, 880), (620, 910), (910, 900), (960, 840), (910, 770), (870, 650), (810, 810), (620, 810), (590, 740), (598, 461), (730, 420)], [(610, 320), (659, 227), (820, 220), (930, 230), (950, 180), (890, 140), (850, 160), (691, 166), (730, 80), (620, 50), (591, 170), (383, 179), (380, 90), (270, 70), (288, 183), (110, 190), (70, 180), (50, 200), (90, 270), (150, 250), (298, 243), (310, 320), (350, 340), (390, 320), (386, 239), (577, 231), (560, 300), (570, 330)], [(386, 454), (360, 550), (290, 710), (200, 810), (70, 900), (100, 920), (240, 860), (360, 750), (430, 630), (490, 460), (480, 420), (461, 424), (410, 390), (370, 410), (280, 440), (262, 435), (300, 400), (350, 370), (330, 340), (240, 310), (200, 412), (120, 548), (50, 630), (40, 660), (84, 639), (170, 520), (231, 464), (260, 500), (320, 480), (340, 450)], [(268, 653), (205, 600), (150, 590), (205, 708), (253, 701)]],
    "寓":[[(480, 290), (461, 296), (280, 310), (240, 290), (210, 300), (228, 512), (220, 520), (229, 529), (230, 540), (262, 560), (320, 540), (463, 526), (465, 616), (226, 628), (160, 600), (130, 610), (140, 720), (150, 940), (188, 960), (220, 910), (212, 676), (230, 670), (466, 656), (469, 744), (270, 770), (310, 850), (491, 803), (502, 810), (508, 799), (636, 766), (657, 813), (707, 805), (723, 756), (657, 700), (600, 690), (616, 724), (529, 736), (527, 652), (730, 640), (770, 644), (770, 860), (750, 870), (670, 860), (780, 960), (830, 930), (850, 870), (860, 590), (821, 594), (800, 580), (760, 600), (526, 612), (524, 520), (620, 510), (709, 518), (710, 530), (742, 550), (770, 500), (760, 360), (780, 310), (775, 308), (780, 300), (720, 260), (680, 280), (489, 294)], [(701, 418), (705, 470), (690, 460), (650, 480), (523, 490), (521, 420), (610, 410)], [(680, 360), (640, 380), (521, 391), (520, 370), (536, 330), (650, 320), (693, 324), (697, 372)], [(462, 495), (290, 509), (286, 458), (340, 440), (460, 427)], [(459, 396), (300, 410), (283, 406), (280, 370), (283, 362), (320, 350), (453, 338)], [(822, 185), (780, 320), (940, 230), (950, 190), (890, 130), (870, 140), (840, 120), (800, 140), (472, 156), (492, 150), (509, 99), (440, 40), (380, 30), (439, 157), (180, 170), (170, 167), (170, 150), (140, 120), (100, 220), (50, 260), (60, 320), (130, 330), (167, 228), (220, 210), (770, 180)]],
}
