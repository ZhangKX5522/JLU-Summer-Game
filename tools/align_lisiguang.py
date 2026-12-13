"""Li Siguang Building on Dingxin West Road. See references/lisiguang.md.

The south portal faces east toward the lawn. Local +x runs toward Dingxin
and local +y away from the road. No destructive edits to the source .blend.
"""
from math import pi
from random import Random
import bpy
import bmesh
from core import Batch, mat, steel, silver, paving, plinth, ink, warm
from east_core import Side
from align_legacy import lettering


def apply(root):
    # Preserve the unrelated blocks sharing the old aerial mesh. Its last
    # northern strip ends at y=311.2, the nearest old Li apron at y=323.
    original = bpy.data.objects["教学与宿舍群 · 北苑及体育场西侧"]
    bm = bmesh.new()
    bm.from_mesh(original.data)
    verts = [v for v in bm.verts if 164 < v.co.x < 290 and 318 < v.co.y < 509]
    assert 0 < len(verts) < len(bm.verts) / 2
    bmesh.ops.delete(bm,geom=verts,context="VERTS")
    bm.to_mesh(original.data)
    bm.free()
    b = Batch("李四光楼 · 修缮后的陶红翼楼、浅色收边与跨层竖窗").at(178,466,0,-pi/2)
    rng = Random(20240516)
    granite = mat("李四光 · 奶油色干挂板","e6d6be",.61)
    brick = mat("李四光 · 暗红陶砖","a4503d",.72)
    russet = mat("李四光 · 陶土红棕肋板","874236",.58)
    offwhite = mat("李四光 · 浅色檐口","f3e1c6",.65)
    coping = mat("李四光 · 暖灰石板","b8a893",.62)
    roof = mat("李四光 · 屋面水泥","777977",.83)
    frame = mat("李四光 · 深灰金属","414344",.34,.46)
    brass = mat("李四光 · 铜字","ffc653",.29,.62)
    bronze = mat("李四光 · 拉丝铜","c79e5d",.31,.56)
    glass = [mat("李四光 · 外窗反射"+str(j),c,.19,.48) for j,c in
             enumerate(["354346","49565c","526264","41525e","364747"])]
    joint = mat("李四光 · 石材阴缝","8e8984",.82)
    b.flat(0,44,.057,72,95,paving)
    b.flat(82,54,.056,100,87,paving)
    b.flat(0,-5.1,.066,62,11.6,paving)
    b.flat(82,8.8,.053,92,10.3,paving)
    for x,y,w,d in [(1,43,24,36),(83,55,42,30)]:
        b.flat(x,y,.081,w,d,plinth)
        for k in range(-3,4):
            b.flat(x+k*3,y,.084,.06,d,roof)

    def panes(f,u,z,w,h,material,detail=True):
        f.sheet(u,.027,z,w+.18,h+.19,frame)
        f.sheet(u,.064,z,w,h,material)
        if w>1.4:
            f.sheet(u,.079,z,.065,h+.12,silver)
            for side in (-1,1):
                f.sheet(u+w*.31*side,.082,z,.042,h,frame)
        f.sheet(u,.086,z+h*.229,w,.068,silver)
        if detail:
            f.box(u,.01,z-h*.5-.084,w+.31,.37,.094,coping)
            for side in (-1,1):
                f.box(u+side*(w/2+.08),.024,z,.098,.218,h+.16,granite)

    def run(f, span, count, offset=0, levels=4, step=4.15, start=0):
        pitch=span/count
        for j in range(levels):
            for k in range(count):
                x=offset+pitch*(k+.5-count/2)
                z=start+(j+.5)*step
                panes(f,x,z,pitch*.78,step*.558,rng.choice(glass),j<2)
        for j in range(1,levels):
            f.sheet(offset,.022,start+j*step,span,.081,russet)
        for k in range(count+1):
            if k%5==0 or k==count:
                f.box(offset+pitch*(k-count/2),.068,start+levels*step/2,
                      .383,.249,levels*step,granite)

    def block(x0,x1,y0,y1,step,exposed,m=granite):
        x,y=(x1+x0)/2,(y0+y1)/2
        w,d=x1-x0,y1-y0
        h=step*4+1.09
        b.box(x,y,h*.5,w,d,h,brick)
        # A continuous pale top storey and stone plinth wrap around red bays.
        b.box(x,y,h-step*.5-.49,w+.024,d+.024,step+1.05,granite)
        b.box(x,y,h-step-1.01,w+.314,d+.314,.154,offwhite)
        b.box(x,y,1.937,w+.023,d+.023,3.85,granite)
        b.box(x,y,3.84,w+.25,d+.25,.166,offwhite)
        b.box(x,y,.348,w+.17,d+.18,.71,coping)
        b.box(x,y,h-.218,w+.27,d+.27,.39,offwhite)
        b.flat(x,y,h+.012,w-.25,d-.25,roof)
        sides=[Side(b,x,y0),Side(b,x1,y,90),Side(b,x,y1,180),Side(b,x0,y,270)]
        for k,(f,L) in enumerate(zip(sides,[w,d,w,d])):
            f.box(0,-.13,h+.25,L,.26,.53,m)
            f.box(0,-.133,h+.556,L+.08,.36,.105,offwhite)
            if k in exposed:
                run(f,L-1.35,max(2,round(L/4.32)),step=step)
                for u in [-L/2+.29,L/2-.29]:
                    f.box(u,.102,h*.5,.104,.19,h+.3,frame)
                    for j in range(4):
                        f.box(u,.126,1.94+j*step,.165,.21,.07,silver)
        return sides

    # The GIS outline has a deep recess between the front wings, an
    # exposed stair tower and two angular courts instead of two hip roofs.
    block(-30.8,-14.4,14,82,4.47,[0,2,3],offwhite)
    block(-14.4,19.8,65,82,4.44,[0,2])
    block(19.8,33.9,19.2,82,4.42,[1,2,3])
    block(33.9,60.9,57.3,82.6,4.28,[0,2,3])
    block(60.9,77.8,13.6,95.1,4.23,[1,3])
    block(77.8,114.1,74.8,93.7,4.29,[0,2])
    block(114.1,130.6,15,95.3,4.25,[0,1,2,3])
    block(77.8,114.1,14.6,32.9,4.24,[2])
    block(61.9,124.1,11.61,18.57,4.13,[0,1,3])
    block(37.6,61.7,8.96,25.69,4.11,[0,1,2,3])
    block(27.7,37.6,11.51,21.4,4.36,[0,2])
    block(12.2,27.7,14,19.2,4.41,[2])
    # Stairs and raised ventilation kiosks in the courtyards.
    for x,y in [(-11,68.6),(15.8,66.7),(69.9,86.2),(116.3,24.8)]:
        b.box(x,y,10.84,6.2,9.94,21.68,brick)
        b.box(x,y,21.79,6.52,10.28,.26,offwhite)
        b.flat(x,y,21.95,6,9.6,roof)
        f=Side(b,x,y-4.971)
        for i in [-1,0,1]:
            f.box(1.61*i,.027,10.78,1.29,.22,17.64,glass[1])
        for i in range(8):
            f.box(0,.164,2+i*2.24,5,.11,.109,silver)
    for x,y,n,z in [(-7,73.7,4,19),(89,84,5,18.3),(119,67,3,18.3)]:
        for k in range(n):
            b.box(x+2.42*k,y,z+.56,1.95,2.77,1.26,coping)
            b.box(x+2.42*k,y,z+1.18,1.61,2.49,.084,frame)
            for j in range(5):
                b.box(x+2.42*k,y-1+j*.482,z+1.25,1.68,.078,.056,silver)

    # In Dawnw's view the high letter pier wraps around a recessed corner
    # lobby. The large openings carry three rows of glass under a short
    # top row, with six full-height slots to the right of the entrance.
    b.box(0,9.8,9.52,58,9.6,19.04,granite)
    b.box(0,2.52,16.55,58,5.04,4.98,granite)
    b.box(0,7.33,19.15,58.36,14.98,.22,offwhite)
    b.flat(0,7.33,19.28,57.78,14.35,roof)
    for y in (.12,14.49):
        b.box(0,y,19.52,58,.25,.65,granite)
    for x in [-28.9,28.9]:
        b.box(x,7.34,19.52,.24,14.76,.65,granite)
        b.box(x,7.34,19.89,.32,14.88,.1,offwhite)
    for x in (-29,29):
        f=Side(b,x,7.29,90 if x>0 else 270)
        run(f,12.36,4,levels=1,start=14.13,step=3.91)
        if x>0:
            run(f,12.36,4,levels=3,step=4.47)
        f.box(0,.075,17.52,14.6,.147,.15,offwhite)
    b.box(26.61,2.605,7.13,4.78,5.21,14.24,brick)
    b.box(-7.14,2.59,7.11,4.5,5.17,14.22,brick)
    b.box(-25.67,1.4,7.14,6.66,2.8,14.28,brick)
    b.box(-20.63,1.427,7.09,3.49,2.84,14.18,brick)
    b.box(-26.85,4,1.21,4.01,2.37,2.39,ink)
    front = Side(b,0,0)
    for x in [-25.18,-7.14,26.61]:
        w = 6.88 if x<-10 else 4.5
        for j in range(1,19):
            front.sheet(x,.019,1.011*j,w,.022,russet if j<14 else joint)
        for k in (-1,0,1):
            front.sheet(x+k*1.32,.022,9.31,.022,18.57,russet)
    lettering(front,"李四光楼",-25.83,.136,11.15,1.62,2.64,brass,True)
    for x in (-22.22,-20.95,-19.68,-9.88):
        front.box(x,.058,9.65,.56,.19,16.43,glass[1])
        for k in range(7):
            front.box(x,.191,1.68+2.42*k,.6,.092,.078,frame)
    for k in range(6):
        panes(front,-2.45+4.836*k,16.01,3.72,2.29,glass[2],False)
    for u,n,d in [(-8.31,3,1.15),(25.11,6,.673)]:
        for i in range(n):
            for j in range(7):
                front.box(u+i*d,.041,2.95+1.54*j,.167,.084,.19,offwhite)
    corner=Side(b,-29,0,270)
    for i in range(2):
        corner.box(-1.03-i*1.14,.022,9.61,.49,.177,16.31,glass[1])
        for j in range(6):
            corner.box(-1.03-i*1.14,.148,1.63+2.67*j,.535,.105,.077,silver)
    for x in [-28.67,-5.12,24.19,28.64]:
        front.box(x,.198,10.01,.105,.24,17.83,frame)
    panes(front,-14.23,16,4.42,2.42,glass[3],False)
    for z in [17.62,19.91]:
        front.box(0,.07,z,58.37,.276,.104,offwhite)
    # Set the curtain wall behind real masonry fins, with transoms and
    # flush metal spandrels on the inside face.
    b.box(9.72,2.58,7.01,29.22,5.14,14.03,ink)
    for j in range(6):
        x=-2.45+j*4.836
        front.curtain(x,3.78,.81,12.89,3,6,glass[j%4],.159,frame)
        for z in (4.63,9.06):
            front.box(x,.222,z,3.84,.14,.69,russet)
    for j in range(7):
        x=-4.87+j*4.836
        front.box(x,.32,7.02,.978,1.01,14.04,brick)
        for side in [-1,1]:front.box(x+side*.461,.841,7.02,.075,.112,14.06,russet)
        front.box(x,.36,.416,1.04,1.18,.822,coping)
        for z in (3.82,7.62,11.42):
            front.sheet(x,.834,z,.982,.036,joint)
    # Two full-height glass returns inside the double-height entrance.
    f=Side(b,-14.14,4.99)
    f.curtain(0,9.66,3.55,10.5,8,5,glass[1],.21,frame)
    f.curtain(0,9.69,.24,3.39,8,1,glass[0],.21,bronze)
    for x in (-3.64,-1.2,1.2,3.64):
        for side in (-1,1):
            f.box(x+side*.119,.34,1.66,.052,.082,.82,bronze)
    for i in range(3):
        f.box(0,3.07,.078+i*.076,10.11,7.04-.58*i,.086,plinth)
    f.box(0,2.94,3.91,10.71,5.88,.129,glass[1])
    f.box(0,5.93,3.91,10.93,.18,.198,steel)
    for i in range(-4,5):
        x=i*1.15
        f.box(x,2.9,3.87,.091,5.93,.214,frame)
        f.line(x,.26,5.92,x,5.41,4.05,.044,silver)
        f.box(x,3.61,3.758,.146,.261,.083,warm)
    b.box(-9.58,2.53,7.19,.87,5.11,14.33,granite)
    b.box(-19.25,2.49,7.15,.86,5.02,14.31,granite)
    for i in (-1,1):
        x=-14.14+i*4.89
        b.box(x,2.62,14,.25,4.6,.44,frame)
    # Corner returns, parapet and a red ceramic spandrel under each attic window.
    for s in (-1,1):
        front.box(s*28.72,.313,9.47,.544,.71,18.97,granite)
    front.box(0,.13,14.048,58.37,.485,.254,offwhite)
    for j in range(6):
        front.box(-2.45+4.836*j,.16,14.393,3.91,.314,.28,brick)
    for j in range(13):
        front.box(-27.42+j*4.56,.25,19.43,.096,.51,.49,coping)
    # Door-side paving and scoring. Keep the existing road and tree row.
    for x in range(-28,29,2):
        b.flat(x,-5.13,.07,.022,10.53,joint)
    for i in range(5):
        b.flat(0,-1.41-i*2,.074,58,.023,joint)
    ob=b.finish()
    assert not ob.data.validate(), ob.name
    print("Li Siguang",len(ob.data.loop_triangles))
    bpy.context.view_layer.update()
