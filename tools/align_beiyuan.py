"""Northern campus forecourts in the transient Blender bake.

Layout comes from JLU's 4/41_156, 4/43_156 and 4/44_157 tiles. The
illustrated car bays and planting details are estimates, not a survey.
"""
from math import pi
from functools import lru_cache
from random import Random
import bpy
from core import Batch, asphalt, grass2, paving, plinth, sidewalk, line, mat


@lru_cache(None)
def parked_car(x,y):
    """Reuse a car already in the source scene, excluding parking paint and asphalt."""
    mesh=bpy.data.objects['鼎新楼 · 广场两侧停车位'].data
    faces={}
    for face in mesh.polygons:
        c=face.center
        if abs(c.x-x)>=2.6 or abs(c.y-y)>=1.8:
            continue
        material=mesh.materials[face.material_index]
        if material.name.startswith(('道路标线','柏油')):
            continue
        faces.setdefault(material,[]).append(tuple(face.vertices))
    assert faces, (x,y)
    parts=[]
    for m,polys in faces.items():
        ids=sorted(set(i for p in polys for i in p))
        index={v:i for i,v in enumerate(ids)}
        pts=[mesh.vertices[i].co for i in ids]
        assert all(abs(v.x-x)<2.61 and abs(v.y-y)<1.81 for v in pts)
        parts.append(([(v.x-x,v.y-y,v.z-.116) for v in pts],
                      [tuple(index[i] for i in p) for p in polys],m))
    return parts


def parking():
    b=Batch('北苑 · 两排林荫停车区')
    curb=mat('北苑 · 预制水泥挡轮石','88877d',.81)
    tint=mat('北苑 · 反光黄条','dcad4e',.64)
    rng=Random(1986)
    models=[(41.4,135.8),(41.4,139.4),(61.9,121.4),(-41.4,132.2),(-46.6,117.8),(-61.9,125.)]
    cars=Batch('北苑 · 停车区车辆')
    center=-218.
    pitch=2.86
    # Leave two breaks in each row for pedestrians. Separate the courts
    # with an open green verge, retaining the service space beside the annex.
    for y in [195.,242.7]:
        for sign in (-1,1):
            b.flat(center,y+sign*5.4,.035,78.,10.8,asphalt)
        for group in [-1,0,1]:
            x=center+group*(8*pitch+2.95)
            b.flat(x,y,.045,8*pitch,.093,line)
            for sign in (-1,1):
                b.flat(x,y+sign*5.37,.044,8*pitch,.085,line)
                for j in range(9):
                    u=x+(j-4)*pitch
                    b.flat(u,y+sign*2.69,.046,.088,5.38,line)
                    if j==8:continue
                    mid=u+pitch*.5
                    for k in (-1,1):
                        a=mid+k*.673
                        b.box(a,y+sign*.788,.103,.513,.139,.142,curb)
                        b.flat(a,y+sign*.788,.176,.171,.132,tint)
                    if rng.random()>.24:continue
                    cars.at(mid+rng.uniform(-.115,.115),y+sign*2.725,.036,
                            sign*pi*.5*(1 if rng.random()>.34 else -1))
                    for part in parked_car(*rng.choice(models)):
                        cars.geom(*part)
    # A secondary access lane at the southern edge of the parking zone.
    b.flat(center,257.2,.036,78.,9.1,asphalt)
    for x in (-259.7,-176.3):
        b.flat(x,249.,.037,7.4,25.2,asphalt)
        b.flat(x,195.,.037,7.4,21.,asphalt)
    for x in (center-12.91,center+12.91):
        b.flat(x,219.9,.057,2.52,21.47,paving)
    for y in (212.,227.9):
        b.flat(center,y,.049,78.,5.68,paving)
    b.finish()
    cars.finish()


def garden():
    b=Batch('北苑 · 透水步道与配楼花园')
    # The red walk runs beside the service wing and links to the south road.
    b.flat(-300.,252.5,.061,5.2,60.,paving)
    b.flat(-300.,252.5,.066,4.74,60.,sidewalk)
    b.flat(-294.5,232.1,.067,12.,2.36,paving)
    b.flat(-288.5,232.14,.071,4.82,3.6,paving)
    b.flat(-274.52,193.81,.052,3.88,14.68,paving)
    b.flat(-300.3,193.81,.052,3.88,14.68,paving)
    b.flat(-286.8,199.35,.054,30.92,3.62,paving)
    # Two short threshold approaches behind the residential wings.
    b.flat(-239.,175.36,.048,12.7,12.1,paving)
    b.flat(-231.,276.15,.051,10.6,26.4,paving)
    b.flat(-228.8,266.05,.054,75.,4.04,sidewalk)
    b.finish()


def library():
    # A low island divides the two approaches. Keep an open court immediately
    # under the metal name panel. The broad stone edge is flush at each end.
    b=Batch('鼎新东馆 · 中央绿岛和双侧步道')
    edge=mat('图书馆 · 灰白花岗岩缘石','b8afa2',.77)
    b.flat(-120.4,223.9,.036,37.6,11.92,grass2)
    for s in (-1,1):
        b.flat(-119.5,223.9+s*8.53,.031,40.12,4.95,paving)
        for j in range(24):
            b.box(-120.4+(j-11.5)*1.571,223.9+s*5.978,.045,1.555,.243,.127,edge)
        for j in range(8):
            b.box(-120.4+s*18.834,223.9+(j-3.5)*1.465,.032,.229,1.453,.083,edge)
        for x in (-133.,-125.,-117.,-109.):
            b.flat(x,223.9+s*3.72,.047,1.42,1.42,plinth)
    b.finish()


def landscape():
    parking()
    garden()
    library()
