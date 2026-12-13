"""Replace two aerial placeholders south of the courts in the transient Blender scene."""
from math import pi, tau, cos, sin, radians, atan2, hypot
import bpy
import bmesh
from core import Batch, mat, glass, glass2, steel, silver, paving, stone, plinth, dk, ink, warm, font_file

def letter(b, text, x, y, z, width, height, m, side=1):
    # Face the street on local +Y or -Y. Match the brush face in signs.py.
    c = bpy.data.curves.new(text, 'FONT')
    c.font = bpy.data.fonts.load(font_file(), check_existing=True)
    c.body, c.space_character, c.resolution_u, c.extrude = text, 1.16, 5, .017
    o = bpy.data.objects.new(text, c)
    bpy.context.collection.objects.link(o)
    ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = ev.to_mesh()
    left, bottom = (min(v.co[i] for v in mesh.vertices) for i in [0, 1])
    dx, dz = (max(v.co[i] for v in mesh.vertices) - off for i, off in enumerate([left, bottom]))
    points = [(x-side*width*((v.co.x-left)/dx-.5), y+side*1.42*v.co.z,
               z+height*((v.co.y-bottom)/dz-.5)) for v in mesh.vertices]
    b.geom(points, [tuple(f.vertices) for f in mesh.polygons], m)
    ev.to_mesh_clear()
    bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.curves.remove(c)

def strip(b, a, c, z, h, m):
    x,y=a
    u,v=c
    b.face([(x,y,z),(u,v,z),(u,v,z+h),(x,y,z+h)],m)

def beam(b, a, c, z, w, h, m):
    x,y=a
    u,v=c
    b.box((x+u)*.5,(y+v)*.5,z,hypot(u-x,v-y)+.016,w,h,m,atan2(v-y,u-x))

def arcloop(radius, n=96):
    return [(radius*sin(tau*i/n),-radius*cos(tau*i/n)) for i in range(n)]

def belt(b, ring, z, h, m):
    for p,q in zip(ring,ring[1:]+ring[:1]):
        strip(b,p,q,z,h,m)

def skin(b, low, high, z0, z1, m, flip=False):
    n=len(low)
    points=[(*p,z) for ring,z in [(low,z0),(high,z1)] for p in ring]
    faces=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    b.geom(points, [f[::-1] if flip else f for f in faces],m)

def set_palette():
    global alabaster, ivory, siding, slate, zinc, joint, pale, frame, rust, pearl
    alabaster=mat('体育馆 · 浅灰石材','eeeae0',.62)
    ivory=mat('体育馆 · 奶黄色挂板','dfd3ae',.57,.05)
    siding=mat('体育馆 · 米色阴缝','a6997d',.64)
    slate=mat('体育馆 · 深灰花岗岩','747779',.69)
    zinc=mat('体育馆 · 银灰折边','b7c1c5',.32,.43)
    joint=mat('体育馆 · 深灰接缝','48515c',.49,.4)
    pale=mat('体育馆 · 白色金属屋面','dfe3e2',.42,.22)
    frame=mat('场馆 · 香槟竖框','c5beb0',.38,.31)
    rust=mat('食堂 · 红褐面砖','a36150',.79)
    pearl=mat('食堂 · 浅灰色外墙','d1d3ce',.72)

def centre():
    # Two-level perimeter, ring clerestory under a tapered shallow roof.
    b=Batch('中心体育馆 · 悬挑银顶、分带圆厅和双侧副馆').at(-445,956,0,radians(-9.6))
    b.flat(0,-34,.062,81,45,paving)
    b.flat(0,-44,.065,73,22,plinth)
    b.flat(0,13,.06,124,36,paving)
    b.flat(0,32,.059,68,25,paving)
    for x in range(-34,35,4):
        b.flat(x,-44,.072,.044,22,slate)
    for y in range(-54,-32,4):
        b.flat(0,y,.073,72,.042,slate)
    r=29.45
    belt(b,arcloop(r+.16),.03,.46,slate)
    belt(b,arcloop(r),.49,3.81,plinth)
    belt(b,arcloop(r+.4),4.27,9.87,ivory)
    belt(b,arcloop(r+.52),14.12,.88,alabaster)
    belt(b,arcloop(r+.24),15.,3.93,ink)
    for j in range(1,40):
        belt(b,arcloop(r+.422),4.27+j*.245,.024,siding)
    for z in (15.,15.92,16.88,17.78,18.7):
        belt(b,arcloop(r+.39),z,.069,zinc)
    for i in range(96):
        a=tau*(i+.5)/96
        u,v=sin(a),-cos(a)
        angle=tau/96
        def arc(d,off):return (d*sin(a+off*angle),-d*cos(a+off*angle))
        strip(b,arc(r+.038,-.43),arc(r+.038,.43),2.59,1.56,glass if i%5 else glass2)
        strip(b,arc(r+.31,-.486),arc(r+.31,.486),15.02,3.8,glass if i%7 else glass2)
        for k in (-.155,.155):
            x,y=arc(r+.073,k)
            b.box(x,y,3.37,.062,.077,1.6,zinc,a)
        if i%4==2:
            x,y=arc(r+.44,.5)
            b.box(x,y,9.18,.157,.15,9.92,siding,a+angle*.5)
            b.box(x*1.008,y*1.008,16.18,.48,.69,5.87,zinc,a+angle*.5)
            b.box(x*1.008,y*1.008,13.52,.49,.71,.55,joint,a+angle*.5)
            b.tube((x,y,17.97),(x*1.199,y*1.199,18.93),.135,zinc)
    # Hemmed fascia, soffit and standing seams divide the dish into radial panels.
    skin(b,arcloop(28.5),arcloop(37.95),18.78,19.03,zinc)
    belt(b,arcloop(37.95),19.03,.59,pale)
    for r0,z0,r1,z1 in [(37.95,19.62,37.78,19.88),(37.78,19.88,26,22.14),
                          (26,22.14,13,23.82),(13,23.82,.82,24.32)]:
        skin(b,arcloop(r0),arcloop(r1),z0,z1,pale)
        for i in range(96):
            a=tau*i/96
            b.tube((r0*cos(a),r0*sin(a),z0),(r1*cos(a),r1*sin(a),z1),
                   .091 if i%12==0 else .032,zinc,5)
    b.tube((0,0,24.27),(0,0,24.43),.89,zinc,32)
    # Two low halls have rounded outer corners, projecting eaves and tapered struts.
    for side in (-1,1):
        def wing(d):
            ring=[(29.8,-4.5-d),(54,-4.5-d)]
            for y,start in [(1.,-pi/2),(17.,0.)]:
                for j in range(9):
                    a=start+j*pi/16
                    ring.append((54+(5.5+d)*cos(a),y+(5.5+d)*sin(a)))
            ring.append((29.8,22.5+d))
            return [(x*side,y) for x,y in (ring if side>0 else ring[::-1])]
        b.box(26*side,8.7,5.29,8.2,24,10.58,plinth)
        for o,z,h,m in [(0,.04,3.17,plinth),(.12,3.2,6.38,ivory),(.18,9.48,.74,alabaster),
                        (0,10.22,2.86,glass),(1.3,13.06,.69,pale)]:
            belt(b,wing(o),z,h,m)
        for z in (10.34,11.22,12.11,12.95):
            belt(b,wing(.08),z,.066,zinc)
        b.face([(*p,13.75) for p in wing(1.3)],zinc)
        skin(b,wing(.03),wing(1.3),12.94,13.06,slate)
        for j in range(1,25):
            belt(b,wing(.145),3.2+j*.25,.018,siding)
        ring=wing(0)
        for p,q in zip(ring,ring[1:]+ring[:1]):
            x,y=p
            dx,dy=q[0]-x,q[1]-y
            length=hypot(dx,dy)
            if length<.05:continue
            n=max(1,round(length/2.03))
            def at(t,d):return x+dx*t+dy/length*d,y+dy*t-dx/length*d
            for j in range(n):
                strip(b,at((j+.12)/n,.04),at((j+.88)/n,.04),1.74,1.34,glass)
                if j%2==0 and (length>2 or ring.index(p)%3==1):
                    b.tube((*at(j/n,.18),9.65),(*at(j/n,1.18),13.14),.12,zinc,6,.255)
        for j in range(23):
            b.box(side*(31+j*1.11),9,13.77,.06,27.5,.059,pale)
        b.box(side*26,17,4.,.13,8,1.19,glass)
    # Brick PE offices on the opposite side, facing the playing fields.
    b.box(0,30.3,4.4,54,16,8.8,rust)
    b.box(0,38.6,4.3,61.3,7.4,8.6,rust)
    b.box(0,38.6,8.67,61.73,7.84,.22,plinth)
    b.box(0,30.3,8.91,54.5,16,.25,dk)
    for i in range(-10,11):
        x=i*2.91
        for z in [2.22,6.33]:
            if not i or (abs(i)==1 and z<3):continue
            w=1.05 if abs(i)>6 else 2.24
            b.box(x,42.316,z,w,.09,1.75,glass)
            b.box(x,42.39,z-.89,w+.18,.16,.085,plinth)
            b.box(x,42.388,z,.06,.055,1.78,frame)
    b.box(0,42.345,2.52,6.3,.23,3.47,glass)
    for x in range(-3,4):
        b.box(x,42.49,2.55,.085,.12,3.5,silver)
    b.box(0,42.51,3.43,6.3,.14,.105,silver)
    letter(b,'体育馆',0,42.39,5.56,5.8,1.16,ink)
    for j in range(6):
        b.box(0,44.6-.185*j,.12+.157*j,18,4.62-.37*j,.165,stone)
    # Entrance flight has a clear undercroft, landing, projecting glass canopy and twin drums.
    b.box(0,-29.81,7.34,13.8,.8,6.08,glass)
    for k in range(-7,8):
        b.box(k*.95,-30.26,7.76,.081,.14,5.05,zinc)
        if abs(k)<6 and k%2==0:
            for s in (-1,1):
                b.tube((k*.95+s*.125,-30.43,6.21),(k*.95+s*.125,-30.43,7.4),.031,silver)
    for z in [5.27,7.79,8.52,10.15]:
        b.box(0,-30.28,z,13.8,.129,.084,zinc)
    b.box(0,-31.96,10.79,16.2,5.82,.19,zinc)
    b.box(0,-31.99,10.674,15.9,5.71,.063,slate)
    for x in range(-7,8,2):
        b.tube((x,-30.02,12.98),(x,-34.75,10.92),.051,steel)
        b.box(x,-32,10.56,.098,5.67,.145,silver)
    b.box(0,-32.33,4.825,30.2,9.36,.78,slate)
    b.box(0,-32.33,5.22,30.3,9.38,.14,stone)
    for side in (-1,1):
        x=side*14.62
        for ra,rb,z0,z1,m in [(2.52,2.52,.03,.53,slate),(2.14,2.14,.53,5.22,slate),
                               (2.17,2.17,5.22,5.52,joint),(1.93,1.93,5.52,6.88,silver),
                               (2.07,2.07,6.88,7.08,steel),(1.93,2.55,7.08,8.44,zinc),
                               (2.73,2.73,8.44,8.65,frame)]:
            b.tube((x,-35,z0),(x,-35,z1),ra,m,32,rb)
        for j in range(5):
            b.tube((side*(8.5+j*1.33),-36.92,5.3),(side*(8.5+j*1.33),-36.92,6.3),.052,steel)
        for z in (5.6,5.95,6.3):
            b.tube((side*8.35,-36.92,z),(side*14.11,-36.92,z),.047,steel)
        for x in (4,11):
            b.box(side*x,-33,2.29,.64,.75,4.56,slate)
    # 32 risers and one broad landing.
    for j in range(32):
        dz=5.21/32
        y=-50.53+j*.375+(1.94 if j>=16 else 0)
        d=2.32 if j==15 else .379
        b.box(0,y+(d-.379)/2,.081+(j+.5)*dz,16.87,d,dz+.006,stone if j%3 else plinth)
        b.box(0,y-.19,.069+(j+1)*dz,16.87,.029,.032,zinc)
    for x in (-8.36,-4.17,0.,4.17,8.36):
        for y0,y1,z0,z1 in [(-50.53,-44.89,.24,2.68),(-44.89,-42.6,2.68,2.84),(-42.6,-36.92,2.84,5.29)]:
            for dz in (.26,.58,.93):
                b.tube((x,y0,z0+dz),(x,y1,z1+dz),.046 if dz==.93 else .026,steel,7)
            for j in range(5):
                t=j/4
                y=y0+t*(y1-y0);z=z0+t*(z1-z0)
                b.tube((x,y,z-.12),(x,y,z+.93),.043,steel)
            if abs(x)>8:
                strip(b,(x,y0),(x,y1),0,.06,slate)
                b.face([(x,y0,z0),(x,y0,z0-.74),(x,y1,z1-.74),(x,y1,z1)],slate)
    return b.finish()

def hupan():
    """Wide, low dining hall. The residential street is local +Y."""
    b=Batch('湖畔餐厅 · 竖额砖塔、弧形窗与转门').at(-99,862.2,0,radians(-10.3))
    b.flat(0,.2,.044,121,72,paving)
    b.flat(0,33.3,.051,114,9.1,plinth)
    b.flat(0,-32.5,.056,117,8.6,paving)
    b.box(0,0,5.49,111,56,10.98,pearl)
    b.box(0,0,.174,111.11,56.11,.31,slate)
    b.box(0,0,11.03,111.64,56.67,.34,alabaster)
    b.box(0,0,11.22,110.75,55.8,.16,dk)
    # A high projecting volume overlooks the apron at the Qing Lake end.
    # The low service range has narrow pairs, not a band of ribbon windows.
    b.box(-4,-18.46,12.65,61,14.26,3.12,pearl)
    b.box(-4,-18.46,14.26,61.5,14.61,.185,zinc)
    for k in range(15):
        x=(k-8)*3.93
        b.box(x,-11.316,12.68,1.18,.14,1.46,glass)
        b.box(x,-11.18,12.68,.067,.085,1.48,zinc)
        b.box(x,-25.64,12.68,1.38,.13,1.55,joint)
        for j in range(6):
            b.box(x,-25.75,12.08+.218*j,1.34,.09,.057,zinc)
        if k%2:
            b.tube((x,-22,14.29),(x,-22,15.1),.43,zinc,12)
            b.tube((x,-22,15.1),(x,-22,15.23),.64,slate,12)
    for j in range(9):
        b.flat(0,-22.8+5.92*j,11.31,110,.096,zinc)
    for j in range(20):
        b.flat(-53+5.6*j,0,11.32,.096,55.68,zinc)
    for side in (-1,1):
        b.box(0,side*27.93,11.41,111,.21,.48,pearl)
        b.box(55.42*side,0,11.41,.21,56,.48,pearl)
        # The 2026 photograph shows a shallow bow in the lobby, pale ribs and
        # dark spandrels. The towers are open at the top, with white fins.
        for i in range(10):
            x=side*(13.36+2.58*i)
            w=1.415
            strip(b,(x+w/2,28.107),(x-w/2,28.107),.31,9.99,glass if i%4 else glass2)
            b.box(x,28.165,5.29,.047,.08,9.94,zinc)
            for z in (1.37,2.33,3.46,4.62,5.88,7.04,8.35,9.29):
                b.box(x,28.19,z,w,.087,.93 if z in (2.33,7.04) else .063,
                      joint if z in (2.33,7.04) else frame)
            for dx in (-1,1):
                b.box(x+dx*.98,28.19,5.32,.549,.31,10.48,pearl)
        for x in (side*10.15,side*43.41):
            inner=abs(x)<15
            top=12.1 if inner else 11.33
            b.box(x,28.91,top*.5,5.62,4.61,top,rust)
            b.box(x,28.91,.27,5.71,4.71,.44,slate)
            b.box(x,28.91,top+.05,5.65,4.69,.15,plinth)
            b.box(x,28.91,top+.14,5.44,4.54,.047,dk)
            if not inner:continue
            b.box(x,28.91,top+.34,5.69,4.81,.61,alabaster)
            for j in range(13):
                b.box(x+(j-6)*.443,31.1,top+1.958,.153,.396,2.674,alabaster)
            for j in range(10):
                for s in [-1,1]:
                    b.box(x+s*2.68,26.79+.427*j,top+1.958,.27,.162,2.674,alabaster)
            b.box(x,28.91,top+3.45,5.91,4.97,.385,rust)
            b.box(x,28.91,top+3.66,5.97,5.04,.085,zinc)
        # Recessed secondary doors and corner panes.
        for k in range(3):
            x=side*(38.19+k*.93)
            b.box(x,28.088,5.22,.927,.171,9.95,glass)
            b.box(x,28.208,5.22,.082,.097,10.15,zinc)
        b.box(side*39.,29.62,4.28,3.54,3.8,.203,alabaster)
        for z in (2.97,5.36,7.79,10.18):
            b.box(39.08*side,28.297,z,3.03,.22,.067,zinc)
        b.box(50.91*side,28.02,5.67,9.16,.26,11.3,rust)
    namegold=mat('铜字 · 湖畔餐厅竖额','c8873b',.288,.48)
    for j,ch in enumerate("湖畔餐厅"):
        letter(b,ch,11.51,31.314,10.74-j*1.26,.979,.963,namegold)
    def pair(u,v):
        for s in [-1,1]:
            x=u+.53*s
            b.box(x,v,6.47,.806,.1,7.32,glass)
            b.box(x,v-.04,1.5,.84,.09,2.32,glass2)
            for h in (3.07,4.54,5.97,7.43,8.89,10.07):
                b.box(x,v-.069,h,.822,.073,.058,joint)
            b.box(x,v-.085,6.47,.045,.048,7.29,joint)
        b.box(u,v-.088,2.796,2.29,.23,.19,alabaster)
    for k in range(21):
        x=-50+4.91*k
        pair(x,-28.049)
        if k%4==1:b.tube((x+1.8,-28.23,.3),(x+1.8,-28.23,11.44),.082,zinc)
    # East end and the dining hall's forecourt. Rotate to look along the 56 m face.
    for side in [-1,1]:
        b.at(-99,862.2,0,radians(-10.3+side*90))
        if side<0:
            for j in range(-5,6):pair(j*4.41,-55.52)
            for j in (-1,0,1):
                b.box(11.3*j,-55.87,3.55,4.74,1.88,.21,slate)
                for s in [-1,1]:b.box(11.3*j+s*1.95,-55.85,1.78,.36,1.93,3.53,pearl)
            continue
        # West elevation. Thirteen recessed double-height bays with a recessed entry,
        # separate stair light and a corrugated screen behind the overhanging lintel.
        for x in (-22,-18.15):pair(x,-55.546)
        b.box(6.4,-55.72,6.96,42.6,.5,13.92,pearl)
        b.box(6.4,-57.78,13.44,42.6,4.14,1.18,pearl)
        b.box(6.4,-57.6,14.075,42.85,4.7,.118,zinc)
        for x in (-14.11,-10.57,27.15):
            b.box(x,-57.82,6.57,1.21,3.96,13.1,pearl)
        b.box(-12.32,-58.22,6.68,2.12,.22,12.11,glass)
        for j in range(11):
            b.box(-12.32,-58.36,.83+j*1.12,2.18,.115,.082,joint)
        b.box(-12.32,-58.39,6.48,.093,.118,11.76,joint)
        for i in range(14):
            x=-9.755+2.127*i
            b.box(x,-57.82,6.46,.331,3.88,12.91,pearl)
            if i==13:continue
            for z,h in [(1.68,2.16),(7.88,9.68)]:
                b.box(x+1.065,-56.08,z,2.11,.17,h,glass)
            b.box(x+1.065,-57.84,2.89,2.12,3.86,.218,alabaster)
            for j in range(6):
                b.box(x+1.065,-56.28,3.14+1.86*j,2.11,.12,.07,joint)
            b.box(x+1.065,-56.26,6.52,.067,.13,12.,joint)
        for j in range(44):
            b.box(19.5,-58.91,1.13+.263*j,3.18,1.58,.124,alabaster)
        b.box(23.9,-56.11,1.86,5.86,.23,2.94,glass)
        for j in range(5):
            b.box(5.5,-58.22-.18*j,.768-.149*j,44,3.6+1.36*j,.149,plinth)
        b.flat(0,-63,.068,55,13.82,paving)
        b.flat(0,-70.53,.064,56,2.48,mat('红陶步道 · 清湖旁','af8173'))
        for j in range(8):
            b.box(-5+j*3.64,-56.25,14.56,3.51,4.69,.18,joint)
            b.box(-5+j*3.64,-56.25,14.31,.124,3.68,.54,zinc)
    b.at(-99,862.2,0,radians(-10.3))
    blueband=mat('入口 · 蓝腰线','287da8',.33)
    # Twelve vertical window axes share a curved perimeter and a horizontal cap.
    def curve(x):return x,29.36+.58*(1-(x/7.42)**2)
    for i in range(12):
        p,q=curve(-7.44+1.24*i),curve(-7.44+1.24*(i+1))
        strip(b,q,p,5.04,5.34,glass if i%4 else glass2)
        beam(b,p,q,10.93,.55,1.19,pearl)
        beam(b,p,q,11.55,.68,.148,alabaster)
        beam(b,p,q,7.46,.12,1.13,joint)
        b.box(*p,7.78,.093,.18,5.28,frame)
        for z in (5.81,6.94,7.95,9.27,10.36):
            beam(b,p,q,z,.185,.075,zinc)
    for side in (-1,1):
        for i in range(3):
            x=side*(2.46+i*1.95)
            b.box(x,28.37,2.51,1.95,.205,3.76,glass)
            for d in (-.94,0,.94):
                b.box(x+d,28.52,2.63,.077,.11,3.79,ink)
            b.box(x,28.53,3.38,1.95,.13,.132,ink)
            b.box(x,28.54,1.94,1.95,.048,.098,blueband)
            for w in (-.145,.145):
                b.tube((x+w,28.61,1.47),(x+w,28.61,2.36),.022,silver)
        # Side entrance ramp rails.
        for j in range(6):
            b.tube((side*(7.73+j*.88),33.8,.14),(side*(7.73+j*.88),33.8,1.42-j*.105),.032,silver)
        b.tube((side*7.73,33.8,1.42),(side*12.13,33.8,.895),.046,silver)
        b.face([(side*x,y,h) for x,y,h in [(7.68,32.6,.683),(7.68,34.31,.683),(12.18,34.31,.081),(12.18,32.6,.081)]],stone)
    b.box(0,28.51,4.46,14.75,.15,.134,ink)
    b.box(0,28.3,3.91,3.2,.26,1.03,glass)
    for i in range(24):
        a,c=pi*i/24,pi*(i+1)/24
        p,q=(1.55*cos(a),28.56+1.55*sin(a)),(1.55*cos(c),28.56+1.55*sin(c))
        strip(b,p,q,.67,2.62,glass)
        beam(b,p,q,1.94,.044,.103,blueband)
        if i%4==0:b.tube((*p,.68),(*p,3.35),.043,ink)
    b.tube((0,28.56,3.26),(0,28.56,3.57),1.648,joint,32)
    b.tube((0,28.56,.63),(0,28.56,.71),1.58,slate,32)
    # Under-canopy white panels, recessed ceiling lights and nosings.
    for x in (-6.8,-4.6,-2.4,0,2.4,4.6,6.8):
        b.tube((x,31.63,4.593),(x,31.63,4.636),.085,warm,12)
    b.box(0,30.33,4.796,15.56,4.63,.346,alabaster)
    b.box(0,32.69,4.863,15.66,.109,.183,pale)
    for x in range(-6,7):
        b.box(x*1.142,30.35,4.616,.036,4.52,.023,slate)
        if abs(x)==5:b.tube((x,29.68,7.78),(x,32.45,4.99),.026,silver)
    for j in range(4):
        b.box(0,31.96-j*.21,.146+.15*j,15.55,7.93-.42*j,.152,stone)
        b.box(0,35.925-j*.42,.216+.15*j,15.59,.048,.023,slate)
    b.flat(0,37.68,.058,24.4,5.11,paving)
    # A gently splayed plaza joins the dormitory street.
    b.face([(-12.2,39.65,.054),(-5.84,46.21,.054),(5.84,46.21,.054),(12.2,39.65,.054)][::-1],paving)
    return b.finish()

def apply(root):
    # Both placeholder solids and their original aprons belong to one shared mesh.
    obj=bpy.data.objects['教学与宿舍群 · 北苑及体育场西侧']
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    verts=[v for v in bm.verts if v.co.y>790 and -546<v.co.x<-10]
    assert verts and len(verts)<len(bm.verts)//2
    bmesh.ops.delete(bm,geom=verts,context='VERTS')
    bm.to_mesh(obj.data)
    bm.free()
    set_palette()
    for obj in (centre(),hupan()):
        assert not obj.data.validate(), obj.name
        print('South of courts',obj.name,len(obj.data.loop_triangles))
    bpy.context.view_layer.update()
