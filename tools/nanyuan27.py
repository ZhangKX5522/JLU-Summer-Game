"""Nanyuan walking courts and tree beds, west-positive model XY in metres.

Keep this module importable by Blender (without Shapely). Only the planar
overlay pass needs GEOS. The same tree locations go into grounds.gd.
"""
from math import cos, sin, hypot, dist
from random import Random

# Slots of the former pair of avenues. Reuse them without renumbering any
# trees, so IDs held by the other stands and by the Blender proxies survive.
ROW_IDS = (
    4183,4199,4202,4204,4207,4211,4217,4222,4225,4230,4231,4233,4235,
    4237,4241,4247,4251,4252,4256,4257,4260,4262,4265,4270,4274,4277,
    4280,4281,4288,4291,4295,4296,4301,4303,4306,4309,4313,4319,4322,
    4325,4328,4330,4335,4339,4341,4342,4345,4348,4350,4356,4359,4362,
    4363,4365,4368,4370,4375,4378,4380,4381,4387,4391,4395,4396,4402,
    4029,4055,4083,4132,4150,4166,  # displaced by the flare at the north end
)

# Project the old tiled axis onto the three cross streets. Only the
# pedestrian ramps use these crossings. No new road, markings or kerbs.
def point(u,v):
    r=hypot(44.9,202.)
    return (-256.6+(u*202.+v*44.9)/r,941.+(v*202.-u*44.9)/r)

RAMPS = [(point(-4.,v-7.),point(-4.,v+7.)) for v in (11.,108.5,209.)]

# Two modest flares per walk. The clear middle is 9.8 m across, with
# planting on BOTH sides between the walk and the dorm perimeter paths.
SAPLINGS = (
    (-13.5,24.,4.45),(-11.8,28.,3.68),(4.4,51.5,4.86),
    (-14.5,73.8,4.83),(4.1,92.4,4.17),
    (4.5,126.,3.87),(-12.3,137.,4.94),(4.7,159.,4.31),
    (8.4,162.6,3.72),(-13.6,188.2,4.48),
)
# Left/right groups with individual rounded ends. Openings between beds
# face each other across the footpath and through the planted margins.
BEDS = (
    (-12.7,30.,4.9,17.), (3.90,31.,3.75,15.),
    (-12.3,56.,4.3,15.), (4.35,55.,4.5,18.),
    (-13.1,81.,5.5,21.), (4.75,84.,4.6,22.),
    (-12.6,134.,4.9,20.), (4.65,133.,4.8,21.),
    (-12.45,160.,4.2,16.), (6.30,161.,7.6,17.),
    (-12.9,186.,5.1,20.), (4.55,187.,4.8,18.),
)
PLAZAS = ((10.,108.5),(108.5,210.))
# Between the grove and the two projecting corners of No. 9. Continue to
# the road centrelines, then clip to the surveyed outside edge of each walk.
NINTH = ((-25.,970.),(31.,957.),(57.,948.),(93.,950.),
         (128.,1001.),(112.,1122.),(36.,1119.),(-4.,1107.),(12.,1106.))
GROVE = ((-29.,911.),(-12.,904.),(17.,898.),(38.,894.),(73.,941.),
         (56.,942.),(29.,951.),(-15.,960.))
# Existing gaps through the trees on the campus map, leading out to the
# two approaches to No. 9. Keep a continuous clear passage under the crowns.
FORK = ((-28.,960.),(-3.,949.),(11.,939.),(19.,932.),(28.,943.),(39.,958.))
SPUR = ((11.,939.),(19.,961.),(21.,970.))

def local_box(x0,y0,x1,y1):
    from shapely import Polygon
    return Polygon([point(x0,y0),point(x1,y0),point(x1,y1),point(x0,y1)])

def bed_shapes():
    from shapely import union_all
    return union_all([local_box(u-w/2-.15,v-l/2-.15,u+w/2+.15,v+l/2+.15)
                      for u,v,w,l in BEDS])

def plaza(index):
    from shapely import Polygon
    a,b=PLAZAS[index]
    widths=[(a,6.9),(a+15,4.9),(a+37,4.9),(a+43,5.8),
            (a+49,5.8),(a+55,4.9),(b-15,4.9),(b,6.9)]
    return Polygon([point(-4-w,v) for v,w in widths]+
                   [point(-4+w,v) for v,w in reversed(widths)])

def crossings(index):
    """Narrow links between the dorm aprons through the gaps in the beds."""
    from shapely import union_all
    vs,stop=(((43.,67.),12.),((148.,172.),23.))[index]
    return union_all([local_box(-29.,v-1.28,stop,v+1.28) for v in vs])

def courses(index):
    from shapely import union_all
    a,b=PLAZAS[index]
    # Transverse bands in dark grey setts surround fields of staggered tile.
    lines=[local_box(-12,v,4,v+.28) for v in [a+8.8+i*8.1 for i in range(11)]]
    inset=plaza(index).buffer(-.68,join_style="mitre")
    return (union_all(lines)&inset).union(inset-inset.buffer(-.22,join_style="mitre"))

def ninth():
    from shapely import Polygon, LineString
    court=Polygon(NINTH)
    for axis in (FORK,SPUR):
        court=court.union(LineString(axis).buffer(1.62,join_style='mitre'))
    return court.buffer(.61,quad_segs=2).buffer(-.61,quad_segs=2)

def entrance():
    """Charcoal setts in the laying plane, aligned to the actual north door.

    Carry the larger, framed bays around the corner onto the wide apron.
    All bands are clipped by the same pedestrian boundary as the field.
    """
    from shapely import LineString, union_all
    def front(u,v):
        return 22.66+.973*u-.230*v,979.89-.230*u-.973*v
    bars=[LineString([front(-41,v),front(31,v)]) for v in (7.1,16.2)]
    bars.extend(LineString([front(u,1.),front(u,16.2)]) for u in (-31,-18.6,-6.2,6.2,18.6,31))
    # Follow the long diagonal wing around to the flat western wall.
    outer=[front(31,16.2),(109.,1032.),(104.,1103.)]
    inner=[front(31,7.1),(100.,1034.),(95.,1103.)]
    bars.extend((LineString(outer),LineString(inner)))
    for leg,count in ((0,7),(1,5)):
        for i in range(1,count+1):
            bars.append(LineString([LineString(side[leg:leg+2]).interpolate(i/count,normalized=True)
                                    for side in (outer,inner)]))
    return union_all(bars).buffer(.21,cap_style='square',join_style='mitre')

def planting():
    from shapely import Polygon, Point
    positions={}
    crowns=(11.385,11.728,11.159,11.707,10.061)
    for i,(u,v,h) in enumerate(SAPLINGS):
        x,y=point(u,v)
        k=(1,4,3,1,4,3,0,1,4,1)[i]
        s=h/crowns[k]
        positions[ROW_IDS[i]]=[x,y,s*1.12,s,s*1.05,k]

    # Seeded, irregular spacing with two slightly denser groups. Constrain
    # trunks to the wooded block and leave paths open well past root radius.
    rng=Random(27)
    habitat=Polygon(GROVE)-ninth().buffer(2.45)
    centres=[]
    for _ in range(6000):
        x,y=rng.uniform(-29.,80.),rng.uniform(893.,960.)
        if not habitat.contains(Point(x,y)):continue
        gap=6.4 if x<6. or x>43. else 7.1
        if any(dist((x,y),p)<gap for p in centres):continue
        centres.append((x,y))
        if len(centres)+len(SAPLINGS)==len(ROW_IDS):break
    for j,(x,y) in enumerate(centres,len(SAPLINGS)):
        k=rng.choice((0,1,1,2,2,2,3))
        h=11.7+1.4*cos(x*.22)+1.2*sin(y*.31)+rng.uniform(-1.48,1.48)
        w=rng.uniform(.85,1.18)
        positions[ROW_IDS[j]]=[x,y,w,h/crowns[k],w*rng.uniform(.93,1.07),k]
    assert len(positions)==len(ROW_IDS),len(positions)
    return {idx:[*(round(z,4) for z in p[:5]),p[5]] for idx,p in positions.items()}


def planting_mesh():
    """Twelve low flower beds; keep every trunk on open soil."""
    from math import pi
    from core import Batch, mat
    stone = mat('花岗岩 · 南苑花池缘石','95938b',.82,noise='b2b4af',scale=6,bump=.005)
    coping = mat('石材 · 南苑压顶','b8b7ac',.8)
    soil = mat('南苑 · 种植土','544335',.97)
    green = [mat('叶脉 · 南苑矮植'+c,c,.87) for c in ('586e32','425934','6e813b','577344')]
    bloom = [mat('南苑花序 · '+c,c,.83) for c in ('e09280','c86464','f2d7ae')]
    pollen = mat('南苑花序 · 花心','f4b44b',.85)
    edge = Batch('南苑花坛 · 磨面缘石和种植土')
    plants = Batch('南苑花坛 · 林下矮植和花序')
    rng = Random(712)
    for u,v,w,l in BEDS:
        def ring(d,z):
            r=min(w*.31,1.14)
            return [(*point(u+sx*(w/2-r)+(r+d)*cos(a+k*pi/10),
                            v+sy*(l/2-r)+(r+d)*sin(a+k*pi/10)),z)
                    for sx,sy,a in [(1,1,0),(-1,1,pi/2),(-1,-1,pi),(1,-1,1.5*pi)]
                    for k in range(6)]
        rings=[ring(0,-.04),ring(0,.235),ring(-.025,.262),ring(-.19,.262),ring(-.19,.131)]
        for j,(a,b) in enumerate(zip(rings,rings[1:])):
            for i in range(len(a)):
                edge.face([a[i-1],a[i],b[i],b[i-1]],coping if j in (1,2) else stone)
        edge.face(rings[-1],soil)
        # Stagger patches in drifts instead of filling the lawn with a
        # uniform row. The central trees remain the tallest silhouettes.
        for side in (-1,1):
            for k in range(int(l*1.57)-3):
                dy=-l/2+1.24+k*.636+rng.uniform(-.14,.14)
                dx=side*(w/2-rng.uniform(.78,1.15))
                x,y=point(u+dx,v+dy)
                h=rng.uniform(.30,.58)+.08*cos(dy*1.18)
                # A low, uneven crown. Leaves break the silhouette at close range.
                shade=rng.choice(green)
                plants.ball(x,y,.145+h*.39,.49,.51,h*.60,shade,8,4)
                for j in range(14):
                    a=j*2.40
                    r=rng.uniform(.21,.43)
                    z=.14+h*(.39+.52*(1.-(r/.52)**2)**.5)
                    dx,dy=cos(a),sin(a)
                    px,py=x+r*dx,y+r*dy
                    tip=rng.uniform(.065,.16)
                    plants.face([(px-dx*.11,py-dy*.11,z-.016),
                                 (px+dy*.051,py-dx*.051,z+.04),
                                 (px+dx*tip,py+dy*tip,z+tip*.62),
                                 (px-dy*.051,py+dx*.051,z+.04)],rng.choice(green))
                if (k//5+side+int(u))%3==0:continue
                for j in range(5):
                    a=rng.random()*pi*2
                    r=rng.uniform(.07,.33)
                    px,py=x+r*cos(a),y+r*sin(a)
                    z=.16+h*(.39+.60*(1.-(r/.50)**2)**.5)
                    radius=rng.uniform(.055,.092)
                    petals=bloom[(k//4+int(v)+rng.randrange(2))%3]
                    def petal(t,d,lift):
                        return (px+cos(t)*radius*d,py+sin(t)*radius*d,z+radius*lift)
                    for m in range(5):
                        t=a+m*2*pi/5
                        lip=rng.uniform(.32,.61)
                        plants.face([(px,py,z-.009),petal(t-.64,.56,.21),
                                     petal(t-.23,1.,lip),petal(t+.23,1.,lip),
                                     petal(t+.64,.56,.21)],petals)
                    plants.face([petal(a+t*2*pi/5,.28,.18) for t in range(5)],pollen)
    edge.finish()
    thicket=plants.finish()
    for face in thicket.data.polygons:
        if thicket.data.materials[face.material_index] in green:
            face.use_smooth=True
