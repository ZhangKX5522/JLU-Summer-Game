"""Dingxin planting and south Qing Lake inscribed stone. See garden18.md.

Geometry shared by the Blender flight and the Godot extractor. The whorls
and individual shoots are real faces, not view-dependent billboard sprites.
"""
from math import sin, cos, tau, pi
from random import Random
import bpy
from mathutils import Vector
import numpy as np
from core import Batch, mat

LAKE = (69.49, 781.35)
TURN = pi+.28
Z = Vector((0.,0.,1.))

def ray(a):
    return Vector((cos(a),sin(a),0.))

def palette():
    bark=mat('松柏 · 鳞皮云纹','3c281c',.93,0,'815e44',3.2,.036)
    needles=[mat('叶脉 · 油松针簇%d'%i,c,.84,0,d,19,.004) for i,(c,d) in enumerate([
        ('11251d','253d24'),('1e3322','36502b'),('253e26','566831'),
        ('324c28','678138'),('465d30','8c9842')])]
    summer=[mat('叶脉 · 夏树细叶%d'%i,c,.82,0,d,16,.003) for i,(c,d) in enumerate([
        ('23321b','384520'),('283b18','576228'),('3f5623','71792e'),
        ('4b6226','849139'),('667324','afb442')])]
    return bark,needles,summer

def twig(b,p,q,r,d,wood,n=4):
    # Leave the hidden ends open inside the next link.
    w=(q-p).normalized()
    u=w.orthogonal().normalized()
    v=w.cross(u)
    ring=[u*cos(tau*i/n)+v*sin(tau*i/n) for i in range(n)]
    b.geom([x+axis*t for x,t in ((p,r),(q,d)) for axis in ring],
           [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],wood)

def bole(b,rng,bark):
    spine=[]
    for i in range(13):
        spine.append(Z*(i*.53-.09)+ray(i*1.15)*(.021+.003*i))
    for i,(a,c) in enumerate(zip(spine,spine[1:])):
        r=.173-.012*i
        twig(b,a,c,r+.074*(i==0),r-.012,bark,10)
    for i in range(8):
        twig(b,spine[1],ray(i*pi/4)*rng.uniform(.27,.51)-Z*.03,.087,.033,bark,6)
    return spine

def uv(b,points):
    if not hasattr(b,'leafuv'):b.leafuv=[]
    b.leafuv.append((len(b.v),points))

def foliage(b):
    # Per-shoot coordinates in the game's frame: midrib at U=.5, root
    # at V=0. The export path flips Blender's V axis on the way to Godot.
    count=len(b.v)
    ob=b.finish()
    mesh=ob.data
    v=np.zeros((count,2),'f')
    for index,points in b.leafuv:v[index:index+len(points)]=points
    v[:,1]=1.-v[:,1]
    ids=np.empty(len(mesh.loops),'i')
    mesh.loops.foreach_get('vertex_index',ids)
    layer=mesh.uv_layers.new(name='Plant')
    layer.data.foreach_set('uv',v[ids].ravel())
    return ob

def brush(b,p,w,t,ink,rng):
    # At the scale of an 8 m tree each pointed, forked lobe represents a
    # tuft. The two planes split apart in elevation near their tips.
    length=w.length
    u=w.cross(ray(rng.uniform(0,tau))+Z*.7).normalized()*(length*t)
    v=w.normalized().cross(u)
    base=p+w*.43
    uv(b,[(.5,0.),(.09,.39),(.91,.39),(.5,.37),(.45,.91),
          (1.,.78),(0.,.78),(.42,.86),(.49,.38),(.69,1.),(.22,.93),
          (.0,.28),(1.,.27),(.02,.59),(.95,.59)])
    b.geom([p,base-u,base+u,base+v*.58,p+w-u*.18+v*.38,
            p+w*.82+u*1.24,p+w*.85-u*1.34,p+w*.87-v,
            base-v*.51,p+w*1.17+u*.51+v*.51,p+w*1.11-u*.67-v*.28,
            p+w*.29-u*1.14+v*.29,p+w*.28+u*1.09-v*.24,
            base+w*.30-u*1.45+v*.56,base+w*.24+u*1.32+v*.34],
        [(0,1,3),(0,3,2),(0,2,8),(0,8,1),(1,6,3),(3,5,2),
         (8,7,1),(2,7,8),(1,10,3),(3,9,2),(1,4,2),(0,11,3),(0,3,12),(1,13,3),(2,3,14)],ink)

def pine(wood,ink):
    b=Batch('鼎新 · 油松层枝')
    rng=Random(26499)
    spine=bole(b,rng,wood)
    for level in range(10):
        # Whorls are widest a little way above the lowest branches.
        count=8-level//3
        width=(2.,2.25,2.39,2.18,1.87,1.54,1.31,1.19,.93,.66)[level]
        origin=spine[level+2]
        for k in range(count):
            a=level*2.39+tau*(k+rng.uniform(-.24,.24))/count
            u,v=ray(a),ray(a+pi/2)
            l=width*rng.uniform(.75,1.03)
            foot=origin+Z*rng.uniform(-.145,.145)
            elbow=foot+u*l*.47+v*rng.uniform(-.159,.159)+Z*(level*.038-.068)
            end=foot+u*l+Z*(.43+rng.uniform(-.21,.19))
            twig(b,foot,elbow,.053,.031,wood,5)
            twig(b,elbow,end,.033,.008,wood)
            brush(b,elbow-Z*.066,end-elbow,.424,ink[0],rng)
            # Alternate the two ranks of side shoots. Each carries dark
            # inner foliage, a lighter outer tuft and two lateral sprays.
            for j in range(8):
                sign=1 if j%2 else -1
                t=.23+.104*j
                base=foot.lerp(elbow,t*2) if t<.5 else elbow.lerp(end,t*2-1)
                side=v*sign
                shaft=(u*rng.uniform(.18,.38)+side*(.73-t*.46))*min(l*.7,1.)
                tip=base+shaft+Z*rng.uniform(.047,.32)
                twig(b,base,tip,.016,.007,wood,3)
                brush(b,base,tip-base,.48,ink[rng.randrange(2)],rng)
                for h in range(3):
                    shoot=ray(a+sign*(h-.45)+rng.uniform(-.53,.53))*rng.uniform(.18,.42)
                    shoot+=Z*rng.uniform(.17,.52)
                    depth=rng.randrange(1,4)+int(level>6 and h==1)
                    brush(b,base.lerp(tip,.68+.14*h),shoot,.34,ink[depth],rng)
    return foliage(b)

def leaf(b,p,u,v,m):
    # Separate lobes meet along the central vein, leaving small sky holes.
    tip=p+u+Z*(u.length*.08)
    base=p+u*.46
    mid=base+Z*(v.length*.29)
    uv(b,[(.50,0.),(.0,.41),(.50,.44),(1.,.41),(.50,1.),(.14,.71),(.86,.74)])
    b.geom([p,base-v,mid,base+v,tip,p+u*.76-v*.66,p+u*.74+v*.61],
           [(0,1,2),(0,2,3),(1,5,2),(2,6,3),(5,4,2),(2,4,6)],m)

def cluster(b,p,s,ink,rng):
    # An opaque cluster centre with an irregular rim of individual leaves.
    axis=ray(rng.random()*tau)
    brush(b,p-Z*s*.55,(Z+axis*.16)*s,.66,ink[rng.randrange(2)],rng)
    for i in range(12):
        a=i*2.4+rng.random()*.63
        u,v=ray(a),ray(a+pi/2)
        h=i/11
        r=s*(1.-h*.52)
        base=p+u*r*.4+Z*s*(h-.53)
        end=u*r*rng.uniform(.58,1.04)+Z*s*(h*.74-rng.uniform(.08,.43))
        leaf(b,base,end,(v+Z*rng.uniform(-.84,.84))*r*.38,ink[rng.randrange(3)+int(h*2)])

def broadleaf(wood,ink):
    b=Batch('鼎新 · 细叶乔木')
    rng=Random(6194)
    spine=bole(b,rng,wood)
    for j in range(33):
        t=j/32
        origin=spine[2+j*9//33]
        a=j*2.39+rng.uniform(-.28,.28)
        u=ray(a)
        reach=(.96+1.16*sin(pi*(t+.03)))*rng.uniform(.75,1.)
        start=origin+u*.51+Z*.59
        end=origin+u*reach+Z*rng.uniform(1.12,1.69)
        twig(b,origin,start,.068,.044,wood,6)
        twig(b,start,end,.044,.01,wood,5)
        for k in range(8):
            at=start.lerp(end,.124*k)
            d=ray(a+(1. if k%2 else -1.)*rng.uniform(.53,1.92))
            out=at+d*rng.uniform(.18,.57)+Z*rng.uniform(.08,.49)
            twig(b,at,out,.022,.008,wood)
            cluster(b,out,rng.uniform(.35,.56),ink,rng)
    for k in range(15):
        cluster(b,spine[-1]+Z*rng.uniform(.21,.89)+ray(k*2.39)*.41,.48,ink,rng)
    return foliage(b)

def hedge(wood,ink,shade):
    b=Batch('鼎新 · 金叶绿篱与球形灌木')
    rng=Random(6519)
    # Stemmed, clipped topiary interspersed with hedging, as in the
    # oblique view from the edge of the southern court.
    for x in (12.8,18.45,24.5,29.,36.):
        z=rng.uniform(.46,.87)
        twig(b,Vector((x,250.4,0)),Vector((x,250.4,z)),.05,.026,wood,6)
        for i in range(20):
            cluster(b,Vector((x,250.4,z))+ray(2.4*i)*.57+Z*rng.uniform(-.07,.07),
                    .36,shade if x in (12.8,29.) else ink,rng)
    shade_leaf=mat('鼎新 · 绿篱内侧','384c16',.89,0,'60752a',8.4,.045)
    # Shade under small, irregular leaves gives the hedge depth when
    # viewed at grazing angles. The two beds reuse the same local mesh.
    for i in range(145):
        x=10.49+i*.20
        b.ball(x,251.93,.394,.26,.33,.203,shade_leaf,6,3)
        for j in range(4):
            t=rng.uniform(-1.,1.)
            p=Vector((x,251.93+t*.31,.504-.15*t*t))
            brush(b,p,ray(rng.random()*tau)*.15+Z*rng.uniform(.084,.205),.63,ink[rng.randrange(2,5)],rng)
    return foliage(b)

def gardens():
    wood,needles,ink=palette()
    pin=pine(wood,needles)
    oak=broadleaf(wood,ink)
    border=hedge(wood,ink,needles)
    # A reusable prototype per species. All of these trees are on the
    # level Dingxin plinth, not on a continuously varying slope.
    for sign in (-1,1):
        for i,(ob,x,y,sz,w) in enumerate([
                (pin,14.5,247.1,.94,1.09),(oak,21.,248.3,1.05,.88),
                (pin,26.8,248.6,1.12,1.07),(oak,33.7,249.83,.79,.76)]):
            tree=ob.copy()
            tree.location=(sign*x,y,.157)
            tree.scale=(w*(1+sign*.033),w*.94,sz*(1+.025*sign*(-1)**i))
            tree.rotation_euler.z=i*2.51+sign*1.625
            tree['area']='02 · 鼎新楼'
            bpy.context.collection.objects.link(tree)
        row=border.copy()
        row.scale.x=sign
        row['area']='02 · 鼎新楼'
        bpy.context.collection.objects.link(row)
    for ob in (pin,oak,border):
        bpy.data.objects.remove(ob,do_unlink=True)

def apply(root):
    gardens()
    marker(root)
    bpy.context.view_layer.update()

def profile(z):
    # Very shallow rake on the sawn face.
    return -.334+.028*z

def blank(stone,grey,oxide,yan=False):
    # Broad foot, roughly split left shoulder, narrow rounded right summit.
    # Each contour is level except the upper two, which follow the chipped
    # slope. The first two vertices define the front inscription plane.
    b=Batch('晏湖 · 晏湖题石' if yan else '南清湖 · 清湖题石')
    ring=[(-.277,-.334),(.282,-.334),(.363,-.272),(.406,-.13),(.451,.044),
          (.419,.21),(.299,.303),(.114,.34),(-.163,.275),(-.36,.228),
          (-.463,.145),(-.496,-.022),(-.457,-.169),(-.371,-.276)]
    rng=Random(481)
    n=len(ring)
    v=[]
    for i,(z,rx,ry,xc) in enumerate([
        (-.092,1.16,1.09,0.),(.163,1.05,1.07,.002),(.55,.98,.97,-.025),
        (.98,1.,1.03,-.019),(1.432,1.02,.96,-.036),(1.586,.962,.94,-.042),
        (1.732,.722,.68,.065),(1.811,.43,.46,.136),(1.845,.28,.24,.155)]):
        for j,(x,y) in enumerate(ring):
            # Around the inscription the stone remains strictly planar.
            flat=i<=5 and j<=1
            h=z
            if i>=5:h+=x*(.249 if i==5 else .161 if i==6 else .039)+rng.uniform(-.03,.032)
            if 0<i<5 and not flat:h+=rng.uniform(-.081,.086)
            x=x*rx+xc+rng.uniform(-.022,.022)
            y=profile(h) if flat else y*ry+.028*h+rng.uniform(-.034,.031)
            if yan:
                # A lower, broader block with a round left shoulder.
                x=x*1.61-.13*max(0.,h-1.33)
                if i>=5:h=.93*z-.021*abs(x)+rng.uniform(-.013,.013)
                else:h*=.93
                if flat:y=profile(h)
                else:y=(y+.334)*1.31-.334
            v.append((x,y,h))
    faces=[list(range(n-1,-1,-1))]
    for i in range(len(v)//n-1):
        for j in range(n):
            a=i*n+j
            c=i*n+(j+1)%n
            if i<5 and j==0:continue
            faces.extend([(a,c,c+n),(a,c+n,a+n)])
    faces.append([0,1]+[i*n+1 for i in range(1,6)]+[i*n for i in range(5,0,-1)])
    faces.append(list(range(len(v)-n,len(v))))
    b.geom(v,faces,stone)
    ob=b.finish()
    ob.data.materials.append(grey)
    ob.data.materials.append(oxide)
    for f in ob.data.polygons:
        if f.center.y>-.237:
            f.use_smooth=True
            if f.center.x<-.247 or rng.random()<.116:f.material_index=1
    return ob

def lettering(root,ob,yan=False):
    # A solid cutter for each character. The faces inside each incision
    # have their own vermilion pigment in the flight and in the game.
    import bmesh
    font=bpy.data.fonts.load(str(root/'tools/typeface/MaShanZheng-Regular.ttf'))
    try:
        for char,h in ([('晏',1.261),('湖',.73)] if yan else [('清',1.226),('湖',.671)]):
            data=bpy.data.curves.new('字模','FONT')
            data.body=char
            data.font=font
            data.resolution_u=4
            data.extrude=.019
            curve=bpy.data.objects.new('字形',data)
            bpy.context.collection.objects.link(curve)
            me=curve.to_mesh()
            points=np.array([v.co[:] for v in me.vertices])
            points-=.5*(points.max(0)+points.min(0))
            points*=np.array([.377 if yan else .313,.412 if yan else .427,.024])/np.ptp(points,axis=0)
            # The origin of the cutter is just below the plane.
            b=Batch('清湖 · 阴刻字模')
            b.geom([(x-.021,profile(h+y)-z-.004,h+y) for x,y,z in points],
                   [tuple(f.vertices) for f in me.polygons],ob.data.materials[2])
            knife=b.finish()
            curve.to_mesh_clear()
            bpy.data.objects.remove(curve,do_unlink=True)
            bpy.data.curves.remove(data)
            bm=bmesh.new()
            bm.from_mesh(knife.data)
            bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001)
            bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
            bm.to_mesh(knife.data)
            bm.free()
            mod=ob.modifiers.new('刻'+char,'BOOLEAN')
            mod.operation='DIFFERENCE'
            mod.solver='EXACT'
            mod.material_mode='TRANSFER'
            mod.object=knife
            bpy.context.view_layer.update()
            deps=bpy.context.evaluated_depsgraph_get()
            mesh=bpy.data.meshes.new_from_object(ob.evaluated_get(deps))
            ob.modifiers.remove(mod)
            old=ob.data
            ob.data=mesh
            bpy.data.meshes.remove(old)
            tool=knife.data
            bpy.data.objects.remove(knife,do_unlink=True)
            bpy.data.meshes.remove(tool)
            assert sum(1 for f in mesh.polygons if f.material_index==2 and abs(f.center.z-h)<.24)>40,char
    finally:
        bpy.data.fonts.remove(font)

def bank():
    # Keep the flower beds on the landward bank at the paved T junction,
    # clear of the existing lakeside seating and the red perimeter walk.
    b=Batch('南清湖 · 题石脚下夏花')
    stem=mat('清湖 · 花茎','4b622b',.85)
    b.at(*LAKE,.046,TURN)
    rng=Random(105)
    ink=[mat('叶脉 · 清湖岸%d'%i,c,.89) for i,c in enumerate(
        ('392b1d','293f20','3f532c','546632','849138'))]
    colors=[mat('南湖花瓣 · '+str(i),c,.74) for i,c in enumerate(
        ('a92117','d34a22','df8e13','eab73f'))]
    for j in range(-9,10):
        x=j*.305
        y=.47-.025*x*x
        cluster(b,Vector((x,y,.27)),.41,ink,rng)
        if abs(j)<2:continue
        for i in range(4):
            p=Vector((x+rng.uniform(-.115,.115),rng.uniform(-.374,.193),.19))
            cluster(b,p,.249,ink,rng)
            for _ in range(3):
                h=p+Z*rng.uniform(.14,.268)+ray(rng.uniform(0,tau))*.122
                twig(b,p,h,.004,.002,stem,3)
                paint=colors[rng.randrange(2)+2*int(4<abs(j)<8)]
                for k in range(5):
                    a=k*tau/5+i
                    leaf(b,h,ray(a)*.041+Z*rng.uniform(.011,.033),ray(a+pi/2)*.025,paint)
                b.ball(*h,.016,.016,.033,colors[3],4,2)
    ob=foliage(b)
    ob['area']='04 · 清湖'

def marker(root):
    stone=mat('清湖题石 · 浅米磨面','b9aa93',.75,0,'ede4d8',6.8,.0027)
    grey=mat('清湖题石 · 风化侧棱','7e755f',.86,0,'baa88b',3.2,.014)
    oxide=mat('清湖 · 石刻填朱','b21c21',.65,0,'d4302e',12,.002)
    ob=blank(stone,grey,oxide)
    lettering(root,ob)
    ob.location=(*LAKE,.042)
    ob.rotation_euler.z=TURN
    ob['area']='04 · 清湖'
    bank()
    # The little stone sits just off the T fork, west of the seating bay.
    # Only the upper, paved face is surveyed, like the adjoining footway.
    from core import paving
    walk=Batch('南清湖 · 题石旁丁字步道')
    joint=(71.,785.52)
    walk.line((62.05,781.27),joint,.116,2.32,paving)
    walk.line((70.68,785.83),(91.25,775.16),.12,2.29,paving)
    walk.line((90.75,775.12),(91.38,764.34),.115,2.19,paving)
    # Flush trapezoidal landing beside the pale diagonal footpath.
    # Surface finish estimated from campus tile 67_325.
    beige=mat('广场 · 南清湖米褐拼石','ac8d61',.81,0,'c9b794',3.5,.004)
    walk.face([(91.4,774.78,.119),(100.28,772.94,.119),
               (98.42,780.41,.119),(91.69,784.96,.119)],beige)
    walk.line((91.17,775.16),(100.29,772.85),.124,2.26,paving)
    walk.line((71.16,785.18),(68.78,793.78),.123,2.26,paving)
    walk.finish()
    from east import world,A
    second=blank(stone,grey,oxide,True)
    lettering(root,second,True)
    second.location=world(260.,65.3,.039)
    second.rotation_euler.z=A
    second['area']='09 · 五月花、东湖与东门'
