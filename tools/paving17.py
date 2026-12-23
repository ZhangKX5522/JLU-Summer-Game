"""Offline planar overlay. Run using system Python with Shapely >= 2.1.
Every kerb, including the return at a T junction, is outside the union of
carriageways. Crossings lower the whole sidewalk section, including its lip.
"""
from pathlib import Path
import json, sys
import numpy as np
import shapely as sh
from shapely.geometry import Polygon, LineString, box
from shapely.ops import unary_union

def polygons(g):
    if g.geom_type=='Polygon':
        if g.area>1e-5:yield g
    elif hasattr(g,'geoms'):
        for child in g.geoms:yield from polygons(child)

def triangles(surface):
    for p in polygons(surface):
        for t in sh.constrained_delaunay_triangles(p).geoms:
            if t.area>1e-6:
                a=list(t.exterior.coords)[:3]
                yield a if t.exterior.is_ccw else a[::-1]

def run(q):
    layers,walks=json.loads((q/'ribbons17.json').read_text())
    attached,extras=json.loads((q/'aprons17.json').read_text())
    # Coordinates of the actual meshed quad corners, including mitres.
    def clean(p):return sh.set_precision(Polygon(p).buffer(0),.001)
    road=unary_union([clean(l[2]) for l in layers])
    import paving38
    frame=unary_union([clean(l[3]) for l in layers])
    red=unary_union([clean(l[3]) for l in layers if l[4]])
    road,frame,red=paving38.ribbons(q,layers,road,frame,red,triangles)
    # The existing gate drive, courts with parked cars, stadium service
    # roads and the two off-campus boulevards cut openings in these walks.
    apron=unary_union([clean(p) for p in attached]+[box(-28,-30,28,99),box(-30,99,30,111)])
    import yifu25, roads26
    # Reserve the Wang and Kuang openings for their existing paved landings.
    # Keep physical surfaces such as the Qing boardwalk separate.
    mouths=unary_union([clean(p) for p in roads26.mouths()])
    bays=yifu25.forecourt(road)
    apron=unary_union([apron,bays[0][0],bays[1][0]])
    (q/'yifu25.json').write_text(json.dumps([(kind,height,tri) for poly,kind,height in bays for tri in triangles(poly)]))
    fixed=apron.difference(unary_union([g for _,g,_ in paving38.gutter()]))
    apron=apron.union(mouths)
    gap=road.union(apron).buffer(.003,quad_segs=1,join_style='mitre')
    pavement=frame.difference(gap)
    # Pole openings at driveways stay level. Bevel/edging follows the bend.
    lip=road.buffer(.167,quad_segs=3).intersection(pavement)
    walk=pavement.difference(lip)
    crossing=sh.STRtree([LineString(w) for w in walks])
    stations=[]
    outputs=[]
    def emit(poly,kind):
        # The maximum edge length here bounds the crossfall error near zebra
        # crossings. The later terrain pass handles longitudinal changes.
        for tri in triangles(sh.segmentize(sh.set_precision(poly,0.),2.2)):
            outputs.append((len(stations),kind))
            stations.extend(tri)
    emit(walk.intersection(red),0)
    emit(walk.difference(red),1)
    emit(lip,2)
    caps=[]
    for poly in polygons(pavement):
        for ring in [poly.exterior,*poly.interiors]:
            line=list(sh.segmentize(sh.set_precision(ring,0.),2.2).coords)
            for a,b in zip(line,line[1:]):
                if (a[0]-b[0])**2+(a[1]-b[1])**2<.000001:continue
                caps.append(len(stations))
                stations.extend((a,b))
    p=np.array(stations)
    nodes=sh.points(p)
    (k,_),d=crossing.query_nearest(nodes,return_distance=True,all_matches=False)
    blend=np.clip((d-1.57)/1.52,0,1)
    h=np.empty(len(p))
    h[k]=.062+.12*blend**2*(3.-2.*blend)
    v=np.column_stack((p,h))
    faces=[]
    for i,kind in outputs:
        t=v[i:i+3].copy()
        # Lip and riser share the exact edge, also at a lowered crossing.
        faces.append([kind,t.round(6).tolist()])
    for i in caps:
        a,b=v[i:i+2].tolist()
        faces.append([3,[a,b,[*b[:2],-.075],[*a[:2],-.075]]])
    import paving26, joints27
    edges=joints27.Edges(pavement,faces)
    courts=paving26.build(q,road,pavement,apron,edges)
    # Clip old decorative paths, flat grassy aprons and field connections
    # against the very same road polygon, preserving the original material.
    records=[]
    zone=road.buffer(.004,quad_segs=1,join_style='mitre')
    import aprons27
    low=paving38.approaches(q,pavement,extras)
    levels,trims=joints27.legacy(q,edges,extras,zone,courts,fixed,aprons27.additions()+paving38.additions(),low)
    sh.prepare(zone)
    for oid,idx,points in extras:
        poly=clean(points)
        mask=trims.get(oid,zone) if (oid,idx) in levels else zone
        if poly.is_empty or not mask.intersects(poly):continue
        cut=poly.difference(mask)
        if poly.area-cut.area<.0001:continue
        records.append((oid,idx,list(triangles(cut))))
    (q/'cut17.json').write_text(json.dumps(records))
    (q/'walk17.json').write_text(json.dumps(faces))
    (q/'roads17.wkb').write_bytes(sh.to_wkb(road))
    print('Footways:',round(pavement.area,1),'m2, stone edge',round(lip.area/.164,1),
          'm, ramps',len(walks),'clipped faces',len(records),'road overlap',pavement.intersection(road).area)
    assert pavement.intersection(road).area<.002

if __name__=='__main__':run(Path(sys.argv[1]))
