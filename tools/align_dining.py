"""Campus dining halls in the transient export. See references/dining.md."""
from math import radians
from random import Random
import bpy
import bmesh
from core import Batch, mat, paving, stone, plinth, steel, silver, glass, glass2, warm, ink
from east_core import Side
from align_legacy import lettering
import dining38


def remove_obsolete(name,inside):
    ob=bpy.data.objects[name]
    bm=bmesh.new()
    bm.from_mesh(ob.data)
    verts=[v for v in bm.verts if inside(v.co.x,v.co.y)]
    assert verts and all(inside(w.co.x,w.co.y) for v in verts for e in v.link_edges for w in e.verts)
    bmesh.ops.delete(bm,geom=verts,context='VERTS')
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()


def apply(root):
    remove_obsolete("教学与宿舍群 · 北苑及体育场西侧",lambda x,y:-390<x<-299 and 202<y<281)
    remove_obsolete("中区 · 南排宿舍及体育场东侧附楼",lambda x,y:y<826)
    ivory=mat("餐厅 · 浅米石材","ded5c6",.6)
    tile=mat("餐厅 · 冷白墙面","e2e2dc",.68)
    pale=mat("鹏程 · 浅灰外墙","dbd9d4",.64)
    umber=mat("文苑 · 深灰石材","726e6b",.76)
    smoke=mat("文苑 · 暖灰石材","a39e99",.69)
    casing=mat("门廊 · 暖白搪瓷板","f0eeea",.54)
    red=mat("文苑 · 胭脂红字","ae1935",.35,.38)
    liner=mat("餐厅 · 浅灰阴缝","99938a",.76)
    champagne=mat("餐厅 · 香槟金竖梃","94785d",.35,.38)
    vermilion=mat("基础园 · 朱红校名","cf2d35",.35,.45)
    seal=mat("餐厅 · 绛红条板","853848",.52)
    rust=mat("基础园 · 古陶色面砖","a66948",.8)
    pv=mat("基础园 · 蓝硅电池","49627d",.32,.44)
    roof=mat("食堂 · 防水屋面","9c9990")
    rng=Random(202611)
    windows=[mat("食堂 · 外窗反射"+str(i),s,.17,.44)
             for i,s in enumerate(("3f596a","384952","486679","4d6265","38404a"))]

    def shell(b,x,y,w,d,h,m):
        b.box(x,y,h/2,w,d,h,m)
        b.box(x,y,.214,w+.14,d+.14,.46,plinth)
        b.flat(x,y,h+.06,w,d,roof)
        for s in [-1,1]:
            b.box(x,y+s*(d/2-.14),h+.26,w,.28,.55,m)
            b.box(x+s*(w/2-.14),y,h+.26,.28,d,.55,m)
            b.box(x,y+s*(d/2-.14),h+.58,w+.14,.42,.11,silver)
            b.box(x+s*(w/2-.14),y,h+.58,.42,d+.13,.11,silver)
        return [Side(b,x,y-d/2),Side(b,x+w/2,y,90),Side(b,x,y+d/2,180),Side(b,x-w/2,y,270)]

    def bays(f,span,n,bottom,h,ratio=.8,m=steel,skip_middle=False):
        pitch=span/n
        for i in range(n):
            pane=rng.choice(windows)
            if skip_middle and i==n//2:continue
            x=(i-(n-1)/2)*pitch
            w=pitch*ratio
            f.sheet(x,.012,bottom+h/2,w+.19,h+.18,ink)
            f.sheet(x,.054,bottom+h/2,w,h,pane)
            for dx in (-w/2,0,w/2):
                f.sheet(x+dx,.09,bottom+h/2,.061,h,m)
            f.sheet(x,.094,bottom+h*.69,w,.069,m)
            f.box(x,.051,bottom-.065,w+.26,.28,.119,plinth)

    def lobby(f,title,h,kind):
        if kind==3:
            f.curtain(0,8.31,.334,3.164,8,1,glass2,.31,silver)
            f.box(0,.417,2.647,8.426,.102,.106,silver)
            f.box(0,.42,.433,8.37,.076,.231,steel)
            dining38.pulls(f,4,1.03875,.32)
            for i in range(3):
                f.box(0,4.181-.159*i,.075+.111*i,11.22,2.411-.316*i,.128,stone)
            f.box(0,1.685,.162,10.7,3.516,.352,plinth)
            # The five individual red letters stand above a deep white box portal.
            f.box(0,1.611,3.972,10.66,3.65,.965,tile)
            for x in (-4.87,4.87):f.box(x,1.618,1.804,.91,3.63,3.59,tile)
            for x in (-3.,0,3.):f.box(x,2.73,3.466,.28,.28,.051,warm)
            for i in range(-2,3):
                f.line(i*1.948,3.11,4.39,i*1.948,3.11,5.47,.049,steel)
                f.line(i*1.948,2.28,4.39,i*1.948,3.11,5.47,.042,steel)
            lettering(f,title,0,3.223,5.66,1.546,1.948,vermilion)
            return
        # Four dark folding doors behind the deep raised sign.
        f.curtain(0,5.56,.31,3.51,4,1,glass2,.456,ink)
        f.box(0,.551,2.93,5.6,.1,.108,ink)
        if kind==0:
            dining38.pulls(f,2,1.39,.466,seal)
        else:
            for j in range(4):
                f.box((j-1.5)*1.39,.596,1.61,1.31,.054,.12,seal)
            for x in (-1.39,1.39):
                for dx in (-.127,.127):f.box(x+dx,.648,1.64,.046,.094,.684,silver)
        for j in range(5):
            f.box((j-2)*1.39,.601,1.64,.105,.092,2.626,ink)
        for s in [-1,1]:
            f.box(s*3.29,.462,2.134,.858,.87,3.78,smoke if kind==1 else ivory)
            f.box(s*3.24,.928,1.999,.34,.096,.272,steel)
        if kind==1:
            f.box(0,1.58,4.44,18.39,3.09,1.61,smoke)
            f.box(0,1.61,3.811,18.44,3.14,.096,liner)
            lettering(f,title,0,3.214,4.452,1.04,1.45,red)
        else:
            top=6.49 if kind==0 else 5.87
            for s in (-1,1):
                f.box(s*4.042,1.894,top*.5,.639,3.812,top,casing)
                for j in [2.04,4.07]:f.sheet(s*4.042,3.808,j,.643,.03,liner)
            f.box(0,1.894,top-.77,8.17,3.812,1.54,casing)
            f.box(0,1.813,top-1.718,7.92,3.514,.417,ivory)
            for j in [-3,-2,-1,0,1,2,3]:
                f.sheet(j*1.11,3.807,top-.77,.017,1.55,liner)
            lettering(f,title,0,3.875,top-.791,.96,1.318,seal)
        for i in range(3):
            f.box(0,3.932-.211*i,.082+.109*i,9.022,1.68-.417*i,.121,stone)
        f.box(0,1.827,.176,8.72,3.97,.336,plinth)

    def modules(b,x,y,w,d,h):
        b.box(x,y,h+.34,w,d,.36,pv)
        for i in range(round(w/2)+1):
            b.flat(x-w/2+w*i/round(w/2),y,h+.528,.044,d,silver)
        for i in range(round(d/3)+1):
            b.flat(x,y-d/2+d*i/round(d/3),h+.532,w,.046,silver)

    # Base Garden: south glazed hall, open light court, service range,
    # rooftop collectors and raised link to the low western pavilion.
    b=Batch("基础园餐厅 · 西门、连桥与天井").at(-343,241,0,radians(1.1))
    b.flat(0,.15,.077,81,80.3,paving)
    b.flat(0,36.7,.085,14,10,stone)
    faces=shell(b,0,5,71,41,9.59,ivory)
    front=faces[2]
    for s in [-1,1]:
        f=Side(b,s*17,25.5,180)
        f.curtain(0,20.68,.65,7.74,10,4,glass,.12,silver)
        f.box(0,.273,4.84,20.93,.24,.171,steel)
        for j in range(-5,6):f.box(j*2.078,.54,4.49,.61 if j%2 else .117,1.04,8.14,ivory if j%2 else silver)
        front.box(s*6.13,.4,4.68,1.18,.86,9.38,ivory)
        front.box(s*29.25,.124,4.55,.19,.31,8.69,liner)
        for x in (-2.3,0,2.3):front.curtain(s*32+x,1.91,.74,7.3,2,3,glass2,.07,champagne)
        if s==-1:
            for z in (1.,5.24):bays(faces[3],38,10,z,2.92,.72,champagne)
            faces[3].box(0,.04,8.92,41,.2,.91,rust)
        else:
            # Keep the same 20 pane samples as the elevation it replaces.
            dining38.west(faces[1],ivory,liner,[rng.choice(windows) for _ in range(20)])
            lobby(faces[1],'基础园餐厅',4.45,3)
        shell(b,s*23,-20,14,11.8,9.47,ivory)
        modules(b,s*23,-20,12,10,9.47)
    front.box(0,.64,9.14,71,1.45,1.51,rust)
    front.curtain(0,10.53,4.43,3.86,7,2,glass,.087,champagne)
    dining38.side_door(front,4,ivory)
    rear=shell(b,0,-32.15,58,13.4,9.5,ivory)
    for z in (1,5.1):bays(rear[0],53,15,z,2.61,.52)
    modules(b,0,-32,56,11,9.5)
    modules(b,0,12.9,53,21,9.59)
    west=shell(b,53,-31,45,14,8.84,ivory)
    for z in (1.,5.):
        bays(west[2],42,9,z,2.68,.36)
        bays(west[0],42,9,z,2.68,.36)
        bays(west[1],11.6,3,z,2.68,.37)
    modules(b,53,-31,42,11,8.84)
    b.box(29.9,-31,5.87,5,5.12,3.61,ivory)
    b.finish()
    dining38.parking()

    # The three dining rooms share a service alley on the track side.
    for name,x,y,angle,w,d,h,m,kind in [
        ("鸿鹄餐厅",-461.7,708,-99.4,32.2,21.7,9.87,tile,0),
        ("鹏程餐厅",-447.4,763.1,-99.4,23.6,20.1,9.21,pale,1),
        ("翔远餐厅",-417.4,794.6,170.6,23.65,20.32,9.65,tile,2)]:
        b=Batch(name+" · 文苑街角").at(x,y,0,radians(angle))
        b.flat(0,-2.76,.086,w+4.55,d+12.83,paving)
        b.flat(0,-d/2-4.77,.099,10.46,9.61,plinth)
        front,east,rear,west=shell(b,0,0,w,d,h,m)
        # In this rotated block the local +X end faces north. Only Honghu
        # has its principal facade on that end, beside the service alley.
        for side in [front if kind==0 else east,west]:
            side_entrance=kind==0 and side is front
            for z in (1.11,5.37):
                bays(side,(w if side_entrance else d)-2.11,5,z,2.61,.74,champagne,
                     skip_middle=side_entrance and z<2)
        for z in (1.1,5.48):bays(rear,w-2.51,8,z,2.39,.56)
        if kind==0:
            dining38.side_door(front,2,umber)
            dining38.north(east,smoke,liner)
            front=east
        span=d if kind==0 else w
        # Upper hall: alternating stone trapezoids and exposed glass at the corners.
        rail=5.36 if kind==1 else 5.61
        hh=2.12
        lip=rail+hh
        front.box(0,.16,2.17,span,.41,4.341,umber if kind!=2 else smoke)
        for s in [-1,1]:
            if kind!=2:
                for j in (-1,1):
                    front.curtain(s*(7.32 if kind==0 else span*.31)+j*1.425,2.37,1.022,2.108,2,2,glass2,.412,silver)
            else:
                front.box(s*(w*.25+1.78),1.062,2.22,w*.5-3.66,2.18,4.44,smoke)
            front.box(s*(span*.5-.13),.52,2.09,.123,.15,4.13,silver)
        # Recessed continuous upper lights, white mullions and a single transom.
        front.curtain(0,span+.84,rail,hh,round(span/1.12),1,glass,1.217,silver)
        front.box(0,1.344,rail+hh*.565,span+.94,.103,.087,silver)
        for s in [-1,1]:
            front.box(s*(span*.5-2.44),1.04,rail+hh/2,1.42,2.26,hh+.18,smoke if kind==1 else umber)
            front.box(s*(span*.5+.65),1.04,rail+hh/2,.624,2.26,hh+.18,glass)
        n=8 if kind==0 else 6
        def panel(i,z):
            margin=0 if i in [0,n] or kind==1 else (-.45 if i%2 else .45)
            return (span+2.)*(i/n-.5)+(margin if z==lip else -margin)
        for i in range(n):
            m=pale if kind==1 else (smoke if (i+kind)%2 else umber)
            pts=[front.p(panel(k,z)+dx,2.183,z) for k,z,dx in
                 [(i,lip,.014),(i+1,lip,-.014),(i+1,h+.56,-.014),(i,h+.56,.014)]]
            b.face(pts,m)
            front.box((span+2)*((i+.5)/n-.5),1.068,rail-.829,(span+2)/n-.025,2.159,1.658,m)
        front.box(0,1.047,(lip+h+.56)*.5,span+1.99,2.211,h+.56-lip,liner)
        for j in [-2,-1,0,1,2]:front.box(j*2.858,1.56,rail-1.689,.167,.223,.073,warm)
        front.box(0,1.103,h+.6,span+2.1,2.264,.096,silver)
        lobby(front,name,4.45,kind)
        for u in [-w*.3,w*.25]:
            b.box(u,4,h+.89,4.17,3.71,1.57,ivory)
            b.box(u,4,h+1.729,4.56,4.16,.237,plinth)
            for k in range(3):b.tube((u+1.24*k-1,1.5,h),(u+1.24*k-1,1.5,h+1.26),.275,steel,9)
        b.finish()
    # Lower, stepped kitchens behind the glazed dining rooms.
    b=Batch("文苑餐饮 · 后厨和卸货连廊").at(-438,728,0,radians(-9.4))
    for x,y,w,d,h in [(1,-20,19,46,7.13),(2,13,26,21,7.27),(7,33,24,15,7.17),(8,46,17,13,7.31),(-10,21,6,7,6.1)]:
        f=shell(b,x,y,w,d,h,tile)
        bays(f[1],d-.8,max(2,round(d/4.4)),1.43,1.41,.58)
        b.box(x-1,y,h+.397,w*.4,d*.35,.81,plinth)
    b.finish()
    bpy.context.view_layer.update()
