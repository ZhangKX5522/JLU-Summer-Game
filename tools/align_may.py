"""East gate to Mayflower Square. Dimensions relative to east.world(), in metres.
See references/may.md for the photographs and the approximations.
"""
from math import cos, sin, pi, tau, atan2, hypot
from random import Random
import bpy
from core import mat, steel, silver, paving, plinth, glass, ink, warm, yellow
from east import batch, ann, circle
import align_north


def band(b, a, c, z, w, h, m):
    x,y=a
    u,v=c
    b.box((x+u)*.5,(y+v)*.5,z,hypot(x-u,y-v)+.008,w,h,m,atan2(v-y,u-x))


def gates(b):
    # The curved screens contain eight open bays each. Copings follow the
    # arc and stone coursing continues across the returns to the guardrooms.
    for s in (-1,1):
        def at(d):
            return (357.1+.0104*d*d,s*(9.35+d))
        for j in range(35):
            p,q=at(j),at(j+1)
            band(b,p,q,7.55,1.105,6.84,joint)
            band(b,p,q,11.002,1.22,.116,limestone)
            if not 8<=j<31 or (j-8)%3==2:
                band(b,p,q,2.09,1.105,4.18,joint)
                lo=0
            else:
                lo=5
            x,y=p
            u,v=q
            a=atan2(v-y,u-x)
            length=hypot(u-x,v-y)
            for k in range(lo,13):
                m=rng.choice(stones) if k else plinth
                for side in (-1,1):
                    d=.569*side
                    b.box((x+u)/2-sin(a)*d,(y+v)/2+cos(a)*d,
                          .844*(k+.5),length-.014,.075,.824,m,a)
            if lo:
                band(b,p,q,4.159,1.208,.116,plinth)
        b.box(352.64,s*18.28,5.18,1.27,16.46,10.36,limestone)
        for j in range(1,12):
            b.box(352.64,s*18.28,j*.863,1.29,16.47,.019,joint)
        b.box(354.53,13.23*s,2.26,4.5,6.2,4.52,limestone)
        b.box(354.53,9.96*s,4.47,4.6,1.27,.24,plinth)
        for j in range(4):
            b.box(352.98+1.044*j,10.112*s,2.06,.97,.119,2.53,glass)
            b.box(352.98+1.044*j,10.025*s,2.63,1.01,.102,.064,silver)
        b.box(354.53,10.06*s,.784,4.47,.45,.12,plinth)
        # Retractable lattice on either side of the open vehicle lanes.
        for j in range(13):
            y=s*(6.74+j*.244)
            b.box(354.77,y,.663,.196,.063,1.22,silver)
            b.ball(354.77,y,.091,.136,.076,.086,steel,6,3)
            if j==12:continue
            for h in (-1,1):
                b.tube((354.91,y,.71+h*.51),(354.91,y+.244*s,.71-h*.51),.023,silver,5)
        for j in range(9):
            x=353.4+j*1.52
            b.tube((x,s*.202,.047),(x,s*.202,.65),.068,rust,9)
            b.tube((x,s*.202,.42),(x,s*.202,.54),.072,plinth,9)
        for j in range(5):
            x=362.2+j*2.14
            b.line((x,s*.4),(x+5.7,s*6.52),.078,.105,yellow)
            b.line((x,-s*.4),(x+5.7,-s*6.52),.078,.105,yellow)


def marker(b,root):
    # Wide stone apron and a trapezoidal name block. Raised brush strokes
    # use the existing traced calligraphy, not a replacement display font.
    # Yellow cross-hatching is on the road, clear of the platform.
    for edge in (374.8,378.61):
        b.flat(edge,0,.052,.086,19.53,yellow)
    for side in (-1,1):
        for j in range(-7,6):
            y=j*1.88
            lo,hi=max(-9.71,y),min(9.71,y+3.81)
            if hi>lo:
                b.line((374.8+lo-y,side*lo),(374.8+hi-y,side*hi),.055,.089,yellow)
    b.box(372,0,.13,5.2,19.5,.225,plinth)
    b.box(372,0,.234,5.23,19.48,.087,limestone)
    for j in range(-8,9):
        b.flat(372,j*1.134,.2812,5.21,.011,joint)
    ring=[(-7.7,.278),(7.7,.278),(6.58,1.57),(-6.58,1.57)]
    b.geom([(x,y,z) for x in (371.32,372.66) for y,z in ring],
           [(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],limestone)
    for j in (-2,-1,1,2):
        b.box(372.664,j*3.39,.92,.01,.009,1.27 if abs(j)==1 else .79,joint)
    b.box(371.99,0,1.576,1.34,13.19,.028,stones[1])
    class Face:
        index=0
        def geom(self,vertices,faces,material):
            i=self.index
            z0=9.13-1.22*i
            b.geom([(372.717-v*1.55,(i-1.5)*1.46+u*.97,.945+(z-z0)*1.022)
                    for u,v,z in vertices],faces,brass)
            self.index+=1
    face=Face()
    align_north.inscription(face,root/'game/world/insc.jpg',0,0)
    assert face.index==4


def relief(b,x,y,z,width):
    # Abstract botanical relief between the vertical flutes.
    for k in range(6):
        h=z+.472*k
        a=(k%2)*2-1
        start=(x+.013,y-.14*a*width,h)
        end=(x+.013,y+.14*a*width,h+.472)
        b.tube(start,end,.043,carve,6)
        for j in range(3):
            b.tube((x+.023,y+.082*a*width,h+.16+j*.12),
                   (x+.032,y+.392*a*width,h+.27+j*.13),.063,carve,6,.017)


def columns(b):
    for s in (-1,1):
        for k in range(3):
            x,y=290+7.18*k,s*8.5
            b.box(x,y,.118,2.32,2.32,.215,plinth)
            b.box(x,y,5.84,1.464,1.464,11.34,limestone)
            b.box(x,y,11.506,1.483,1.483,.071,stones[2])
            for side in (-1,1):
                relief(b,x+side*.741,y,1.57,1.46)
                for j in [-.46,-.158,.158,.46]:
                    for cz,h in [(8.03,6.95),(.92,1.37)]:
                        b.box(x+.739*side,y+j,cz,.024,.028,h,joint)
                        b.box(x+j,y+.739*side,cz,.028,.024,h,joint)
                for j in range(9):
                    h=1.73+.315*j
                    b.tube((x-.65,y+side*.751,h),(x+.14,y+side*.751,h+.183),.053,carve,6)
                    b.tube((x+.14,y+side*.751,h+.183),(x+.65,y+side*.751,h-.063),.047,carve,6)
    # The school song is on the campus-facing side of the wide slab;
    # the street-facing side has an abstract, recessed geometric pattern.
    for j in range(4):
        b.box(251,0,.18+.145*j,11-j*1.16,18-j*1.21,.232,plinth)
    for y,w in [(-4.38,2.94),(2.04,8.24)]:
        b.box(251,y,6.21,1.52,w,11.2,limestone)
        for k in range(1,11):
            b.box(251,y,.68+1.061*k,1.528,w+.007,.016,carve)
        for k in range(1,round(w)):
            b.box(251,y-w/2+w*k/round(w),6.23,1.529,.019,11.04,carve)
        b.box(251.796,y,6.26,.076,w-1.272,9.36,stones[0])
    for y,z,w,h in [(0.,8.3,1.67,4.7),(3.25,9.56,4.58,2.1),(4.56,7.04,1.9,2.63),
                    (1.32,5.08,4.12,1.23),(-4.,5.72,.49,8.04),(1.3,2.79,1.62,3.19)]:
        b.box(251.87,y,z,.129,w,h,stones[2])
    for j in range(3):relief(b,250.18,-4.38,1.56+j*3.01,2.37)
    b.box(250.186,2.04,6.24,.126,5.94,8.65,stones[2])
    # Stylised score staff detail. No lyrics or musical transcription.
    for i in range(7):
        for j in range(5):
            b.box(250.115,2.04,2.43+i*.964+j*.074,.029,5.24,.014,carve)
        for j in range(15):
            p=2.04+(j-7)*.318+rng.uniform(-.058,.058)
            h=2.43+i*.964+rng.randint(0,7)*.037
            b.ball(250.095,p,h,.028,.076,.058,carve,6,3)
            b.box(250.095,p-.065,h+.127,.024,.02,.255,carve)
    for rad in [.376,.45]:
        for j in range(30):
            def q(a):return (250.091,2.04+rad*cos(a),9.98+rad*sin(a))
            b.tube(q(j*tau/30),q((j+1)*tau/30),.022,carve,5)


def flowers(b,r0,r1,a0,a1,colors):
    n=round((a1-a0)*r0/.27)
    ann(b,0,0,.307,r1,r1,r1-r0,soil,a0,a1,n)
    for radius in [r0-.06,r1+.06]:
        for i in range(n):
            def xy(k):
                a=a0+(a1-a0)*k/n
                return radius*cos(a),radius*sin(a)
            band(b,xy(i),xy(i+1),.337,.146,.21,plinth)
    for row in range(4):
        for i in range(n):
            a=a0+(a1-a0)*(i+rng.random())/n
            r=r0+(r1-r0)*(row+rng.uniform(.24,.76))/4
            x,y=r*cos(a),r*sin(a)
            z=.479+rng.random()*.09
            b.ball(x,y,z-.114,.213,.218,.164,foliage,5,2)
            b.ball(x,y,z,.133,.125,.087,rng.choice(colors),4,2)


def fountain(b):
    # Flush dry-deck fountain. Three drainage grates, brass nozzles and
    # inset covers sit just above the paving. Water is drawn dynamically.
    circle(b,0,0,.201,16.92,paving,128)
    circle(b,0,0,.216,14.5,porphyry,144)
    for rad in (4.7,9.61,11.58,13.32):
        ann(b,0,0,.219,rad,rad,.026,joint,n=144)
    for rad,width in [(3.15,.16),(7.14,.269),(10.32,.334),(12.22,.213)]:
        ann(b,0,0,.222,rad,rad,width,ink,n=192)
        for r in [rad-width,rad]:
            ann(b,0,0,.224,r+.016,r+.016,.029,silver,n=192)
        n=round(tau*rad/.08)
        for j in range(n):
            a=tau*j/n
            b.flat((rad-width/2)*cos(a),(rad-width/2)*sin(a),.227,width,.022,steel,a)
    for j in range(72):
        a=tau*j/72
        b.flat(7.8*cos(a),7.8*sin(a),.22,13.17,.009,joint,a)
    for r,count,rad in [(0.,1,.41),(1.8,8,.298),(5.49,24,.32),(10.16,80,.056)]:
        for i in range(count):
            a=tau*i/count
            x,y=r*cos(a),r*sin(a)
            circle(b,x,y,.23,rad+.045,steel,16)
            if rad>.1:
                circle(b,x,y,.233,rad,plinth,16)
                circle(b,x,y,.235,rad-.052,porphyry,16)
            b.tube((x,y,.225),(x,y,.271),.046,brass,8,.03)
            b.tube((x,y,.255),(x,y,.272),.021,ink,8)
    for a in [0.,pi]:
        flowers(b,14.68,16.02,a-.756,a+.756,[petal,petal,rose])
        flowers(b,14.68,16.02,a+.91,a+1.29,[yellow,rose])
        flowers(b,14.68,16.02,a-1.29,a-.91,[yellow,rose])
    for i in range(12):
        a=(i+.5)*tau/12
        x,y=20.21*cos(a),19.81*sin(a)
        b.tube((x,y,.18),(x,y,5.69),.185,plinth,12)
        b.tube((x,y,.21),(x,y,.54),.24,steel,12)
        for j in range(5):
            h=1.33+1.08*j
            b.tube((x,y,h-.926),(x,y,h+.011),.19,warm,12)
            b.tube((x,y,h+.013),(x,y,h+.059),.195,silver,12)


def square(b):
    b.flat(47,0,.067,514,19.6,paving)
    for y in (-9.71,-7.4,7.4,9.71):
        b.flat(47,y,.074,514,.161,porphyry)
    for x in range(-207,304,3):
        if abs(x)>55:b.flat(x,0,.074,.017,19.52,joint)
    for i in range(2):
        x=245+31*i
        b.flat(x,0,.081,4.19,19.39,porphyry)
        b.flat(x,0,.085,3.8,19.37,paving)
    for step in range(4):
        rx=55.7-1.27*step
        ry=32.8-1.04*step
        z=.093+step*.028
        b.face([(rx*cos(i*tau/152),ry*sin(i*tau/152),z) for i in range(152)],paving)
        ann(b,0,0,z+.004,rx,ry,.146,plinth,n=152)
    for s in (-1,1):
        for h in (-1,1):
            b.line((h*26,s*18),(h*96,s*51),.054,5.5,paving)
            b.line((h*103,s*10),(h*103,s*51),.052,4.8,paving)
            b.line((h*181,s*2),(h*181,s*51),.056,12.7,paving)
            for k in range(6):
                x=h*(61+20*k)
                b.box(x,s*11.66,.206,12,1.45,.279,plinth)
                b.flat(x,s*11.66,.356,11.61,1.23,soil)
                for j in range(21):
                    b.ball(x+(j-10)*.53,s*11.66,.565,.381,.555,.396,foliage,6,3)
        for x in [-192,181,251]:
            b.line((x,0),(x,s*47),.071,4,paving)
        for x in range(-167,282,21):
            y=s*9.33
            if abs(x)<56:continue
            b.tube((x,y,.054),(x,y,4.63),.063,steel,7,.043)
            b.tube((x,y,.06),(x,y,.72),.153,plinth,8,.081)
            for k in range(3):
                a=k*tau/3
                tip=(x+.39*cos(a),y+.39*sin(a),4.37)
                b.tube((x,y,4.02),tip,.036,steel,6)
                b.ball(tip[0],tip[1],4.51,.153,.153,.214,warm,8,4)
                b.tube((tip[0],tip[1],4.66),(tip[0],tip[1],4.79),.173,steel,8,.038)
    # A narrow reflecting runnel, with coping and occasional crossings.
    for x0,x1 in [(-173,-55),(55,163)]:
        for i in range(3):
            span=(x1-x0)/3
            center=x0+(i+.5)*span
            b.flat(center,0,.117,span-3.4,2.73,water)
            for s in (-1,1):
                b.box(center,s*1.49,.153,span-3.06,.325,.239,plinth)
                b.box(center,s*1.49,.283,span-3.06,.383,.045,limestone)
                b.box(center+s*(span/2-1.58),0,.135,.255,2.85,.133,plinth)
            b.flat(x0+i*span,0,.121,3.24,5.61,paving)
    for x in [-192,181,251]:
        circle(b,x,0,.112,19.62,paving,106)
        for r in [18.51,15.82,13.15,10.31]:
            ann(b,x,0,.116,r,r,.115,porphyry)
    for s in (-1,1):
        b.line((251,0),(298,s*46),.113,3.6,paving)
        b.line((251,0),(217,s*53),.112,3.45,paving)
    fountain(b)


def apply(root):
    global rng,joint,limestone,carve,stones,brass,porphyry,soil,foliage,petal,rose,rust,water
    rng=Random(1931)
    if not hasattr(align_north,"gold"):
        align_north.gold=mat("东门 · 笔画底色","b7803e")
    for ob in list(bpy.context.scene.objects):
        if ob.name.startswith(('东门 ·','五月花广场 ·','五月花 · 水柱')):
            bpy.data.objects.remove(ob,do_unlink=True)
    water=next(m for m in bpy.data.materials if '微澜' in m.name)
    joint=mat('门墙 · 砂岩接缝','655b50',.81)
    limestone=mat('东门 · 暖灰石材','d0bc9e',.51)
    stones=[mat('东门 · 浅砂岩 '+str(k),c,.55) for k,c in enumerate(['d9cab1','cebea6','d6c7b0','cdbba1'])]
    carve=mat('东门 · 浮雕石材','9e896a',.59)
    brass=mat('东门 · 铸铜字','b7803e',.296,.61)
    rust=mat('东门 · 红色路柱','bf4929')
    porphyry=mat('五月花 · 红色石材','92554c',.37)
    soil=mat('五月花 · 栽培土','473b32')
    foliage=mat('五月花 · 小叶黄杨','607438',.82)
    petal=mat('五月花 · 夏花','dd4754')
    rose=mat('五月花 · 暖红花','ec8061')
    b=batch('前进大街 · 八孔石屏、门房及临街题名')
    gates(b)
    marker(b,root)
    columns(b)
    ob=b.finish()
    assert not ob.data.validate()
    b=batch('五月花广场 · 旱喷、花台和长水渠')
    square(b)
    plaza=b.finish()
    assert not plaza.data.validate()
    bpy.context.view_layer.update()
    print('Mayflower & East gate',len(ob.data.loop_triangles),len(plaza.data.loop_triangles))
