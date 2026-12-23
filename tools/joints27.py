"""Fit the last metre of paving to the ACTUAL sloping edge of the walkway.

The Blender and Godot builders consume the same triangulation. Distances and
heights use local metres. Do not join across a designed bed, well or carriageway.
"""
from pathlib import Path
import json

import numpy as np
import shapely as sh


def parts(poly):
    if poly.geom_type == "Polygon":
        if poly.area > 1.e-6:
            yield poly
    elif hasattr(poly, "geoms"):
        for child in poly.geoms:
            yield from parts(child)


def area(g):
    return sh.union_all(list(parts(sh.make_valid(g))), grid_size=.001) if not g.is_empty else sh.Polygon()


class Edges:
    width = 1.12

    def __init__(self, walk, faces):
        self.walk = walk
        self.pieces = list(parts(walk))
        self.tree = sh.STRtree(self.pieces)
        # The vertical sides in walk17 carry the heights at BOTH ends.
        self.ends = np.asarray([f[:2] for k, f in faces if k == 3])
        self.lines = sh.STRtree(sh.linestrings(self.ends[:, :, :2]))
        # Stored side faces follow the winding of the walk perimeter.
        # Keep corners at the ends of otherwise level runs too.
        direction=self.ends[:,1,:2]-self.ends[:,0,:2]
        direction/=np.linalg.norm(direction,axis=1)[:,None]
        turn=(direction*np.roll(direction,1,axis=0)).sum(1)<.95
        slopes=self.ends[np.abs(self.ends[:,0,2]-self.ends[:,1,2])>.0001]
        self.knots=np.unique(np.vstack([slopes[:,:,:2].reshape(-1,2),
                                       self.ends[turn,0,:2]]),axis=0)
        self.joined = self.fitted = 0
        self.added = 0.

    def nearby(self, site):
        x, y, u, v = site.bounds
        bounds = sh.box(x-4, y-4, u+4, v+4)
        return sh.union_all([self.pieces[i].intersection(bounds)
                             for i in self.tree.query(bounds)], grid_size=.001)

    def extend(self, site, walk, radius=.76):
        """Close acute wedges and sub-metre strips, not whole lawns.

        Add only components actually touching both surfaces. The site can
        have internal holes for beds, drainage or a building footprint.
        """
        if walk.is_empty or site.distance(walk) > 2*radius:
            return site
        joined = sh.union_all([site, walk], grid_size=.001)
        closed = joined.buffer(radius, quad_segs=5).buffer(-radius, quad_segs=5)
        gaps = (closed-joined).intersection(walk.buffer(radius*2+.02))
        fill = [x for x in parts(gaps) if x.area > .035 and
                x.distance(site) < .015 and x.distance(walk) < .015]
        self.added += sum(x.area for x in fill)
        self.joined += len(fill)
        return sh.union_all([site, *fill], grid_size=.001) if fill else site

    def split_profiles(self, faces):
        """Project ramp breakpoints onto paving edges before fitting heights.

        Two endpoints can be level with the pavement while a dropped crossing
        dips between them. Keep the footprint and split adjoining faces at
        identical interpolated XY. The returned walls use the same breakpoints.
        """
        if not faces:return
        xy=self.knots
        indices=[]
        segments=[]
        for i,(_,face) in enumerate(faces):
            for j,a in enumerate(face):
                b=face[j-1]
                if min(a[2],b[2])<=0:continue
                if (a[0]-b[0])**2+(a[1]-b[1])**2<.004:continue
                indices.append((i,j))
                segments.append([b[:2],a[:2]])
        if not segments:return
        lines=sh.linestrings(segments)
        points,ids=sh.STRtree(lines).query(sh.points(xy),predicate='dwithin',distance=.021)
        breaks={}
        for k,p in zip(ids,points):
            i,j=indices[k]
            a,b=np.array(segments[k])
            t=float((xy[p]-a)@(b-a)/((b-a)@(b-a)))
            if .002<t<.998:
                breaks.setdefault(i,{}).setdefault(j,[]).append(t)
        for i in sorted(breaks,reverse=True):
            kind,f=faces[i]
            slices=[]
            def knots(j):
                a,b=f[j-1],f[j]
                return [[float(x+t*(y-x)) for x,y in zip(a,b)]
                        for t in sorted(set(breaks[i].get(j,())))]
            if len(f)==3:
                # Fan from the opposite corner when only one side is split.
                if len(breaks[i])==1:
                    j=next(iter(breaks[i]))
                    line=[f[j-1],*knots(j),f[j]]
                    centre=f[(j+1)%3]
                else:
                    centre=np.mean(f,axis=0).tolist()
                    line=[f[-1]]
                    for j in range(3):line.extend([*knots(j),f[j]])
                for a,b in zip(line,line[1:]):
                    slices.append([kind,[a[:],b[:],centre[:]]])
            else:
                j=next(iter(breaks[i]))
                line=[f[j-1],*knots(j),f[j]]
                bottom=min(v[2] for v in f)
                for a,b in zip(line,line[1:]):
                    slices.append([kind,[a[:],b[:],[*b[:2],bottom],[*a[:2],bottom]]])
            faces[i:i+1]=slices

    def fit(self, faces):
        """Match the adjacent side, including intermediate dropped crossings.
        Keep the bottom of vertical returns buried. Restrict the slope to
        triangles split along the approach band by the caller.
        """
        if not faces:
            return
        self.split_profiles(faces)
        verts = [v for _, f in faces for v in f if v[2] > 0.]
        if not verts:
            return
        pts = np.asarray(verts)[:, :2]
        (ids, seg), d = self.lines.query_nearest(sh.points(pts), max_distance=self.width,
                                                all_matches=False, return_distance=True)
        a, b = self.ends[seg].transpose(1, 0, 2)
        delta = b[:, :2]-a[:, :2]
        t = ((pts[ids]-a[:, :2])*delta).sum(1)/(delta**2).sum(1)
        h = a[:, 2]+np.clip(t, 0., 1.)*(b[:, 2]-a[:, 2])
        # A slight underlap prevents grazing-angle cracks without coplanar faces.
        mix = (1.-np.clip(d/self.width, 0., 1.))
        for i, target, w in zip(ids, h, mix):
            v = verts[i]
            v[2] = round(float(v[2]+w*(target-.003-v[2])), 5)
        self.fitted += len(ids)


def legacy(q, edges, extras, zone, courts, apron, additions, low):
    """Replace the last strip of existing paved paths at each junction.

    Pavement and access ramps own their whole footprint. Old floor tops are
    trimmed where they would come through a dropped ramp. At the other end
    retain the source height and add a short stone transition. Landscaping,
    steps, sculpture bases, and paint are excluded in align_walk17.
    """
    from paving17 import triangles
    from collections import defaultdict

    data = {(name, i): h for name, i, h in json.loads((q/'levels27.json').read_text())}
    data.update(low)
    paths = defaultdict(list)
    for name, i, pts in extras:
        if (name, i) in data:
            p = sh.Polygon(pts).buffer(0)
            if p.area > .01:
                paths[name].append((p, data[name, i]))
    old = sh.union_all([p for group in paths.values() for p, _ in group], grid_size=.002)
    field = sh.union_all([courts, zone, apron], grid_size=.002)
    faces = []
    occupied = sh.Polygon()
    pieces = []
    trims = {}
    summary = []
    # Approach sheets stop at existing steps, never across the carriageway.
    def emit(name, space, heights, added=False):
        nonlocal occupied
        if space.is_empty:
            return
        walk = edges.nearby(space)
        if not added and (walk.is_empty or walk.distance(space) > 1.5):
            return
        edge = walk.buffer(-.006, quad_segs=2)
        reach = walk.buffer(edges.width, quad_segs=3)
        if added:
            target = space - old
        else:
            enlarged = edges.extend(space, walk, .705)
            target = sh.union_all([space & reach, (enlarged-space)-old],grid_size=.002)
            trims[name] = sh.union_all([zone, reach], grid_size=.002)
        # Keep the precinct and driveway boundaries authoritative.
        patch = sh.set_precision((target-field-occupied-edge).buffer(0), .002)
        # If the entire addition sits under the concrete, a driveway already
        # covers the corner. Avoid paper-thin coplanar strips on that apron.
        if patch.is_empty:
            return
        underlap = walk.buffer(.005)
        patch = sh.union_all([p for p in parts(patch) if
                              p.area >= .05 or not underlap.covers(p)], grid_size=.002)
        if patch.is_empty:
            return
        levels = np.array([h for _, h in heights])
        tree = sh.STRtree([poly for poly, _ in heights])
        local = []
        for part in parts(patch):
            # Segmenting the band prevents a single long triangle from
            # spanning an entire ramp. Preserve small fragments at junctions.
            for tri in triangles(sh.segmentize(sh.set_precision(part,0.), .82 if not added else 1.)):
                local.append([0, [[round(x, 6),round(y, 6),.1] for x,y in tri]])
        if not local:
            return
        pts = np.asarray([v[:2] for _, f in local for v in f])
        h = levels[tree.nearest(sh.points(pts))]
        for v, level in zip((v for _, f in local for v in f), h):
            v[2] = float(level)
        for line in sh.get_parts(sh.segmentize(patch.boundary,.86)):
            coords = list(line.coords)
            for a,b in zip(coords,coords[1:]):
                mid = sh.Point((a[0]+b[0])/2,(a[1]+b[1])/2)
                if walk.distance(mid)<.01 or old.contains(mid):
                    continue
                a,b = list(a),list(b)
                side = [[*a,float(levels[tree.nearest(sh.Point(a))])],
                        [*b,float(levels[tree.nearest(sh.Point(b))])],
                        [*b,-.04],[*a,-.04]]
                local.append([1,side])
        edges.fit(local)
        faces.extend(local)
        pieces.append(patch)
        summary.append([name, round(patch.area,2), len(local)])
        occupied = sh.union_all(pieces,grid_size=.002)

    for name,space,height in additions:
        emit(name, space, [(space, height)], True)
    for name, group in paths.items():
        emit(name, sh.union_all([p for p,h in group], grid_size=.002),group)
    # Where two approach sheets meet, their source heights can disagree.
    # Weld the common plan vertex to the higher tread, including the side
    # returns. Leave the buried feet of the risers unchanged.
    shared = {}
    for _, face in faces:
        for x,y,h in face:
            if h > 0:
                key = round(x, 5), round(y, 5)
                shared[key] = max(shared.get(key, 0.), h)
    for _, face in faces:
        for v in face:
            if v[2] > 0:
                v[2] = shared[round(v[0], 5), round(v[1], 5)]
    for poly in trims.values():
        sh.prepare(poly)
    (q/'joints27.json').write_text(json.dumps(faces,separators=(',',':')))
    (q/'joints27.wkb').write_bytes(sh.to_wkb(occupied))
    (q/'join-report27.json').write_text(json.dumps(summary,ensure_ascii=False,indent=1))
    print('Approach strips',len(summary),round(occupied.area,1),'m2, wedge additions',
          edges.joined,round(edges.added,1),'m2, profile samples',edges.fitted)
    return data,trims
