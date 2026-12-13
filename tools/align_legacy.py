"""Cuiwen and Chenyuan, in the in-memory Blender export only.

Local x is east and local y is north. The two axes follow Mingzhi Road,
not the apparent north of the oblique campus map. See references/legacy.md.
"""
from math import cos, sin, pi, radians, atan2
from random import Random
import bpy
import numpy as np
from core import Batch, mat, silver, steel, ink, plinth, dk, paving, stone, warm
from east_core import Side


def lettering(f, text, x, y, z, size, spacing, metal, vertical=False):
    # Use the game's calligraphic subset source and bake real contours.
    from core import font_file
    ft = bpy.data.fonts.load(font_file(), check_existing=True)
    for i, ch in enumerate(text):
        shape = bpy.data.curves.new("Inscription", "FONT")
        shape.body, shape.font, shape.resolution_u, shape.extrude = ch, ft, 3, .017
        ob = bpy.data.objects.new("Inscription", shape)
        bpy.context.collection.objects.link(ob)
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        me = ev.to_mesh()
        points = np.array([v.co[:] for v in me.vertices])
        lo, hi = points.min(0), points.max(0)
        points = (points - (hi + lo) / 2) * (size / max(hi - lo))
        shift = spacing * (i - (len(text)-1)/2)
        f.b.geom([f.p(x + a + (0 if vertical else shift), y+c,
                      z+b-(shift if vertical else 0)) for a,b,c in points],
                 [tuple(p.vertices) for p in me.polygons], metal)
        ev.to_mesh_clear()
        bpy.data.objects.remove(ob, do_unlink=True)
        bpy.data.curves.remove(shape)


def cuiwen():
    old = bpy.data.objects["创新路 | 蓝带窗组团与圆形报告厅"]
    b = Batch("萃文楼 | 双折翼、圆形阶梯教室与月坛").at(-788,792,0,radians(171))
    rng = Random(1994)
    brick = mat("萃文 · 红褐色面砖","965b4b")
    pale = mat("萃文 · 浅色面砖","cfcbc0")
    lintel = mat("萃文 · 钛灰铝板","58545a",.37,.37)
    copper = mat("萃文 · 铜字","fac475",.33,.56)
    glass = [mat("萃文 · 隔热玻璃"+str(i),c,.22,.41)
             for i,c in enumerate(["384959","485866","45515b","3b4652","59626b"])]
    tile = mat("火烧花岗岩 · 月坛铺地","b67965")
    def windows(f, width, count, levels=5, ratio=.62, base=0, shift=0, pitch=3.67):
        step = width/count
        w, h = step*ratio, 1.9
        for j in range(levels):
            z = base+2+j*pitch
            for i in range(count):
                u = shift + (i-(count-1)/2)*step
                f.sheet(u,.014,z,w+.21,h+.25,lintel)
                f.sheet(u,.044,z,w,h,rng.choice(glass))
                for xx in (-.46,.14):
                    f.sheet(u+xx*w,.076,z,.065,h+.04,silver)
                f.sheet(u,.079,z+.47,w,.062,silver)
                if j<2:
                    f.box(u,.098,z-h/2-.09,w+.3,.248,.083,plinth)

    def wing(x,y,w,d,m):
        b.box(x,y,9.23,w,d,18.46,m)
        b.box(x,y,.35,w+.13,d+.13,.71,dk)
        b.box(x,y,18.46,w+.26,d+.26,.13,plinth)
        b.flat(x,y,18.54,w-.3,d-.3,dk)
        for sx in [-1,1]:
            b.box(x+(w/2-.09)*sx,y,18.81,.18,d,.6,m)
            b.box(x,y+(d/2-.1)*sx,18.82,w,.2,.6,m)
        return [Side(b,x,y-d/2),Side(b,x+w/2,y,90),
                Side(b,x,y+d/2,180),Side(b,x-w/2,y,270)]
    # The white terminal blocks turn away from the forecourt. The inner
    # brick elevations meet around a glazed circular stair core.
    end, inner, front, side = wing(-58, -5, 17, 44, pale)
    windows(end,14,4)
    windows(inner,24,6,shift=-9)
    windows(front,9.5,2,levels=3,base=7.34,shift=-2.2,ratio=.46)
    windows(side,41,10)
    for k in range(-8,9):
        front.sheet(k,.008,9.22,.022,18.3,dk)
    for k in range(1,16):
        front.sheet(0,.009,1.21*k,16.96,.022,dk)
    lettering(front,"萃文楼",6.35,.13,13.48,1.35,2.12,copper,True)
    back,_,main,_ = wing(-27.75,8,43.5,18,brick)
    windows(main,33,8,ratio=.85,shift=-1.5)
    windows(back,33,9,ratio=.79,shift=-4)
    _,side,_,cross = wing(2,20,16,40,brick)
    windows(side,37,9,ratio=.75)
    # Upper storeys above the connection to the radial lecture rooms.
    windows(Side(b,2,0),13.4,4,levels=2,base=11.01,ratio=.72)
    windows(back,7.9,2,levels=2,base=11.01,shift=16.8,ratio=.69)
    windows(cross,20,5,ratio=.86,shift=-8.5)
    _,side,back,front2 = wing(8,49,28,18,pale)
    windows(side,15,4)
    windows(back,25,6)
    windows(front2,15,3,levels=3,base=7.34,ratio=.44)
    windows(Side(b,16,40),10,3)
    for x,y,w,d in [(-58,-23,9,6),(18,49,6,9),(-3,14,9.8,9.8)]:
        b.box(x,y,19.82,w,d,2.75,pale)
        b.box(x,y,21.29,w+.33,d+.33,.27,plinth)
        for k in (-1,0,1):
            b.box(x+k*1.45,y-d/2,20.02,1,.22,.92,lintel)
    # Dark drum at the inside corner, interrupted by square stair lights.
    b.tube((-6,17,0),(-6,17,20.3),3.74,lintel,40)
    b.tube((-6,17,20.27),(-6,17,21.35),3.87,pale,40)
    for k in range(11):
        a = k*pi/20+pi/2
        f = Side(b,-6+3.75*cos(a),17+3.75*sin(a),k*9+180)
        f.box(0,.025,10.2,.033,.065,19.9,steel)
        for j in range(5):
            f.sheet(0,.057,j*3.67+2.01,.556,
                    1.83,pale if k in (4,5,6) else glass[0])
    for f in [Side(b,-53.5,17,180),Side(b,-6,46.1,270)]:
        # Boxy cantilevered classrooms are carried over recessed doors.
        f.box(0,1.25,5.91,14.9,4.61,4.76,brick)
        f.box(0,1.48,3.62,14.98,4.34,.15,dk)
        f.box(0,1.31,8.36,15.1,4.71,.18,plinth)
        f.box(0,.22,1.85,10.6,.63,3.7,ink)
        f.curtain(0,9.58,.22,3.13,8,1,glass[1],.603,steel)
        for i in range(4):
            for dx in (-.104,.104):
                f.box((i-1.5)*2.395+dx,.735,1.41,.047,.1,.91,silver)
        for s in (-1,1):
            f.box(6.72*s,1.32,1.77,1.44,4.2,3.52,brick)
            f.sheet(2.8*s,3.57,5.86,2.91,2.24,ink)
            f.sheet(2.8*s,3.61,5.86,2.72,2.05,glass[1])
            f.sheet(2.8*s,3.65,5.86,.076,2.1,silver)
        for k in range(3):
            f.box(0,2.05,.043+.078*k,12.8-.3*k,6.56-k*.69,.082,plinth)
    # Five upper auditoria overhang the lower gallery. Radial gaps cut
    # into the silhouette at every other bay, with a full roof and oculus.
    cx,cy = 5,-15.4
    b.tube((cx,cy,0),(cx,cy,8.09),15.92,pale,56)
    b.tube((cx,cy,8.09),(cx,cy,8.4),16.13,dk,56)
    b.tube((cx,cy,8.4),(cx,cy,9.09),3.2,glass[0],32)
    b.tube((cx,cy,9.09),(cx,cy,9.27),3.96,plinth,32)
    for k in range(5):
        for j in range(-2,3):
            f = Side(b,cx,cy,-112+k*56+j*9)
            f.box(0,15.76,2.05,2.68,1.44,4.11,brick)
            f.box(0,17.34,6.27,3.35,6.4,4.74,pale)
            f.box(0,17.4,4.07,3.41,6.5,.19,plinth)
            f.box(0,17.37,8.71,3.42,6.65,.16,plinth)
            f.box(0,17.34,8.82,3.19,5.87,.12,dk)
            for u,v,z,w,h in [(0,20.56,6.34,2.39,1.92),(0,16.5,2.06,1.94,1.72)]:
                f.sheet(u,v,z,w+.14,h+.15,steel)
                f.sheet(u,v+.02,z,w,h,rng.choice(glass))
                for d in [-.26,.26]:
                    f.sheet(u+w*d,v+.06,z,.069,h,silver)
                f.sheet(u,v+.062,z+.42,w,.07,silver)
            if abs(j)==2:
                f.box(1.52*j/2,17.34,9.11,.15,6.59,.79,pale)
    # The narrow recesses between projecting segments have individual
    # tall lights, in contrast to the broad horizontal classroom openings.
    for k in range(4):
        f = Side(b,cx,cy,-84+k*56)
        f.box(0,15.56,4.33,3.9,2.74,8.41,pale)
        for i in (-1,0,1):
            f.sheet(1.04*i,16.95,6.25,.64,2.23,glass[2])
            f.sheet(1.04*i,16.97,6.67,.69,.056,silver)
        f.sheet(0,16.95,2.1,2.98,2.77,glass[1])
        f.box(0,17.36,3.61,3.25,1.78,.148,plinth)
        for i in (-1,1):
            f.box(.08*i,17,1.65,.036,.076,.7,silver)
    for j in range(6):
        b.box(-58+(j-2.5)*2.7,-19,18.86,.94,2.11,.52,plinth)
        b.box(-58+(j-2.5)*2.7,-19,19.15,.8,1.96,.12,steel)
    # Surrounding rim steps down to the gridded centre of the plaza.
    b.flat(-33,38,.055,53,40,paving)
    b.flat(-33,38,.064,35.2,31.8,tile)
    for i in range(-5,6):
        b.flat(-33+i*3.48,38,.071,.31,31.66,stone)
    for i in range(-4,5):
        b.flat(-33,38+i*3.48,.074,35.26,.32,stone)
    for s in (-1,1):
        for k in range(3):
            b.box(-33+s*(17.96+k*.38),38,.102+.102*k,.391,27,.116,plinth)
            b.box(-33,38+s*(16.23+k*.38),.103+.102*k,31,.389,.116,plinth)
        for t in (-1,1):
            x,y=-33+20*s,38+15*t
            b.tube((x,y,.055),(x,y,5.19),.093,steel,9,.054)
            b.tube((x,y,4.94),(x,y,5.53),.19,warm,10,.36)
            b.tube((x,y,5.54),(x,y,5.67),.426,steel,10,.19)
            for j in range(4):
                a = pi*j/2
                b.tube((x+.1*cos(a),y+.1*sin(a),4.66),(x+.38*cos(a),y+.38*sin(a),5.56),.027,steel,6)
    new = b.finish()
    bpy.data.objects.remove(old,do_unlink=True)
    return new


def garden():
    base = radians(171)
    b = Batch("晨园 | 明志路月洞门、亭廊与牡丹园").at(-570,603,0,base)
    plaster = mat("晨园 · 白灰墙","eceade")
    slate = mat("晨园 · 青灰压顶","536775")
    pantile = mat("晨园 · 筒瓦","424855",.48)
    wood = mat("晨园 · 朱漆","962e20",.41)
    green = mat("晨园 · 绿釉筒瓦","28665a",.28)
    ridge = mat("晨园 · 绿釉瓦当","458878",.32)
    cinnabar = mat("晨园 · 琉璃瓦","b74b30",.33)
    sandstone = mat("晨园 · 粗凿灰石","b3ac9b")
    path = mat("火烧花岗岩 · 晨园","c3bfaf")
    trim = mat("晨园 · 木纹肋板","875b36")
    rng = Random(725)
    def gate(x,y,angle=0):
        origin = b.tr(x,y)
        b.at(*origin,base+angle)
        def wall(a,c,h,k,m):
            b.box((a+c)*.5,0,(h+k)*.5,c-a,.39,k-h,m)
        # Cross sections along the arch: a true walkable opening, four
        # ventilating diamond screens and a continuous wave-shaped eave.
        def strip(u,v,z,t,h,k,m,w):
            b.geom([(x,y,q) for y in (-w,w)
                    for x,q in [(u,z),(v,t),(v,k),(u,h)]],
                   [(0,1,2,3),(7,6,5,4),(4,5,1,0),(3,2,6,7)],m)
        def wave(x):
            return 2.57 + .974*(.5+.5*cos(pi*min(1,abs(x)/2.9)))
        for s in (-1,1):
            def ws(a,c,h,k,m):
                lo,hi=sorted((s*a,s*c))
                wall(lo,hi,h,k,m)
            ws(1.34,5.42,0,.55,slate)
            ws(1.34,5.42,.55,1.19,plaster)
            ws(1.25,1.34,1.26,2.43,plaster)
            ws(1.34,5.42,1.97,2.43,plaster)
            for l,r in [(1.34,1.72),(2.97,3.54),(4.79,5.42)]:
                ws(l,r,1.19,1.97,plaster)
            for c in [2.345,4.165]:
                b.box(s*c,0,1.58,1.25,.07,.046,ink)
                for d in (-1,1):
                    for t in (-1,1):
                        b.tube((s*c+d*.386,0,1.58),(s*c,0,1.58+t*.377),.039,ink,8)
            for i in range(28):
                a,beta = radians(-50+5*i),radians(-50+5*(i+1))
                u,z = s*1.25*cos(a),1.26+1.25*sin(a)
                v,t = s*1.25*cos(beta),1.26+1.25*sin(beta)
                if a<0:
                    # Each lower arc strip is bounded by a vertical jamb.
                    mat0 = slate if z<.52 else plaster
                    for w in (-.195,.195):
                        p=[(u,w,z),(s*1.34,w,z),(s*1.34,w,t),(v,w,t)]
                        if s*w>0:p.reverse()
                        b.face(p,mat0)
                    b.face([(u,-.195,z),(u,.195,z),(v,.195,t),(v,-.195,t)],slate)
                else:
                    if s>0:u,v,z,t=v,u,t,z
                    strip(u,v,z,t,wave(u),wave(v),plaster,.195)
                for w in (-.209,.209):
                    b.tube((u,w,z),(v,w,t),.042,slate,5)
            x0 = s*1.25*cos(radians(-50))
            ws(abs(x0),1.34,0,1.26-1.25*sin(radians(50)),slate)
            for w in (-.209,.209):
                b.box(x0,w,.15,.065,.088,.32,slate)
            for j in range(18):
                u,v = sorted((s*(1.25+j*(5.42-1.25)/18),s*(1.25+(j+1)*(5.42-1.25)/18)))
                strip(u,v,2.43,2.43,wave(u),wave(v),plaster,.195)
        for j in range(57):
            x = (j-28)*.195
            u,v = x-.1,x+.1
            a,c = wave(u),wave(v)
            strip(u,v,a-.024,c-.024,a+.089,c+.089,slate,.292)
            for s in (-1,1):
                b.tube((x,0,wave(x)+.255),(x,s*.39,wave(x)+.091),.084,pantile,7)
                b.tube((x,s*.36,wave(x)+.109),(x,s*.406,wave(x)+.079),.068,slate,6)
            b.tube((u,0,a+.26),(v,0,c+.26),.068,pantile,5)
        for i in (0,180):
            face=Side(b,0,0,i)
            face.box(0,.207,3,.86,.036,.342,stone)
            lettering(face,"园晨",0,.244,3,.212,.29,ink)
            face.sheet(-.339,.23,2.927,.031,.05,wood)
        b.flat(0,-.91,.066,11.8,3.05,path)
        b.at(-570,603,0,base)
    gate(22,-37)
    gate(-21,-32)
    gate(39,-13,pi/2)
    # Curving walks reconnect the paved thresholds without moving the
    # original mature trees, or replacing any of the gameplay furniture.
    def lane(nodes,width=1.76,z=.052):
        pts = list(nodes)
        for _ in range(3):
            pts = [pts[0]]+[(x+t*(u-x),y+t*(v-y)) for (x,y),(u,v) in zip(pts,pts[1:]) for t in (.25,.75)]+[pts[-1]]
        left,right=[],[]
        for i,(x,y) in enumerate(pts):
            u,v = pts[max(0,i-1)]
            a,c = pts[min(len(pts)-1,i+1)]
            theta = atan2(c-v,a-u)
            dx,dy = -sin(theta)*width/2, cos(theta)*width/2
            left.append((x+dx,y+dy,z))
            right.append((x-dx,y-dy,z))
        for i in range(len(pts)-1):
            b.face([left[i],right[i],right[i+1],left[i+1]],path)
            for side in (left,right):
                b.line(side[i][:2],side[i+1][:2],z+.005,.129,plinth)
    lane([(22,-47),(22,-35),(19,-30),(23,-22),(20,-15),(17,-9),(12,-6),(7,0),(10,7)],2.06)
    lane([(-21,-42),(-21,-30),(-24,-24),(-19,-20),(-19,-14),(-13,-12),(-6,-5),(4,-1),(10,7)],2.03,.057)
    lane([(41,-31),(37,-23),(44,-14),(39,-13),(31,-13),(25,-6),(19,-2),(10,7)],1.96,.059)
    lane([(-19,-20),(-15,-31),(-4,-31),(6,-21),(15,-21),(19,-25)],1.74,.055)
    lane([(-23,-23),(-33,-19),(-36,-8),(-33,1),(-27,11),(-16,16),(-6,8),(-7,-3),(-7,-6)],1.75,.062)
    lane([(10,7),(12,14),(8,19),(8,28),(15,34),(21,32),(34,21),(34,15),(29,4),(32,-11)],1.68,.069)

    def pavilion(x,y,r,n,color,z0):
        # Lift the corners separately from the centre of each roof facet.
        # Closely spaced tile ribs follow the same curved profile.
        def point(i,d,z):return (x+cos(2*pi*i/n)*d,y+sin(2*pi*i/n)*d,z)
        for j in range(3):
            b.tube((x,y,z0*j/3),(x,y,z0*(j+1)/3),r+.84-.22*j,stone,n)
        for i in range(n):
            lo,hi=point(i,r,z0),point(i,r,z0+3.22)
            b.tube(lo,hi,.159,wood,12)
            b.tube(lo,point(i,r,z0+.26),.225,plinth,12)
            for h,w in [(3.12,.118),(2.73,.044),(3.33,.091)]:
                b.tube(point(i,r,z0+h),point(i+1,r,z0+h),w,wood,8)
            for j in range(1,10):
                t=j/10
                a=point(i,r,z0+2.72)
                c=point(i+1,r,z0+2.72)
                px,py=a[0]*(1-t)+c[0]*t,a[1]*(1-t)+c[1]*t
                b.tube((px,py,z0+2.72),(px,py,z0+3.1),.024,wood,5)
            def roof(u,v):
                a=point(i,(r+.93)*v,0)
                c=point(i+1,(r+.93)*v,0)
                return (a[0]+u*(c[0]-a[0]),a[1]+u*(c[1]-a[1]),
                        z0+3.36+1.97*(1-v)**2.46+.57*v**3*(2*u-1)**4)
            for j in range(6):
                a,c=j/6,(j+1)/6
                for k in range(14):
                    u,v=k/14,(k+1)/14
                    pts = [roof(u,a),roof(u,c),roof(v,c)]
                    if j:pts.append(roof(v,a))
                    b.face(pts,color)
                    if k==0 or (j>1 and k%2==0):
                        b.tube(roof(u,a),roof(u,c),.098 if k==0 else .033,color,5)
                    if j==5:
                        b.tube(roof(u,c),roof(v,c),.078,color,8)
        b.tube((x,y,z0+5.14),(x,y,z0+5.56),.29,color,12,.103)
        b.ball(x,y,z0+5.64,.145,.145,.18,color,10,5)
    pavilion(-20.5,-23.4,3.31,6,cinnabar,.27)
    pavilion(10,7.6,2.67,4,pantile,.21)
    # Five sheltered bays, modelled as an open timber colonnade.
    # Build its walkway flush with the path so the camera can pass through.
    walk_x,walk_y=-8.5,-23.4
    b.flat(walk_x,walk_y,.093,17.34,3.3,path)
    for side in (-1,1):
        y=walk_y+side*1.19
        b.box(walk_x,y,2.79,17.66,.139,.21,wood)
        b.box(walk_x,y,2.39,17.54,.067,.066,wood)
        for i in range(6):
            x=walk_x+3.39*(i-2.5)
            b.tube((x,y,.08),(x,y,2.94),.12,wood,9)
            b.tube((x,y,.08),(x,y,.3),.165,stone,9)
            b.box(x,y,2.61,.47,.192,.24,wood)
            if i!=5:
                for j in (-1,1):
                    b.box(x+1.695+j*.614,y,2.553,.048,.06,.327,wood)
        for i in [0,1,3,4]:
            x=walk_x+3.39*(i-2)
            b.box(x,y,.56,3.24,.36,.088,trim)
            for j in (-1,1):
                b.box(x+j*1.08,y,.32,.119,.25,.47,steel)
        def panel(u,v):return (walk_x+u,walk_y+side*v,2.865+.602*(1-v/1.69)**1.84)
        for j in range(3):
            lo,hi=j*.56,(j+1)*.56
            quad=[panel(-8.91,lo),panel(8.91,lo),panel(8.91,hi),panel(-8.91,hi)]
            b.face(quad[::side],green)
            for k in range(-37,38):
                b.tube(panel(k*.24,lo),panel(k*.24,hi),.052,ridge,5)
        b.box(walk_x,walk_y+side*1.58,2.82,17.84,.16,.162,wood)
    b.box(walk_x,walk_y,3.46,18.02,.19,.223,ridge)
    b.box(walk_x,walk_y,2.92,17.68,3.12,.12,trim)
    lettering_rock = mat("晨园 · 朱红刻字","9a3322")
    b.at(*b.tr(-7,-27.3),base)
    b.flat(0,0,.038,5.1,2.67,sandstone)
    outline=[(-1.41,-.01),(1.41,-.01),(1.36,.88),(1.29,1.32),
             (1.08,1.49),(.2,1.53),(-.43,1.48),(-.94,1.49),(-1.23,1.31),(-1.38,.88)]
    rings=[(1,-.27),(1.04,-.17),(1,.3),(.88,.4)]
    vs=[(u*s,y,z*s) for s,y in rings for u,z in outline]
    faces=[(i*10+k,i*10+(k+1)%10,(i+1)*10+(k+1)%10,(i+1)*10+k) for i in range(3) for k in range(10)]
    b.geom(vs,faces+[tuple(range(10)),tuple(reversed(range(30,40)))],sandstone)
    lettering(Side(b,0,0),"芳华牡丹园",0,.288,.989,.319,.48,lettering_rock)
    b.at(-570,603,0,base)
    # Mixed foliage beds and a few late peonies flanking the donor stone.
    leaves = [mat("晨园 · 草木"+str(i),c) for i,c in enumerate(("47683b","688345","364f32"))]
    flowers=[mat("晨园 · 花瓣"+str(i),c) for i,c in enumerate(("f4b8bd","c45669","f8dbcc"))]
    for x,y in [(-9.8,-27.1),(-4.2,-27.1),(-12,-27.1),(-1.7,-27.3),(3.3,-17.1),(-27,-19.6)]:
        b.flat(x,y,.028,2.18,1.89,dk)
        for j in range(18):
            a,c=x+rng.uniform(-.97,.97),y+rng.uniform(-.8,.8)
            h=rng.uniform(.28,.58)
            # Paired blade fans rather than globes. A local seed keeps
            # petals stable across repeat exports and the map rebuild.
            for t in range(5):
                phi=t*2.4+j
                dx,dy=cos(phi)*.4,sin(phi)*.4
                tip=h*rng.uniform(.6,1.3)
                b.face([(a,c,.07),(a+dx*.63+dy*.45,c+dy*.63-dx*.45,h*.95),
                        (a+dx,c+dy,tip),(a+dx*.63-dy*.45,c+dy*.63+dx*.45,h*.95)],
                       rng.choice(leaves))
            if j%3:continue
            b.tube((a,c,h),(a,c,h+.33),.012,leaves[2],5)
            for i in range(6):
                t=i*2.4
                dx,dy=.104*cos(t),.104*sin(t)
                tip=h+.334+i*.009
                b.face([(a,c,h+.295),(a+.7*dx+dy*.5,c+.7*dy-dx*.5,tip),
                        (a+dx,c+dy,tip+.016),(a+.7*dx-dy*.5,c+.7*dy+dx*.5,tip)],
                       rng.choice(flowers))
    return b.finish()


def apply(root):
    for obj in [cuiwen(), garden()]:
        print("Legacy",obj.name,len(obj.data.loop_triangles),"triangles")
    bpy.context.view_layer.update()
