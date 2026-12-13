"""North gate and the School of Foreign Languages, in the transient bake scene.

Building-local coordinates are based on the footprint in east_core.north_domes.
Modelling references and uncertainties are listed in references/north.md.
"""
from math import sin, cos, pi, radians, hypot, atan2
import bpy
import bmesh
import numpy as np
from core import Batch, mat, glass, glass2, ink, steel, silver, paving, sidewalk, asphalt, line, yellow


def frame(batch, anchor, x, y, angle=0):
    """Place a facade with X to the viewer's right and -Y toward the street."""
    a, b, theta = anchor
    batch.at(a + x*cos(theta) - y*sin(theta), b + x*sin(theta) + y*cos(theta), 0, theta + angle)


def panel(b, x, y, z, w, h, material):
    b.face([(x-w/2,y,z-h/2),(x+w/2,y,z-h/2),(x+w/2,y,z+h/2),(x-w/2,y,z+h/2)], material)


def lettering(b, curve, x, y, z, w, h, material):
    """Extruded title, fitted using the actual mesh bounds rather than the baseline."""
    curve.extrude = .027
    obj = bpy.data.objects.new('inscription-template', curve)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.update()
    mesh = obj.to_mesh()
    coords = np.asarray([v.co[:] for v in mesh.vertices])
    assert len(coords) > 0
    coords = (coords - (coords.min(0)+coords.max(0))*.5)/np.ptp(coords,axis=0)
    coords *= (w, h, .061)
    b.geom([(x+u,y-d,z+v) for u,v,d in coords], [p.vertices[:] for p in mesh.polygons],material)
    obj.to_mesh_clear()
    bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.curves.remove(curve)


def inscription(b, path, x, y):
    """Trace and stack the four existing brush outlines, including their counters."""
    img = bpy.data.images.load(str(path), check_existing=True)
    w,h = img.size
    data = np.empty(w*h*4, dtype='f')
    img.pixels.foreach_get(data)
    inked = data.reshape(h,w,4)[:,:,0] < .30
    # Walk exposed pixel edges keeping the ink to the left. Split the occasional
    # diagonal pixel contact by taking the tightest left turn.
    for i,(lo,hi) in enumerate(((0,180),(180,430),(430,685),(685,w))):
        mask = np.pad(inked[:,lo:hi],1)
        paths = {}
        for dx,dz in ((0,-1),(1,0),(0,1),(-1,0)):
            rows,cols = np.nonzero(mask & ~np.roll(mask,(-dz,-dx),axis=(0,1)))
            for u,v in zip(cols,rows):
                p = int(2*u+dx+dz),int(2*v+dz-dx)
                q = int(2*u+dx-dz),int(2*v+dz+dx)
                paths.setdefault(p,[]).append(q)
        curve=bpy.data.curves.new('校名原题字','CURVE')
        curve.dimensions='2D'
        curve.fill_mode='BOTH'
        while paths:
            start=p=next(iter(paths))
            loop=[]
            while True:
                loop.append(p)
                options=paths[p]
                if len(options)>1 and len(loop)>1:
                    a,c=loop[-2]
                    options.sort(key=lambda q:(p[0]-a)*(q[1]-p[1])-(p[1]-c)*(q[0]-p[0]))
                q=options.pop()
                if not options: del paths[p]
                p=q
                if p==start: break
            if len(loop)<9: continue
            def simplify(chain):
                x0,z0=chain[0]
                a,c=chain[-1][0]-x0,chain[-1][1]-z0
                distance,j=max((abs(a*(v-z0)-c*(u-x0)),j) for j,(u,v) in enumerate(chain))
                if distance<2.4*max(1,hypot(a,c)):return chain[:1]
                return simplify(chain[:j+1])+simplify(chain[j:])
            k=len(loop)//2
            outline=simplify(loop[:k+1])+simplify(loop[k:]+loop[:1])
            if len(outline)<3:continue
            poly=curve.splines.new('POLY')
            poly.use_cyclic_u=True
            poly.points.add(len(outline)-1)
            for point,(u,v) in zip(poly.points,outline):point.co=(u*.002,v*.002,0,1)
        lettering(b,curve,x,y,9.13-i*1.22,(.76,.91,.92,.83)[i],(.95,.93,1.04,.96)[i],gold)


def text_mesh(b, label, *args):
    curve=bpy.data.curves.new(label,'FONT')
    curve.body=label
    curve.resolution_u=5
    curve.space_character=1.10
    lettering(b,curve,*args)


def arch(b, x, z0, spring, r, rise, front, rim, tall):
    """Masonry surround and glazed tympanum, with separate straight mullions."""
    def p(i, extra, y):
        a=i*pi/14
        return (x+(r+extra)*cos(a),y,spring+(rise+extra)*sin(a))
    for i in range(14):
        b.face([p(i,.095,front),p(i+1,.095,front),p(i+1,0,front),p(i,0,front)],rim)
        b.face([p(i,0,front),p(i+1,0,front),p(i+1,0,front+.09),p(i,0,front+.09)],soffit)
    b.face([p(i,0,front+.088) for i in range(15)],fanlight)
    b.box(x,front+.024,spring,2*r,.113,.08,bone)
    for k in (-1,1):
        b.box(x+k*(r+.043),front+.047,(spring+z0)/2,.096,.10,spring-z0,rim)
    b.box(x,front+.024,spring+rise/2,.058,.064,rise,bone)
    if tall:
        for j in range(3):
            z=z0+j*3.42
            h=min(3.32,spring-z)
            panel(b,x,front+.082,z+h/2,2*r,h,glass if j!=1 else glass2)
            b.box(x,front+.025,z+h/2,.058,.061,h,bone)
            b.box(x,front+.017,z+.75*h,2*r,.086,.074,bone)
            if j<2:
                panel(b,x,front+.062,z+3.15,2*r,.55,fanlight)
                for zz in (2.86,3.42):b.box(x,front+.007,z+zz,2*r,.094,.082,bone)
    else:
        panel(b,x,front+.083,(spring+z0)/2,2*r,spring-z0,glass)
        for k in (-1,0,1):
            b.box(x+k*r*.5,front+.04,(spring+z0)/2,.069,.057,spring-z0,bone)
    b.box(x,front+.012,z0-.052,2*r+.25,.27,.12,rim)


def dome(b, x, y, z, r, central=False):
    n=40 if central else 32
    drum=2.2 if central else 1.17
    b.tube((x,y,z-.24),(x,y,z+drum),r,bone,n)
    if central:
        for i in range(20):
            t=(i+.5)*2*pi/20
            b.box(x+r*cos(t),y+r*sin(t),z+1.07,.105,.69,1.39,fanlight,t)
    for dz,dr,h,m in [(-.06,.21,.18,ivory),(.12,.14,.19,soffit),(.29,.37,.18,bone),(.46,.14,.11,zinc)]:
        b.tube((x,y,z+drum+dz),(x,y,z+drum+dz+h),r+dr,m,n)
    z+=drum+.53
    rise=.87*r
    def pt(i,j):
        a=i*2*pi/n
        t=j*pi/18
        return x+r*cos(a)*cos(t),y+r*sin(a)*cos(t),z+rise*sin(t)
    for i in range(n):
        for j in range(9):
            verts=[pt(i,j),pt(i+1,j),pt(i+1,j+1)]
            if j<8:verts.append(pt(i,j+1))
            b.face(verts,zinc if i%4!=2 else seam)
            if i%2==0 and j<8:b.tube(pt(i,j),pt(i,j+1),.042,bright,5)
    z+=rise
    if central:
        b.tube((x,y,z-.17),(x,y,z+.58),.57,seam,16)
        b.tube((x,y,z+.58),(x,y,z+2.86),1.01,zinc,24,.13)
        for j in range(4):
            b.tube((x,y,z+.6+.41*j),(x,y,z+.68+.41*j),1.024-j*.158,bright,20)
        z+=2.86
    b.tube((x,y,z-.13),(x,y,z+(5.1 if central else 2.51)),.085,seam,8,.026)


def language():
    old=bpy.data.objects['励志路 | 三圆顶转角楼']
    b=Batch('外语楼 · 三穹顶和西式拱廊')
    origin=(-793.,686.,radians(171))
    frame(b,origin,0,0)
    # Concave L-shaped shell cut back on the diagonal to meet the entrance.
    footprint=[(-35,-11.5),(23,-11.5),(35,.5),(35,44.6),(19.85,44.6),(19.85,7.3),(-35,7.3)]
    b.face([(x,y,19.30) for x,y in footprint],felt)
    for i,(x,y) in enumerate(footprint):
        u,v=footprint[(i+1)%len(footprint)]
        b.face([(x,y,-.19),(u,v,-.19),(u,v,19.30),(x,y,19.30)],ivory)
    # Street wings, end pavilions and the clerestory of the central rotunda.
    for x,y,w,d,h in [(-30.68,-6.98,8.74,9.17,22.76),(30.43,40.34,9.22,8.65,22.76),
                      (15.31,-6.35,15.38,10.34,22.83),(29.93,7.63,10.03,14.29,22.83)]:
        b.box(x,y,(h+19.23)/2,w,d,h-19.23,ivory)
        b.box(x,y,h,w+.28,d+.28,.37,bone)
        b.box(x,y,h+.23,w-.46,d-.46,.14,felt)
    # Roof plant and shallow dish reflectors visible over the west eaves.
    for x,y in [(-18.6,-1.4),(5.6,-2.3),(24.8,25.6)]:
        b.box(x,y,19.73,2.27,1.61,.91,soffit)
        b.box(x,y,20.24,2.53,1.78,.14,bright)
        for j in range(8):panel(b,x,y-.819,19.48+.08*j,1.97,.042,seam)
        b.tube((x+2.23,y,19.26),(x+2.23,y,20.78),.104,seam,7)
        b.tube((x+2.23,y,20.67),(x+2.23,y-.37,20.92),.28,bright,16,1.02)
        b.tube((x+2.23,y-.34,20.93),(x+2.23,y-.91,21.14),.037,steel,6)
    dome(b,-30.65,-7.09,23.02,3.52)
    dome(b,30.66,40.27,23.02,3.48)
    dome(b,23.70,-.19,23.15,5.60,True)
    for i,(x,y) in enumerate(footprint):
        u,v=footprint[(i+1)%len(footprint)]
        w=hypot(u-x,v-y)
        frame(b,origin,(u+x)/2,(v+y)/2,atan2(v-y,u-x))
        b.box(0,-.095,2.06,w+.11,.24,4.15,sandstone)
        for h,depth,rise,m in [(.46,.38,.76,plinth),(4.15,.54,.28,bone),(4.40,.34,.17,soffit),
                                (15.02,.43,.17,bone),(15.31,.59,.34,ivory),(15.56,.74,.16,bone)]:
            b.box(0,-depth/2+.049,h,w+.21,depth,rise,m)
        if i==1:
            continue
        for z,m in [(18.91,soffit),(19.19,bone),(19.53,ivory)]:
            b.box(0,-.076,z,w+.12,.47,.22 if z!=19.53 else .47,m)
        if i in (0,2):
            count=7 if i==0 else 6
            for j in range(count):
                cx=w*((j+.5)/count-.5)
                arch(b,cx,.97,2.48,1.96,.79,-.373,plinth,False)
                for k in (-1,1):
                    arch(b,cx+k*1.11,4.66,13.49,.952,1.07,-.223,bone,True)
                    panel(b,cx+k*1.19,-.064,17.12,1.49,1.75,glass2)
                    b.box(cx+k*1.19,-.116,17.12,.057,.09,1.77,bright)
                    b.box(cx+k*1.19,-.17,16.21,1.69,.35,.12,bone)
                if (j==0 if i==0 else j==count-1):
                    for k in (-1.5,-.5,.5,1.5):panel(b,cx+k*.928,-.149,20.86,.464,1.47,glass)
                if (cx>9.1 if i==0 else cx<-9.1):
                    for k in (-1,1):panel(b,cx+k*1.19,-.13,20.73,1.38,1.62,glass2)
            for j in range(1,9):
                z=.33+.44*j
                for k in range(count+1):
                    length=w/count-4.18
                    if k==0 or k==count:length*=.50
                    center=-w/2+k*w/count+(.5*length if k==0 else -.5*length if k==count else 0)
                    panel(b,center,-.23,z,length,.039,soffit)
        else:
            # Courtyard elevations are less documented. Use the visible floor datums.
            n=max(3,round(w/3.64))
            for k in range(n):
                cx=w*((k+.5)/n-.5)
                for j in range(5):
                    z=2.2+3.70*j
                    yface=-.259 if j==0 else -.055
                    panel(b,cx,yface,z,1.94,1.98,glass2)
                    panel(b,cx,yface-.018,z,.075,1.99,bone)
                    panel(b,cx,yface-.022,z+.47,1.94,.078,bone)
                    b.box(cx,yface-.048,z-1.04,2.15,.204,.109,bone)
            for sign in (-1,1):
                p=sign*(w*.5-.64)
                b.tube((p,-.31,.21),(p,-.31,18.96),.084,bright,7)
    frame(b,origin,29,-5.5,pi/4)
    b.box(0,4.26,21,16.96,8.57,4.34,ivory)
    for h,depth in [(22.41,.23),(22.76,.44),(23.13,.65)]:
        b.box(0,-.036,h,17.35,depth,.25,bone)
    # Glazing is split about the masonry belt. A full-height upper ribbon shows
    # behind the tip of the fronton in the doorway photograph.
    for bottom,top in [(1.17,14.78),(15.72,21.59)]:
        for center,span,n in [(0,6.75,7),(-5.32,1.62,2),(5.32,1.62,2)]:
            panel(b,center,-.252,(top+bottom)/2,span,top-bottom,glass)
            for j in range(n+1):
                b.box(center+span*(j/n-.5),-.315,(top+bottom)/2,.079,.128,top-bottom,bright)
            for j in range(round((top-bottom)/1.61)+1):
                h=bottom+(top-bottom)*j/round((top-bottom)/1.61)
                b.box(center,-.317,h,span,.131,.07,bright)
    for s in (-1,1):
        b.box(s*4.16,-.194,2.04,1.42,.65,4.05,sandstone)
        for x in (4.13,6.62):
            b.box(s*x,-2.98,7.27,1.07,1.17,12.41,bone)
            for z,w,h in [(1.65,1.41,1.12),(2.31,1.26,.24),(13.12,1.34,.29),(13.44,1.53,.32)]:
                b.box(s*x,-2.98,z,w,w,h,sandstone if z<2 else ivory)
    for z,d,h,m in [(13.99,4.15,.95,ivory),(14.54,4.26,.22,bone),(14.78,4.47,.24,soffit)]:
        b.box(0,-d/2,z,15.16,d,h,m)
    b.face([(-7.58,-4.17,14.83),(7.58,-4.17,14.83),(0,-4.17,19.13)],sandstone)
    b.box(0,-4.32,15.13,13.93,.32,.24,bone)
    for s in (-1,1):
        for level,y,r,m in [(14.82,-4.32,.35,bone),(15.15,-4.36,.117,soffit),(14.41,-4.26,.136,ivory)]:
            b.tube((s*7.73,y,level),(0,y,level+4.43),r,m,8)
        b.face([(0,-4.22,19.21),(7.59*s,-4.22,14.91),(7.59*s,-.32,14.91),(0,-.32,19.21)][::s],seam)
    text_mesh(b,'1998',0,-4.23,16.35,2.26,.794,ink)
    for i in range(7): b.box(0,-(6.11-.35*i)/2,.14+i*.159,14.88-.24*i,6.11-.35*i,.164,plinth)
    for j in range(5):
        x=(j-2)*1.31
        panel(b,x,-.389,2.54,1.21,2.68,glass2)
        b.box(x+.55,-.446,2.52,.075,.08,2.66,bright)
        b.tube((x+.4,-.572,2.04),(x+.4,-.572,2.84),.032,bright,7)
    b.flat(0,-6.2,.076,21.8,12.7,paving)
    b.flat(0,-20.1,.063,6.48,16.43,paving)
    b.at()
    for j,(p,q) in enumerate([((-734,699),(-832,716)),((-832,716),(-847,643)),((-847,643),(-838,626)),((-838,626),(-837,610)),((-832,716),(-874,737))]):
        b.line(p,q,.059+.004*j,5.22,paving)
    ob=b.finish()
    bpy.data.objects.remove(old,do_unlink=True)
    return ob


def road(b):
    """The gate opens along the diagonal road just north of the language building."""
    # Blend into the prior road network, turning around the existing tree line.
    # Each turn shares a pair of mitered edges with the next segment.
    route=np.array([(3.1,-66.),(2.,-52.),(-5.65,-39.),(-5.55,-31.),(-2.3,-19.),(0.,-6.),(0.,67.),(2.,85.),(2.,102.)])
    d=np.diff(route,axis=0)
    d=d/np.linalg.norm(d,axis=1)[:,None]
    v=np.column_stack((d[:,1],-d[:,0]))
    side=np.vstack((v[0],(v[1:]+v[:-1])/(1+(v[1:]*v[:-1]).sum(axis=1)[:,None]),v[-1]))
    widths=np.array([3.5,3.7,4.,4.,4.5,5.4,5.4,5.4,4.])
    for i in range(len(route)-1):
        def point(j,lateral,z):
            a=route[i+j]+side[i+j]*lateral
            return (a[0],a[1],z)
        for offset,z,material in [(1.79,.059,sidewalk),(0,.075,asphalt)]:
            a,c=widths[i]+offset,widths[i+1]+offset
            b.face([point(0,-a,z),point(0,a,z),point(1,c,z),point(1,-c,z)],material)
        for s in [-1,1]:
            for r,width,m in [(-.27,.089,line),(.022,.152,plinth)]:
                u,v=(widths[i]+r)*s,(widths[i+1]+r)*s
                z=.089 if m==line else .099
                if i in (4,5) and m==plinth:continue
                b.face([point(0,u-width*.5,z),point(0,u+width*.5,z),point(1,v+width*.5,z),point(1,v-width*.5,z)],m)
        length=hypot(*(route[i+1]-route[i]))
        for k in range(int(length/6)):
            start=route[i]+d[i]*(1.1+k*6)
            b.line(start,start+d[i]*3.1,.091,.114,yellow)
    for v in [-14.3,46.,84.]:
        for k in range(-6,7):
            b.flat(k*.716+(-1.66 if v<0 else 1.96 if v>70 else 0),v,.096,.39,3.11,line)
    # Split out a pedestrian path to the small planted square.
    b.flat(-10.6,.32,.089,10.7,9.01,sidewalk)
    b.flat(13.5,1.7,.085,16.4,12.3,paving)
    b.path([(-10.6,4.53),(-11.3,15.6),(-10.77,32.),(-12.1,47.2)],.064,2.58,sidewalk)


def remove_gate_placeholder():
    # mid.network originally put two capped blocks across a different junction.
    obj=bpy.data.objects['中区 · 车行道、人行道及校门']
    mesh=bmesh.new()
    mesh.from_mesh(obj.data)
    blocks=[]
    for v in mesh.verts:
        x,y,z=v.co
        u=(x+790)*cos(radians(-8))+(y-574)*sin(radians(-8))
        w=-(x+790)*sin(radians(-8))+(y-574)*cos(radians(-8))
        if abs(abs(u)-11)<2.56 and abs(w)<2.51 and (z<-.02 or z>6.2):blocks.append(v)
    assert len(blocks)==32, len(blocks)
    bmesh.ops.delete(mesh,geom=blocks,context='VERTS')
    mesh.to_mesh(obj.data)
    mesh.free()
    obj.data.update()


def north_gate(root):
    remove_gate_placeholder()
    b=Batch('北门 · 修正路与致远街')
    axis=(-827.5,602.5,radians(-59))
    frame(b,axis,0,0)
    road(b)
    # West guardhouse, overhanging white tile fascia, glazed seam beneath the
    # slanted granite pylon. North face carries the original calligraphic title.
    granite=mat('北门 · 红褐花岗岩','895342',.51,.06)
    groutline=mat('北门 · 嵌缝','926450',.71)
    tile=mat('北门 · 乳白外墙','d5d8d2',.63)
    ledge=mat('北门 · 深灰石材','675d57')
    b.box(13.09,.62,.163,14.94,5.66,.304,plinth)
    b.box(13.4,.63,.368,13.95,5.07,.239,ledge)
    b.box(13.7,.79,1.749,12.98,4.52,2.73,tile)
    b.box(13.7,.72,.62,13.24,4.74,.56,plinth)
    b.box(13.7,.708,2.01,13.24,4.78,1.845,glass)
    for s in (-1,1):
        y=.7+s*2.42
        for k in range(12):
            b.box(7.14+k*1.193,y,2.,.081,.102,1.95,bright)
        for z in (1.09,2.48,2.90):
            b.box(13.69,y,z,13.21,.106,.107,bright)
        for k in range(5):
            b.box(13.7+s*6.68,.72+(k-2)*1.18,2,.095,.108,1.95,bright)
        b.box(13.7+s*6.68,.72,2.49,.112,4.81,.103,bright)
        b.box(13.7+s*6.68,.72,1.06,.193,4.81,.198,ledge)
    b.box(12.91,.42,3.142,16.66,6.33,.39,soffit)
    b.box(12.91,.42,3.677,16.76,6.45,1.212,tile)
    b.box(12.98,.42,4.34,16.72,6.39,.125,seam)
    b.box(14.37,.82,4.46,12.9,4.52,.102,felt)
    for i in range(69):
        panel(b,4.66+i*.241,-2.824,3.69,.012,1.172,soffit)
    for i in range(1,4):panel(b,12.88,-2.821,3.08+.305*i,16.58,.012,soffit)
    b.box(11.36,-1.667,1.76,3.25,1.78,2.96,granite)
    b.box(11.36,-1.718,.44,3.42,1.85,.32,ledge)
    panel(b,10.48,-2.572,2.02,.47,.99,glass2)
    # True trapezoidal solid with a triangular shoulder that leans over glazing.
    profile=[(9.74,4.19),(12.99,4.19),(12.99,10.95),(10.71,10.09),(8.06,5.71),(9.74,5.71)]
    def prism(y):return [(x,y,z) for x,z in profile]
    b.face(prism(-2.53),granite)
    b.face(prism(-.60)[::-1],granite)
    for j in range(len(profile)):
        k=(j+1)%len(profile)
        b.face([prism(-2.53)[j],prism(-.6)[j],prism(-.6)[k],prism(-2.53)[k]],granite)
    for j in range(7):
        z=4.82+j*.795
        start=9.74 if z<5.71 else 8.08+(z-5.71)*.605
        panel(b,(start+12.99)/2,-2.541,z,12.99-start,.014,groutline)
    b.box(8.90,-1.45,4.95,1.70,1.94,1.48,glass2)
    for x in [8.07,8.66,9.65]:b.box(x,-2.47,4.97,.064,.075,1.54,bright)
    for z in [4.37,5.15,5.66]:b.box(8.86,-2.47,z,1.68,.084,.064,bright)
    b.tube((7.33,-2.32,4.18),(8.08,-2.32,5.73),.074,bright,7)
    inscription(b,root/'game/world/insc.jpg',11.76,-2.594)
    text_mesh(b,'JILIN  UNIVERSITY',14.44,-2.873,3.695,10.60,.743,gold)
    # East booth and shaded pedestrian openings. The gate is presented open.
    b.box(-12.19,.47,1.45,4.76,4.14,2.83,tile)
    b.box(-12.19,.47,1.93,4.84,4.26,1.62,glass2)
    b.box(-12.19,.47,1.06,4.98,4.39,.118,bone)
    b.box(-10.32,.27,3.09,9.89,5.47,.68,tile)
    b.box(-10.32,.27,3.52,9.93,5.48,.19,bright)
    for side in (-1,1):
        for j in range(5):
            b.box(-12.19+(j-2)*1.18,.47+2.164*side,1.92,.076,.06,1.67,bright)
        b.box(-12.19,.47+2.16*side,2.38,4.84,.06,.069,bright)
        for j in range(4):
            b.box(-12.19+2.45*side,.47+(j-1.5)*1.37,1.92,.077,.072,1.71,bright)
        b.box(-5.92,.28+side*1.72,1.44,.36,.39,2.88,tile)
    for x in (-6.15,-7.94,-9.58):
        b.box(x,.11,.63,.22,1.49,.997,steel)
        b.box(x,.11,1.16,.24,1.57,.09,silver)
        b.box(x,-.47,1.256,.196,.264,.13,glass)
    for x in (-5.08,0,5.08):
        b.box(x,0,.614,.38,.53,1.09,steel)
        b.box(x,-.283,.62,.31,.064,.821,yellow)
        for j in range(8):
            b.box(x+.064,0,1.22+j*.38,.102,.121,.38,vermilion if j%2 else bone)
    # Guard rail at both ends, short bollards and stainless pedestrian barriers.
    for x,width in [(-18.15,6.74),(25.17,7.73)]:
        b.box(x,0,.326,width,.43,.65,plinth)
        for i in range(round(width/.24)):
            xx=x-width/2+i*.24
            b.box(xx,0,1.39,.049,.053,1.71,steel)
        for z in (.68,2.14):b.box(x,0,z,width,.081,.082,steel)
    for i in range(6):
        x=7.3+i*2.36
        b.tube((x,-3.26,.08),(x,-3.26,.74),.136,steel,10)
        b.tube((x,-3.26,.60),(x,-3.26,.66),.141,yellow,10)
    return b.finish()


def apply(root):
    global ivory,bone,sandstone,plinth,soffit,fanlight,zinc,seam,bright,felt,gold,vermilion
    ivory=mat('外语楼 · 象牙色外墙','e0ded5',.75)
    bone=mat('外语楼 · 浅色檐口','f4f1e6',.73)
    sandstone=mat('外语楼 · 褐色石材','af9474',.71)
    plinth=mat('北门 · 暖灰花岗岩','9c9385',.69)
    soffit=mat('外语楼 · 檐下阴线','99978e',.76)
    fanlight=mat('外语楼 · 拱窗深色窗芯','28404d',.31,.41)
    zinc=mat('外语楼 · 银灰钛锌板','9aaab7',.335,.58)
    seam=mat('外语楼 · 瓦缝','7e929d',.36,.59)
    bright=mat('外语楼 · 银灰铝框','c7cac7',.29,.48)
    felt=mat('外语楼 · 屋面卷材','878781',.78)
    gold=mat('北门 · 鎏金楼名','ecc35d',.31,.48)
    vermilion=mat('北门 · 红色标识','bf3728')
    for obj in (language(),north_gate(root)):
        print(obj.name, len(obj.data.loop_triangles),'triangles')
    bpy.context.view_layer.update()
