"""Photo-guided revisions for the two classroom courts, after signs.regenerate.

The flight model stays untouched. Construction happens in each building's
local coordinates. Keep the survey anchors used by the independent close-up
hardware meshes in tools/facade/forge.py.
"""
from math import cos, sin, atan2, radians, hypot, pi

import bpy
import bmesh
from core import Batch, mat
from east_core import Side


def _prune(ob, local, unwanted):
    """Remove whole connected pieces, including their hidden back faces."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    drop = []
    for v in bm.verts:
        if v.tag:
            continue
        v.tag = True
        island = [v]
        for w in island:
            for edge in w.link_edges:
                q = edge.other_vert(w)
                if not q.tag:
                    island.append(q)
                    q.tag = True
        lo, hi = zip(*[(min(a), max(a)) for a in zip(*(local(w.co) for w in island))])
        if unwanted(lo, hi):
            drop.extend(island)
    assert drop, ob.name
    bmesh.ops.delete(bm, geom=drop, context='VERTS')
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()


def _beam(f, start, end, width, height, material):
    # A proper rectangular member in the inclined plane of the canopy.
    d = 0.5*height*(start[2]-end[2])/(end[1]-start[1])
    f.b.geom([f.p(x + dx, y + dy, z0 + dz)
              for x, y, z0 in (start, end)
              for dx, dy, dz in ((-width/2, -d, -height/2), (width/2, -d, -height/2),
                                 (width/2, d, height/2), (-width/2, d, height/2))],
             [(0,1,2,3), (4,7,6,5), (0,4,5,1), (1,5,6,2), (2,6,7,3), (3,7,4,0)], material)


def _jingxin():
    ob = next(o for o in bpy.context.scene.objects if o.name.startswith('敬信楼 ｜'))
    m = {a.name.split(' | ')[-1]: a for a in ob.data.materials}
    ash = m['暖灰石材']
    cop = m['奶白色压顶']
    pewter = m['银灰金属']
    dark = m['窗框']
    glass = m['窗玻璃 2']
    # The old wall hid the round lecture theatre right up to the roof.
    def remove(lo, hi):
        x,y,z = lo
        a,b,h = hi
        flat_screen = x < -14 and a < -6 and y > -79 and b < -76 and h <= 8.61
        narrow_return = x > 5.1 and a < 6.8 and y < -78 and b > -62 and h <= 11.7
        grid = y < -77.54 and b < -77.48 and (h-z > 7 or a-x > 12) and y > -77.57
        old_cube = -13.31 < x < -13.28 and -6.96 < a < -6.92 and y < -77.
        return flat_screen or narrow_return or grid or old_cube
    _prune(ob, tuple, remove)
    # Reduce the saturation of the kiln brick under the evening sun.
    for key,tint in [('红色陶砖','975347'),('窑变红砖','8e4b43'),('赭色陶砖','a0584c')]:
        m[key] = mat('敬信 · '+key,tint,.81)
        ob.data.materials[ob.data.materials.find('JX | '+key)] = m[key]
    brick = m['红色陶砖']
    joints = mat('敬信 · 板缝','857d73',.78)
    russet = mat('敬信 · 磨光红石材','713f36',.39)
    fleck = mat('敬信 · 窑变花砖','ca8968',.77)
    b = Batch('敬信楼 · 弧厅、转角窗和斜墙')
    f = Side(b,-.55,-77.5)
    # The slab seams repeat at roughly 2:1. The three glyphs and six door
    # leaves keep their original centres, exactly aligned with the hardware.
    for i in range(-5,6):
        f.sheet(i*1.26,.016,4.27,.020,8.02,joints)
    for i in range(15):
        f.sheet(.07,.018,.57+i*.54,12.96,.018,joints)
    for s in (-1,1):
        f.box(s*3.35,.38,2.31,.49,.30,4.01,pewter)
        for low,high in ((.47,1.05),(1.14,1.38),(1.48,2.88),(2.98,3.21),(3.30,4.17)):
            f.box(s*3.35,.548,(low+high)/2,.343,.06,high-low,russet)
        f.box(s*1.948,.566,4.055,2.53,.07,.30,russet)
        f.box(s*.244,.567,4.055,.20,.072,.30,russet)
    f.box(0,.485,4.06,6.45,.087,.45,pewter)
    f.box(0,.575,3.899,6.15,.107,.089,pewter)

    # The right return fans out toward the pavement. The exposed front
    # is a raking stone plane with a continuous cap returning to the tower.
    def sloping(p,q,low,high):
        x,y=p
        dx,dy=q[0]-x,q[1]-y
        w=hypot(dx,dy)
        wall=Side(b,x,y,atan2(dy,dx)*180/pi)
        def strip(u,v,h,k,off,material):
            b.face([wall.p(i,off,z) for i,z in ((u,h),(v,k),(v,k+.018),(u,h+.018))],material)
        for offset in (0,-.62):
            b.face([wall.p(i,offset,z) for i,z in ((0,0),(w,0),(w,high),(0,low))],ash)
        for a,c,d,material in [(low,high,.24,cop),(low-.13,high-.13,.043,joints)]:
            b.face([wall.p(i,.05,z) for i,z in ((0,a),(w,c),(w,c+d),(0,a+d))],material)
        b.face([wall.p(i,o,z+.24) for i,o,z in ((0,.05,low),(w,.05,high),(w,-.68,high),(0,-.68,low))],cop)
        for i in range(round(w/1.26)+1):
            t=i/round(w/1.26)
            h=low+t*(high-low)
            wall.sheet(t*w,.017,h/2,.018,h,joints)
        for i in range(23):
            h=.57+.54*i
            if h>max(low,high): break
            start = max(0,(h-low)/(high-low)*w) if high>low else 0
            end = min(w,(h-low)/(high-low)*w) if high<low else w
            if start < end:
                strip(start,end,h,h,.019,joints)
    sloping((4.87,-77.61),(10.58,-78.67),8.53,11.82)
    sloping((10.58,-78.67),(10.58,-63.19),11.82,11.82)
    # Close the roof behind the parapet and continue the granite base.
    b.box(7.76,-69.98,4.275,4.47,14.69,8.55,ash)
    b.box(7.76,-69.98,8.57,4.47,14.69,.118,m['防水层'])
    b.box(7.73,-77.76,4.22,4.46,.46,8.44,ash,-.182)
    # A corner bay above the seam between the brick drum and the vestibule.
    b.box(-12.34,-64.12,13.79,10.86,7.68,10.86,brick)
    b.box(-12.34,-64.12,19.27,11.22,8.01,.30,cop)
    for wing,x,y,w,a in ((0,-12.34,-67.96,10.86,0),(1,-6.91,-64.12,7.68,90)):
        side=Side(b,x,y,a)
        for level in (11.88,15.83):
            side.box(0,.085,level,w-.18,.22,2.75,dark)
            count=(6,4)[wing]
            for j in range(count):
                side.sheet(((j+.5)/count-.5)*(w-.31),.201,level,(w-.31)/count-.076,2.58,glass)
            side.box(0,.245,level+.75,w-.18,.11,.069,dark)
            for sign in (-1,1):
                side.box(0,.181,level+sign*1.435,w+.36,.39,.158,cop)
        for sign in (-1,1):
            side.box(sign*(w/2-.18),.13,13.94,.367,.49,10.81,cop)

    # Extend the curved brick return to the entrance. A thin band at each
    # floor aligns with the old theatre rings. The deep coping casts a shadow.
    def end(t,r):
        return (-15.8+(9.05+r)*sin(t), -69.14-(10.0+r)*cos(t))
    def edge(a,c,z,h,w,material):
        dx,dy=c[0]-a[0],c[1]-a[1]
        b.box((a[0]+c[0])/2,(a[1]+c[1])/2,z,hypot(dx,dy)+.028,w,h,material,atan2(dy,dx))
    # Close the remaining gap with coursed brick, returning to the first
    # stone joint at the left jamb of the entrance.
    b.box(-8.07,-72.54,4.255,2.36,9.69,8.51,brick)
    b.box(-8.07,-72.54,8.525,2.36,9.69,.109,cop)
    for z in (.675,4.615):
        b.box(-8.07,-77.412,z,2.36,.113,.125,m['砂岩线脚'])
    for i in range(20):
        a,c=(i-3)*.085,(i-2)*.085
        for off,z,h,w,material in ((-.22,6.29,12.38,.47,brick),(.08,.33,.60,.30,m['勒脚花岗岩']),
                                    (.50,12.42,.33,1.42,joints),(.88,13.51,1.92,.54,ash),
                                    (.81,14.50,.19,.81,cop)):
            edge(end(a,off),end(c,off),z,h,w,material)
        for z in (.675,4.615,8.555):
            edge(end(a,.058),end(c,.058),z,.125,.20,m['砂岩线脚'])
        for z in (13.19,13.82):
            edge(end(a,1.157),end(c,1.157),z,.022,.04,joints)
        x,y=end(a,1.15)
        b.box(x,y,13.54,.13 if i%5==0 else .024,.13 if i%5==0 else .024,2.03,cop if i%5==0 else joints)
        b.face([(*p,14.60) for p in (end(a,1.22),end(c,1.22),(-18.,-68.))],m['蓝色金属屋面'])
    # Light brick inlays on the curved surfaces. Follow the actual chords
    # so the short inlays never disappear behind the faceted wall.
    def bond(a,c,rows=23):
        for row in range(rows):
            z=.97+row*.486
            if min(abs(z-s) for s in (4.615,8.555))<.105: continue
            t=.31+.40*(row%2)
            x,y=(u*(1-t)+v*t for u,v in zip(a,c))
            dx,dy=c[0]-a[0],c[1]-a[1]
            Side(b,x,y,atan2(dy,dx)*180/pi).sheet(0,.033,z,.178,.074,fleck)
    for i in range(3):
        bond((-9.22+i*.769,-77.4),(-9.22+(i+1)*.769,-77.4),16)
    for i in range(18):
        bond(end((i-3)*.085,.025),end((i-2)*.085,.025))
    def drum(i):
        u,v=21.41*cos(i*pi/48),14.26*sin(i*pi/48)
        return -28.4+u*cos(.39)-v*sin(.39),-69.5+u*sin(.39)+v*cos(.39)
    for i in range(45,85):
        bond(drum(i),drum(i+1))
    result=b.finish()
    result.matrix_world=ob.matrix_world.copy()
    return result


def _yifu():
    ob = next(o for o in bpy.context.scene.objects if o.name.startswith('逸夫教学楼 |'))
    origin=(-902.6,795.2,0,radians(171.))
    c,s=cos(origin[3]),sin(origin[3])
    def local(p):
        x,y=p.x-origin[0],p.y-origin[1]
        return x*c+y*s, y*c-x*s, p.z

    def remove(lo,hi):
        x,y,z=lo
        a,e,h=hi
        # Two six-storey faces. Keep the north and south doors, which have
        # separate close-up metalwork. Remove their old continuous strips.
        if z>.78 and h<24.26 and x>-40.8 and a<55.4:
            if (y>=16.46 and e<=16.875) or (y>=38.125 and e<=38.54):
                return True
        if h-z>24 and a-x<2.3 and (16.46<y<16.5 or 38.05<y<38.15):
            return True
        # The high lobby fanlight, joints and canopy stays, not the glyphs.
        if x>-17.45 and a<-12.84 and y>-17.4 and e<5.21:
            if 4.55<z and h<7.38:
                return True
            if z>=4.36 and h<5.71 and h-z>.97:
                return True
            if x>-13.15 and a<-13.12:
                return True
        # Tall windows of the single-storey link beside the west entrance.
        if x>-29.72 and a<-29.36 and y>4.38 and e<16.5 and z>.82 and h<4.04:
            return True
        return False

    _prune(ob,local,remove)
    stone=mat('逸夫 · 门厅芝麻灰花岗岩','96928f',.57,0,'c6c2bf',3)
    reveal=mat('逸夫 · 凹槽石材','878480',.61)
    shell=mat('逸夫 · 乳白色外墙','d3d3cc',.64,0,'e2e2db',2.7)
    seam=mat('逸夫 · 密封胶','777676',.74)
    deep=mat('逸夫 · 断桥铝','202932',.32,.35)
    edge=mat('逸夫 · 阳极铝收口','3d4448',.38,.5)
    pale=mat('逸夫 · 粉末喷涂金属','cacdc9',.42,.22)
    navy=mat('逸夫 · 腰贴','223b87',.42,.03)
    pane=bpy.data.materials['钢化玻璃']
    shades=[bpy.data.materials['东区 | 外窗反射 %d'%i] for i in (0,1,3,4,5)]
    ob.data.materials[ob.data.materials.find('东区 | 珍珠灰石材')]=shell
    b=Batch('逸夫教学楼 · 西庭院、实墙窗带和深檐').at(*origin)
    f=Side(b,-12.99,-6.12,-90)
    # Coarser salt-and-pepper granite portal. The upper band is framed by a
    # projecting soldier course and two recessed rectangular panels.
    f.box(0,.174,8.115,22.36,.092,1.95,stone)
    f.box(0,.171,7.272,22.42,.158,.254,stone)
    f.box(0,.179,9.015,22.45,.205,.208,stone)
    for i in range(1,32):
        u=22.36*(i/32-.5)
        f.sheet(u,.226,8.146,.022,1.47,seam)
        f.sheet(u-.261,.286,9.045,.021,.134,seam)
        f.sheet(u-.261,.254,7.28,.021,.243,seam)
    for h in (7.41,8.144,8.897):
        f.sheet(0,.227,h,22.34,.020,seam)
    for sign in (-1,1):
        f.box(sign*9.14,.157,3.56,4.01,.102,7.12,stone)
        f.box(sign*8.92,.223,6.16,2.07,.032,1.46,reveal)
        f.box(sign*8.928,.247,6.16,1.96,.023,1.35,stone)
        for i in range(1,6):
            f.sheet(sign*(7.13+.67*i),.217,3.55,.019,7.10,seam)
        for i in range(1,10):
            f.sheet(sign*9.14,.219, i*.715,4,.019,seam)
        f.box(sign*7.17,.253,2.42,.18,.22,3.80,deep)
    # Thirteen transom bays, two square hopper windows, and folded dark
    # canopy profiles. The first floor glass reflects per pane, not per wall.
    f.box(0,.189,6.007,14.42,.083,2.296,deep)
    pitch=14.28/13
    for i in range(-6,7):
        for j in (-1,1):
            f.sheet(i*pitch,.245,6.01+j*.549,pitch-.075,1.018,pane)
        if abs(i)==5:
            f.box(i*pitch,.274,5.708,pitch-.086,.092,.077,deep)
            f.box(i*pitch,.276,5.912,pitch-.077,.081,.057,deep)
            for sgn in (-1,1):
                f.box(i*pitch+sgn*.45,.282,5.805,.06,.098,.24,deep)
    for i in range(14):
        f.box((i-6.5)*pitch,.267,6.01,.078,.126,2.32,deep)
    for h in (4.912,6.01,7.106):
        f.box(0,.259,h,14.425,.121,.085,deep)
    # Wide-rimmed steel beam supporting the glazed roof, with a short
    # rectangular tie at each mullion. The extra door handles remain live.
    f.box(0,3.78,4.365,15.705,.251,.442,deep)
    for h in (4.155,4.578):
        f.box(0,3.79,h,15.773,.352,.057,edge)
    for i in range(-5,6):
        u=i*1.354
        _beam(f,(u,.227,4.91),(u,3.82,4.56),.121,.093,deep)
        f.box(u,.31,4.862,.176,.213,.156,edge)
    for i in range(7):
        f.box((i-3)*2.38,.48,2.484,.106,.15,3.65,deep)
    for i in range(12):
        u=(i-5.5)*1.19
        f.sheet(u,.516,1.805,1.051,.124,navy)
        f.sheet(u,.518,1.757,1.052,.018,pale)
    # Long wing. The real dark brows bridge groups of individually punched
    # openings; only the stairwell apertures form an uninterrupted blue band.
    for flip in (False,True):
        a=Side(b,7.3,38.2 if flip else 16.8,180 if flip else 0)
        for i in range(1,112):
            a.sheet((i-56)*.85,.012,12.64,.015,23.80,seam)
        for i in range(1,31):
            a.sheet(0,.014,.61+i*.792,96.19,.014,seam)
        for u,w,n in ((-37.86,16.90,5),(-25.16,6.64,1),(-10.02,20.58,6),
                      (4.50,5.84,1),(19.28,20.23,6),(38.35,15.61,5)):
            for j in range(6):
                z=2.55+j*3.91
                if j==0 and 4<u<22:
                    continue
                if j<5:
                    for sign in (-1,1):
                        a.box(u,.135,z+sign*1.052,w+.066,.34,.177,deep)
                for i in range(n):
                    x=u+w*((i+.5)/n-.5)
                    if n==1:
                        span=w-.32
                        panes=5
                    elif i in (1,2) and u< -30:
                        span=w/n*.43
                        panes=1
                    else:
                        span=w/n*.605
                        panes=2
                    a.box(x,.077,z,span+.149,.202,2.09,deep)
                    a.sheet(x,.188,z,span,1.921,shades[(3*i+j+int(u))%len(shades)])
                    for k in range(1,panes):
                        a.sheet(x+span*(k/panes-.5),.215,z,.071,1.93,deep)
                    a.sheet(x,.217,z+.52,span,.073,deep)
                    if j==5:
                        for sign in (-1,1):
                            a.box(x+sign*(span+.076)*.5,.164,z,.084,.211,2.13,deep)
                        a.box(x,.16,z-1.025,span+.14,.245,.128,deep)
        # The slim downpipes bracket the stairwell. Include collars and a
        # small number of condenser boxes in the lower service bays.
        for u in (-28.91,-21.32,1.06,30.14):
            a.line(u,.211,.39,u,.211,24.57,.061,pale)
            a.line(u,.211,24.57,u,-.011,24.68,.061,pale)
            for j in range(6):
                a.box(u,.153,1.28+j*3.91,.157,.246,.079,edge)
        for x,z in ((-29.87,8.398),(-22.73,12.29),(-14.53,8.398),(26.15,16.23)):
            a.box(x,.307,z,1.13,.51,.773,pale)
            a.box(x-.079,.571,z,.745,.038,.68,deep)
            for k in range(9):
                a.sheet(x-.079,.598,z+(k-4)*.074,.746,.021,pale)
            for sign in (-1,1):
                a.box(x+sign*.406,.267,z-.436,.093,.543,.103,edge)
    # The left-hand link has tall vertical openings on its narrow end and
    # a full run of mullioned glazing along the courtyard side.
    link=Side(b,-29.40,10.4,-90)
    for side,w,n in ((link,12.82,5),(Side(b,-17.90,3.995,0),22.98,16)):
        side.box(0,.082,.374,w,.178,.74,edge)
        for i in range(1,round(w/.87)):
            side.sheet((i/round(w/.87)-.5)*w,.017,2.515,.014,3.52,seam)
        for h in (1.08,1.89,2.72,3.49):
            side.sheet(0,.019,h,w,.013,seam)
        for i in range(n):
            u=(w-1.65)*((i+.5)/n-.5)
            span=(w-1.65)/n*(.54 if n==5 else 1.)
            side.box(u,.091,2.115,span,.19,2.69,deep)
            side.sheet(u,.196,2.115,span-.094,2.56,shades[i%5])
            side.box(u,.182,2.684,span,.056,.075,deep)
            side.sheet(u,.208,2.12,.045,2.62,deep)
    # Dark open pergola above the curved glazing of the tiered hall,
    # visible in the post-refurbishment photo, across from the link.
    side=Side(b,-26.1,-28.15,180)
    for u in (-15.9,-8.,0,8.,15.9):
        side.box(u,0,13.966,.153,.19,1.96,deep)
    for v in (-3.1,-.1,1.034):
        side.box(0,v,14.92,35.75,.24,.257,deep)
    for i in range(33):
        side.box((i-16)*1.108,-.983,14.98,.141,4.177,.162,deep)
    for i in range(33):
        side.sheet((i-16)*1.079,.005,13.986,1.038,1.619,pane)
    side.box(0,.056,13.15,35.75,.182,.13,deep)
    # Brick court, extending from the separately baked stone threshold
    # (v=4.87..8.07). All broad paving faces enter the ground survey to
    # clip grass and flatten the raised lawn, including the lateral paths.
    clay=mat('东区步道 · 逸夫红陶铺装','b88169',.79)
    warm=mat('东区步道 · 逸夫浅红陶','c48d70',.77)
    basalt=mat('东区步道 · 深灰嵌条','797b7b',.74)
    pale_stone=mat('东区步道 · 石材收边','b4b1a8',.71)
    def paving(u,v,w,d,h,material):
        b.flat(*f.p(u,v,h),w,d,material,f.a)
    paving(0,23.02,16.30,29.96,-.031,clay)
    for i in range(6):
        v=8.08+4.96*(i+.5)
        # Alternating bays and pale borders echo the lines in the photo.
        if i%2:
            paving(0,v,15.52,4.49,-.020,warm)
        paving(0,v+2.26,16.30,.283,-.014,basalt)
        for sign in (-1,1):
            paving(7.945*sign,v,.375,4.92,-.009,pale_stone)
            paving(5.14*sign,v,.205,4.92,-.009,basalt)
    # Narrow paths follow the two planted flanks; the middle stays open.
    paving(0,38.0,16.3,.635,-.008,pale_stone)
    paving(-8.94,21.44,1.58,33.12,-.024,pale_stone)
    paving(9.77,21.44,3.24,33.12,-.024,pale_stone)
    paving(.83,39.63,21.12,3.26,-.026,clay)
    paving(-10.62,39.63,1.78,3.26,-.026,pale_stone)
    return b.finish()


def apply(root):
    for ob in (_jingxin(),_yifu()):
        print('Teaching court',ob.name,len(ob.data.loop_triangles))
    bpy.context.view_layer.update()
