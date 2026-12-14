"""North Gate tie-in and Yifu Library forecourt. All dimensions in layout metres."""
from math import cos, sin, radians

GATE=(-827.5,602.5,radians(-59.))
TIE=67.
DRIVE='中区2'
LIBRARY=(-663.5,714.6,radians(171.))


def gate_station(m):
    x,y,a=GATE
    return x-sin(a)*m,y+cos(a)*m


def amend(roads):
    # Terminate the diagonal at the same cross-section as the gate mesh. The
    # previous two lanes overlapped for 32 m, including a lamp on the asphalt.
    i=next(i for i,r in enumerate(roads) if r[0]==DRIVE)
    name,width,points=roads[i]
    assert width==8.1 and points[1]==(-727.,657.)
    roads[i]=(name,width,[*points[:2],(-737.,656.9),gate_station(91.),gate_station(TIE-.08)])
    return roads


def forecourt(road):
    # Run in the paving subprocess, with the very same asphalt boundary that
    # trims the footways. GIS tile footprint and parking stripes, nodes 237–239.
    import shapely as sh
    from shapely.affinity import rotate, translate
    from shapely.geometry import Polygon, box, LineString
    from shapely.ops import unary_union
    x,y,angle=LIBRARY
    def local(g):
        return translate(rotate(g,angle,origin=(0,0),use_radians=True),x,y)
    entry=Polygon([(-707.,685.),(-716.,677.),(-723.,664.),(-721.,659.),
                   (-715.,655.),(-701.,653.),(-694.,656.),(-690.,681.),
                   (-693.,689.),(-698.,694.),(-704.,699.)])
    # Green return between the two parking pads. Preserve a continuous
    # route from the diagonal road to the corner of the library.
    island=Polygon([(-698.,655.),(-716.,658.),(-713.,664.),(-712.,674.),
                    (-705.,674.),(-705.,666.),(-698.,665.)]).buffer(1.1,quad_segs=4)
    pads=[local(box(36.9,lo,49.,hi)) for lo,hi in [(-34.,-24.),(-7.4,28.)]]
    apron=unary_union([entry.difference(island),*pads]).buffer(.6).buffer(-.6)
    paving=local(box(31.6,-24.,47.,-7.4))
    corner=Polygon([(-689.,679.),(-695.,680.),(-701.,692.),(-699.,698.),
                    (-695.,698.),(-692.,691.),(-682.,687.)])
    walk=unary_union([paving,corner])
    def surface(g):
        return sh.set_precision(g.difference(road),.001)
    stalls=surface(apron.difference(walk))
    walk=surface(walk)
    stripes=[]
    for lo,n in [(-33.68,3),(-6.9,12)]:
        for k in range(n+1):
            v=lo+2.75*k
            stripes.append(local(box(37.23,v,42.1,v+.106)))
        stripes.append(local(box(37.23,lo,37.34,lo+n*2.75)))
    for k in range(5):
        stripes.append(box(-705.+k*2.55,672.,-704.9+k*2.55,677.2))
    # The lecture-hall apron has an ochre safety grid.
    hatch=[]
    for s in (-1,1):
        for v in range(-42,13,2):
            hatch.append(local(LineString([(36.,v),(48.,v+s*12.)]).buffer(.045,cap_style=2)))
    warning=unary_union(hatch).intersection(local(box(37.4,-23.4,42.3,-8.)))
    return [(stalls,0,.067),(walk,1,.086),
            (unary_union(stripes).intersection(stalls),2,.073),
            (warning.intersection(walk),3,.091),
            (island.boundary.buffer(.163).intersection(apron).difference(road),1,.097)]
