"""Jingxin north return and the east lobby of Wang Xianghao.
Local coordinates use the parent building's metre grid. See references/portals18.md.
"""
from math import atan2, cos, degrees, hypot, radians, sin

import bpy
import numpy as np

from align_law17 import glyphs
from core import Batch, ink, mat, paving, silver, steel, warm
from east_core import Side

JX = '敬信楼 · 教育中心门阶'
WX = '王湘浩楼 · 东门石阶'
WANG = (-702.51, 1172.05, 0., radians(-100))


def is_entry(name):
    return name in (JX, WX)


def walkable(name, vs, norm, mi, mesh):
    return norm[:, 1] > .99


def solid(name, vs, norm, mi, mesh, mask):
    # Only the horizontal steps and their own risers are in these meshes.
    return np.zeros_like(mask)


def palette():
    global stone, seam, sand, cap, black, sill, tint, shade, alloy, trim, red
    stone = mat('东门 · 暖灰砂岩', 'c4b79d', .66, 0, 'e4d9c0', 1.81, .009)
    seam = mat('门廊 · 影缝', '807665', .82)
    sand = mat('敬信 · 燕麦色石材', 'b9a68d', .72, 0, 'dbccb8', 1.66, .009)
    cap = mat('门廊 · 干挂石材', 'dbd4c7', .63, 0, 'e6e2db', 4, .006)
    black = mat('门廊 · 暗石材', '4d4c48', .68, 0, '62615e', 7., .005)
    sill = mat('火烧花岗岩 · 浅灰踏面', '969185', .7, 0, 'c9c3b8', 5.2, .006)
    tint = mat('门廊 · 青灰玻璃', '3a555b', .14, .44)
    shade = mat('门廊 · 暗玻璃', '27343c', .18, .39)
    alloy = mat('门廊 · 抛光铝', 'c6c3bc', .27, .66)
    trim = mat('门廊 · 铜字', 'd7b678', .29, .56)
    red = mat('敬信 · 红砂岩嵌条', '71362d', .44)


def doors(f, width, base, n=6):
    """Glazed doors, sill plates, sidelights and independently hung pulls."""
    w = width/n
    f.box(0, .088, base+1.62, width+.17, .168, 3.24, steel)
    for i in range(n):
        x = (i-(n-1)/2)*w
        f.sheet(x, .184, base+1.265, w-.073, 2.36, tint if i%3 else shade)
        f.sheet(x, .186, base+2.891, w-.072, .59, shade)
        f.box(x, .205, base+.127, w-.044, .045, .171, silver)
        f.sheet(x, .191, base+1.15, w-.097, .033, cap)
        f.sheet(x, .191, base+1.104, w-.097, .014, cap)
        f.box(x, .214, base+2.543, w-.03, .079, .085, alloy)
        side = 1 if not i%2 else -1
        u = x + side*(w/2-.176)
        f.line(u,.316,base+.81,u,.316,base+1.56,.021,alloy)
        for h in (.91,1.45):
            f.line(u,.195,base+h,u,.316,base+h,.019,silver)
            f.box(x-side*(w/2-.033),.23,base+h*1.54,.036,.043,.091,alloy)
    for i in range(n+1):
        f.box((i-n/2)*w,.215,base+1.607,.054,.092,3.19,alloy)
    f.box(0,.212,base+3.23,width+.174,.164,.108,silver)
    f.box(0,.21,base+.018,width+.21,.36,.035,black)


def stair(t, b, x, y, depth, width, top, rise, count):
    """Terrace aligned with the door, then a row of separate stone treads."""
    t.box(x,-y-depth/2,top/2,width,depth,top,sill)
    for i in range(count-1):
        h=top-(i+1)*rise
        t.box(x,-y-depth-.36*(i+.5),h/2,width,.36,h,sill)
    for i in range(count):
        h=top-i*rise
        v=y+depth+.36*i
        for a in (.047,.087):
            b.flat(x,-v+a,h+.004,width-.04,.018,black)
        b.box(x,-v-.006,h-.043,width,.012,.056,seam)
        for k in range(1,round(width)):
            u=x+width*(k/round(width)-.5)
            b.flat(u,-v+.18,h+.003,.012,.35,seam)


def emba(root, f):
    # The campus name is in calligraphy. The four Latin capitals below it
    # are individually cut metal strips in a plain block style.
    nickel=mat('教育中心 · 拉丝钛钢','97958c',.49,.49)
    glyphs(root,f,'吉林大学',4.772,.203,.931,1.22,nickel)
    g=Side(f.b,*f.p(1.975,0.,0.)[:2],degrees(f.a))
    glyphs(root,g,'教育中心',2.937,.208,.863,1.014,nickel)
    def stroke(cx,points):
        for (x,z),(y,h) in zip(points,points[1:]):
            dx,dz=y-x,h-z
            scale=.048/hypot(dx,dz)
            a,b=dz*scale,-dx*scale
            pts=[f.p(cx+u+du,d,2.937+v+dv) for d in (.163,.241)
                 for u,v,du,dv in ((x,z,a,b),(y,h,a,b),(y,h,-a,-b),(x,z,-a,-b))]
            f.b.geom(pts,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),
                          (2,3,7,6),(3,0,4,7)],nickel)
    stroke(-3.33,[(.264,.35),(-.24,.35),(-.24,-.35),(.264,-.35)])
    stroke(-3.33,[(-.24,0.),(.2,0.)])
    stroke(-2.38,[(-.31,-.398),(-.31,.36),(0.,-.345),(.31,.36),(.31,-.398)])
    stroke(-1.405,[(-.256,-.393),(-.256,.393)])
    for z in (.18,-.18):
        stroke(-1.405,[(-.256,z-.18)]+[(.051+.206*cos(radians(a)),z+.18*sin(radians(a)))
                                      for a in range(-90,91,15)]+[(-.256,z+.18)])
    stroke(-.51,[(-.304,-.386),(-.038,.361),(.037,.361),(.302,-.386)])
    stroke(-.51,[(-.216,-.152),(.216,-.152)])


def jingxin(root):
    original=next(o for o in bpy.context.scene.objects if o.name.startswith('敬信楼 ｜'))
    b=Batch('敬信楼 · 北侧教育中心凹廊与弧形石屏')
    t=Batch(JX)
    # The existing entrance's angled screen ends at x=10.58, z=11.82.
    # Continue its coping down to the tower's other side. The right gallery
    # curves back, but the inset inscription has a flat mounting surface.
    wall=[(10.52,78.67,11.82),(11.68,78.57,11.66),(25.,77.31,10.04),
          (26.6,77.02,9.84),(28.,76.65,9.69),(30.,75.87,9.53),
          (35.,73.92,9.38),(37.,73.14,9.39),(39.,72.,9.44),
          (40.5,70.81,9.54),(41.6,69.32,9.65),(42.25,67.42,9.76),
          (42.4,62.12,9.81)]
    for i,((x,y,h),(u,v,k)) in enumerate(zip(wall,wall[1:])):
        w=hypot(u-x,y-v)
        f=Side(b,x,-y,degrees(atan2(y-v,u-x)))
        bottom=6.84 if i==1 else .005
        # Facing, parapet, coping and low-slope roof behind the screen.
        def fascia(lo,hi,a,c,off,material):
            b.face([f.p(r,off,z) for r,z in ((0,lo),(w,hi),(w,c),(0,a))],material)
        fascia(bottom,bottom,h,k,0,sand)
        fascia(h-.17,k-.17,h,k,.017,stone)
        fascia(h-.203,k-.203,h-.172,k-.172,.022,seam)
        for d in (.0,-.61):
            fascia(h,k,h+.158,k+.158,d,cap)
        b.face([f.p(0,.06,h+.158),f.p(w,.06,k+.158),f.p(w,-.64,k+.158),f.p(0,-.64,h+.158)],cap)
        b.face([(x,-y,h-.18),(u,-v,k-.18),(u,-61.88,k-.18),(x,-61.88,h-.18)],stone)
        if not i and x<10.6:
            b.box(10.63,-70.34,10.11,.12,16.52,3.24,sand)
        count=max(1,round(w/1.13))
        for j in range(count):
            z=h+(k-h)*j/count-.214
            f.sheet(w*j/count,.013,(z+bottom)/2,.019,z-bottom,seam)
        for z in np.arange(.57,min(h,k)-.2,.57):
            if z>bottom: f.sheet(w/2,.014,z,w,.016,seam)
        if i!=1:f.sheet(w/2,.018,.289,w,.49,black)
    # Rectangular recess and deep return. Glazing to the left is separate
    # from the operating door on the right, as on the college photograph.
    b.box(18.34,-67.94,4.4,13.42,8.54,8.8,sand)
    b.box(11.55,-75.29,3.44,.26,6.56,6.88,sand)
    b.box(25.24,-69.67,3.44,.5,15.27,6.88,sand)
    b.box(34.,-62.41,4.56,17.04,.76,9.12,stone)
    b.face([(11.68,-78.57,6.84),(11.68,-72.,6.84),(25.,-72.,6.84),(25.,-77.31,6.84)],sand)
    f=Side(b,18.34,-72.21)
    for i in range(12):f.sheet((i-5.5)*1.13,.013,3.48,.02,6.68,seam)
    for j in range(1,12):f.sheet(0,.014,.57*j,13.32,.017,seam)
    for z in (1.95,4.95):
        f.box(-3.355,.06,z,5.73,.12,2.22,steel)
        for j in range(5):
            f.sheet(-3.355+(j-2)*1.124,.132,z,1.069,2.077,shade if j%3 else tint)
    f=Side(b,21.2,-72.24)
    doors(f,5.90,.762)
    for s in (-1,1):
        f.box(3.116*s,.212,2.43,.297,.446,3.44,alloy)
        for z,h in ((1.23,.73),(1.96,.44),(3.17,1.74)):
            f.box(3.116*s,.458,z,.205,.052,h,red)
    f.box(0,.767,4.223,7.15,1.884,.406,stone)
    f.box(0,1.733,4.24,7.11,.16,.544,alloy)
    for x,w in ((-1.796,3.24),(0,.182),(1.796,3.24)):
        f.box(x,1.825,4.241,w,.031,.275,red)
    for x in (-2.,0.,2.):
        f.box(x,1.104,4.004,.42,.284,.044,warm)
    # The lettering stands slightly clear of the pale inset slab.
    f=Side(b,32.5,-74.895,degrees(atan2(1.95,5)))
    f.box(0,.047,3.584,9.42,.186,4.876,cap)
    for j in range(1,9):f.sheet(0,.146,1.146+j*.542,9.42,.017,seam)
    for j in range(-4,5):f.sheet(j*1.046,.147,3.584,.019,4.876,seam)
    emba(root,f)
    stair(t,b,18.34,72.05,6.73,13.34,.762,.151,4)
    # Return at the outside of the platform. Keep the two tree beds clear.
    for s in (-1,1):
        b.box(18.34+6.77*s,-78.56,.56,.211,2.78,.86,stone)
        b.box(18.34+6.77*s,-78.56,1.036,.24,2.84,.095,cap)
    # A few split-system condensers along the adjoining teaching wing.
    for x,h in ((48.9,5.05),(54.7,8.98),(60.45,5.05),(71.72,12.91)):
        f=Side(b,x,-62.44)
        f.box(0,.25,h,.982,.471,.663,cap)
        for i in range(9):f.sheet(-.104,.497,h+(i-4)*.057,.632,.029,steel)
        for s in (-1,1):f.box(.36*s,.21,h-.361,.052,.64,.071,silver)
        f.line(.496,.25,h-.14,.62,.04,h-.22,.028,cap)
    for group in (b,t):
        obj=group.finish()
        obj.matrix_world=original.matrix_world.copy()


def wang(root):
    b=Batch('王湘浩楼 · 东侧报告厅与门廊').at(*WANG)
    t=Batch(WX).at(*WANG)
    # The two flanking lecture theatres are separate from the western
    # entrance. Keep the new lobby in the setback between their end bays.
    f=Side(b,0,-29.5)
    f.box(0,.226,2.508,10.87,.447,5.016,stone)
    f.box(0,.51,2.276,8.44,.198,3.751,ink)
    for s in (-1,1):
        f.box(4.882*s,.53,2.365,1.381,.638,4.73,stone)
        f.box(4.882*s,.53,.338,1.425,.711,.656,black)
        for j in range(1,7):f.sheet(4.88*s,.857,.63+.584*j,1.371,.018,seam)
        f.sheet(3.564*s,.622,2.276,1.18,3.46,tint)
        f.box(3.564*s,.66,3.17,1.24,.085,.076,alloy)
        f.box(4.882*s,.891,2.54,.25,.176,.984,steel)
        f.box(4.882*s,.998,2.54,.193,.063,.731,warm)
    doors(Side(b,0,-30.11),5.801,.616)
    # Folded fascia and aluminium sunbreaks match the end bays.
    f.box(0,1.864,4.602,11.748,3.803,.814,stone)
    f.box(0,3.78,4.596,11.82,.085,.991,cap)
    f.box(0,3.843,4.16,11.83,.094,.101,black)
    f.box(0,3.858,5.15,11.92,.163,.113,alloy)
    for i in range(-4,5):f.sheet(1.28*i,3.839,4.638,.017,.784,seam)
    glyphs(root,f,'王湘浩楼',4.65,3.91,.552,.867,trim)
    for j in range(17):
        x=(j-8)*.676
        f.box(x,2.077,4.146,.048,3.168,.111,alloy)
        if not j%4:f.box(x,2.802,4.073,.204,.202,.045,warm)
    stair(t,b,0,29.67,4.27,11.526,.616,.128,4)
    for s in (-1,1):
        u=s*5.92
        b.box(u,-32.372,.333,.319,5.424,.666,stone)
        b.box(u,-32.372,.696,.396,5.51,.08,cap)
        for y,h in ((30.74,.616),(32.3,.616),(33.94,.616),(35.05,.104)):
            b.tube((u,-y,h),(u,-y,h+.882),.047,silver,10)
        b.tube((u,-30.53,1.496),(u,-33.94,1.496),.054,silver,10)
        b.tube((u,-33.94,1.496),(u,-35.05,.984),.054,silver,10)
        b.tube((u,-35.05,.984),(u,-35.05,.68),.054,silver,10)
    # The old recessed court was all turf, including the driveway from the
    # parking lot. Taper the apron to the sloping kerb along the road.
    clay=mat('红陶步道 · 报告厅前庭','a47060',.76,0,'af8671',2.7,.005)
    b.face([(-12.194,-64.12,.086),(12.194,-62.35,.086),(12.194,-29.495,.086),(-12.194,-29.495,.086)],paving)
    for s in (-1,1):
        b.flat(s*9.314,-43.364,.091,5.756,26.773,clay)
        b.flat(s*6.429,-46.253,.099,.23,31.802,black)
        b.flat(s*6.073,-46.253,.098,.074,31.801,black)
    for y in (36.04,36.431,55.37,55.76,61.64):
        b.flat(0,-y,.104,12.92,.102,black)
    b.finish()
    t.finish()


def apply(root):
    palette()
    jingxin(root)
    wang(root)
