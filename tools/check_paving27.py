"""Audit school-wide paving against the baked geometry and the live survey.

Run after bake.sh, in the same Python environment. XY is the Blender layout
in metres. Z is the local design level, before adding the common grade. This
script has no file outputs and does not change the survey it checks.
"""
import io
import json
from pathlib import Path
import subprocess

import numpy as np
import shapely as sh
from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
QA = ROOT/'qa'
SOURCES = ('paving26','joints27','sites27-faces','walk17')
FILES = [QA/(key+'.json') for key in SOURCES] + [
    QA/'roads17.wkb', QA/'mapdata.npy', ROOT/'game/world/survey.jlu']


def snapshot():
    # Do not compare the previous survey to the next Blender bake.
    times = [path.stat().st_mtime_ns for path in FILES]
    raw = [path.read_bytes() for path in FILES]
    if (times != [path.stat().st_mtime_ns for path in FILES] or
            max(times[:-2])>times[-2] or times[-2]>times[-1]):
        raise RuntimeError('Paving inputs are from different stages. Wait for bake.sh to finish.')
    packed = subprocess.check_output(['zstd','-qdc'],input=raw[-1])
    terrain = np.frombuffer(packed,np.uint8).reshape(4096,6144,2)
    materials = np.load(io.BytesIO(raw[-2]))
    print('Survey',FILES[-1].name,'mtime',times[-1],'triangles',len(materials))
    layers = {}
    for name,text in zip(SOURCES,raw):
        values=json.loads(text)
        if name=='paving26':
            values=[face for _,rows in values for face in rows]
        if name=='walk17':
            # The vertical faces carry an exact line with heights at each end.
            lip=np.asarray([f[:2] for k,f in values if k==3])
        # The lecture hall parking bays are intentionally asphalt.
        layers[name]=np.asarray([f for k,f in values if len(f)==3 and
                                 not (name=='sites27-faces' and k==6)])
    return layers,lip,sh.from_wkb(raw[-3]),materials,terrain


def location(p):
    return '(%g,%g)'%tuple(np.around(p[:2],2))


def groups(points):
    # Keep one real location per 10 m patch, rather than printing all pixels.
    if not len(points):
        return ''
    _,ids,n = np.unique(np.floor(points[:,:2]/10),axis=0,return_index=True,return_counts=True)
    return ' '.join(f'{n[i]}@{location(points[ids[i]])}' for i in n.argsort()[::-1][:8])


def highest(tree,heights,xy):
    result=np.full(len(xy),-np.inf)
    for start in range(0,len(xy),65536):
        sample,face=tree.query(sh.points(xy[start:start+65536]),predicate='intersects')
        np.maximum.at(result,sample+start,heights[face])
    return result


def raster(label,xy,z,terrain):
    """Search every grass centre inside a projected triangle, including holes
    wider than one pixel. Bounding boxes are only a coarse rejection pass.
    Retain grass when its recorded height is above an older buried apron.
    """
    size=(terrain.shape[1],terrain.shape[0])
    bounds=Image.new('L',size)
    draw=ImageDraw.Draw(bounds)
    pixel=np.rint((xy+[1792,256])*2).astype(int)
    for rectangle in np.column_stack((pixel.min(1),pixel.max(1))).tolist():
        draw.rectangle(rectangle,fill=1)
    row,col=np.where(np.asarray(bounds)&(terrain[:,:,1]==1))
    probes=np.c_[col*.5-1792,row*.5-256]
    tree=sh.STRtree(sh.polygons(xy))
    h=highest(tree,z,probes)
    ground=(terrain[row,col,0].astype(float)-23)/400
    # One survey height quantum is 2.5 mm. A stone edge within that
    # interval cannot reliably be distinguished from coincident turf.
    hits=h>ground+.0025
    p=probes[hits]
    interior=np.ones(len(p),dtype=bool)
    for dx,dy in ((0,1),(0,-1),(1,0),(-1,0),(1,1),(1,-1),(-1,1),(-1,-1)):
        test=p+np.array([dx,dy])*(.25/np.hypot(dx,dy))
        interior &= highest(tree,z,test)>ground[hits]+.0025
    print(label,'grass centres over projected layers',int(np.isfinite(h).sum()),
          'candidate hard surface above turf',len(p),'interior at 25cm',int(interior.sum()),
          'edge',int((~interior).sum()),groups(p))
    if interior.any():
        print('  investigate interior grass',groups(p[interior]))
    # Type 12 includes low masonry footings and vertical returns at walls.
    # A border cell of that group is only advisory, unlike actual paving.
    return int(interior.sum()) if label=='map masonry' else len(p)


def edge_heights(name,faces,lip,tree):
    # Inspect both vertices and intermediate points. A linear join between
    # correct endpoint heights can still cut across the dip of a kerb ramp.
    corners=faces.reshape(-1,3)
    probes=np.unique(np.vstack((corners,
        ((faces+np.roll(faces,-1,axis=1))*.5).reshape(-1,3))),axis=0)
    (sel,idx),_=tree.query_nearest(sh.points(probes[:,:2]),all_matches=False,
                                    return_distance=True,max_distance=.015)
    a,b=lip[idx].transpose(1,0,2)
    delta=b-a
    t=((probes[sel,:2]-a[:,:2])*delta[:,:2]).sum(1)/(delta[:,:2]**2).sum(1)
    error=np.abs(probes[sel,2]-a[:,2]-np.clip(t,0.,1.)*delta[:,2])
    print(name,'walk join probes',len(sel),'max mm',round(error.max(initial=0.)*1000,2),
          'over 30mm',int((error>.03).sum()),groups(probes[sel[error>.03]]))
    return int((error>.03).sum())


def abrupt(name,faces):
    # Ignore vertical return skirts, but report real top-surface facets with
    # grade over 1:3, at least 7 cm of rise and 350 cm² in horizontal area.
    normal=np.cross(faces[:,1]-faces[:,0],faces[:,2]-faces[:,0])
    ar=np.abs(normal[:,2])*.5
    steep=(np.linalg.norm(normal[:,:2],axis=1)>2*ar/3)
    suspect=steep&(ar>.035)&(np.ptp(faces[:,:,2],axis=1)>.07)
    v=faces.reshape(-1,3)
    xy,ids=np.unique(np.rint(v[:,:2]*1000),axis=0,return_inverse=True)
    low=np.full(len(xy),np.inf)
    high=-low
    np.minimum.at(low,ids.ravel(),v[:,2])
    np.maximum.at(high,ids.ravel(),v[:,2])
    jump=(high-low)>.03
    print(name,'steep facets',int(suspect.sum()),'area',round(ar[suspect].sum(),3),
          groups(faces[suspect].mean(1)), 'coincident vertices over 30mm',
          int(jump.sum()),groups(xy[jump]*.001))
    # Most layers contain deliberately raised edging. A duplicated walk
    # vertex must agree even at a lowered crossing (3.5 mm coping excepted).
    return int(jump.sum()) if name=='walk17' else 0


def parts(g):
    if g.geom_type=='Polygon':
        yield g
    elif hasattr(g,'geoms'):
        for child in g.geoms:
            yield from parts(child)


def footprint(name,faces,road):
    tri=sh.polygons(faces[:,:,:2])
    same_layer=sh.area(tri).sum()
    field=sh.union_all(tri)
    if not field.is_valid:
        raise ValueError('Invalid planar mesh '+name)
    overlap=field.intersection(road)
    print(name,len(tri),'faces, m²',round(field.area,2),'self overlap m²',
          round(same_layer-field.area,4),'road ribbon overlap m²',round(overlap.area,4))
    if overlap.area>.03:
        print('  road overlaps',groups(np.asarray([p.representative_point().coords[0]
              for p in parts(overlap) if p.area>.01])))
        raise ValueError("Paving inside carriageway "+name)
    return field


def exposed_asphalt(layers,data):
    # Other driveways, external avenues and car parks are not part of
    # roads17.wkb. Query the actual asphalt on top of design surfaces.
    asphalt=data[(data[:,6]==2)&(data[:,7]<.35)]
    tri=sh.polygons(asphalt[:,:6].reshape(-1,3,2)*[1,-1])
    tree=sh.STRtree(tri)
    crossings=0
    for name,faces in layers.items():
        polys=sh.polygons(faces[:,:,:2])
        i,j=tree.query(polys,predicate='intersects')
        # Only planar patches above all three vertices can be identified
        # with certainty from mapdata, which stores each triangle's crest.
        take=asphalt[j,7]>faces[i,:,2].max(1)+.0025
        regions=sh.intersection(polys[i[take]],tri[j[take]])
        regions=regions[sh.area(regions)>1.e-5]
        result=sh.union_all(regions)
        crossings+=int(result.area>.03)
        print(name,'higher asphalt candidates m²',round(result.area,4),
              groups(np.asarray([p.representative_point().coords[0] for p in parts(result)
                                 if p.area>.01])))

    return crossings

def gaps(surfaces,road):
    # Test the opposing margins. A walk legitimately ends at a crossing,
    # a building or a bed. Flag only gaps with BOTH a walk and a paved edge.
    walk=surfaces['walk17']
    sites=sh.union_all([p for k,p in surfaces.items() if k!='walk17'])
    overlap=walk.intersection(sites)
    print('Walk/site underlap m²',round(overlap.area,3),
          'remaining 30mm inside walk',round(walk.buffer(-.03).intersection(sites).area,4))
    blocks=list(parts(sites))
    islands=[p for p in blocks if .015<p.area<.5]
    neighbours=sh.STRtree([*parts(walk),*(p for p in blocks if p.area>=.5)])
    # A sliver joining the pavement to an older patio is not an
    # isolated island merely because it is a separate material batch.
    islands=[p for p in islands if not len(neighbours.query(p,predicate='dwithin',distance=.05))]
    print('Small pieces isolated by more than 5cm',len(islands),
          groups(np.asarray([p.representative_point().coords[0] for p in islands])))
    joined=walk.union(sites).union(road)
    # A 20 cm closing catches gaps up to 40 cm wide. Reject tiny edge
    # roundoff and triangular nicks smaller than 0.035 square metres.
    closed=joined.buffer(.2,quad_segs=3).buffer(-.2,quad_segs=3)
    # Ignore the 3 mm construction offset along road ribbons. Otherwise
    # one continuous strip running around a block can join unrelated gaps.
    holes=[p for p in parts((closed-joined).buffer(-.025,quad_segs=2))
           if p.area>.035]
    centers=[]
    if holes:
        tree=sh.STRtree(list(parts(walk)))
        site_tree=sh.STRtree(list(parts(sites)))
        marked=np.intersect1d(tree.query(holes,predicate='dwithin',distance=.042)[0],
                              site_tree.query(holes,predicate='dwithin',distance=.042)[0])
        for i in marked:
            centers.append((holes[i].area,holes[i].representative_point().coords[0]))
    print('Walk/site narrow openings after 25mm inset',len(centers),
          ' '.join(f'{a:.2f}m²@{location(p)}' for a,p in sorted(centers,reverse=True)[:12]))

    return len(centers)+len(islands)+int(walk.buffer(-.03).intersection(sites).area>.03)

def trims(data,q):
    # Project the surfaces removed by every cut in the old paving. A reserved
    # road mouth is not itself a surface. It must have actual geometry below it.
    _,extras=json.loads((q/'aprons17.json').read_text())
    source={(name,i):sh.Polygon(xy).buffer(0) for name,i,xy in extras}
    levels={(n,i) for n,i,_ in json.loads((q/'levels27.json').read_text())}
    floors=data[(data[:,7]<.38)&np.isin(data[:,6],[2,3,12,22])]
    tree=sh.STRtree(sh.polygons(floors[:,:6].reshape(-1,3,2)*[1,-1]))
    count=0
    missing=[]
    for name,i,remainder in json.loads((q/'cut17.json').read_text()):
        if (name,i) not in levels:continue
        count+=1
        kept=sh.union_all([sh.Polygon(f) for f in remainder],grid_size=.001)
        removed=source[name,i]-kept
        if removed.is_empty or removed.area<.035:continue
        footprint=removed.buffer(-.025,quad_segs=2)
        if footprint.area<.035:continue
        ids=tree.query(footprint,predicate='intersects')
        field=sh.union_all(tree.geometries[ids],grid_size=.001)
        hole=footprint-field
        if hole.area<.035:continue
        hole=hole.buffer(-.025,quad_segs=2)
        if hole.area>.035:missing.append((name,i,hole.area,hole.centroid.coords[0]))
    print('Trimmed paving faces',count,'potential open gaps',len(missing))
    for name,i,a,p in sorted(missing,key=lambda x:-x[2])[:8]:
        print('  gap',name,i,round(a,3),p)
    return len(missing)


def main():
    layers,lip,road,data,terrain=snapshot()
    tree=sh.STRtree(sh.linestrings(lip[:,:,:2]))
    failures=0
    for name,faces in layers.items():
        if name!='walk17':
            failures+=edge_heights(name,faces,lip,tree)
        failures+=abrupt(name,faces)
    for name,ids in [('map paving',[3]),('map asphalt',[2]),('map masonry',[12])]:
        patch=data[(data[:,7]<.35)&np.isin(data[:,6],ids)]
        failures+=raster(name,patch[:,:6].reshape(-1,3,2)*[1,-1],patch[:,7],terrain)
    all_faces=np.concatenate(list(layers.values()))
    failures+=raster('design mesh',all_faces[:,:,:2],all_faces[:,:,2].max(1),terrain)
    failures+=trims(data,QA)
    failures+=exposed_asphalt(layers,data)
    surfaces={name:footprint(name,f,road) for name,f in layers.items()}
    failures+=gaps(surfaces,road)
    print('Survey conflicts and join height warnings',failures)
    return int(failures>0)


if __name__=='__main__':
    raise SystemExit(main())
