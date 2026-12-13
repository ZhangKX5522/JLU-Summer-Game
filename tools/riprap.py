"""One curved subdivision on lake boulders. Store smooth normals on rounded edges.
This is a render-only pass after the physical shore boundary has been extracted.
"""
import numpy as np
def weather(tri,nor,batch):
    def halve(p):
        a,b,c=p.transpose(1,0,2)
        ab,bc,ca=(a+b)*.5,(b+c)*.5,(c+a)*.5
        return np.stack([np.stack(x,1) for x in ([a,ab,ca],[ab,b,bc],[ca,bc,c],[ab,bc,ca])],1).reshape(-1,3,3)
    pos=halve(tri)
    nn=halve(nor)
    nn/=np.maximum(np.linalg.norm(nn,axis=2,keepdims=True),.0001)
    # Project the midpoints onto adjacent vertex tangent planes.
    acc=np.zeros_like(pos)
    for j in range(3):
        start=tri[:,j].repeat(4,0)[:,None]
        norm=nor[:,j].repeat(4,0)[:,None]
        acc+=(norm*np.sum((start-pos)*norm,2,keepdims=True))*(np.sum(norm*nn,2,keepdims=True).clip(0,1)**6)
    # Positions must agree on opposite sides of every shared edge.
    keys,first,inv=np.unique(pos.reshape(-1,3),axis=0,return_index=True,return_inverse=True)
    v=keys+.39*acc.reshape(-1,3)[first].clip(-.19,.19)
    x,y,z=v.T
    v+=nn.reshape(-1,3)[first]*(.032*np.sin(8*x+6*z)*np.cos(4*z+5*y)+.019*np.cos(x*19-z*13))[:,None]
    pos=v[inv.ravel()].reshape(-1,3,3)
    n=np.cross(pos[:,1]-pos[:,0],pos[:,2]-pos[:,0])
    n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),.00001)
    out=nn*.77+n[:,None,:]*.23
    out/=np.maximum(np.linalg.norm(out,axis=2,keepdims=True),.0001)
    colors=np.array([.641,.61,.584,18/255],'f')
    batch.append((pos[:,::-1],out[:,::-1],np.broadcast_to(colors,(*pos.shape[:2],4)),np.broadcast_to([.82,0.],(*pos.shape[:2],2)),None))
