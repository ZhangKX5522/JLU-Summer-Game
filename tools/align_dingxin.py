"""Dingxin entrances, in the transient game bake. See references/dingxin.md."""
from math import pi
from functools import lru_cache
import bpy
import numpy as np
from mathutils import Matrix
from core import Batch,mat
from weibei import glyph


@lru_cache(None)
def casting(ch):
    """Cut the counters before bevelling. Use the actual ink bounds for alignment."""
    curve=bpy.data.curves.new('Dingxin lettering','CURVE')
    curve.dimensions='2D'
    curve.fill_mode='BOTH'
    curve.resolution_u=1
    curve.extrude=.034
    curve.bevel_depth=.0025
    curve.bevel_resolution=1
    for contour in glyph(ch):
        path=curve.splines.new('POLY')
        path.points.add(len(contour)-1)
        path.use_cyclic_u=True
        for point,(x,y) in zip(path.points,contour):
            point.co=(x*.001-.5,.5-y*.001,0.,1.)
    temp=bpy.data.objects.new('Title master',curve)
    bpy.context.collection.objects.link(temp)
    bpy.context.view_layer.update()
    mesh=temp.to_mesh()
    v=np.array([pt.co[:] for pt in mesh.vertices])
    f=[tuple(p.vertices) for p in mesh.polygons]
    temp.to_mesh_clear()
    bpy.data.objects.remove(temp,do_unlink=True)
    bpy.data.curves.remove(curve)
    v-=(v.min(axis=0)+v.max(axis=0))*.5
    v/=max(np.ptp(v,axis=0)[:2])
    return v,f


def inscription(batch,text,y,z,size,pitch,metal):
    for i,ch in enumerate(text):
        v,f=casting(ch)
        dx=pitch*(i-.5*(len(text)-1))
        batch.geom([(dx+u,y-w,z+h) for u,h,w in v*size],f,metal)


def main_doors():
    for name in ('铜字 · 鼎新楼','铜字 · 鼎新图书馆','鼎新 · 鼎新图书馆 · 玻璃门厅'):
        bpy.data.objects.remove(bpy.data.objects[name],do_unlink=True)
    north=bpy.data.objects['鼎新 · 北门入口 · 六柱门廊和花岗岩台阶']
    south=north.copy()
    south.name='鼎新 · 南门入口 · 六柱门廊和花岗岩台阶'
    bpy.context.collection.objects.link(south)
    south.matrix_world=Matrix.Translation((0.,426.,0.)) @ Matrix.Rotation(pi,4,'Z') @ north.matrix_world
    enamel=mat('鼎新 · 朱红烤漆铜字','b1171c',.32,.38)
    back=mat('鼎新 · 条幅衬布','b3242b',.82)
    rail=mat('鼎新 · 折边铝合金','918c82',.47,.57)
    frames=Batch('鼎新 · 南北条幅铝框')
    titles=Batch('鼎新 · 魏碑南北门')
    for a in (0,pi):
        titles.at(0,213,0,a)
        inscription(titles,'鼎新楼',-29.339,10.386,1.046,1.79,enamel)
        # The printed face is on a mipmapped quad in facade/details.gd.
        frames.at(0,213,0,a)
        frames.box(0,-31.075,13.263,25.45,.107,1.291,back)
        for i in range(11):
            x=(i-5)*2.48
            frames.box(x,-30.984,13.178,.055,.093,1.493,rail)
            frames.tube((x,-30.98,13.71),(x,-29.55,12.64),.03,rail)
        for side in (-1,1):
            frames.box(0,-31.08,13.263+side*.652,25.52,.145,.033,rail)
            frames.box(side*12.736,-31.08,13.263,.04,.147,1.328,rail)
    frames.finish()
    titles.finish()


def library():
    # Survey east is -X. The two reading wings leave a 27 m court.
    anchor=(-84.8,223.9,0,-pi/2)
    b=Batch('鼎新 · 图书馆东入口').at(*anchor)
    title=Batch('鼎新 · 魏碑东馆').at(*anchor)
    ash=mat('图书馆 · 米黄石材','d9cdb4',.76)
    joint=mat('图书馆 · 石材背缝','978d7b',.87)
    cap=mat('图书馆 · 压顶','ede2cb',.61)
    plinth=mat('图书馆 · 灰石基座','8f897f',.63)
    oak=mat('图书馆 · 深灰阳极铝','292e32',.41,.65)
    steel=mat('图书馆 · 拉丝不锈钢','9d9e98',.26,.66)
    label=mat('图书馆 · 钛灰铸字','4c4b49',.38,.51)
    glass=mat('图书馆 · 深青玻璃','365362',.18,.25)
    lite=mat('图书馆 · 雨棚夹胶玻璃','63838b',.22,.24)

    def tiles(x,y,z,w,h,nx,nz):
        b.box(x,y+.155,z,w,.23,h,joint)
        for i in range(nx):
            for j in range(nz):
                b.box(x+((i+.5)/nx-.5)*w,y+.03,z+((j+.5)/nz-.5)*h,
                      w/nx-.016,.06,h/nz-.015,ash)

    def curtain(x,y,z,w,h,nx,nz):
        b.box(x,y+.15,z,w,.25,h,oak)
        for i in range(nx):
            u=x+((i+.5)/nx-.5)*w
            for j in range(nz):
                v=z+((j+.5)/nz-.5)*h
                b.box(u,y,v,w/nx-.075,.055,h/nz-.071,glass)
        for i in range(nx+1):
            b.box(x+(i/nx-.5)*w,y-.045,z,.071,.145,h,oak)
        for j in range(nz+1):
            b.box(x,y-.048,z+(j/nz-.5)*h,w,.121,.065,oak)

    b.box(0,.52,9.72,26.88,3.52,19.56,ash)
    curtain(0,-1.53,7.57,18.7,14.95,14,8)
    for sign in (-1,1):
        x=sign*11.26
        b.box(x,-2.095,7.62,3.78,2.02,15.26,ash)
        tiles(x,-3.262,7.81,3.8,14.36,3,14)
        b.box(x,-2.276,.345,3.955,2.21,.69,plinth)
        b.box(x,-2.253,.72,4.005,2.282,.115,cap)
        for z in (14.81,5.0):
            b.box(x,-2.29,z,3.98,2.25,.132,cap)
        b.box(sign*9.294,-2.255,7.55,.166,1.82,15.1,joint)
        b.box(sign*9.228,-2.487,7.54,.119,1.77,15.02,cap)
    # Recessed name panel, projecting courses, deep returns under the cornice.
    b.box(0,-2.22,17.61,26.45,2.18,5.36,ash)
    tiles(0,-3.48,15.936,26.56,1.925,21,2)
    b.box(0,-2.203,16.99,26.75,2.949,.23,cap)
    b.box(0,-2.10,18.65,26.16,2.765,3.1,joint)
    tiles(0,-3.587,18.65,26.15,3.1,21,3)
    b.box(0,-1.29,20.23,26.57,4.94,.31,cap)
    b.box(0,-1.21,20.503,26.84,5.52,.273,ash)
    b.box(0,-1.76,20.69,26.94,4.652,.115,cap)
    inscription(title,'鼎新圖書館',-3.70,18.70,1.765,3.18,label)
    # Tall glazed bays between the name panel and the tower roof.
    for i in range(5):
        x=(i-2)*3.85
        curtain(x,-1.61,27.39,3.05,13.35,3,7)
    for i in range(6):
        x=(i-2.5)*3.85
        b.box(x,-1.683,27.397,.835,1.56,13.42,ash)
        tiles(x,-2.505,27.396,.824,13.43,1,13)
    b.box(0,-.98,34.175,20.64,3.34,.338,cap)
    # Entry landing, three pairs of aluminium doors and two fixed side lights.
    b.box(0,-3.398,.077,12.4,4.95,.164,plinth)
    b.box(0,-3.213,.204,11.92,4.57,.138,ash)
    for x in (-4.766,-2.383,0,2.383,4.766):
        b.box(x,-2.033,1.96,2.396,.808,3.402,oak)
        for side in (-1,1):
            u=x+side*.582
            b.box(u,-2.45,1.97,1.082,.035,3.206,glass)
            b.box(u,-2.49,.434,1.134,.083,.238,steel)
            b.box(u,-2.49,1.61,1.127,.076,.055,steel)
            if abs(x)<4.:
                v=x+side*.157
                b.tube((v,-2.612,.963),(v,-2.612,2.312),.026,steel,10)
                for z in (1.12,2.15):
                    b.tube((v,-2.468,z),(v,-2.615,z),.019,steel)
    # Laminated canopy with hanging rods, fascia and underside slats.
    for i in range(9):
        x=(i-4)*1.55
        b.box(x,-3.982,4.324,.084,4.904,.156,oak)
        if i%2==0:
            b.tube((x,-1.54,6.511),(x,-6.073,4.465),.031,steel,10)
            b.box(x,-6.073,4.44,.109,.23,.191,steel)
        if i<8:
            b.box(x+.775,-3.972,4.417,1.532,4.895,.046,lite)
    b.box(0,-6.423,4.303,12.514,.17,.356,steel)
    b.box(0,-6.511,4.198,12.493,.025,.065,oak)
    for i in range(12):
        b.box(0,-2.67-i*.305,4.244,12.427,.063,.082,oak)
    for x in (-5.638,5.638):
        b.box(x,-5.027,2.224,.158,.186,4.18,steel)
        b.box(x,-5.027,.421,.267,.28,.314,plinth)
    title.finish()
    b.finish()


def apply(root):
    main_doors()
    library()
    print("Dingxin: two main entrances, one east library, 11 cast letters")
