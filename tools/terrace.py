"""North Village vertical datum. Keep detail heights in the original survey.
1 m grid, local Blender XY, elevations in metres relative to the sports field.
"""
import numpy as np
import zlib,json
from pathlib import Path
WILLOWS=json.loads((Path(__file__).resolve().parents[1]/'game/street/willows.txt').read_text())

def smooth(t):
    t=np.clip(t,0.,1.)
    return t*t*(3-2*t)

def bench(x,y,x0,x1,y0,y1,w,d):
    return smooth(np.minimum(x-x0+w,x1+w-x)/w)*smooth(np.minimum(y-y0+d,y1+d-y)/d)

def ramp(y,a,b):
    # Integrate a trapezoidal slope. The crest and toe are tangent to
    # level ground, with no steep peak in the middle of a long approach.
    t=np.clip((y-a)/(b-a),0.,1.)
    w=.14
    return np.where(t<w,t*t/(2*w),np.where(t>1-w,1-w-(1-t)**2/(2*w),t-w/2))/(1-w)

def relief(x,y):
    # Sections run from the upper academic court to the stadium. Interpolate
    # across the streets between pads so the roofs and entrance steps stay level.
    z=4.2-1.05*smooth((y-290)/162)-3.15*ramp(y,436,561)
    dorm=4.2-.86*ramp(y,269,299)
    west=dorm-2.31*ramp(y,436,489)-1.03*ramp(y,529,554)
    east=dorm-1.23*ramp(y,436,458)-2.11*ramp(y,510,552)
    housing=dorm-3.34*ramp(y,436,553)
    housing=housing+(west-housing)*smooth((-x-277)/25)
    housing+=(east-housing)*smooth((x+295)/20)*smooth((-x-210)/23)
    z=z+(housing-z)*smooth((-x-149)/44)
    lisi=4.2-1.08*ramp(y,265,318)-2.30*ramp(y,503,561)-.82*ramp(y,561,597)
    z+=(lisi-z)*smooth((x-128)/35)
    garden=4.2-1.05*smooth((y-290)/162)-.57*ramp(y,423,456)-2.58*ramp(y,492,561)
    z+=(garden-z)*smooth((x+114)/46)*smooth((110-x)/46)
    # Put the lakeside approach on the upper water datum before the turn.
    z+=.82*ramp(y,501,561)*smooth((x+19)/43)*smooth((163-x)/35)
    for u,v in WILLOWS:
        h=4.2-1.05*smooth((v-290)/162)
        z+=(h-z)*(1.-smooth((np.hypot(x-u,y-v)-3.5)/4.))
    # Keep the courts and stadium horizontal. The broad flank eases out
    # before Chenyuan. North Qing Lake is a second, shallow terrace.
    z*=smooth((x+624)/203)*smooth((448-x)/120)*smooth((y+128)/65)
    # Ease the last metres of the Beiyuan slope into the level court aprons.
    from court_layout import BASKETBALL,SMALL
    for cx,cy,w,d,a in (BASKETBALL,SMALL):
        u=(x-cx)*np.cos(a)+(y-cy)*np.sin(a)
        v=(y-cy)*np.cos(a)-(x-cx)*np.sin(a)
        z*=1-bench(u,v,-w-1,w+1,-d-1,d+1,11.,13.)
    shore=bench(x,y,24,146,561,630,43,31)
    z+=shore*ramp(y,544,561)*(.82-z)
    # Return to the southern datum in the gap between the last boardwalk
    # and the first south-lake path. Clamping a nonzero last row would
    # carry the elevated lakeshore all the way to Jingxin on the ground mesh.
    z*=1.-smooth((y-628.)/13.)
    # The bridge is level across the channel. The bed steps down upstream.
    z*=1-bench(x,y,47,76,642,666,28,12)
    z*=1-bench(x,y,55,67,636,654,5,4)
    # Cut the channel only after shaping the two terraces. The deck and
    # causeway stay horizontal. The sill drops just before the lower pool.
    z-=.29*bench(x,y,57,65,629,638,1.5,2.)
    return z

Y,X=np.ogrid[-128:705,-704:449]
GRID=relief(X,Y).astype('<f')
assert not GRID[[0,-1],:].any() and not GRID[:,[0,-1]].any()

def write(root):
    (root/'game/world/grade.jlu').write_bytes(zlib.compress(GRID.tobytes(),9))

def elevation(p):
    x=np.clip(p[...,0]+704,0,1151.9999)
    y=np.clip(128-p[...,2],0,831.9999)
    i=x.astype('i')
    j=y.astype('i')
    u=x-i
    v=y-j
    return (GRID[j,i]*(1-u)+GRID[j,i+1]*u)*(1-v)+(GRID[j+1,i]*(1-u)+GRID[j+1,i+1]*u)*v

def lift(p):
    p[...,1]+=elevation(p)

def ground():
    # Replace the two 11.5 km ground triangles by a local mesh. Keep the
    # horizon skirt flat and keep the original stable material coordinates.
    x,y=np.meshgrid(np.r_[-5910,-704:449:6,5590],np.r_[-4980,-128:705:4,6520])
    p=np.stack((x,np.full_like(x,-.055,dtype=float),-y),-1).astype('f')
    idx=np.arange(x.size).reshape(x.shape)[:-1,:-1].ravel()
    w=x.shape[1]
    f=np.array([idx,idx+1,idx+w+1,idx,idx+w+1,idx+w]).T.reshape(-1,3)
    return p.reshape(-1,3)[f]

def fit(data):
    """Break long deck and pavement edges only where grade interpolation
    would lift their middles away from the ground. Preserve UVs and colours."""
    p=data[0]
    if p[...,0].max() < -704 or p[...,0].min()>448 or p[...,2].max() < -704:
        return [data]
    top=p[...,1].max(axis=1)
    wide=(np.ptp(p[...,0],axis=1)>3)|(np.ptp(p[...,2],axis=1)>3)
    area=(p[...,0].max(axis=1)>-704)&(p[...,0].min(axis=1)<448)&(p[...,2].max(axis=1)>-704)
    refine=wide&area&(top<.68)
    done=[]
    def put(chunk):
        points=chunk[0].copy()
        h=elevation(points)
        points[:,:,1]+=h
        normals=chunk[1]
        slope=(np.ptp(h,axis=1)>.0001)&(np.abs(normals[:,0,1])>.97)
        if slope.any():
            a,b,c=points[slope].transpose(1,0,2)
            n=np.cross(c-a,b-a)
            n/=np.maximum(1.e-8,np.linalg.norm(n,axis=1)[:,None])
            normals=normals.copy()
            normals[slope]=n[:,None,:]
        done.append((points,normals,*chunk[2:]))
    def sub(chunk,mask):
        return tuple(None if a is None else a[mask] for a in chunk)
    if not refine.any():
        put(data)
        return done
    if not refine.all():put(sub(data,~refine))
    chunk=sub(data,refine)
    for _ in range(16):
        p=chunk[0]
        q=p[:,[1,2,0]]
        h=elevation(p)
        deviation=np.abs(elevation((p+q)*.5)-(h+h[:,[1,2,0]])*.5)
        span=np.sum((q-p)**2,axis=-1)
        split=((deviation.max(1)>.00135)|(span.max(1)>24**2))&(span.max(1)>2.4**2)
        if not split.any():break
        if not split.all():put(sub(chunk,~split))
        # Split at the longest edge, not into four skinny triangles.
        idx=span[split].argmax(axis=1)
        order=(idx[:,None]+np.arange(3))%3
        def bisect(a):
            if a is None:return None
            u,v,w=a[split][np.arange(len(idx))[:,None],order].transpose(1,0,2)
            m=(u+v)*.5
            return np.stack([u,m,w,m,v,w],1).reshape(-1,3,a.shape[2])
        chunk=tuple(map(bisect,chunk))
    put(chunk)
    return done
