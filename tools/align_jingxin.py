"""Trim the Jingxin forecourt against the surveyed Stadium South Road."""
from math import radians, atan2
import bpy
from core import Batch, line, paving
from align_qing import clear_mesh


def apply(root):
    # The old stub and its crosswalk followed the entrance axis through
    # the bend. The through road is already present in align_routes.
    stub = next(o for o in bpy.context.scene.objects if o.name.startswith('敬信楼 · 门前道'))
    bpy.data.objects.remove(stub, do_unlink=True)
    deck = Batch('敬信楼 · 广场收边与人行横道')

    def distance(p):
        return p[1] - (793.9 - (p[0]-131.2)*7.1/81.2 + 5.05)

    def clip(points, limit, sign):
        clipped = []
        for a, b in zip(points[-1:]+points[:-1], points):
            da, db = sign*(distance(a)-limit), sign*(distance(b)-limit)
            if (da < 0) != (db < 0):
                t = da/(da-db)
                clipped.append(tuple(x+(y-x)*t for x,y in zip(a,b)))
            if db >= 0:
                clipped.append(b)
        return clipped

    def trim(points, material):
        # Ease the 12 cm lip down to the sidewalk in 2 m. Small bands
        # let the 50 cm survey use the same gradient as the visible floor.
        for i in range(5):
            strip = clip(points,i*.5,1)
            if i<4:
                strip = clip(strip,(i+1)*.5,-1)
            if len(strip)<3:
                continue
            if i<4 and points[0][2]>.12:
                strip = [(x,y,z-.119*(1-distance((x,y))*.5)) for x,y,z in strip]
            deck.face(strip,material)

    def edge(face, material):
        c = face.calc_center_median()
        if not (60 < c.x < 195 and 768 < c.y < 910):
            return False
        if not any(abs(c.z-h) < .0001 for h in (.026,.134,.143,.157,.16,.162)):
            return False
        points = [tuple(v.co) for v in face.verts]
        if min(distance(p) for p in points) >= 2.:
            return False
        trim(points,bpy.data.materials[material])
        return True

    # The previous path behind the stadium now overlaps the new sidewalk
    # and extends onto the east lake junction. Keep the ticket office.
    clear_mesh('看台后廊 · 铝格栅和检票口',lambda f,m:
               abs(f.calc_center_median().z-.077)<.0001 and 800<f.calc_center_median().y<813)
    clear_mesh('清湖 · 环湖步道与岸线',edge)
    clear_mesh('敬信楼 · 花池及铺装分缝',edge)
    # Join the last row of pavers to the sidewalk. Keep the markings
    # square to the carriageway, not to the skewed building.
    axis = Batch('projection').at(116.35,823.55,0,radians(-35.3))
    trim([axis.tr(x,y,.131) for x,y in ((-7,-34),(7,-34),(7,-20),(-7,-20))],paving)
    deck.at(101.9,796.462,0,atan2(-7.1,81.2))
    for i in range(-5,6):
        deck.flat(i*.72,0,.072,.38,7.75,line)
    deck.finish()
