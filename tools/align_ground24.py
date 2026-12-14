"""Survey-based forecourts and Wen Yuan building corrections, before kerb clipping."""
from math import radians
import bpy
import numpy as np
from core import Batch, mat


def residences():
    # Move each building as one mesh, before its lintel, lettering and roof trim
    # are generated. The service block and ninth dorm share a single mesh.
    for i in range(1,6):
        name=f'中区 · 生活组团 {i}' if i<5 else '中区 · 南排宿舍及体育场东侧附楼'
        obj=bpy.data.objects[name]
        m=obj.data
        xyz=np.empty((len(m.vertices),3),np.float32)
        m.vertices.foreach_get('co',xyz.ravel())
        if i==5:
            east=xyz[:,0] < -445.
            assert all(np.all(east[list(f.vertices)] == east[f.vertices[0]]) for f in m.polygons)
            xyz[east,:2]+=(-10.,-9.)
            xyz[~east,:2]+=(-3.,-9.)
        else:
            xyz[:,:2]+=(-21.,-2.)
        m.vertices.foreach_set('co',xyz.ravel())
        m.update()
    bpy.context.view_layer.update()


def apply(root):
    residences()
    gray=mat('火烧花岗岩 · 求实路浅灰板','b6b3aa',.83,noise='d6d0c3',scale=8,bump=.008)
    band=mat('火烧花岗岩 · 烧面边带','8a8882',.79,noise='aba89e',scale=7,bump=.007)
    seam=mat('火烧花岗岩 · 浅色分格','d3cec3',.76)
    red=mat('红陶步道 · 日新方砖','9d6860',.87,noise='c58b79',scale=6,bump=.006)
    brick=mat('红陶步道 · 体育馆前场','985e53',.81,noise='c28879',scale=8,bump=.006)
    b=Batch('求实路 · 日新、莘子园与体育馆铺地')
    b.at(-326.7,909.,0.,radians(-9.))
    b.flat(0,0,.081,84,111,gray)
    for s in (-1,1):
        b.flat(40*s,0,.085,.64,110,band)
        b.flat(35*s,-48,.085,.31,14,band)
    b.flat(0,-48,.087,18,14.9,red)
    for s in (-1,1):
        b.flat(s*6,-48,.091,.23,14.9,seam)
        b.flat(s*9,-48,.091,.35,14.9,band)
    for i in range(-10,11):
        if abs(i)>2:b.flat(i*4,-48,.089,.065,14,band)
    for y in (-52,-48,-44):
        b.flat(0,y,.094,83,.07,band)
    b.flat(48.46,0,.074,13.08,112.,gray)
    for x in (43.5,54.5):b.flat(x,0,.077,.31,112.,band)
    # The dining hall has a narrow north approach and planted flanks.
    b.at(-229.4,883.5,0.,radians(-10.1))
    b.flat(-2.75,0,.064,77.5,68,gray)
    b.flat(0,-43,.073,9.4,18,red)
    for s in (-1,1):b.flat(s*4.41,-43,.077,.32,18,band)
    # Four fan entrances meet the surrounding sidewalks through the tree belt.
    for (x,y),(u,v) in [
            ((-394.22,641.18),(-412.,630.)),
            ((-362.81,812.32),(-377.,834.)),
            ((-280.12,620.24),(-263.,597.)),
            ((-248.71,791.38),(-222.,828.))]:
        b.at()
        b.line((x,y),(u,v),.071,5.0,red)
    # The court by the sports hall meets the Wen Yuan crossing.
    b.at(-445.,956.,0.,radians(-9.6))
    b.flat(0,-61,.078,81,27,brick)
    b.flat(0,-75.,.079,25,8,brick)
    for i in range(-8,9):
        b.flat(i*4.8,-61,.082,.081,27,seam)
    for j in range(6):
        b.flat(0,-49.-4.8*j,.084,81,.081,seam)
    b.finish()
    b=Batch('求实路 · 文苑、吕振羽楼与法学楼步道')
    for i in range(4):
        b.at(-555.+8.4*i,680.9+49.3*i,0.,radians(-9.2))
        b.flat(0,-12.6,.067,107.,6.8,gray)
    b.at(-517.,867.,0.,radians(-10.))
    b.flat(0,-11,.067,101.,8.,gray)
    b.flat(0,9,.068,86.,4.,gray)
    b.at(-411.,839.,0.,radians(-9.4))
    b.flat(0,1,.069,33.,40.,gray)
    # Carriageway crossings frame the green between Lv and the law tower.
    b.at(-606.08,953.97,0.,radians(-10.))
    b.flat(-36.,-6.,.074,51.,46.,gray)
    b.flat(17.,-41.,.075,29.,24.,gray)
    b.flat(44.,-10.,.075,19.,25.,gray)
    b.finish()
