"""Seven breaks between old entry aprons and actual walks, in model metres.

Origins and angles match the existing lobby meshes. Depth runs out from
each entrance. Keep the mature trees and both halves of the Central Library
crossing separate. The edge fitter clips the small overlaps to the walk.
"""
from math import cos, radians, sin

from shapely import Polygon


# Name, model origin, orientation, lateral centre, width, start/end depth,
# height before terrain grading. Widths are estimated between existing beds.
LANDINGS = (
    # align_east.school: centre of the through hall is at local (6,24.09).
    # The two nearest trees are at -6.89 and +2.51 m from its axis.
    ('第三教学楼通廊', -939.36,1203.98,146.5, 3.9,5.6,37.45,40.95,.097),
    # The glass foyer in the rounded pavilion starts at (-25.33,94.28)
    # in southeast.dongrong. Preserve the 3 x 16 cm treads.
    ('东荣大厦北门', -1055.59,1236.19,146.5, -24.6,5.6,96.82,110.35,.084),
    # Match the centre landing in align_dining, with a narrow margin.
    ('鸿鹄餐厅门前', -461.7,708.,80.6, 0.,10.2,20.04,25.3,.114),
    # Reach just beyond the mitre at (-261.658,289.489). The walk is
    # clipped last, leaving its original T-junction and kerb intact.
    ('北苑三公寓北侧', -263.,286.,0., 0.,5.6,3.25,8.75,.052),
    # Retain the long green strip, crossing it only near the centre.
    ('文苑九公寓南侧', -517.,867.,-10., 0.,5.8,10.71,15.65,.085),
    # east_core.central_library: tread front is at 32.4 + 3.32 + 7*.34.
    # Take the width of the legacy facade/forge.py landing, now covered
    # with walkable stone, 7.1 cm below the first tread. Keep the narrower
    # approach opposite, between its original trees.
    ('中心图书馆东门', -912.3,1080.9,55.6, -21.08,14.66,38.06,41.58,.089),
    ('中心图书馆对侧', -912.3,1080.9,55.6, -23.10,5.6,51.05,57.96,.066),
)


def additions():
    entries=[]
    for name,x,y,angle,u,width,a,b,h in LANDINGS:
        c,s=cos(radians(angle)),sin(radians(angle))
        surface=Polygon([(x+c*t-s*v,y+s*t+c*v) for t,v in
                         ((u-width/2,a),(u+width/2,a),(u+width/2,b),(u-width/2,b))])
        entries.append((name,surface,h))
    return entries


if __name__ == '__main__':
    # The 0.31 m notch between the bevel and the apron can fall entirely
    # between survey samples. Verify the actual top faces at this junction.
    import json
    from pathlib import Path
    from shapely import box, union_all

    qa = Path(__file__).resolve().parents[1] / 'qa'
    strip = box(-265.65, 289.31, -260.35, 290.61)
    walks = json.loads((qa / 'walk17.json').read_text())
    joints = json.loads((qa / 'joints27.json').read_text())
    for faces in (walks, joints):
        strip -= union_all([Polygon([p[:2] for p in vs]) for _, vs in faces
                            if len(vs) == 3 and abs(vs[0][0]+263) < 15
                            and abs(vs[0][1]-290) < 15])
    # Test the inner 14.64 m of the 14.66 m landing. Exclude the
    # millimetre-scale quantization around the outside bevel.
    from shapely.affinity import rotate, translate
    slab = translate(rotate(box(-28.40,38.07,-13.76,40.35), 55.6, origin=(0,0)),
                     -912.3, 1080.9)
    tiles = [vs for _, vs in joints if len(vs) == 3 and abs(vs[0][0]+957.) < 12
             and abs(vs[0][1]-1085.) < 12
             and Polygon([p[:2] for p in vs]).intersects(slab)]
    exposed = slab - union_all([Polygon([p[:2] for p in vs]) for vs in tiles])
    low = min(p[2] for vs in tiles for p in vs)
    print('Uncovered legacy tiles at Central Library (m²)', round(exposed.area, 6))
    if exposed.area > .0001 or low < .088:
        raise SystemExit('Incomplete landing at Central Library')
    print('Uncovered area at Beiyuan 3 junction (m²)', round(strip.area, 6))
    if strip.area > .0001:
        raise SystemExit('Open seam at Beiyuan 3 junction')
