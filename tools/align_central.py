"""North stair of the Central Library near Teaching Building 3.

In facade coordinates +u is the viewer's right and +v faces Qiushi Road.
References and limitations are documented in references/review16.md.
"""
from math import pi, radians, cos, sin, atan2, hypot
from random import Random
import bpy
from core import Batch, mat, steel, silver, ink, plinth, paving
from east_core import Side
from align_legacy import lettering


def _curve(t):
    return 19.46+25.24*t,1.22+17.9*t-5.9*t*t,26.3+9.3*t-2.2*t*t


def apply(root):
    # Retain the original east vestibule, south entrance and open roof truss.
    # The original north ribbon windows are behind the new continuous wall.
    assert any(o.name.startswith('中心图书馆 | 东立面') for o in bpy.context.scene.objects)
    a=radians(145.6)
    b=Batch('中心图书馆 · 北侧拾级入口和弧形楼梯塔').at(
        -912.3-33.81*sin(a),1080.9+33.81*cos(a),0,a-pi)
    f=Side(b,0.,0.)
    stone=mat('中心馆 · 浅米色石材','cfb69b',.64)
    joint=mat('中心馆 · 石材阴缝','a48c76',.76)
    warm=mat('中心馆 · 灰褐色砂岩','ad9280',.68)
    riser=mat('中心馆 · 灰石立板','8a8178',.67)
    tread=mat('中心馆 · 火烧花岗岩踏步','b4aca1',.76)
    edge=mat('中心馆 · 银灰金属','bcbdbd',.32,.55)
    ivory=mat('中心馆 · 乳白烤漆栏杆','e3e3dc',.42,.27)
    teal=mat('中心馆 · 挑空青色玻璃','33575a',.17,.31)
    blue=mat('中心馆 · 蓝灰玻璃','3f5975',.16,.33)
    roof=mat('中心馆 · 雨篷夹层玻璃','839b9f',.19,.22)
    dark=mat('中心馆 · 炭灰铝框','283035',.32,.61)
    glow=mat('中心馆 · 门灯字列','e8a557',.28)
    planter=mat('中心馆 · 深灰花钵','696869',.65)
    bloom=mat('中心馆 · 深红夏花','b42736',.68)
    leaf=mat('中心馆 · 墨绿花叶','517139',.78)
    rng=Random(1606)

    def glazing(u,v,z,w,h,n,m,glass):
        f.box(u,v-.076,z,w,.142,h,dark)
        for i in range(n):
            x=u+w*((i+.5)/n-.5)
            for j in range(m):
                f.sheet(x,v+.018,z+h*((j+.5)/m-.5),w/n-.065,h/m-.055,glass)
        for i in range(n+1):
            f.box(u+w*(i/n-.5),v+.035,z,.067,.111,h,steel)
        for j in range(m+1):
            f.box(u,v+.045,z+h*(j/m-.5),w,.087,.058,steel)

    def tiles(x,v,z,w,h,n,m):
        f.box(x,v-.091,z,w,.16,h,joint)
        for i in range(n):
            for j in range(m):
                f.box(x+w*((i+.5)/n-.5),v,z+h*((j+.5)/m-.5),
                      w/n-.015,.05,h/m-.015,stone)

    # North-facing return of the transparent corner, set behind the tall
    # I-section columns. Wire balustrade and open head at roof level.
    f.box(-1.,.208,12.99,63.58,.83,25.98,dark)
    glazing(-17.78,.773,13.06,29.2,25.81,14,11,teal)
    for u in (-32.12,-3.49):
        for i in range(11):
            for s in (-1,1):
                f.line(u+s*.84,.93,.19+2.34*i,u-s*.84,.93,2.53+2.34*i,.058,silver)
    for x in (-32.18,-17.73,-3.32):
        f.box(x,1.68,16.74,.27,.67,33.48,dark)
        for v in (1.34,2.02):f.box(x,v,16.74,.649,.103,33.48,steel)
        f.box(x,1.68,.28,.94,1.12,.59,plinth)
    for i in range(11):
        f.box(-17.78,.84,26.14+i*.31,29.28,.12,.084,steel)
    for i in range(8):
        f.box(-32.28+i*4.14,.84,27.75,.097,.16,3.35,steel)
    f.box(-17.76,.44,26.03,29.44,1.14,.26,silver)

    # The vertical roof ties in the old mesh stop 3 m above this wall.
    # Carry them down to the head of the glazing and the entrance parapet.
    f.box(-7.42,.61,29.34,53.88,.217,.171,steel)
    for i in range(-4,3):
        f.box(8.55*i,.61,27.71,.22,.225,3.37,steel)
    f.box(-33.31,.61,26.03,2.31,.38,.35,steel)

    # High central stair hall, narrow sidelights and deep stone reveals.
    C=8.35
    f.box(C,.535,13.17,23.35,1.24,26.38,joint)
    for s in [-1,1]:
        x=C+s*9.42
        tiles(x,1.42,13.26,4.53,26.46,4,22)
        tiles(C+s*4.68,1.45,13.21,2.91,26.42,3,22)
        glazing(C+s*6.65,1.257,13.04,1.81,25.4,1,13,blue)
        f.box(C+s*6.65,1.474,26.08,2.04,.58,.28,edge)
    glazing(C,1.235,17.36,6.41,16.59,3,9,blue)
    f.box(C,1.54,25.94,6.79,.85,.325,edge)
    tiles(C,1.47,26.348,6.52,.57,5,1)

    # Concave return by the stair. Short tangent panels preserve the changing
    # reflection and keep the coping and horizontal reveals on the same arc.
    for i in range(23):
        x0,v0,h0=_curve(i/23)
        x1,v1,h1=_curve((i+1)/23)
        A=(x0,-v0,0);B=(x1,-v1,0)
        D=(x0,-v0,h0);E=(x1,-v1,h1)
        b.face([A,B,E,D],stone)
        b.face([D,E,(x1,3.,h1),(x0,3.,h0)],stone)
        b.face([(x0,3.,0),(x0,3.,h0),(x1,3.,h1),(x1,3.,0)],stone)
        if i==22:b.face([B,(x1,3.,0),(x1,3.,h1),E],stone)
        side=Side(b,x0,-v0,-atan2(v1-v0,x1-x0)*180/pi)
        w=hypot(x1-x0,v1-v0)
        side.box(0,.016,h0/2,.018,.036,h0,joint)
        for j in range(1,int(h0/1.19)+1):
            side.box(w/2,.016,j*1.19,w,.036,.018,joint)
        b.tube(D,E,.092,edge,6)
    # Four projecting balcony platforms in a vertical bronze recess.
    x,v,_=_curve(.398)
    wing=Side(b,x,-v,-27.62)
    wing.box(0,.196,15.26,1.75,.27,21.11,dark)
    for i in range(4):
        z=10.12+i*4.19
        wing.box(0,.437,z+1.28,1.45,.3,2.64,warm)
        wing.box(0,1.016,z,4.14,2.44,.229,plinth)
        for k in range(5):
            wing.box((k-2)*1.011,2.184,z+.58,.048,.05,1.,steel)
        for h in (.38,.64,.96,1.08):
            wing.box(0,2.196,z+h,4.078,.078,.049,steel)
            for s in (-1,1):wing.box(s*2.018,1.19,z+h,.052,2.037,.051,steel)
    for i in range(3):
        wing.box(0,.711,26.82+i*.439,4.19,1.69,.158,edge)
    x,v,_=_curve(.803)
    name=Side(b,x,-v,-18.45)
    lettering(name,'图书馆',.046,.137,23.285,2.10,3.02,dark,True)
    lettering(name,'图书馆',0,.22,23.33,2.10,3.02,ivory,True)

    # Entrance platform, projecting glass canopy, hanging rods & sliding doors.
    top=5.43
    f.box(C,2.49,top/2,22.87,4.98,top,warm)
    f.box(C,3.097,top,22.87,3.955,.143,tread)
    glazing(C,1.744,7.154,9.92,3.37,8,2,blue)
    for i in (-3,-1,1,3):
        x=C+i*1.232
        f.box(x,1.838,6.766,.063,.118,2.52,silver)
        for s in (-1,1):
            f.box(x+s*.146,1.939,6.858,.045,.072,1.19,edge)
            f.box(x+s*.587,1.802,5.578,1.13,.122,.188,edge)
    f.box(C,3.54,9.137,11.77,4.86,.165,roof)
    for i in range(-3,4):
        f.box(C+i*1.921,3.62,9.05,.106,4.83,.187,edge)
    for s in (-1,1):
        f.line(C+s*4.81,1.52,11.54,C+s*4.81,5.56,9.24,.037,steel)
        f.box(C+s*5.13,1.64,7.26,.35,.47,3.68,silver)
    f.box(C,5.963,9.29,11.73,.261,1.056,edge)
    f.box(C,6.145,9.29,9.91,.155,1.13,ink)
    lettering(f,'吉林大学图书馆',C,6.261,9.29,.788,1.095,glow)

    # White outer rails, stainless intermediate rails and two stepped rows
    # of flower boxes. Two flights share a full-width intermediate landing.
    count=16
    run=.343
    rise=.168
    width=18.64
    landing=1.228
    def depth(k):
        return 5.056+k*run+(landing if k>count else 0.)
    foot=depth(2*count)
    f.box(C,foot+1.65,.024,width+5.6,4.25,.099,tread)
    for i in range(2*count):
        v0=depth(i)
        v1=depth(i+1)
        z=top-i*rise
        v=(v0+v1)*.5
        f.box(C,v,z*.5,width,v1-v0+.007,z,riser)
        f.box(C,v,z+.025,width+.047,v1-v0+.023,.06,tread)
        f.box(C,v1-.032,z+.058,width,.027,.009,edge)
        if i%2:continue
        for s in (-1,1):
            x=C+s*3.42
            f.box(x,v-.062,z+.232,.836,.528,.43,planter)
            f.box(x,v-.062,z+.442,.89,.572,.072,edge)
            for k in range(6):
                u=x+rng.uniform(-.33,.33)
                off=v+rng.uniform(-.25,.12)
                b.ball(*f.p(u,off,z+.529),.117,.103,.112,leaf,6,3)
                b.ball(*f.p(u,off,z+rng.uniform(.62,.74)),.086,.078,.075,bloom,5,3)
    for s in (-1,1):
        for dist in (2.866,3.973,9.242):
            x=C+s*dist
            outer=dist>9.
            metal=ivory if outer else silver
            for i in (0,16):
                va=depth(i)+(landing if i else 0.)
                vb=depth(i+count)
                za=top-rise*i
                for k in range(0,count+1,4):
                    v=va+run*k
                    z=za-rise*k
                    f.line(x,v,z-.085,x,v,z+1.01,.057,metal)
                for h in ((.31,.626,.817,1.01) if outer else (1.01,)):
                    f.line(x,va,za+h,x,vb,za+h-rise*count,.052,metal)
            vm=depth(count)
            f.box(x,vm+landing*.5,top-count*rise+1.01,.087,landing,.084,metal)
            f.box(x,foot+.13,1.044,.099,.318,.108,metal)
        # Platform shoulders and short balustrades extending around the stair.
        if s>0:continue  # The right-hand landing extends to the service door.
        for i in range(3):
            x=C+s*(9.37+i*1.014)
            f.box(x,5.03,top+.555,.082,.089,1.05,ivory)
        for h in (.31,.65,1.07):
            f.box(C+s*10.38,5.03,top+h,2.09,.078,.067,ivory)
    # Right-hand return, service door below the stair landing and flagstones.
    f.box(9.3,7.85,.009,26.1,15.78,.098,paving)
    f.box(21.24,5.39,2.699,7.06,5.61,5.407,warm)
    f.box(21.24,5.39,top,7.12,5.68,.151,tread)
    f.box(20.32,8.20,1.405,2.58,.15,2.85,dark)
    for s in (-1,1):
        x=20.32+s*.608
        f.box(x,8.30,1.075,1.191,.123,2.12,edge)
        f.box(x,8.30,2.454,1.177,.118,.482,teal)
        f.box(20.32+s*.121,8.413,1.056,.045,.101,.324,steel)
    for i in range(8):
        f.box(17.72+i,8.16,top+.56,.063,.063,1.084,ivory)
    for i in range(5):
        f.box(17.72,5.04+i*.78,top+.56,.063,.063,1.084,ivory)
    for h in (.31,.65,1.07):
        f.box(21.22,8.16,top+h,7.04,.073,.066,ivory)
        f.box(17.72,6.6,top+h,.073,3.12,.066,ivory)
    b.finish()
    print('Central Library: north entrance, curved wing, 32 risers, 6 handrail lines')


def collision():
    """Export the vertical guards. The two runs are walked via library_steps.gd.

    The regular ground-level triangle test catches the solid riser boxes
    while missing the raised handrails and doors. Use uninterrupted planes
    through their centre lines for both the walking and cycling capsules.
    """
    import numpy as np
    a=radians(-34.4)
    ox=-912.3+33.81*sin(a)
    oz=-1080.9+33.81*cos(a)
    triangles=[]
    def point(u,v,h):
        return (ox+cos(a)*u+sin(a)*v,h,oz-sin(a)*u+cos(a)*v)
    def panel(x0,v0,x1,v1,h0,h1=None):
        p=point(x0,v0,-.12)
        q=point(x1,v1,-.12)
        r=point(x1,v1,h0 if h1 is None else h1)
        s=point(x0,v0,h0)
        triangles.extend([(p,q,r),(p,r,s)])
    # The door is recessed from the canopy edge. Keep the landing accessible
    # right up to the sliding panels, but close the gallery behind them.
    panel(-32.79,.89,-3.08,.89,26.)
    for u in (-32.18,-17.73,-3.32):
        panel(u-.34,.89,u-.34,2.08,26.)
        panel(u+.34,.89,u+.34,2.08,26.)
        panel(u-.34,2.08,u+.34,2.08,26.)
    panel(-3.08,1.82,20.65,1.82,26.)
    panel(-3.08,.89,-3.08,5.04,6.54)
    panel(-3.08,5.04,-.89,5.04,6.54)
    # The end of the right-hand return is bounded by the curved tower.
    panel(17.59,8.21,24.76,8.21,6.54)
    panel(24.76,8.21,24.76,4.55,6.54)
    for i in range(23):
        u,v,h=_curve(i/23)
        x,y,z=_curve((i+1)/23)
        panel(u,v,x,y,h,z)
    panel(44.7,13.22,44.7,-3.,33.4)
    panel(44.7,-3.,30.8,-3.,26.)
    # The side rails bound the entire stair. Paired inner rails are joined
    # at both ends so that neither the front wheel nor feet enter a planter.
    ends=[(5.035,6.5),(10.544,3.81),(11.772,3.81),(17.55,1.15)]
    for sign in (-1,1):
        for d in (2.866,3.973,9.242):
            x=8.35+sign*d
            profile=[ends[0],(8.21,6.54),*ends[1:]] if x>17. else ends
            for (v,h),(w,k) in zip(profile,profile[1:]):
                panel(x,v,x,w,h,k)
        for v,h in (ends[0],ends[-1]):
            panel(8.35+sign*2.866,v,8.35+sign*3.973,v,h)
    print('Central Library: north entrance guard triangles',len(triangles))
    return np.asarray(triangles,dtype=np.float32)
