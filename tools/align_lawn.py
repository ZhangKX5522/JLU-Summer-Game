"""Dingxin south lawn. Metric positions are shared with stops.gd and the grove bake."""
from math import sin,cos,tau
import json
from pathlib import Path
import bpy
import numpy as np
from core import Batch,mat
from align_qing import wood_surface

def circle(r,a,z):
    return (cos(a)*r,sin(a)*r,z)

def apply(root):
    sites=json.loads((root/'game/street/willows.txt').read_text())
    wood=Batch('鼎新南广场 · 环凳放射形木条')
    body=Batch('鼎新南广场 · 环形钢梁和树池')
    branches=Batch('鼎新南广场 · 柳树低分叉')
    uv=[]
    floor=mat('陶土铺装 · 树下透水砖','ad8172',.76)
    soil=mat('树穴腐殖土','493626',.96)
    rail=mat('环凳 · 黑色金属','332e2b',.51,.58)
    rim=mat('木纹肋板 · 内外倒角','71422d',.54)
    deck=mat('北清湖 · 横铺防腐木 · 环座','805035',.58)
    bark=mat('柳树 · 黑褐老枝','49382e',.86)
    for index,(x,y) in enumerate(sites):
        body.at(x,y,.065)
        wood.at(x,y,.065)
        # Flush brick landing, dark annular underframe and nine pairs of feet.
        body.tube((0,0,-.164),(0,0,.0),3.24,floor,72)
        body.tube((0,0,-.01),(0,0,.023),1.474,soil,48)
        for j in range(9):
            a=tau*j/9.
            body.box(*circle(1.73,a,.362),.52,.057,.041,rail,a)
            for r in [1.544,1.903]:
                body.box(*circle(r,a,.18),.049,.049,.36,rail,a)
                body.box(*circle(r,a,.014),.112,.115,.027,rail,a)
        for j in range(96):
            a=tau*j/96.
            b=tau*(j+1)/96.
            for r in [1.54,1.91]:
                body.box(*circle(r,(a+b)*.5,.394),.038,r*.0665,.052,rail,(a+b)*.5)
        # Individual wedge-cut slats. Top faces use a shared radial UV island
        # per plank, side faces and the 5 mm edge bevel catch the low sun.
        for j in range(116):
            a=tau*j/116+.0018
            b=tau*(j+1)/116-.0018
            low=[circle(r,t,.42) for r,t in [(1.431,a),(2.,a),(2.,b),(1.431,b)]]
            middle=[(u,v,.459) for u,v,_ in low]
            top=[circle(r,t,.464) for r,t in [(1.436,a+.002),(1.995,a+.002),(1.995,b-.002),(1.436,b-.002)]]
            for bottom,upper in [(low,middle),(middle,top)]:
                for i in range(4):
                    k=(i+1)%4
                    body.face([bottom[i],bottom[k],upper[k],upper[i]],rim)
            body.face(low[::-1],rim)
            wood.face(top,deck)
            t=j-300
            uv.append([(0.,t+.023),(2.16,t+.023),(2.16,t+.977),(0.,t+.977)])
        # Branching leaders meet the drooping, wind-animated willow crown.
        branches.at(x,y,.041,index*1.92+.33)
        for j in range(3):
            a=j*tau/3.
            pts=[circle(d,a+t,h) for d,t,h in [(.0,0,-.1),(.23,.09,.68),(.59,.03,1.56),
                 (.83,-.12,2.18),(1.59,-.32,2.78),(2.47,-.24,3.89),(3.19,-.17,4.46)]]
            radii=[.298,.216,.172,.14,.105,.058,.022]
            for k,(p,q) in enumerate(zip(pts,pts[1:])):
                branches.tube(p,q,radii[k],bark,11,radii[k+1])
                if k in [1,2,3]:
                    branches.ball(*q,*([radii[k+1]*1.04]*3),bark,10,5)
            branches.tube(pts[3],circle(1.32,a+.15,3.8),.084,bark,9,.048)
            branches.tube(circle(1.32,a+.15,3.8),circle(2.17,a+.47,4.6),.054,bark,8,.019)
        # The bin sits beside the path outside the approach to any seat.
        bx,by=(x-3.75,y-1.86) if index==0 else (x+3.93,y+.84)
        body.at(bx,by,.058,.28 if index==0 else -.65)
        body.box(0,0,-.052,1.18,.74,.142,floor)
        body.box(0,0,.433,.89,.469,.74,rail)
        for side in [-1.,1.]:
            for i in range(12):body.box((i-5.5)*.069,.241*side,.43,.058,.021,.652,rim)
            body.box(.33*side,0,.92,.037,.256,.279,rail)
            for k in [-1.,1.]:
                body.box(.44*side,.215*k,.45,.044,.049,.862,rail)
                body.box(.215*k,.26*side,.563,.134,.012,.116,mat('分类牌 · 青灰','82a3a3',.49))
        body.box(0,0,1.068,1.,.561,.046,rail)
    body.finish()
    branches.finish()
    wood_surface(wood,uv)
    bpy.context.view_layer.update()
