"""Qing Lake walks. All XY values use the Blender ground axes.
Use the actual water boundary, including its previous corner subdivision.
The only closed timber promenade is at the north basin.
"""
import math
from math import cos, sin, atan2, tau
import bpy
import bmesh
import numpy as np
from core import Batch, mat, steel, silver, paving, stone, plinth, sidewalk, dk, warm

def boundary(name):
    ob=next(o for o in bpy.context.scene.objects if o.name.startswith(name+' · 风浪位移'))
    count,rem=divmod(len(ob.data.vertices)-1,104)
    assert rem==0
    xy=np.array([tuple(ob.matrix_world@v.co)[:2] for v in ob.data.vertices[-count:]])
    # Winding is clockwise here; the left normal points out of the lake.
    if np.sum(xy[:,0]*np.roll(xy[:,1],-1)-xy[:,1]*np.roll(xy[:,0],-1))>0:
        xy=xy[::-1]
    return xy

def normals(p):
    tangent=np.roll(p,-1,0)-np.roll(p,1,0)
    return np.stack((-tangent[:,1],tangent[:,0]),1)/np.linalg.norm(tangent,axis=1)[:,None]

def equal(p,n):
    closed=np.vstack([p,p[:1]])
    s=np.r_[0,np.linalg.norm(np.diff(closed,axis=0),axis=1).cumsum()]
    ticks=np.linspace(0,s[-1],n,endpoint=False)
    return np.column_stack([np.interp(ticks,s,x) for x in closed.T])

def clear_mesh(prefix, remove):
    o=next(o for o in bpy.context.scene.objects if o.name.startswith(prefix))
    bm=bmesh.new()
    bm.from_mesh(o.data)
    faces=[f for f in bm.faces if remove(f,o.data.materials[f.material_index].name)]
    assert faces,prefix
    bmesh.ops.delete(bm,geom=faces,context='FACES')
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()
    print('Replaced',len(faces),'faces of',prefix)

def beam(b,p,q,z,width,height,m):
    x,y=p
    u,v=q
    b.box((x+u)/2,(y+v)/2,z,math.hypot(u-x,v-y)+.013,width,height,m,atan2(v-y,u-x))

def wood_surface(b,segments):
    # Real metric coordinates follow a bend without twisting individual planks.
    ob=b.finish()
    mesh=ob.data
    uv=mesh.uv_layers.new(name='Across • along')
    coords=np.array([uv for quad in segments for uv in quad],dtype='f')
    coords[:,1]=1.-coords[:,1]
    assert len(coords)==len(uv.data)
    uv.data.foreach_set("uv",coords.ravel())
    return ob

def shallows(root,edge):
    # Scatter short runs of waterworn stones between the existing boulders.
    # The small mesh shares the main shoreline's wet granite shading pass.
    bank=equal(edge,466)
    bank.astype('<f').tofile(root/'qa'/'northbank.xy')
    stones=Batch('清湖 · 环湖步道 · 北岸浅滩与碎石')
    rng=np.random.default_rng(858)
    for k,(pt,n) in enumerate(zip(bank,normals(bank))):
        density=.61+.27*sin(k*.117)+.23*cos(k*.421)
        if rng.random()>density:continue
        width=rng.uniform(.17,.47)
        for i in range(rng.integers(2,5)):
            radius=width*rng.uniform(.38,1.03)
            u,v=pt+rng.uniform(-.28,.28,2)+n*rng.uniform(-.22,.49)
            stones.ball(u,v,rng.uniform(.065,.138),radius,radius*rng.uniform(.68,1.25),
                        min(radius*.59,.18),stone,6,3,.176)
    stones.finish()

def promenade(root):
    edge=boundary('清湖北岸')
    shallows(root,edge)
    p=equal(edge,256)
    for _ in range(3):
        p=p*.5+(np.roll(p,-1,0)+np.roll(p,1,0))*.25
    t=tau*np.arange(len(p))/len(p)
    # Keep a grass verge at the road pinch point along the north bank.
    offset=3.51+.43*np.sin(t*6)+.24*np.sin(t*11)
    offset=np.minimum(offset,2.74+np.maximum(0,p[:,1]-572)*.29)
    p+=normals(p)*offset[:,None]
    distance=np.linalg.norm(np.roll(p,-1,0)-p,axis=1).sum()
    n=round(distance/1.96)
    p=equal(p,n*2)
    normal=normals(p)
    inner,outer=(p-1.08*normal,p+1.08*normal)
    uv=[]
    b=Batch('北清湖 · 环湖木栈道面层')
    h=.228
    # A bay contains twelve transverse planks with screw pairs and bevels.
    for j in range(n*2):
        k=(j+1)%(2*n)
        a,c,d,e=inner[j],inner[k],outer[k],outer[j]
        assert (c-a)[0]*(e-a)[1]-(c-a)[1]*(e-a)[0]>.52
        b.face([(*u,h) for u in (a,c,d,e)],deck)
        uv.append([(0,6*j),(0,6*j+6),(2.16,6*j+6),(2.16,6*j)])
    wood_surface(b,uv)
    fittings=Batch('北清湖 · 低木护栏、桩基和包边')
    # Open the land side where it meets the two existing paths and overlook.
    gaps=np.array([(134.,618.),(99,628),(66,626),(38,611),(30,591),(120,573),(134,581)])
    # Snap each landing to a post and omit the span on each side of it.
    entrances={2*np.linalg.norm(p[::2]-g,axis=1).argmin() for g in gaps}
    assert len(entrances)==len(gaps)
    for j in range(n*2):
        k=(j+1)%(2*n)
        for sign in (-1,1):
            x=p[j]+normal[j]*1.032*sign
            y=p[k]+normal[k]*1.032*sign
            beam(fittings,x,y,h-.069,.105,.135,honey)
            if j%2:continue
            x=p[j]+normal[j]*.966*sign
            y=p[(j+2)%(2*n)]+normal[(j+2)%(2*n)]*.966*sign
            fittings.tube((x[0],x[1],-.036),(x[0],x[1],.153),.116,foot,8)
            if sign>0 and j in entrances:continue
            a=atan2(*(y-x)[::-1])
            fittings.box(*x,h+.143,.113,.122,.294,honey,a)
            fittings.box(*x,h+.023,.134,.142,.046,steel,a)
            fittings.box(*x,h+.294,.124,.131,.026,gold,a)
            if sign<0 or (j+2)%(2*n) not in entrances:
                beam(fittings,x,y,h+.143,.071,.075,honey)
        if j%2==0:beam(fittings,inner[j],outer[j],.133,.081,.092,steel)
    fittings.finish()
    p.astype('<f').tofile(root/'qa'/'boardwalk.xy')
    print('North promenade',round(distance,2),'metres',n,'bays')
    # Shallow stepped connections to the paths at the south, west and north.
    b=Batch('北清湖 · 接驳步阶')
    for i in sorted(entrances):
        at=p[i]+normal[i]*1.07
        a=atan2(normal[i,1],normal[i,0])
        b.at(*at,0,a)
        b.box(.287,0,.051,.798,2.48,.185,honey)
        b.flat(1.47,0,.087,1.67,2.48,paving)
    b.finish()

def shore_clearance():
    # Remove whole mesh islands rather than clipping holes in the tops of
    # individual stones. The platform is a cut into the old riprap line.
    ob=next(o for o in bpy.context.scene.objects if o.name.startswith('清湖 · 环湖步道与岸线'))
    bm=bmesh.new()
    bm.from_mesh(ob.data)
    remove=[]
    for v in bm.verts:
        if v.tag or not (49.6<v.co.x<72.4 and 645.8<v.co.y<651.44):continue
        if not v.link_faces:continue
        material=ob.data.materials[v.link_faces[0].material_index].name
        if not material.startswith(('灰白花岗岩','灰石压顶')):continue
        island=[v]
        v.tag=True
        for w in island:
            for edge in w.link_edges:
                n=edge.other_vert(w)
                if not n.tag:
                    island.append(n)
                    n.tag=True
        if len(island)<64 and max(p.co.z for p in island)<.91:remove.extend(island)
    if remove:bmesh.ops.delete(bm,geom=remove,context='VERTS')
    bm.to_mesh(ob.data)
    bm.free()
    print('Cleared riprap vertices from the landing',len(remove))

def south(root):
    # The southern shoreline has a red paved path and reeds.
    # Replace the loose path segments. Seat proxies are skipped by the exporter.
    clear_mesh('湖岸 · 芦苇与柳',lambda f,m:m.startswith('红陶步道'))
    edge=boundary('清湖南岸')
    path=edge+normals(edge)*3.61
    b=Batch('南清湖 · 透水红道与浅色收边')
    # The red path curves behind the lookout and meets its landward ramp.
    # Ease into the existing shoreline tangent at both ends.
    x,y=path.T
    u=np.clip((np.abs(x-61.)-10.5)/15.5,0.,1.)
    y+=(643.05-y)*(1.-u*u*(3.-2.*u))*(y<670)
    equal(path,400).astype('<f').tofile(root/'qa'/'southwalk.xy')
    n=normals(path)
    for j in range(len(path)):
        k=(j+1)%len(path)
        for off1,off2,m in [(-1.18,-1.08,plinth),(-1.08,1.08,sidewalk),(1.08,1.18,plinth)]:
            pts=[p+out*d for p,out,d in [(path[j],n[j],off1),(path[k],n[k],off1),
                                        (path[k],n[k],off2),(path[j],n[j],off2)]]
            b.face([(*u,.128) for u in pts],m)
    # Keep the existing interactive bench positions; a paved pull-out follows the path.
    b.at(54.1,785.9,0,-.41)
    b.box(0,0,.056,18.74,6.32,.194,plinth)
    b.flat(0,0,.161,18.28,5.98,paving)
    b.flat(0,4.31,.099,3.14,2.6,sidewalk)
    b.flat(0,9.61,.075,3.14,8.14,paving)
    for s in (-1,1):
        b.flat(0,s*2.86,.167,18.1,.119,foot)
        b.flat(9.03*s,0,.165,.128,5.78,foot)
        b.flat(s*9.73,0,.113,1.83,4.4,stone)
    b.finish()
    # The short timber lookout sits on the isthmus, just east of the white canopy.
    # Its rail rises at each end, unlike the knee-high rails around the north basin.
    b=Batch('双湖之间 · 亲水台面')
    uv=[]
    for x0,x1,y0,y1,z0,z1 in [(-10,10,646.6,650.52,.24,.24),(-2.1,2.1,643.24,646.6,.14,.24)]:
        b.face([(61+x0,y0,z0),(61+x1,y0,z0),(61+x1,y1,z1),(61+x0,y1,z1)],deck)
        uv.append([(0,0),(0,(x1-x0)*6),(y1-y0,(x1-x0)*6),(y1-y0,0)])
    wood_surface(b,uv)
    b=Batch('双湖之间 · 观景台、木栏与缓坡')
    b.box(61,648.56,.061,20,3.92,.304,foot)
    b.flat(61,641.7,.135,4.27,3.35,sidewalk)
    # Stone abutments at the ends of the short landing.
    for x in (50.1,71.9):
        b.box(x,648.53,.085,1.82,3.81,.18,plinth)
    b.path([(61.,641.7),(66.35,635.72),(66.2,626.77)],.115,2.18,paving)
    b.path([(66.35,635.72),(76.,639.),(87.7,646.4)],.118,1.97,sidewalk)
    for x in (51.38,70.62):
        b.tube((x,650.48,.232),(x,650.48,3.124),.086,silver,10)
        b.tube((x,650.48,2.45),(x,650.48,3.04),.117,warm,12)
        b.tube((x,650.48,3.04),(x,650.48,3.143),.132,steel,12)
    for p,q in [((51,650.46),(71,650.46)),((51,646.6),(51,650.46)),((71,646.6),(71,650.46))]:
        beam(b,p,q,.22,.164,.099,honey)
        beam(b,p,q,.39,.077,.09,honey)
        beam(b,p,q,1.22,.137,.093,honey)
        count=round(math.dist(p,q)/.151)
        for j in range(count+1):
            x,y=np.array(p)+(np.array(q)-p)*j/count
            w=.121 if j%13==0 else .049
            b.box(x,y,.76,w,w,1.02 if j%13==0 else .83,honey if j%13==0 else gold)
    for s in (-1,1):
        for j in range(3):
            b.box(61+s*2.066,644.57+1.01*j,.69+.038*j,.108,.118,1.04,honey)
        b.tube((61+s*2.066,644.57,1.18),(61+s*2.066,646.6,1.255),.065,gold,8)
    b.finish()

def canopy():
    # Remove only the old octagonal pavilion, leaving stones and water boundaries alone.
    def roof(f,m):
        p=f.calc_center_median()
        return (p.x-95)**2+(p.y-649)**2<7.6**2 and (p.z>.52 or
                (m.startswith('灰石压顶') and p.z>.23 and len(f.verts)>=4))
    clear_mesh('清湖 · 环湖步道与岸线',roof)
    b=Batch('清湖 · 六角白膜亭与拉索').at(95,649)
    canvas=mat('清湖 · 暖白膜材','eeeae1',.66)
    seam=mat('清湖 · 白色拉带','d4d6d3',.48)
    steelwhite=mat('清湖 · 白漆支撑','deddd4',.42,.24)
    b.tube((0,0,.005),(0,0,.152),8.55,plinth,72)
    b.tube((0,0,.122),(0,0,.168),8.12,paving,72)
    b.tube((0,0,.169),(0,0,8.58),.109,steelwhite,12,.071)
    b.tube((0,0,.165),(0,0,.477),.268,silver,12)
    b.tube((0,0,6.97),(0,0,7.55),.83,canvas,24,.21)
    b.ball(0,0,8.57,.135,.135,.135,silver)
    def ray(a,d,z):return (cos(a)*d,sin(a)*d,z)
    # One doubly-curved fabric patch per span, its boundary follows a sagging cable.
    for i in range(6):
        a=(i+.19)*tau/6
        for s in [-1,1]:
            foot=ray(a+s*.114,7.85,.164)
            b.tube(foot,ray(a,6.83,3.81),.069,steelwhite,9)
            b.box(foot[0],foot[1],.224,.29,.29,.155,dk)
            b.tube(ray(a,6.83,3.81),ray(a+s*.27,8.1,.25),.016,silver,5)
        b.tube(ray(a,6.83,3.81),ray(a,0,8.07),.021,silver,6)
        b.tube(ray(a,6.83,3.71),ray(a,6.83,4.05),.098,steelwhite,9)
        def point(u,t):
            theta=a+tau/6*t
            bend=4*t*(1-t)
            radius=(6.83-1.645*bend)*u
            z=3.63+3.88*(1-u)**2.34+(.18+.585*bend)*u**2
            return ray(theta,radius,z)
        for j in range(14):
            u=.037+.963*j/14
            v=.037+.963*(j+1)/14
            b.tube(point(u,0),point(v,0),.042,seam,6)
            for k in range(14):
                t=k/14
                e=(k+1)/14
                b.face([point(u,t),point(v,t),point(v,e),point(u,e)],canvas)
                if j==13:b.tube(point(v,t),point(v,e),.032,seam,6)
    b.finish()

def apply(root):
    global honey,gold,foot,deck
    honey=mat('木纹肋板 · 防腐木横杆','ab632f',.53)
    gold=mat('木纹肋板 · 黄褐色木帽','c38749',.48)
    foot=mat('栈道 · 深灰石基','655e54')
    deck=mat('北清湖 · 横铺防腐木','bf7a48',.54)
    promenade(root)
    shore_clearance()
    south(root)
    canopy()
    bpy.context.view_layer.update()
