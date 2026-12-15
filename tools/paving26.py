"""2.6. Planar stonework shared by the model, collision survey and map.

The survey X axis points west. Use the wall return for the inside edge and
the *actual* kerb union for the outside edge. Keep islands and pits empty
all the way down to the soil, including under the edge stones.
"""
from math import cos, sin, radians
import json
import numpy as np
import shapely as sh
from shapely import Polygon, LineString, Point, box
from shapely.affinity import rotate, translate
from plots26 import OUTLINES
from paving17 import triangles, polygons
import nanyuan27

# Names are material indices in align_walk17.courts. Inlays are regions in
# the same tessellation as the field, never nearly coincident decals.
ROSE, BRICK, ASH, LIGHT, BASALT, EDGE, RETURN, SAND, GREY, SETTS, FIELD, COURSE = range(12)
WEST_IDS = (5610,5633,5634,5636,5639,5640,5646,5647,5653,5656,5660,5664,5667,
            5670,5673,5675,5678,5683,5684,5685,5686,5687,5688,5689,5690,5693,
            5695,5696,5697,5700,5703,5723,5726,5730,5743,5751,5847,5850,5865,
            5876,5886,5936)

def merge(seq):
    return sh.union_all(list(seq), grid_size=.01)

def clean(p):
    return sh.set_precision(sh.make_valid(p),.01)

def lift(p,x,y,angle):
    return translate(rotate(p,angle,origin=(0,0)),x,y)

def rect(x,y,w,h,a=0):
    return lift(box(-w/2,-h/2,w/2,h/2),x,y,a)

def path(width,*points):
    return LineString(points).buffer(width/2,cap_style='square',join_style='mitre')

def wall(key):
    return merge(Polygon(ex,holes) for ex,holes in OUTLINES[key])

def frame(keys,r):
    bases=merge(wall(k) for k in keys)
    return bases.buffer(r,quad_segs=3,join_style='mitre',mitre_limit=2).simplify(.15)

def grid(x,y,angle,width,depth,sx,sy,thick):
    """Pale stone grid measured in the local frame of each forecourt."""
    a,b=width/2,depth/2
    bars=[rect(i*sx,0,thick,depth) for i in range(-int(a/sx),int(a/sx)+1)]
    bars.extend(rect(0,j*sy,width,thick) for j in range(-int(b/sy),int(b/sy)+1))
    return lift(merge(bars),x,y,angle)

def planting():
    rows={}
    for j,k in enumerate(WEST_IDS):
        i=j//2
        y=577.5+9.12*i+(j%2)*1.15
        x=151.-.105*(y-580)+(j%2)*10.
        rows[k]=[round(x,6),round(y,6)]
    return rows

def orchard():
    # Match the separate seasonal trees in Blender facade20.orchard.
    p=[(-47.3+j*5.9,991.7-j*1.91) for j in range(4)]
    p.extend((-26.2+j*1.4,1010+j*5.91) for j in range(8))
    p.extend((-21.25+j*1.4,1008.57+j*5.91) for j in range(2,8))
    p.extend([(-856.28,628.2),(-861.58,629.52),(-857.6,633.5),(-862.9,634.82),(-858.92,638.8)])
    return p

def design():
    # East terrace, south arrival and perimeter of Song Zhiping Gym.
    # The red lakeside walk is narrower than the two rows of tree pits.
    shore=Polygon([(147.6,563),(129.4,736),(126,780),(139,793),(233,758),
                   (254,571),(217,557),(160,559)])
    shore=shore.difference(Polygon([(184,757),(203,753),(226,752),(226,772),(184,779)]))
    pits=merge(rect(x,y,2.28,2.28,6) for x,y in planting().values())
    belt=path(2.6,(149,564),(130.9,736),(127.4,780))
    seams=grid(174,670,6,68,229,12.5,6.4,.44)
    front=grid(181,752,7.4,112,40,5.6,11.2,.39)
    yield '宋治平体育馆',shore-pits,ROSE,[(BRICK,belt),(LIGHT,merge([seams,front]))]
    # Hupan building is unchanged. Set back the corner lawns on either
    # side of the entrance and extend the west service apron to the walk.
    cafe=frame(['hupan'],6.8)
    yard=Polygon([(-41,811),(-165,830),(-169,892),(-147,917),(-80,902),(-49,878),(-6,869),(-4,834)])
    cafe=merge([cafe,yard,rect(-95,894,88,28,-10.3),rect(-170,859,27,62,-10.3)])
    cafe=cafe.difference(merge([rect(-31,884,23,17,-10),rect(-175,903,18,29,-10)]))
    front=rect(-99,895,90,32,-10.3)
    yield '湖畔餐厅',cafe,ASH,[(SAND,grid(-95,897,-10.3,87,21,10.8,7,.23)&front),
                        (BRICK,front),(BRICK,rect(-173,861,17,79,-10.3))]
    # Two teaching blocks. The square beside Cuiwen and the Yifu
    # semicircle are separate motifs, linked by a brick pedestrian axis.
    court=rect(-761,753,57,43,-9)
    square=merge([frame(['cui','yifu'],6.4),court,
                  path(13,(-846,727),(-827,843)),Point(-840,786).buffer(20,quad_segs=10),
                  rect(-872,792,61,23,-9),rect(-885,847,48,14,-9),
                  rect(-946,805,25,57,-9),path(7,(-724,741),(-710,810))])
    square=merge([square,path(5,(-724,738),(-728,746),(-740,746)),
                  path(5,(-739,730),(-729,730)),rect(-827,783,13,12,-9)])
    yield '萃文与逸夫教学楼',square,BRICK,[(LIGHT,grid(-761,753,-9,57,43,5.6,5.6,.36)),
                    (BASALT,Point(-840,786).buffer(19)-Point(-840,786).buffer(18.4)),
                    (ASH,rect(-895,846,45,15,-9))]
    circle=Point(-931,673).buffer(26,quad_segs=11)
    square=merge([frame(['language','lab'],6.1),circle,rect(-921,692,34,43,-9),
                  rect(-863,707,37,43,-9),rect(-821,709,30,22,-9),
                  path(5,(-727,693),(-824,707),(-849,731)),path(6,(-803,667),(-832,661))])
    square=square.difference(merge([Point(-936,666).buffer(6),Point(-944,685).buffer(4.5)]))
    yield '外语楼与麦克德尔米德楼',square,BRICK,[(BASALT,grid(-932,675,-9,54,65,6,6,.26)),
        (ASH,rect(-879,698,23,46,-9)),(SAND,rect(-818,701,28,17,-9))]
    # Tang's long frontage is rotated independently of the north roads.
    def tang(p):return lift(p,-1161.8,874.7,145.6)
    square=merge([frame(['tang'],7.8),tang(box(-69,-57,69,5)),
                  tang(rect(-101,42,30,117)),tang(rect(101,42,30,117)),
                  tang(rect(0,71,231,10)),tang(rect(0,-76,10,63))])
    for side in [-1,1]:
        square=square-tang(rect(side*25,-48,29,12).buffer(2))
    square=merge([square,tang(rect(-40,-35,16,11)),tang(rect(40,-35,16,11))])
    yield '唐敖庆楼',square,ROSE,[(LIGHT,grid(-1146,897.8,145.6,146,64,5.2,5.2,.33)),
                    (SAND,tang(rect(0,-27,16,62))),(BRICK,tang(rect(0,76,216,10)))]
    # Leave marked parking stalls, the two internal courts and the stone
    # lobby at Wang undisturbed. The service connector is built with roads.
    def wang(p):return lift(p,-702.51,1172.05,-100)
    def kuang(p):return lift(p,-570.56,1151.03,-100)
    square=merge([frame(['kuang','wang'],5.8),kuang(rect(0,18,157,13)),
        wang(rect(0,-53,144,17)),wang(rect(0,32,122,14)),wang(rect(71,0,14,81)),
        kuang(rect(78,0,16,67)),kuang(rect(0,-5,115,20))])
    square=square.difference(kuang(rect(0,-35.62,106,57.2)))
    square=square.difference(wang(box(-55.21,43,50.79,69.39)))
    yield '匡亚明与王湘浩楼',square,BRICK,[(ASH,wang(rect(0,-37,30,58))),
                    (SAND,kuang(rect(0,17,19,27)))]
    # Open U-shaped dormitories keep a planted core and their branching
    # paths. The two enclosed patios retain the small green islands.
    for j in range(1,10):
        k='dorm'+str(j)
        s=frame([k],6.8 if j not in (5,6) else 7.7)
        pattern=[]
        if j<5:
            x,y=[(-311,971),(-202,951),(-294,1067),(-171,1047)][j-1]
            s=merge([s,rect(x,y,66,18,-9.6)])
            if j in (2,4):
                court=j//2-1
                s=merge([s,nanyuan27.plaza(court),nanyuan27.crossings(court)])
                pattern=[(COURSE,nanyuan27.courses(court)),(FIELD,nanyuan27.plaza(court))]
        if j==5:
            s=merge([s,rect(-209,1215,43,68,-9.7),rect(-206,1162,176,14,-9.7)])
        if j==6:
            s=merge([s,path(6.15,(153.33,1021.58),(143.36,1004.93)),rect(140,1030,30,55,-33),rect(132,1093,24,54,-33)])
        if j==7:
            s=merge([s,rect(-72,996,78,17,-15),rect(-84,949,56,24,-14)])
        if j==8:
            s=merge([s,rect(-65,1014,75,16,-12),rect(-38,1054,18,87,-14)])
        if j==9:
            s=nanyuan27.ninth()
            pattern=[(SETTS,nanyuan27.entrance())]
        yield '南苑'+str(j)+'公寓',s,GREY,pattern

def build(q,road,walks,apron,edges):
    # Expand the curb mask to ensure no bit of paving can shine through a
    # road or a dropped crossing. No invented rectangular lawn texture.
    clear=clean(merge([road.buffer(.012),walks.buffer(-.01,quad_segs=2),apron.buffer(.007)]))
    basis=merge(wall(k) for k in OUTLINES)
    keep=merge([basis.buffer(-1.5,quad_segs=2),rect(205.5,659.2,52,149,7.4),
                *[Point(x,y).buffer(1.44,quad_segs=5) for x,y in orchard()]])
    clear=merge([clear,keep])
    all_beds=merge(rect(x,y,2.28,2.28,6) for x,y in planting().values())
    paths=merge(Polygon(ring) for ring in json.loads((q/'patios26.json').read_text()))
    layers=[]
    areas={}
    blocked=Polygon()
    for name,shape,mat,pattern in design():
        if name.startswith('南苑') and name[2] in '12345':
            # Retain the branching brick garden paths. Enclose them in the
            # same edging and remove slivers too narrow for planting.
            court=wall('dorm'+name[2]).convex_hull.buffer(7)
            branches=paths.intersection(court).buffer(.48,quad_segs=2)
            shape=merge([shape,branches]).buffer(.89,quad_segs=3).buffer(-.89,quad_segs=3)
            # Reopen the tree wells after joining paths and rounding returns.
            if name[2] in '1234':shape=shape-nanyuan27.bed_shapes()
        if name in ('南苑6公寓','南苑9公寓'):
            # The two angled rectangles at No.6 extend past the carriageway.
            # An off-block tip would leave an isolated triangle in No.9's
            # brickwork. Discard disconnected corners before adding the rim.
            residence=wall('dorm'+name[2])
            shape=merge(p for p in polygons(shape-road) if p.intersects(residence))
        adjacent=edges.nearby(shape)
        shape=clean(edges.extend(shape,adjacent))
        apron_band=clean(adjacent.buffer(edges.width,quad_segs=3))
        zone=clean(shape-clear-blocked)
        zone=merge(z for z in polygons(zone) if z.area>1.25)
        if zone.is_empty:raise ValueError(name)
        blocked=merge([blocked,zone])
        # A narrow ashlar border, followed by darker fine aggregate and
        # a short vertical return to ground. Kerbs have their own returns.
        # Snap the block once. Keep shared lines in double precision while
        # cutting the inlays. Re-snapping an interpolated point at every
        # division can shift a tile sideways into its neighbour.
        shape=sh.set_precision(shape,0.)
        zone=sh.set_precision(zone,0.)
        apron_band=sh.set_precision(apron_band,0.)
        inner=shape.buffer(-.20,quad_segs=2,join_style='mitre')
        rim=zone-inner
        joint=(zone&inner)-inner.buffer(-.19,quad_segs=2)
        h=.088 if name.startswith('南苑') else .116
        if name.startswith('南苑') and name[2] in '1234569':h=.122
        if name.startswith('匡亚明'):h=.081
        out=[]
        def subdivide(region,spacing):
            # Remove coincident vertices below 0.01 mm before triangulating.
            return triangles(sh.set_precision(sh.segmentize(region,spacing),.00001))
        def add(region,k,height):
            for tri in subdivide(region,5.4):
                out.append([k,[[round(x,6),round(y,6),height] for x,y in tri]])
        # Ease the outermost 55 mm down to the bed. The bevel normals
        # produce a fine broken highlight in low light. No opaque skirt
        # lies over the soil, and the kerb lip stays below walking height.
        bevel=rim-shape.buffer(-.055,quad_segs=2,join_style='mitre')
        boundary=shape.boundary
        for tri in subdivide(bevel,3.):
            out.append([EDGE,[[round(x,6),round(y,6),
                       h+(.009 if boundary.distance(Point(x,y))>.026 else -.017)]
                       for x,y in tri]])
        add(rim-bevel,EDGE,h+.009)
        add(joint,BASALT,h)
        inside=zone-rim-joint
        for k,mask in pattern:
            hit=inside&sh.set_precision(clean(mask),0.)
            add(hit,k,h)
            inside=inside-hit
        # One continuous stone return at the outer walk. The inner edge
        # of this band remains level where it joins the main court.
        add(inside-apron_band,mat,h)
        for tri in subdivide(inside&apron_band,.83):
            out.append([EDGE,[[round(x,6),round(y,6),h] for x,y in tri]])
        for line in sh.get_parts(sh.segmentize(zone.boundary,4.8)):
            pts=list(line.coords)
            for a,b in zip(pts,pts[1:]):
                if (a[0]-b[0])**2+(a[1]-b[1])**2<.0004:continue
                ha=h-.017 if boundary.distance(Point(a))<.025 else h
                hb=h-.017 if boundary.distance(Point(b))<.025 else h
                out.append([RETURN,[[*a,ha],[*a,-.03],[*b,-.03],[*b,hb]]])
        edges.fit(out)
        areas[name]=round(zone.area,1)
        layers.append([name,out])
    assert blocked.intersection(all_beds).area<.03
    (q/'paving26.json').write_text(json.dumps(layers,ensure_ascii=False,separators=(',',':')))
    (q/'west26.json').write_text(json.dumps(planting()))
    (q/'nanyuan27.json').write_text(json.dumps(nanyuan27.planting()))
    (q/'paving26.wkb').write_bytes(sh.to_wkb(blocked))
    print('2.6 stonework',areas,sum(len(t) for _,t in layers),'faces',len(planting()),'tree wells')
    # The survey raster alone can miss a thin triangular corner. Dilate the
    # exact curb boundary by a trunk radius plus half a sampling cell.
    fringe=blocked.buffer(1.14,quad_segs=3)
    mask=np.zeros((4096,6144),np.uint8)
    for patch in sh.get_parts(fringe):
        l,t,r,b=patch.bounds
        i,j=round((l+1792)*2),round((t+256)*2)
        y,x=np.mgrid[j:round((b+256)*2)+1,i:round((r+1792)*2)+1]
        sh.prepare(patch)
        mask[y,x]|=sh.intersects_xy(patch,x*.5-1792,y*.5-256)
    mask.tofile(q/'clearance26.bin')
    return blocked
