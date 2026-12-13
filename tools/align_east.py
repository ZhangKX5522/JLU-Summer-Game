"""Correct the library-facing elevation of No. 3 and the laboratory corner.
Works in the temporary Blender scene. Coordinates follow southeast and east_core.
"""
from math import cos, sin, pi, radians, atan2
import bpy
import bmesh
from core import Batch, glass, glass2, steel, silver, paving, mat, ink
from east_core import Side


def frame(b, site, x=0., y=0., angle=0.):
    X,Y,t=site
    b.at(X+x*cos(t)-y*sin(t),Y+x*sin(t)+y*cos(t),0,t+angle)


def school():
    # Keep the two arched auditoriums, enclosed court and back bar. Remove each
    # front component in full, including its old sign, glazing and collision.
    obj=bpy.data.objects['第三教学楼']
    ox,oy,rot=-939.36,1203.98,radians(146.5)
    mesh=bmesh.new()
    mesh.from_mesh(obj.data)
    def in_front(v):
        u=(v.co.x-ox)*cos(rot)+(v.co.y-oy)*sin(rot)-6
        v=-(v.co.x-ox)*sin(rot)+(v.co.y-oy)*cos(rot)
        return v>3.12 and not (3.9<v<4.5 and 14.78<abs(u)<24.24)
    vertices=[v for v in mesh.verts if in_front(v)]
    bmesh.ops.delete(mesh,geom=vertices,context='VERTS')
    bmesh.ops.delete(mesh,geom=[v for v in mesh.verts if not v.link_faces],context='VERTS')
    mesh.to_mesh(obj.data)
    mesh.free()
    obj.data.update()
    axis=(ox+6*cos(rot)-24.09*sin(rot),oy+6*sin(rot)+24.09*cos(rot),rot+pi)
    b=Batch('第三教学楼 · 图书馆侧通廊')
    frame(b,axis)
    b.flat(0,-6,.082,25.,15.4,paving)
    b.flat(0,9.7,.096,10.4,22.3,paving)
    # Paired classroom masses either side of the open passage. Three vertical
    # joints in each window, transom, opaque sill panels and recessed top bays.
    for s in (-1,1):
        x=19*s
        b.box(x,10.32,7.38,28.42,20.64,14.87,sand)
        b.box(x,10.58,17.38,28.43,20.28,5.31,limestone)
        b.box(x,10.32,.38,28.52,20.85,.77,slate)
        b.box(x,10.32,20.16,28.55,20.55,.30,limestone)
        b.box(x,10.32,20.36,27.87,19.95,.15,slate)
        b.box(x,-.09,14.75,28.47,.36,.24,slate)
        for j,xx in enumerate((8.,12.48,23.16,27.65)):
            xx*=s
            f=Side(b,xx,0)
            for i in range(4):
                h=2.79 if i==0 else 2.09
                z=(2.29,6.05,9.22,12.39)[i]
                f.sheet(0,.026,z,3.45,h+.17,ink)
                f.sheet(0,.056,z,3.21,h,glass2 if (j+i)%3 else glass)
                for k in range(5):
                    f.box((k-2)*.805,.12,z,.082,.112,h+.09,light)
                for hh in [-h/2,h*.21,h/2]:
                    f.box(0,.123,z+hh,3.31,.12,.093,light)
                if i in (1,2):
                    f.box(0,.072,z+1.59,3.28,.152,1.014,sill)
                    for k in (-1,0,1):f.sheet(k*.817,.166,z+1.59,.028,1.02,silver)
            f.curtain(0,4.07,14.95,4.56,5,5,glass2,-.32,light)
        for center in (10.19,25.45):
            for delta in (-4.88,0,4.88):
                b.box((center+delta)*s,-.06,17.33,.48,1.22,4.97,limestone)
            b.box(center*s,-.29,19.78,10.41,1.56,.68,sand)
        # Two stair shafts with tall fin walls and a thin aerial above them.
        sx=s*17.63
        b.box(sx,-.67,11.66,3.55,2.18,23.32,slate)
        Side(b,sx,-1.77).curtain(0,3.23,.41,22.44,2,14,glass2,.051,silver)
        for z in (4.01,7.86,11.72,15.47,19.33):
            b.box(sx,-1.91,z,3.23,.081,.57,sill)
        b.box(sx,-.69,23.32,3.97,2.73,.51,limestone)
        b.box(s*19.91,6.12,13.11,1.06,16.35,26.22,sand)
        b.box(s*15.51,8.92,12.15,.728,17.84,24.30,limestone)
        b.tube((s*19.91,-1.88,26.22),(s*19.91,-1.88,29.01),.064,silver,7,.035)
        b.box(s*17.59,6.73,21.49,4.19,14.81,3.48,slate)
        b.box(s*32.62,5,10.29,1.62,10.22,20.64,sand)
        side=Side(b,s*33.24,10.34,90*s)
        side.curtain(-6*s,3.78,.41,19.31,3,15,glass2,.218)
        for u in (-2.8,.88,4.56,8.24):
            for j in range(5):
                side.curtain(s*u,1.97,.98+j*3.92,2.19,2,2,glass2,.04,light)
        for f in (Side(b,s*4.79,10.15,-90*s),Side(b,s*19.05,20.69,180)):
            for k in range(5):
                for j in range(5):
                    f.sheet((k-2)*3.61,.091,j*3.84+2.25,2.46,2.21,glass)
                    f.sheet((k-2)*3.61,.125,j*3.84+2.25,.074,2.23,silver)
    # The lobby is on the far side of the covered passage, beyond the garden.
    Side(b,0,52.4).curtain(0,11.26,.18,4.32,9,2,glass2,.146,steel)
    b.box(0,51.55,4.45,13.83,2.04,.31,slate)
    for i in range(5):b.box((i-2)*1.73,52.11,1.62,.083,.27,3.01,silver)
    b.flat(0,38,.156,7.34,30.68,paving)
    # Recessed connecting bridge, uninterrupted route into the courtyard below.
    b.box(0,8.58,13.68,9.83,5.66,11.62,slate)
    for f in (Side(b,0,5.74),Side(b,0,11.44,180)):
        f.curtain(0,9.61,8.82,10.34,7,7,glass,.12,steel)
        for z in (8.44,12.04,15.42,19.09):
            f.box(0,.153,z,9.73,.26,.71,sill)
    # Rectangular canopy with an actual skylight cut-out over the passage.
    cx,cy,R=0.,2.22,2.67
    L,Y=5.69,4.22
    angles=[i*pi/22 for i in range(44)]+[atan2(y,x)%(2*pi) for x in (-L,L) for y in (-Y,Y)]
    angles.sort()
    def limits(t):
        u,v=cos(t),sin(t)
        edge=min(L/max(1.e-6,abs(u)),Y/max(1.e-6,abs(v)))
        return [(cx+u*r,cy+v*r,h) for r,h in [(R,20.79),(edge,20.79),(edge,20.11),(R,20.11)]]
    for t,u in zip(angles,angles[1:]+angles[:1]):
        p,q=limits(t),limits(u)
        for j in range(4):
            k=(j+1)%4
            b.face([p[j],p[k],q[k],q[j]],limestone if j!=2 else slate)
        b.tube(p[0],q[0],.078,silver,5)
    for s in (-1,1):
        b.box(10.58*s,2.21,20.44,10.01,8.46,.67,limestone)
        for i in range(3):
            b.box((6.14+i*3.47)*s,-2.24,20.15,.29,5.1,.53,slate)
    b.box(0,-4.68,20.57,31.66,.58,1.03,slate)
    b.box(0,-3.56,20.67,31.53,2.95,.223,limestone)
    return b.finish()


def lab():
    old=bpy.data.objects['逸夫教学楼北侧 | 玻璃弧厅、连廊与格栅']
    b=Batch('麦克德尔米德实验室 · 角厅与玻璃锥体')
    site=(-887.,687.,radians(171.))
    frame(b,site)
    # Rear spines connect the two laboratory wings. The inward-facing front is
    # recessed behind the colonnade. Each end projects beyond the glazed lobby.
    for x0,x1,y0,y1 in ((6,22,-17.42,49),(-9,6,3.01,49),(22,28.20,-17.42,.29),(28.20,75,-32.64,-15.42)):
        w,d=x1-x0,y1-y0
        x,y=(x0+x1)/2,(y0+y1)/2
        b.box(x,y,7.85,w,d,15.81,limestone)
        b.box(x,y,.48,w+.16,d+.16,.92,slate)
        b.box(x,y,15.85,w+.09,d+.09,.32,sand)
        b.box(x,y,16.08,w-.21,d-.24,.188,roof)
    # Main street faces feature projected metal brise-soleil on paired braces.
    for f,w in [(Side(b,-9,26,-90),46),(Side(b,51.6,-32.64),46.8)]:
        n=11
        for i in range(n):
            x=(i-(n-1)/2)*w/n
            f.box(x,.10,7.31,3.37,.29,13.65,sand)
            for j in range(3):
                z=2.55+3.81*j
                f.curtain(x,1.88,z-1.21,2.34,2,2,glass2,.293,silver)
                f.box(x,.514,z+1.32,3.65,1.58,.116,slate)
                for s in (-1,1):f.line(x+s*1.43,.24,z+.54,x+s*1.43,1.18,z+1.28,.059,steel)
                for k in (-1,0,1):f.sheet(x+k*.84,.28,z+1.84,.57,.149,ink)
            f.curtain(x,w/n-.35,13.45,2.01,4,2,glass,.14,steel)
            f.box(x-w/(2*n),.23,14.32,.38,.67,2.79,limestone)
        f.box(0,.34,15.82,w+.2,1.15,.96,limestone)
    for f,n in [(Side(b,6.5,49,180),7),(Side(b,75,-16.2,90),7),(Side(b,22,24.8,90),11),
                 (Side(b,51.6,-15.42,180),11),(Side(b,-1.5,3.01),3),(Side(b,28.2,-25.03,-90),3)]:
        for j in range(n):
            x=(j-(n-1)/2)*4.06
            for i in range(4):
                f.sheet(x,.061,2.44+3.78*i,2.18,2.11,glass2)
                f.sheet(x,.085,2.44+3.78*i,.062,2.13,silver)
                f.sheet(x,.089,2.94+3.78*i,2.18,.069,silver)
    for f,w in [(Side(b,6,-7.205,-90),20.43),(Side(b,17.1,-17.42),22.2)]:
        f.curtain(0,w-.46,13.42,2.11,15,3,glass,.12,silver)
        f.curtain(0,w-.69,1.31,10.96,14,7,glass2,.146,steel)
        f.box(0,.53,15.94,w+.5,1.29,.87,limestone)
        f.box(0,.29,12.91,w+.56,.79,.95,limestone)
        f.box(0,1.55,4.32,w-.16,3.04,.17,steel)
        for j in range(6):
            x=(j-2.5)*3.11
            f.line(x,2.92,4.41,x,.4,6.15,.045,silver)
            f.box(x,.42,2.81,.119,.21,2.87,bright)
        for j in (-1,1): f.box(j*(w*.5-.92),.34,7.013,1.88,.93,13.97,limestone)
    # Broad platform cut to the width of the pedestrian entrance.
    for i in range(7):
        x0,y0=-13.93+i*.542,-37.8+i*.542
        b.box((x0+28.1)/2,(y0-3.8)/2,.15+i*.168,28.1-x0,-3.8-y0,.171,slate if i<6 else stone)
    b.box(9.35,-.41,.657,37.5,6.78,1.174,stone)
    b.flat(6.6,-18.1,.072,44.91,44.26,paving)
    # Continuous open frame around a recessed court. Glass canopy between rails.
    for f,w in ((Side(b,-9.14,-15.70,-90),37.42),(Side(b,9.61,-34.44),37.52)):
        f.box(0,-2.85,16.03,w,5.68,.17,overhead)
        for e in (0,-5.75): f.box(0,e,16.27,w+.31,.53,.93,limestone)
        for j in range(6):
            x=(j/5-.5)*w
            f.box(x,-2.87,15.96,.15,5.67,.25,steel)
            for v in (.0,-5.65):
                if v<0 and j%2==0:continue
                b.tube(f.p(x,v,1.12),f.p(x,v,15.95),.267,silver,14)
                for z in [1.27,15.52]: b.tube(f.p(x,v,z),f.p(x,v,z+.24),.329,steel,14)
    # The cone starts on the entrance terrace, with a perforated metal upper
    # section and an open strut cage that supports the small separate cap.
    x,y=-.11,-24.28
    def point(t,z,off=0):
        r=6.28-.225*(z-1.19)+off
        return x+r*cos(t),y+r*sin(t),z
    n=36
    for j in range(n):
        a,c=j*2*pi/n,(j+1)*2*pi/n
        b.face([point(a,1.19),point(c,1.19),point(c,10.1),point(a,10.1)],blue)
        b.tube(point(a,1.21,.06),point(a,10.15,.06),.054,steel,5)
        for k in range(7):
            z=1.25+k*1.46
            b.tube(point(a,z,.04),point(c,z,.04),.061,steel,5)
        for k in range(20):
            z=10.11+k*.334
            b.face([point(a,z),point(c,z),point(c,z+.215),point(a,z+.215)],silver)
        for t in (a,(a+c)/2):b.tube(point(t,10.09),point(t,16.82),.036,bright,4)
        if j%4==0:b.tube(point(a,16.72),point(a,24.04,.311),.067,bright,7)
        for z in (10.1,16.74):b.tube(point(a,z),point(c,z),.105,steel,6)
    b.tube((x,y,23.88),(x,y,24.07),1.58,steel,24)
    b.tube((x,y,24.04),(x,y,27.96),1.56,burnished,24,.023)
    bpy.data.objects.remove(old,do_unlink=True)
    return b.finish()


def apply(root):
    global sand,limestone,slate,sill,light,stone,roof,bright,blue,burnished,overhead
    sand=mat('三教 · 浅褐石材','c4b5a3')
    limestone=mat('三教 · 乳白石材','dcd8cf')
    slate=mat('三教 · 暖灰石材','989793')
    sill=mat('三教 · 银灰铝板','9ba6ac',.43,.24)
    light=mat('三教 · 浅色窗框','d7d9d7',.41,.24)
    stone=mat('实验室 · 浅灰花岗岩','c1bdb6')
    roof=mat('实验室 · 屋面卷材','7b7e81')
    bright=mat('实验室 · 亮面金属','d0d4d7',.28,.45)
    blue=mat('实验室 · 蓝绿色玻璃','245666',.17,.48)
    burnished=mat('实验室 · 暖色钢帽','b79369',.38,.45)
    overhead=mat('实验室 · 廊顶面板','7e9a99',.25,.43)
    for ob in (school(),lab()):
        print(ob.name,len(ob.data.loop_triangles),'triangles')
    bpy.context.view_layer.update()
