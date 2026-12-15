"""Near-campus streets and railings in layout XY metres. See references/perimeter27.md.

The original west and northwest boulevards, east gate apron, gatehouses and
residential quarters stay in place. Each polyline below starts/ends at a free
end or junction, never on top of an intact length of street.
"""
import json
import os
from pathlib import Path
import subprocess
import sys
from math import atan2, cos, dist, radians, sin

PREFIX = '外围 · '


def east(u, v):
    a = radians(146.762)
    return -1067.797 + cos(a)*u - sin(a)*v, 1023.844 + sin(a)*u + cos(a)*v


# First and last vertices overlap existing asphalt by a short distance to
# avoid cracks at mitres. Zero lanes means a narrow apron without road paint.
STREETS = (
    ('硅谷大街东北段', 34, 4, [(-372,-54),(-945,-69),(-1010,-66),(-1067,-57),
                           (-1128,-40),(-1184,-15),(-1260,25),(-1750,306)]),
    ('致远街北口', 13.41, 1, [(-1168,42),(-1197,-8)]),
    ('硅谷大街西南段', 34, 4, [(394,-44.3),(492,-41),(625,-53),(1055,-96)]),
    ('飞跃路北口', 34, 4, [(398,-41),(429,-232)]),
    ('飞跃路南段', 34, 4, [(217.6,1178),(152,1555),(139,1594),(115,1637),(32,1774)]),
    ('修正路东口', 11, 1, [(-1538,958.7),(-1566.7,977.6),(-1744,1093)]),
    ('前进大街北段', 38, 4, [east(385,283),east(385,308),(-1750,684)]),
    ('前进大街南段', 38, 4, [east(385,-283),(-1224,1498),(-1216,1542),(-1180,1812)]),
    ('星河街', 11.4, 1, [(-813,1283),(-814,1297),(-915,1568),(-947,1785)]),
    ('火炬路', 10.6, 1, [(-291,1455),(-915,1568),(-1057,1594),(-1200,1620)]),
    ('天河街', 10.2, 1, [(-1082,1387),(-1057,1594)]),
    ('南门外横街', 8.4, 1, [(-844,1378),(-1082,1387)]),
    ('火炬路西口', 10.2, 1, [(-291,1455),(-255,1655)]),
    ('蔚山路', 33, 4, [(400,1549),(139,1594),(-947,1785),(-1180,1812),(-1380,1845)]),
    ('西门', 8.6, 0, [(242,761.6),(282,759)]),
    ('西南门', 9.6, 0, [(211,995.2),(250,992.4)]),
)

# The two long existing fences are in gate.py and landscape.py. Do not
# put a second layer across their gaps. Opening widths include sidewalks.
WALLS = (
    # Northwest corner / Feiyue Road
    [(182.35,0),(190,-7),(286,-14),(323,21)],
    [(342,40),(356,56),(308,386),(257,748)],
    [(253.5,769),(224,983)],
    [(220.8,1005),(202.1,1128)],
    [(193,1150),(177,1168),(147,1177),(111,1140),(76,1133),
     (-21,1120),(-56,1121),(-56,1267),(-308,1269),(-497,1281),
     (-742,1278),(-790,1272),(-802,1273)],
    # South gate to the existing Qianjin Street railing
    [(-833,1273.6),(-874,1282),(-1084,1302),(-1192,1377),(-1243,1419.3)],
    # Dormitories on the north side
    [(-182.35,0),(-189,-10),(-277,-13)],
    [(-299,-13),(-406,-15),(-408,285),(-404,469),(-404,496)],
    # Xiuzheng Road. Leave the small gate, both carriageways at the north
    # guardhouse, and the campus side streets clear.
    [(-311,536),(-340,542),(-399,545),(-467,551)],
    [(-493,552),(-560,559),(-764,568),(-805,569),(-816,584)],
    [(-842,623),(-862,605),(-899,575),(-919,575),(-1000,622),(-1047,653)],
    [(-1070,668),(-1190,746),(-1230,770),(-1371,864)],
    [(-1392,878),(-1523,966),east(364,285)],
)

# Esri imagery: nearest visible rows only, centred on their approximate
# footprints. Angle follows the local street grid. No invented POI names.
# (centre XY, length, depth, floors, rotation, colour family)
BLOCKS = (
    (282,-157,92,16,7,148,0),(164,-156,71,17,6,148,1),
    (57,-151,80,16,7,148,0),(-93,-172,70,18,7,148,2),
    (463,218,76,21,4,147,1),(478,315,66,18,4,147,2),
    (388,1076,84,16,6,140,0),(389,1121,86,16,6,140,1),
    (88,1229,72,21,4,42,0),(-6,1208,69,24,5,42,2),
    (-247,1307,61,22,4,170,2),(-432,1333,83,37,4,170,1),
    (-626,1326,57,25,6,170,2),(-708,1345,72,27,5,170,0),
    (-914,1335,61,20,5,170,1),(-987,1349,57,22,4,170,2),
    (-1334,1400,90,24,6,57,1),(-1415,1349,84,26,5,57,0),
    (-1450,1239,102,21,5,57,1),(-1480,1255,103,17,5,57,2),
    (-1514,1150,89,23,6,57,2),(-1548,1163,78,19,5,57,0),
    (-1518,1339,74,16,6,147,0),(-1555,1305,74,15,6,147,1),
    (-1656,960,64,29,6,147,2),(-1394,765,68,16,6,147,0),
    (-1306,707,64,16,6,147,1),(-1367,660,72,17,6,147,0),
)


def pavements(attachment, lanes):
    """Clip new curbs against real, already-meshed junctions in planar XY."""
    import shapely as sh
    from paving17 import triangles
    def snapped(g):
        return sh.set_precision(g,.001)
    old = sh.union_all([snapped(sh.Polygon(p).buffer(0)) for p in attachment])
    internal = sh.union_all([snapped(sh.Polygon(lane[2]).buffer(0)) for lane in lanes])
    known = old.union(internal)
    # In addition to old asphalt, leave the tie-in curb returns to walk17.
    internal_walk = sh.union_all([snapped(sh.Polygon(lane[3]).buffer(0)) for lane in lanes])
    ways = []
    for name,width,_,path in STREETS:
        road = sh.LineString(path).buffer(width*.5,join_style='mitre',cap_style='flat')
        if name=='星河街':
            # Flare from the 6.9 m South Gate throat into Xinghe Street.
            road = road.difference(sh.box(-830,1280,-800,1293)).union(
                sh.Polygon([(-816.45,1283),(-809.55,1283),(-808.2,1298),(-819.7,1298)]))
        ways.append(snapped(road))
    alignment = sh.union_all(ways)
    # Continuous outside corners. Limit blending strictly to the new streets.
    both = alignment.union(known)
    active = alignment.buffer(2.3,quad_segs=3)
    rounded = both.intersection(active.buffer(3)).buffer(1.45,quad_segs=4).buffer(-1.45,quad_segs=4)
    asphalt = alignment.union(rounded.intersection(active)).difference(known)
    drivable = asphalt.union(known)
    # Only the outer sidewalk is absent along the existing East Gate frontage.
    frontage = sh.Polygon([east(u,v) for u,v in
                           [(403.97,-284.5),(407.2,-284.5),(407.2,284.5),(403.97,284.5)]])
    walk = alignment.buffer(2.15,quad_segs=3).union(frontage)
    walk = walk.difference(drivable).difference(internal_walk)
    # Clean slivers at the joins without introducing holes at T junctions.
    walk = walk.buffer(-.018,quad_segs=2).buffer(.018,quad_segs=2).difference(drivable)
    lip = walk.intersection(drivable.buffer(.155,quad_segs=3))
    assert drivable.intersection(walk).area < .01
    surfaces = [asphalt,walk.difference(lip),lip]
    out = []
    for key,area in enumerate(surfaces):
        # The terrace pass further splits edges only where they span a bank.
        for tri in triangles(sh.segmentize(area,16.)):
            out.append((key,tri))
    return out


def street_mesh(root):
    import bpy
    from core import Batch, asphalt, line, paving, yellow, mat
    roads = Batch(PREFIX + '街道')
    # The original boulevards were built separately from the campus ribbons.
    # Reuse their exact corners including the clipped terminal end faces.
    # The 2.6 annex lawn included a 21.6 m skirt beyond the access
    # road. Pull only its southern edge back to the verge visible in the
    # satellite image. Otherwise half the new boulevard is buried in turf.
    annex = bpy.data.objects.get('火炬路 | 教学组团与内院')
    if annex is not None:
        mesh = annex.data
        for f in mesh.polygons:
            if f.area<27000 or not mesh.materials[f.material_index].name.startswith('修剪的草地'):
                continue
            for i in f.vertices:
                v = mesh.vertices[i].co
                if v.y>1700:
                    v.x -= 21.6*sin(radians(10))
                    v.y -= 21.6*cos(radians(10))
        mesh.update()
    attachment = []
    for ob in bpy.context.scene.objects:
        if ob.type!='MESH' or not ob.name.startswith(('校园路网 · 透水','前进大街 · 东门环路',
                                                       '致远街 · 两侧','火炬路 |','天河街 |')):
            continue
        mesh = ob.data
        for face in mesh.polygons:
            if not mesh.materials[face.material_index].name.startswith('柏油'):
                continue
            attachment.append([list((ob.matrix_world @ mesh.vertices[i].co)[:2]) for i in face.vertices])
    # Same GEOS environment as paving17. Keep Blender free of extra packages.
    result = subprocess.run([os.environ.get('JLU_PYTHON','python3'),str(Path(__file__).resolve()),
                            str(root/'qa'/'ribbons17.json')],input=json.dumps(attachment),
                            capture_output=True,text=True)
    if result.returncode:
        raise RuntimeError(result.stderr)
    curb = mat('火烧花岗岩 · 外围路缘','c6c3bb',.84)
    palette = [(asphalt,.024),(paving,.021),(curb,.026)]
    for key,points in json.loads(result.stdout):
        surface,z = palette[key]
        roads.face([(x,y,z) for x,y in points],surface)
    paint = Batch(PREFIX + '标线')
    for _, width, lanes, path in STREETS:
        # Shared miter section at each bend, separate stone sidewalks.
        normals = [((a[1]-b[1])/dist(a,b), (b[0]-a[0])/dist(a,b))
                   for a,b in zip(path,path[1:])]
        section = [normals[0]]
        for (x,y), (u,v) in zip(normals,normals[1:]):
            t = 1 + x*u + y*v
            section.append(((x+u)/t,(y+v)/t))
        section.append(normals[-1])
        h = .024
        r = width*.5
        for i, (p,q) in enumerate(zip(path,path[1:])):
            span = dist(p,q)
            def pos(t, y, z):
                x0,y0 = section[i]
                x1,y1 = section[i+1]
                return (p[0]+(q[0]-p[0])*t + y*(x0+(x1-x0)*t),
                        p[1]+(q[1]-p[1])*t + y*(y0+(y1-y0)*t),z)
            def strip(batch,t,u,a,b,z,material):
                batch.face([pos(t,a,z),pos(u,a,z),pos(u,b,z),pos(t,b,z)],material)
            if not lanes:
                continue
            count = max(1,round(span/8))
            for j in range(count):
                t,u = (j+.25)/count,(j+.73)/count
                # Reserve intersection boxes for crossing traffic.
                if any(dist(pos(t,0,0)[:2],cross) < radius for cross,radius in JUNCTIONS):
                    continue
                for n in range(-lanes+1,lanes):
                    y = r*n/lanes
                    strip(paint,t,u,y-.057,y+.057,h+.005,yellow if not n else line)
    roads.finish()
    paint.finish()


JUNCTIONS = (((399,-44),22),((-1197,-8),14),((-1567,978),23),
             ((139,1594),24),((-915,1568),10),((-1057,1594),11),
             ((-947,1785),24),((-1180,1812),26),((-1200,1620),25),((-291,1455),10),((-255,1655),22),
             ((-844,1378),10),((-1082,1387),11))


def wall_mesh():
    from core import Batch, mat, paving, steel
    base = Batch(PREFIX + '墙基')
    bars = Batch(PREFIX + '栏杆')
    pier = mat('校界 · 暖灰石材','a49b8c',.84,noise='d4c8bb',scale=3,bump=.01)
    foot = mat('校界 · 深灰勒脚','746e66',.88,noise='958e81',scale=5,bump=.01)
    cap = mat('校界 · 浅灰石帽','cec6b7',.83)
    for path in WALLS:
        for i, (p,q) in enumerate(zip(path,path[1:])):
            length = dist(p,q)
            a = atan2(q[1]-p[1],q[0]-p[0])
            for b in (bars,base):
                b.at(*p,0,a)
            # Short stretches also on the terrace so that continuous rails
            # follow the lifted vertices. Only the footing needs collision.
            spans = max(1,round(length/5.7))
            w = length/spans
            for j in range(spans):
                x = (j+.5)*w
                # Mid-span split at the Beiyuan and Feiyue grade changes.
                wx,wy,_ = base.tr(x,0)
                pieces = 3 if (-423<wx<-390 and 431<wy<495 or
                               255<wx<327 and 417<wy<574) else 1
                step = w/pieces
                for k in range(pieces):
                    start = j*w + k*step
                    end = start+step
                    center = (start+end)*.5
                    base.box(center,0,.235,step,.40,.65,foot)
                    base.flat(center,0,.02,step,.92,paving)
                    bars.box(center,0,.58,step,.47,.10,cap)
                    for z in (.85,2.06,2.24):
                        bars.face([(start,0,z-.042),(end,0,z-.042),
                                   (end,0,z+.042),(start,0,z+.042)],steel)
                n = max(2,round((w-.58)/.29))
                for k in range(n):
                    u = x+((k+.5)/n-.5)*(w-.58)
                    # City material is double-sided. Two crossed ribbons
                    # keep the bars legible obliquely at four triangles each.
                    for dx,dy in ((.023,0),(0,.023)):
                        bars.face([(u-dx,-dy,.59),(u+dx,dy,.59),
                                   (u+dx,dy,2.32),(u-dx,-dy,2.32)],steel)
            for j in range(spans + (i==len(path)-2)):
                if j==0 or j==spans:
                    base.flat(j*w,0,.018,.95,.95,paving)
                bars.box(j*w,0,1.23,.56,.56,2.56,pier)
                bars.box(j*w,0,2.545,.67,.67,.13,cap)
    base.finish()
    bars.finish()


def blocks_mesh():
    from core import Batch, mat
    b = Batch(PREFIX + '街廓')
    skins = [mat('街廓 · '+name,rgb,.82) for name,rgb in (
        ('赭砖','a27159'),('浅米墙','c7b8a1'),('暖灰墙','afafa6'))]
    cap = mat('街廓 · 压顶','d5d0c4',.76)
    roof = mat('街廓 · 屋面','666661',.88)
    windows = mat('街廓 · 灰蓝窗带','495f6c',.48)
    apron = mat('火烧花岗岩 · 临街散水','99958c',.86)
    base = mat('街廓 · 勒脚','77736f',.84)
    for x,y,w,d,n,a,palette in BLOCKS:
        b.at(x,y,0,radians(a))
        h = n*3.32
        # Low-cost return around the mass, including the two gable ends.
        b.flat(0,0,.019,w+3.6,d+3.6,apron)
        b.box(0,0,.31,w+.17,d+.17,.86,base)
        b.box(0,0,(h-.4)/2,w,d,h+.4,skins[palette])
        b.box(0,0,h,.5+w,.5+d,.49,cap)
        b.flat(0,0,h+.26,w-.8,d-.8,roof)
        b.box(w*.28,0,h+1.1,6,5.2,1.8,skins[palette])
        for side in (-1,1):
            side_x = side*(w/2+.036)
            for floor in range(n):
                z = .87 + 3.32*floor
                for cy in (-d*.24,d*.24):
                    face = [(side_x,cy-.89,z),(side_x,cy+.89,z),
                            (side_x,cy+.89,z+1.68),(side_x,cy-.89,z+1.68)]
                    b.face(face if side>0 else face[::-1],windows)
            count = max(2,round(w/4.3))
            for j in range(count):
                cx = (j+.5)*w/count-w/2
                ax,bx = cx-1.31,cx+1.31
                t = side*(d/2+.036)
                for floor in range(n):
                    z = .87 + 3.32*floor
                    face = [(ax,t,z),(bx,t,z),(bx,t,z+1.68),(ax,t,z+1.68)]
                    b.face(face if side<0 else face[::-1],windows)
    b.finish()


def apply(root):
    street_mesh(root)
    wall_mesh()
    blocks_mesh()


if __name__=='__main__':
    layers,_ = json.loads(Path(sys.argv[1]).read_text(encoding='utf8'))
    print(json.dumps(pavements(json.load(sys.stdin),layers)))
