"""Add thin head flashing and extruded lower reveals to street-level panes.
All work here is offline, so the campus never creates a node per window."""
import numpy as np
def panes(vs,norm,ids,bot,top,area,uv,mdata,cell,chunks):
 ix=np.flatnonzero((ids==5)&(area>.26)&(abs(norm[:,1])<.12))
 if not len(ix):return 0
 p=vs[ix];side=norm[ix][:,[2,1,0]].copy();side[:,1]=0;side[:,2]*=-1
 u=(p*side[:,None,:]).sum(-1);v=p[:,:,1]
 w=np.ptp(u,axis=1);h=np.ptp(v,axis=1)
 uv[ix,:,0]=(u-u.min(1)[:,None])/np.maximum(.0001,w[:,None])
 uv[ix,:,1]=(v-v.min(1)[:,None])/np.maximum(.0001,h[:,None])
 mdata[ix,4]=w;mdata[ix,5]=h
 # Two triangles for a rectangle. Only one owns the lower edge.
 valid=(w>.94)&(w<4.27)&(h>1.12)&(h<3.6)&(top[ix]<10.4)&(bot[ix]>.54)&(abs(area[ix]-w*h)<.047)&((uv[ix,:,1]<.01).sum(1)==2)
 k=ix[valid]
 if not len(k):return 0
 m=len(k);x=side[valid];n=norm[k];w=w[valid,None];h=h[valid,None]
 up=np.array([[0,1,0]],'f')
 center=(vs[k].min(1)+vs[k].max(1))*.5
 # An angled drip edge under each pane, a separate top flashing and metal returns.
 panels=[]
 def strip(y0,z0,y1,z1,material):
  middle0=center+y0*up+z0*n
  middle1=center+y1*up+z1*n
  dx=(w+.125)*.5*x
  panels.append((np.stack([middle0-dx,middle0+dx,middle1+dx,middle1-dx],1),material))
 strip(-.5*h+.012,-.025,-.5*h-.006,.116,0)
 strip(-.5*h-.006,.116,-.5*h-.069,.109,0)
 strip(-.5*h-.069,.109,-.5*h-.079,-.028,1)
 strip(.5*h-.026,.039,.5*h+.026,.039,1)
 strip(.5*h+.026,.039,.5*h+.038,-.018,0)
 for j in (-1,1):
  left=center+(w*.5-.02)*j*x+n*.034
  right=left+.050*x*j
  height=h*.5*up
  panels.append((np.stack([left-height,right-height,right+height,left+height],1),1))
  panels.append((np.stack([left-height-.064*n,left-height,left+height,left+height-.064*n],1),1))
 pts=np.stack([a for a,b in panels],1)
 a=pts[:,:,1]-pts[:,:,0];b=pts[:,:,2]-pts[:,:,0]
 ns=np.cross(a,b)
 ns/=np.maximum(np.linalg.norm(ns,axis=2,keepdims=True),1e-6)
 colors=np.array([[.645,.63,.59,15/255],[.328,.344,.34,15/255]],'f')[[b for a,b in panels]]
 keys=(cell[k,0]+32)*1024+(cell[k,1]+32)*8+6
 for key in np.unique(keys):
  take=keys==key
  pp=pts[take][:,:,[2,1,0,3,2,0]].reshape(-1,3,3)
  normals=np.repeat(ns[take].reshape(-1,3),6,axis=0).reshape(-1,3,3)
  col=np.broadcast_to(colors[None,:,None,:],(take.sum(),len(colors),6,4)).copy().reshape(-1,3,4)
  chunks[int(key)].append((pp,normals,col,np.full((len(pp),3,2),[.44,.27],'f'),None))
 return m
