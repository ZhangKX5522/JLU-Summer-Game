"""Build 1.2 roadside details from the same planar triangles used for the map.
Coordinates below are Godot X/Z in metres. No collision is added.
"""
from pathlib import Path
from collections import defaultdict, Counter
import math
import struct
from fittings import Ground
import subprocess
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent / "stage"
rng = np.random.default_rng(10618)
mapdata = np.load(ROOT / "qa/mapdata.npy")
survey = np.frombuffer(subprocess.check_output(["zstd","-dqc",str(ROOT/"game/world/survey.jlu")]),"B").reshape(4096,6144,2)
parking = np.fromfile(ROOT / "game/street/stops.jlu","<f").reshape(-1,4)[:,:2]*[1,-1]
counts = Counter()
ground = Ground(mapdata)
ironwork=defaultdict(list)
groups = defaultdict(list)
X = np.array([1.,0.])
Z = np.array([0.,1.])

def unit(v):
    return v / max(1.e-12,np.linalg.norm(v))

def right(v):
    return np.array([-v[1],v[0]])

def at(p, h):
    return [p[0],h,p[1]]

def add(path, pos, uv, kind, attr, back=False):
    center = (pos[0][0] + pos[2][0]) * .5, (pos[0][2] + pos[2][2]) * .5
    batch = (int(center[0]//134), int(center[1]//134), path)
    if back:
        pos = pos[::-1]
        uv = uv[::-1]
    groups[batch].append((pos,uv,(kind,attr)))

def strip(a,b,y,width,kind,attr=1.,path=0):
    a,b=np.array(a),np.array(b)
    step=b-a
    u=right(unit(step))*(width*.5)
    span=np.linalg.norm(step)
    add(path,[at(p,y) for p in (a-u,a+u,b+u,b-u)],[(0,0),(1,0),(1,span),(0,span)],kind,attr)

def curb(a,b,height,bottom,width=.19,surface=3.,shade=1.):
    # Constant bevelled profile. Each strip has no loops or script updates.
    a,b=np.array(a),np.array(b)
    length=np.linalg.norm(b-a)
    u=right(unit(b-a))
    w=width*.5
    bevel=min(.012,(height-bottom)*.27,width*.14)
    profile=[(-w,bottom),(-w,height-bevel),(-w+bevel,height),
             (w-bevel,height),(w,height-bevel),(w,bottom)]
    A=[at(a+u*x,h) for x,h in profile]
    B=[at(b+u*x,h) for x,h in profile]
    # End blocks are closed and keep their chamfers at crossings.
    for i in range(5):
        value=[.24,.83,1.,1.,.83,.24]
        add(0,[A[i],A[i+1],B[i+1],B[i]],
            [(value[i],0),(value[i+1],0),(value[i+1],length),(value[i],length)],surface,shade)
    for pts,reverse in [(A,False),(B,True)]:
        for ids in [(0,5,4,1),(1,4,3,2)]:
            add(0,[pts[k] for k in ids],[(1.,.4)]*4,surface,shade*.83,reverse)
    counts["kerb_m"]+=length

def dust(a,b,h,width,alpha=.46):
    strip(a,b,h+.0021,width,0,alpha,1)

def seam(a,b,h,radius=.023,opacity=.42):
    # A thin sealed joint with short hairlines, not a displacement of the road.
    a,b=np.array(a),np.array(b)
    dx=b-a
    length=np.linalg.norm(dx)
    if length<.35:
        return
    along=unit(dx)
    axis=right(along)
    count=max(6,int(length/(.065 if -110.<a[1]<-22. else .142)))
    f=np.linspace(0,1,count)
    bend=rng.normal(0,.014,count)+np.interp(f,[0,.19,.51,.81,1],rng.normal(0,.069,5))
    r=radius*rng.uniform(.73,1.45,count)
    r[[0,-1]]*=.21
    points=a+f[:,None]*dx+bend[:,None]*axis
    edges=[(at(p-axis*w,h+.0032),at(p+axis*w,h+.0032)) for p,w in zip(points,r)]
    for i in range(count-1):
        l,r0=edges[i]
        a1,b1=edges[i+1]
        lo,hi=f[i],f[i+1]
        add(1,[l,r0,b1,a1],[(0,lo),(1,lo),(1,hi),(0,hi)],1,opacity)
    counts["repair_m"]+=length
    if length>2.7 and radius>.012:
        k=int(count*.64)
        v=along*rng.uniform(.43,.83)+axis*rng.uniform(-.74,.74)
        seam(points[k],points[k]+v,h,radius*.49,opacity*.81)

def casting(p,h,direction,grill=False):
    # Uses the first edition JLU iron atlas.
    if grill:
        width,length,l,t,r,b=.449,.762,753,160,1015,608
    else:
        width,length,l,t,r,b=.786,.786,12,31,718,737
    axis=right(direction)
    coords=[]
    tex=[]
    for side,k in [(-1,-1),(1,-1),(1,1),(-1,1)]:
        coords.append(at(p+axis*width*.5*side+direction*length*.5*k,h+.0048))
        tex.append(((l if side<0 else r)/1024,(t if k>0 else b)/768))
    q=np.asarray(coords)[:,[0,2]]
    heights=ground.sample(np.vstack([q,q.mean(0)]))
    if np.ptp(heights)>.00015 or abs(heights[0]-h)>.003:
        return
    c,d=np.floor(p/3.).astype(int)
    for x in range(c-1,c+2):
        for z in range(d-1,d+2):
            if any(np.dot(p-w,p-w)<1.45**2 for w in ironwork[x,z]):
                return
    ironwork[c,d].append(p)
    for point in coords:
        point[1]=heights[0]+.0048
    add(0,coords,tex,2 if grill else 1,math.atan2(-axis[1],axis[0]))
    bedding(p,heights[0],direction,grill)
    counts['grate' if grill else 'lid']+=1

def bedding(center,h,axis,grill):
    # Edge seal and loose fines around each cast-iron inset.
    w,d=(.365,.520) if grill else (.569,.569)
    side=right(axis)
    coords=[at(center+side*i*w+axis*j*d,h+.0026) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    add(1,coords,[(0,0),(1,0),(1,1),(0,1)],4 if grill else 3,.55)

def northerly():
    # Existing main road, island, side paths, and plaza elevations in gate.py.
    for side in (-1.,1.):
        def lane(x,z0,z1,top,bottom,w,colour=1.):
            curb((x*side,-z0),(x*side,-z1),top,bottom,w,3.,colour)
        # Outer asphalt edge and lowered sidewalk reveals. Stop before the junction.
        lane(23.036,22.79,98.83,.121,-.125,.187,.84)
        lane(24.041,15.55,98.67,.101,-.122,.195,.79)
        lane(27.96,15.55,98.71,.099,-.117,.168,.83)
        for x in (14.062,22.917):
            dust((side*x,-23.13),(side*x,-98.88),.036,.244,.56)
            dust((side*x,-23.14),(side*x,-98.83),.036,.84,.17)
        dust((side*24.09,-9.28),(side*24.09,-98.67),.084,.29,.44)
        dust((side*27.89,-9.28),(side*27.89,-98.67),.084,.24,.31)
        for t in [30.2,48.2,66.2,84.2,96.2]:
            bedding(np.array([14.327*side,-t]),.036,-Z,True)
        for t in [36.8,78.6]:
            bedding(np.array([22.197*side,-t]),.036,-Z,True)
        for x,z in [(16.62,11.1),(19.75,38.4),(16.27,62.4),(20.38,79.6),(16.65,90.92)]:
            bedding(np.array([side*x,-z+side*1.12]),.036,-Z,False)
        # Service cuts along the outside wheel track, just inside the paint.
        for x,z0,z1 in [(15.73,31.4,34.2),(20.8,47.1,52.4),(15.56,70.71,75.11),
                        (21.77,83.23,87.3),(19.74,93.18,96.6)]:
            x+=rng.uniform(-.31,.31)
            seam([side*x,-z0],[side*(x+rng.uniform(-.15,.28)),-z1],.036,.017,.43)
        # A few rectangular utility trench scars with irregular edges.
        for z in (39.42,62.27,84.03):
            k=rng.uniform(-.85,.85)
            a,b=np.array([side*20.91,-z+k]),np.array([side*22.53,-z+k-.12])
            if z>82:
                a,b=np.array([side*14.08,-82.68]),np.array([side*15.10,-82.84])
            strip(a,b,.0382,.424,2,.23,1)
            for d in [-.211,.211]:
                seam(a+Z*d,b+Z*d,.036,.014,.39)
        # Concrete and dark metal feet anchor the original avenue lamp poles.
        for z in (20,32,52,72,92):
            pole=np.array([side*25.,-z])
            curb(pole-Z*.287,pole+Z*.287,.132,.058,.574,3.,.85)
            curb(pole-Z*.208,pole+Z*.208,.153,.124,.416,4.,.86)
            for dx in [-.159,.159]:
                for dz in [-.159,.159]:
                    p=pole+X*dx+Z*dz
                    curb(p-Z*.017,p+Z*.017,.172,.152,.034,4.,1.6)
            dust(pole-Z*.28,pole+Z*.28,.084,.83,.36)
            counts["lamp_feet"]+=1

        # Low curb around the original island's two exposed grass edges.
        for y in (121.,146.):
            lane(13.524,y-4.96,y+4.96,.268,.05,.203,.937)
            dust((13.63*side,-y+4.98),(13.63*side,-y-4.98),.062,.48,.51)
    for y in (121.,146.):
        for k in [-5.054,5.054]:
            curb((-13.626,-y+k),(13.626,-y+k),.268,.05,.207,3.,.947)
            dust((-13.63,-y+k),(13.63,-y+k),.062,.47,.52)
    # Thin slab end guards, line drains, low dark reveals at plaza thresholds.
    for a,b in [(-62.,-23.),(-23.,-10.),(-10.,10.),(10.,23.),(23.,62.)]:
        curb((a, -109.106),(b,-109.106),.073,.031,.207,3.,.87)
        strip((a,-109.328),(b,-109.328),.067,.183,5)
        dust((a,-109.123),(b,-109.123),.062,.63,.25)
    for side in (-1.,1.):
        for x in (14.14,28.67):
            strip((x*side,-111.8),(x*side,-175.4),.067,.104,5)
        # Entrance curb and granite termination on either side of the forecourt.
        curb((.1*side,-23.024),(side*13.973,-23.024),.162,.03,.186,3.,.878)
    # Sidewalk expansion cuts, flush with the original terracotta surface.
    for side in [-1.,1.]:
        for y in np.arange(13.35,97.,6.735):
            strip((24.135*side,-y),(27.878*side,-y),.0868,.022,4,.866)

def roadway(point):
    p=np.asarray(point)
    x=np.rint((p[...,0]+1792.)*2.).astype(int)
    y=np.rint((256.-p[...,1])*2.).astype(int)
    return survey[y,x]

def bends():
    # Use both sampled edges of the variable-width streets. At-grade strips
    # follow each curve, leaving crosswalks and the existing thin kerb open.
    for row in np.load(ROOT/"qa/edges.npy"):
        a,b=row[:2],row[2:4]
        n=unit(row[4:6])
        h,width=row[6:]
        mid=(a+b)*.5
        v=unit(b-a)
        length=np.linalg.norm(b-a)
        if length<.1 or (abs(mid[0])<78. and mid[1]>-197.):continue
        road=roadway(mid+n*.92)
        if road[1]!=2 or abs((float(road[0])-23)*.0025-h)>.002:continue
        if np.min(np.sum((parking-mid)**2,axis=1))<2.4**2:continue
        edge=roadway(mid-n*.83)
        if edge[1] not in [1,3]:continue
        # The district now owns the full-height granite edge.
        dust(a+n*.082,b+n*.082,h,.281,.42)
        dust(a+n*.26,b+n*.26,h,.73,.135)
        if rng.random()<length/32.:casting(mid+n*.598,h,v,True)
        if rng.random()<length/57.:casting(mid+n*rng.uniform(1.32,min(2.1,.39*width)),h,v)
        if length>2.4 and rng.random()<length/34.:
            p=a+v*.27+n*rng.uniform(.9,.38*width)
            seam(p,p+v*(length-.54)+n*rng.uniform(-.34,.34),h,.018,rng.uniform(.27,.43))

def routes():
    # Identify long rectangular carriageways from the paired right triangles.
    # One edge of each triangle is an actual road boundary, its opposite
    # vertex supplies the inward normal. This respects oblique campus grids.
    roads=mapdata[(mapdata[:,6]==2)&(mapdata[:,7]>0)&(mapdata[:,7]<.137)]
    for row in roads:
        corners=row[:6].reshape(3,2).astype(float)
        edges=np.roll(corners,-1,axis=0)-corners
        length=np.linalg.norm(edges,axis=1)
        i,j,k=np.argsort(length)
        width,L,diag=length[[i,j,k]]
        if not (5.6<width<12.3 and 24.<L<600.):continue
        if abs(width**2 + L**2-diag**2) > .33:continue
        a=corners[j]
        v=edges[j]/L
        r=right(v)
        normal=r*np.sign(np.dot(corners[(j+2)%3]-a,r))
        h=float(row[7])
        center=a+v*L*.5
        if center[1]>-112. or center[1]<-1360.:continue
        if not (-1440.<center[0]<293.):continue
        if abs(center[0])<78 and center[1]>-197.:continue
        N=int((L-9.)/1.55)
        steps=np.linspace(4.5,L-4.5,N+1)
        points=a+v*steps[:,None]
        # Avoid entrances, cross streets, grass tracks, stop approaches and
        # transitions onto different pavement levels.
        road=roadway(points+normal*.795)
        edge=roadway(points-normal*.87)
        asphalt=(road[:,1]==2)&(np.abs((road[:,0].astype(float)-23)*.0025-h)<.002)
        safe=asphalt & np.isin(edge[:,1],[1,3]) & (((edge[:,0].astype(float)-23)*.0025)<h+.047)
        for j0 in range(0,len(parking),48):
            dist=points[:,None]-parking[None,j0:j0+48]
            safe &= np.min(np.sum(dist*dist,axis=2),axis=1)>1.8**2
        changes=np.diff(np.r_[False,safe,False].astype(int))
        for first,stop in zip(np.where(changes==1)[0],np.where(changes==-1)[0]):
            if stop-first<7:continue
            # Each low transition is embedded beside the driving lane.
            start=points[first]+v*.22
            end=points[stop-1]-v*.22
            span=np.linalg.norm(end-start)
            cuts=np.linspace(0.,span,int(np.ceil(span/27.))+1)
            for t0,t1 in zip(cuts,cuts[1:]):
                p,q=start+v*t0,end if t1==span else start+v*t1
                curb(p-normal*.049,q-normal*.049,h+.078,-.116,.153,3.,rng.uniform(.73,.935))
                dust(p+normal*.025,q+normal*.025,h,.296,.48)
                dust(p+normal*.103,q+normal*.103,h,.78,.127)
            counts["stretches"]+=1
            for t in np.arange(rng.uniform(5.,16.),span-2.,rng.uniform(31.,45.)):
                p=start+v*t+normal*.573
                if np.all(roadway(np.array([p,p+v,p-v]))[:,1]==2):
                    casting(p,h,v,True)
            for t in np.arange(rng.uniform(8.,29.),span-4.,rng.uniform(47.,78.)):
                p=start+v*t+normal*rng.uniform(1.23,min(width*.37,2.09))
                hit=roadway(np.array([p,p+v,p-v,p+normal*.5,p-normal*.5]))
                if np.all(hit[:,1]==2) and np.all(abs((hit[:,0].astype(float)-23)*.0025-h)<.002):
                    casting(p,h,v)
            for t in np.arange(rng.uniform(1.,13.),span-7.,rng.uniform(24.,36.)):
                p=start+v*t+normal*rng.uniform(.84,width*.39)
                seam(p,p+v*rng.uniform(2.8,5.52)+normal*rng.uniform(-.42,.4),h,.017,rng.uniform(.24,.47))

def save():
    total=0
    with open(OUT/"streets.bin","wb") as f:
        f.write(struct.pack("<I",len(groups)))
        for key,quads in sorted(groups.items()):
            p,uv,t=zip(*quads)
            p=np.asarray(p,dtype='<f')
            n=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
            mag=np.linalg.norm(n,axis=1)
            assert np.min(mag)>1.e-9
            n=n/mag[:,None]
            f.write(struct.pack("<II",len(quads),key[2]))
            for data in [p,np.repeat(n,4,axis=0),uv,np.repeat(t,4,axis=0)]:
                f.write(np.asarray(data,'<f').tobytes())
            ids=np.arange(len(quads))[:,None]*4+[0,2,1,0,3,2]
            f.write(np.asarray(ids,'<i').tobytes())
            total+=len(quads)*2
    print(len(groups),"batches",total,"triangles")
    for k,v in counts.items():print(k,round(v,2))

if __name__=="__main__":
    northerly()
    # The four-sided legacy curb detector would duplicate the new paving.
    bends()
    save()
