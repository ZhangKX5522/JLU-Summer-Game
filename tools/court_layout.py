"""East courts alongside Mingzhi Road. Coordinates use Blender XY in metres."""
from math import cos, sin, degrees

# Centre, half-extents inside the perimeter, angle from model X.
BASKETBALL=(-447.5,582.4,54.8,33.55,-.165)
SMALL=(-328.,573.,54.1,18.85,-.10)

def position(field,u,v):
    x,y,w,h,a=field
    return x+cos(a)*u-sin(a)*v,y+sin(a)*u+cos(a)*v

def courts():
    for i in range(6):
        for j in range(2):
            yield (*position(BASKETBALL,18*(i-2.5),33*(j-.5)),BASKETBALL[-1])

def clearance():
    return [(x,y,2*w+2,2*h+2,degrees(a)) for x,y,w,h,a in (BASKETBALL,SMALL)]

def refit(mesh):
    """Use rigid transforms on the original court-local vertices, including hoops."""
    import numpy as np
    xyz=np.empty((len(mesh.vertices),3),dtype='f')
    mesh.vertices.foreach_get('co',xyz.ravel())
    xy=xyz[:,:2]
    src=xy.copy()
    selected=(src[:,0]<-260)&(src[:,1]>540)&(src[:,1]<640)
    handled=np.zeros(len(src),bool)
    def move(old,a,w,d,new):
        xx,yy=(src-old).T
        u=xx*cos(a)+yy*sin(a)
        v=-xx*sin(a)+yy*cos(a)
        inside=(abs(u)<w)&(abs(v)<d)&selected
        assert inside.any() and not handled[inside].any(),old
        handled[inside]=True
        x,y,b=new
        xy[inside,0]=x+u[inside]*cos(b)-v[inside]*sin(b)
        xy[inside,1]=y+u[inside]*sin(b)+v[inside]*cos(b)
    for k,placement in enumerate(courts()):
        i,j=divmod(k,2)
        move((-495+18*i+5*j,575+j*33),-.13,8.42,15.42,placement)
    for i in range(5):
        move((-285-i*21.5,574+i*2),-.1,10.60,18.12,(*position(SMALL,(2-i)*21.5,0),SMALL[-1]))
    assert np.all(selected==handled),src[selected&~handled][:8]
    mesh.vertices.foreach_set('co',xyz.ravel())
    mesh.update()
