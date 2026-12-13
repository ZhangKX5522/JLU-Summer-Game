"""Bake decorative metalwork for the existing JLU Dingxin and Jingxin meshes.
Coordinates are in elevation metres: horizontal, outward, height. The original
shells, window glass and nameplates remain in the district batches.
"""
from math import cos,sin,radians,sqrt,pi,dist
from struct import pack
from pathlib import Path
from itertools import chain

folder=Path(__file__).resolve().parent
sx=.945
rear=jx=False
base=anchor=None

verts=[];normals=[];colours=[];finish=[];indices=[];lod=[]
def to_world(p):
    x,t,h=p
    if anchor:
        x0,y0,theta=base
        u,v,a=anchor
        dx=u+cos(a)*x+sin(a)*t
        dy=v+sin(a)*x-cos(a)*t
        return x0+cos(theta)*dx-sin(theta)*dy,h,-y0-sin(theta)*dx-cos(theta)*dy
    if jx:
        x*=.85;t*=.917;theta=radians(35.3)
        return (157.8+cos(theta)*x-sin(theta)*t,h,-881.7+sin(theta)*x+cos(theta)*t)
    return (x*sx*(-1 if rear else 1),h,t*(-1 if rear else 1)-213.)
def diff(a,b):return tuple(u-v for u,v in zip(a,b))
def cross(a,b):
    x,y,z=a;u,v,w=b
    return (y*w-z*v,z*u-x*w,x*v-y*u)
def unit(a):
    l=sqrt(sum(u*u for u in a))
    return tuple(u/l for u in a)

# Finish channels: perceptual roughness, metallic or emitted intensity (>1).
def paint(rgb,r=.6,m=.05):
    return tuple(x/255 for x in bytes.fromhex(rgb))+(1.,), (r,m)
bronze=paint('9c7853',.36,.68)
brass=paint('d4b685',.24,.72)
steel=paint('cac8c0',.28,.70)
alloy=paint('80807a',.35,.45)
jamb=paint('5b5149',.38,.47)
joint=paint('54463d',.63)
seam=paint('706153',.72)
frame=paint('2c343c',.39,.47)
edge=paint('687173',.36,.63)
black=paint('191919',.79)
granite=paint('a49686',.74)
sand=paint('bfaa8d',.72)
cream=paint('e3cfae',.62)
ivory=paint('f1dfc2',.61)
porcelain=paint('f7e8c2',.28,.19)
band=paint('953031',.5,.17)
glow=paint('ffdc99',.3,4.5)
light=paint('ffca7c',.31,2.5)
darkred=paint('71362a',.67,.1)
minor=False

def face(corners,m):
    v=[to_world(p) for p in corners];start=len(verts)
    normal=unit(cross(diff(v[1],v[0]),diff(v[2],v[0])))
    verts.extend(v);normals.extend([normal]*4)
    colours.extend([m[0]]*4);finish.extend([m[1]]*4)
    idx=[start+i for i in (0,2,1,0,3,2)]
    indices.extend(idx)
    if not minor:lod.extend(idx)
def box(x,t,h,w,d,l,m,open_back=True):
    a,b=x-w*.5,x+w*.5;c,e=t-d*.5,t+d*.5;u,v=h-l*.5,h+l*.5
    def at(y):return [(a,y,u),(b,y,u),(b,y,v),(a,y,v)]
    front=at(e);back=at(c)
    face(front,m)
    if not open_back:face(back[::-1],m)
    for j in range(4):face([back[j-1],back[j],front[j],front[j-1]],m)
def strip(x,t,h,w,l,m):
    a,b=x-w*.5,x+w*.5;u,v=h-l*.5,h+l*.5
    face([(a,t,u),(b,t,u),(b,t,v),(a,t,v)],m)
def flat(x,t,h,w,d,m):
    a,b=x-w*.5,x+w*.5;c,e=t-d*.5,t+d*.5
    face([(a,e,h),(b,e,h),(b,c,h),(a,c,h)],m)
def rod(a,b,r,m,n=10):
    axis=unit(diff(b,a))
    xx=unit(cross(axis,(0,0,1) if abs(axis[2])<.9 else (1,0,0)))
    yy=cross(axis,xx)
    def point(p,i):
        phi=2*pi*i/n
        return tuple(v+r*(u*cos(phi)+w*sin(phi)) for v,u,w in zip(p,xx,yy))
    for i in range(n):
        face([point(a,i),point(a,i-1),point(b,i-1),point(b,i)],m)
def flush(name):
    assert 0<len(lod)<len(indices)
    with (folder/(name+'.raw')).open('wb') as f:
        f.write(pack('<3I',len(verts),len(indices),len(lod)))
        for a in (verts,normals,colours,finish):
            f.write(pack('<%df'%(len(a)*len(a[0])),*chain.from_iterable(a)))
            a.clear()
        for a in (indices,lod):
            f.write(pack('<%dI'%len(a),*a))
            print(name,len(a)//3,'triangles')
            a.clear()

def doors(x,t,z,w,h,accent=brass):
    global minor
    # Surface t is just ahead of glass. Narrow compression seals separate each leaf.
    for sign in (-1,1):
        half=w*.5
        u=x+sign*half*.5
        box(u,t+.048,z+.111,half-.045,.088,.21,alloy)
        box(u,t+.062,z+h-.055,half-.033,.088,.11,edge)
        for y in (x+sign*.032,x+sign*(half-.035)):
            box(y,t+.055,z+h*.5,.065,.091,h,frame)
            strip(y-sign*.019,t+.102,z+h*.5,.014,h-.03,alloy)
        # Safety bands double as orientation cues beneath the pull handles.
        strip(u,t+.023,z+1.16,half-.068,.093,band)
        for v in (-1,1):strip(u,t+.024,z+1.16+v*.055,half-.068,.012,porcelain)
        minor=True
        for i in range(3):
            strip(u+sign*(.045*i-.08),t+.025,z+1.16,.021,.041+.021*(i%2),porcelain)
        # Stainless handle with two ferrules and short standoffs.
        p=x+sign*(.145 if jx else (.135 if anchor else .18))
        mid=z+(1.13 if jx else (1.16 if anchor else 1.35))
        height=(.42 if jx else (.49 if anchor else .625))
        rod((p,t+.132,mid-height),(p,t+.132,mid+height),.031,steel)
        for v in (-1,1):
            stop=mid+v*(height-.11)
            rod((p,t-.014,stop),(p,t+.137,stop),.023,steel,8)
            rod((p,t+.01,stop),(p,t+.052,stop),.053,accent)
            box(p,t+.131,mid+v*height,.055,.056,.029,accent,False)
            # Knuckles and strike plates on the hanging stile.
            box(x+sign*(half-.035),t+.108,z+h*.5+v*(h*.5-.30),.053,.048,.182,alloy)
        box(u+sign*(half*.5-.25),t+.114,z+h-.105,.36,.101,.098,alloy)
        box(u+sign*(half*.5-.25),t+.14,z+h-.039,.26,.095,.02,jamb)
        box(p,t+.065,z+.57,.07,.07,.13,jamb)
        strip(p,t+.102,z+.57,.025,.05,brass)
        minor=False
    box(x,t+.155,z+.006,w+.03,.25,.034,steel)
    if jx:box(x,t+.155,z-.034,w+.03,.25,.072,alloy)
    box(x,t+.11,z+h+.036,w+.13,.19,.104,jamb)
    box(x,t+.214,z+h+.071,w+.15,.062,.033,accent)
    for s in (-1,1):
        box(x+s*(w*.5+.028),t+.069,z+h*.5,.055,.157,h+.08,jamb)
        strip(x+s*(w*.5+.029),t+.15,z+h*.5,.029,h,accent)
    minor=True
    for k in range(8):
        flat(x,t+.32+.045*k,(.487 if jx else z+.006),w-.07,.027,frame)
    minor=False

def downpipe(x,t,h):
    global minor
    rod((x,t,.23),(x,t,h),.071,alloy,8)
    rod((x,t,.64),(x,t+.205,.27),.069,jamb,8)
    box(x,t+.065,.215,.36,.51,.11,granite,False)
    flat(x,t+.094,.272,.27,.35,black)
    box(x,t,h-.12,.31,.325,.26,jamb,False)
    box(x,t,h+.022,.36,.347,.061,alloy,False)
    minor=True
    for k in range(0,int(h),3):
        rod((x,t,k+.385),(x,t,k+.47),.087,jamb,8)
        box(x,t-.095,k+.424,.095,.18,.075,jamb)
    minor=False

def sconce(x,t,h,scale=1.):
    # Bronze chassis, inset opal diffuser and stepped cap.
    box(x,t+.043,h,.29*scale,.095,1.01*scale,jamb)
    box(x,t+.124,h,.197*scale,.135,.665*scale,glow,False)
    for s in (-1,1):
        box(x+s*.112*scale,t+.157,h,.028,.108,.688*scale,bronze,False)
        box(x,t+.118,h+s*.371*scale,.269*scale,.208,.076*scale,bronze,False)
        box(x,t+.098,h+s*.424*scale,.31*scale,.231,.032*scale,brass,False)
        box(x,t+.21,h+s*.224*scale,.225*scale,.026,.023,brass,False)

# North portico. The landing and each flight follow the as-built step locations.
for x in (-3.75,0,3.75):
    doors(x,22.063,3.304,3.38,2.814)
    box(x,22.558,6.22,3.49,.089,.128,bronze)
    box(x,22.603,6.255,3.43,.025,.026,brass)
    box(x,22.421,6.151,2.96,.074,.024,glow,False)
for x in (-10.6,-7.51,-4.42,4.42,7.51,10.6):
    # Projected bases and returns above the existing limestone piers.
    for z,w,d,h,m in ((3.35,2.125,2.142,.099,granite),(3.565,2.026,2.06,.052,sand),
                      (4.985,2.,2.026,.061,sand),(5.051,2.093,2.097,.07,cream),
                      (5.29,1.961,2.015,.044,sand),(5.36,1.83,1.89,.101,cream),
                      (10.52,1.585,1.67,.11,sand),(10.67,1.695,1.78,.176,ivory)):
        box(x,28.5,z,w,d,h,m,False)
    minor=True
    for s in (-1,1):
        box(x+s*.346,29.473,7.98,.059,.072,5.137,cream)
        strip(x+s*.287,29.458,7.98,.032,5.086,sand)
    minor=False
    if abs(x)==4.42:sconce(x,29.501,4.285,1.09)
for i in range(-5,5):
    for j in range(3):
        x=i*2.+1.;t=22.5+2.*j
        box(x,t,10.966,.476,.476,.087,jamb,False)
        box(x,t,10.91,.327,.327,.043,glow,False)
for z,t,w,d,h,m in [(11.51,30.475,25.15,.07,.086,sand),(11.61,30.50,25.21,.12,.058,cream),
                     (11.91,30.705,26.13,.08,.064,bronze),(12.57,31.05,26.72,.051,.062,sand)]:
    box(0,t,z,w,d,h,m)
# Narrow tread reveals and inset side lighting. No obstruction in the walking line.
for i in range(22):
    t=39.33-.38*i-(.94 if i>=11 else 0)
    z=(i+1)*.15
    minor=True
    for b in (.061,.103):
        flat(0,t+b,z+.004,12.96,.015,seam)
    for j in range(-4,5):
        x=1.517*(j if i%2 else j+.5)
        if abs(x)<6.5:flat(x,t,z+.003,.009,.37,seam)
    minor=False
    if i%4==1:
        for s in (-1,1):
            box(6.52*s,t,z+.268,.085,.31,.155,jamb,False)
            box(6.48*s,t,z+.249,.04,.228,.049,light,False)
for x in (-13.2,-6.9,6.9,13.2):
    box(x,39.67,.912,.916,.984,.066,sand,False)
    box(x,39.67,.17,.911,.982,.161,granite,False)
    for t in [39.67,36.47,33.27,30.32]:
        h=.94+3.14*(39.83-t)/9.65
        box(x,t,h+.082,.161,.144,.23,bronze,False)
    rod((x,39.67,1.203),(x,30.32,4.241),.052,steel)
flush("portico")

# Side blocks. Drain heads, ventilation and the stone base detail of the reading rooms.
for s in (-1,1):
    for cx,t,w,n,levels in [(102.1*s,55.1,60.9,11,5),(33.4*s,17.2,41.6,9,7)]:
        pitch=(w-7.3)/n
        for i in (-1,1):
            downpipe(cx+i*(w*.5-1.414),t+.565,levels*4.05-.33)
        for j in range(n):
            x=cx+(j-(n-1)*.5)*pitch
            width=pitch*.57
            # Stone sill drip channel and rubbed top surface.
            for k in range(levels):
                z=k*4.05+.775
                box(x,t+.39,z,width+.148,.065,.065,granite)
                strip(x,t+.424,z-.018,width+.138,.019,joint)
                if k<2:
                    minor=True
                    for v in (-1,1):
                        box(x+v*(width*.5-.034),t+.207,z+1.308,.052,.127,2.408,edge)
                    minor=False
            if j%3==1:
                box(x,t+.468,.468,1.014,.076,.366,granite)
                strip(x,t+.509,.468,.939,.285,black)
                minor=True
                for i in range(6):
                    box(x,t+.527,.346+i*.049,.943,.05,.024,alloy,False)
                minor=False
            box(x,t+.454,.152,width+.092,.06,.179,granite)
        for j in range(n+1):
            x=cx+(j-n*.5)*pitch
            w0=.43*pitch
            box(x,t+.241,.202,w0+.079,.56,.173,granite,False)
            box(x,t+.247,.308,w0+.116,.591,.069,sand,False)
            box(x,t+.244,.369,w0+.038,.525,.057,cream,False)
            minor=True
            strip(x,t+.452,.438,w0-.039,.018,darkred)
            minor=False
    flush("west" if s==-1 else "east")

# East entrance to Dingxin Library. Same frame as align_dingxin.library().
base=(-84.8,223.9,-pi/2)
anchor=(0.,0.,0.)
frost=paint('b1bec1',.53,.19)
for x in (-4.766,-2.383,0.,2.383,4.766):
    box(x,2.48,3.698,2.381,.172,.16,frame)
    strip(x,2.57,3.746,2.328,.029,edge)
    for side in (-1,1):
        u=x+side*.582
        # Etched safety bands and hinge caps on the individual leaves.
        strip(u,2.481,1.473,1.038,.056,frost)
        minor=True
        for k in range(-9,10):
            strip(u+k*.055,2.481,1.399,.023,.023,frost)
        for z in (.662,1.841,3.266):
            box(x+side*1.082,2.495,z,.052,.037,.11,alloy)
        if abs(x)<4.:
            for z in (1.12,2.15):
                box(x+side*.157,2.495,z,.098,.032,.094,steel)
            box(u,2.509,3.423,.338,.094,.064,alloy)
        minor=False
for x in (-4.65,-1.55,1.55,4.65):
    box(x,4.68,4.171,2.468,.161,.068,frame,False)
    box(x,4.68,4.13,2.387,.112,.021,glow,False)
    for t in (2.82,5.72):
        box(x,t,4.181,.184,.184,.066,alloy,False)
        box(x,t,4.142,.12,.12,.022,light,False)
for x in (-5.638,5.638):
    for z in (.607,3.941):
        box(x,5.027,z,.214,.247,.066,brass,False)
    strip(x,5.125,2.25,.056,3.17,brass)
    minor=True
    for i in range(5):
        flat(x*.86+i*.106-.212,5.514,.164,.049,.58,joint)
    minor=False
for z,t,w in ((.16,5.831,12.353),(.275,5.447,11.898)):
    flat(0,t,z,w,.032,joint)
    minor=True
    for k in range(-5,6):
        flat(k*1.04,t-.142,z,.011,.251,seam)
    minor=False
flush("library")
base=anchor=None

# Jingxin entrance. Paired lanterns and flush metal trims respect the stone grid.
rear=False;jx=True
for x in (-2.41,-.55,1.31):
    doors(x,78.069,.541,1.854,2.641,steel)
    box(x,78.128,4.074,1.829,.164,.13,frame,False)
    box(x,78.123,3.992,1.586,.154,.058,light,False)
for x in (-4.625,3.55):
    sconce(x,77.566,2.63,1.11)
for x in (-5.48,4.51):
    box(x,77.652,.476,.283,.221,.38,granite)
    minor=True
    for k in range(4):box(x,77.651,1.31+k*1.78,.163,.161,.06,jamb)
    minor=False
box(-.55,78.128,4.314,6.887,.289,.117,jamb)
box(-.55,78.278,4.353,6.916,.077,.039,brass)
for x in (-3.83,2.73):
    strip(x,78.051,1.991,.051,1.741,brass)
    box(x,78.026,.678,.278,.23,.227,granite)
for k in range(3):
    minor=True
    for dt in (.017,.053):
        flat(-.55,78.675+.325*k-dt,.484-.16*k,7.54+.4*k,.022,granite)
    minor=False
box(-.5,77.563,8.27,13.032,.199,.115,sand)
box(-.5,77.662,8.347,13.129,.151,.053,ivory)
# Curved brick theatre. Tangential stone tile divisions and cast iron rain leaders.
def arc(i,offset=0):
    a=i*2*pi/96
    x=(21.4+offset)*cos(a);y=(14.25+offset)*sin(a)
    return -28.4+x*cos(.39)-y*sin(.39),69.5-x*sin(.39)-y*cos(.39)
for k in (48,61,74,84,90):
    x,t=arc(k,.236)
    downpipe(x,t,12.387)
for i in range(44,93):
    x,t=arc(i,.129)
    minor=True
    box(x,t,.36,.026,.026,.46,seam,False)
    minor=False
    for j in range(3):
        p=arc(i,.134);q=arc(i+1,.134)
        z=.599+3.94*j
        face([(*p,z),(*q,z),(*q,z+.027),(*p,z+.027)],seam)
for x in (6.92,23.74,55.71,77.5):downpipe(x,62.429,20.17)
flush("jingxin")

# East district portals. Anchors are the original Side() planes, not the building centroids.
jx=False
def entry(u,v,angle,width,h,steps,depth,x,n,canopy='standard'):
    global anchor,minor
    anchor=(u,v,radians(angle))
    z=.16*steps
    # Landings end at the near edge of existing walkways. Match the
    # corresponding turf cut-outs in landforms.py.
    front=depth+.34*steps
    if base[0]==-902.6 and angle==0:front=0.
    runway=3.2
    if base[0]==-912.3 and angle==90:runway=2.26
    elif base[0]==-326.7 and angle==0:runway=1.58
    elif base[0]==-326.7 and angle==-90:runway=.92
    elif base[0]==-1421.6:runway=1.91
    elif base[0]==-1161.8:runway=4.16
    if front:
        breadth=width+.91 if base[0]!=-1161.8 else 28.92
        center=front+runway*.5
        X,H,Z=to_world((x,center,0))
        print('mask',tuple(round(t,3) for t in (X,-Z,breadth+.44,runway+.45,((base[2]*180/pi+angle+90)%180)-90)))
        box(x,center,-.051,breadth,runway+.05,.035,seam,False)
        N,M=round(breadth/.961),max(1,round(runway/.578))
        for k in range(M):
            for j in range(N):
                xx=x+breadth*((j+.5)/N-.5)
                tt=front+runway*(k+.5)/M
                # Restrained tile-to-tile variation and narrow sawn joints.
                tone=['a69c90','b0a79c','aba398','a39a91','afa498'][(j*7+k*3+j*k)%5]
                flat(xx,tt,-.029,breadth/N-.009,runway/M-.009,paint(tone,.69,.02))
        for sign in (-1,1):
            flat(x+sign*(breadth*.5-.059),center,-.026,.115,runway,granite)
    for i in range(n):
        center=x+width*((i+.5)/n-.5)
        w=min(2.25,width/n-.09)
        doors(center,.474,z+.003,w,2.68,steel if canopy=='standard' else brass)
        if canopy=='standard':
            box(center,depth-.16,h-.13,w-.26,.24,.094,frame,False)
            box(center,depth-.16,h-.191,w-.36,.101,.039,light,False)
        elif canopy=='folded':
            box(center,depth-.16,h-.31,w-.17,.23,.097,jamb,False)
            box(center,depth-.16,h-.377,w-.33,.111,.044,glow,False)
    if canopy=='standard':
        box(x,depth+.323,h-.073,width+1.11,.041,.058,steel)
        for j in range(n+1):
            x0=x+width*(j/n-.5)
            box(x0,.14,h+1.21,.22,.21,.32,alloy)
            box(x0,depth+.181,h+.204,.189,.18,.172,edge,False)
    if canopy=='tower':
        for sign in (-1,1):sconce(x+sign*(width*.5+.53),.025,z+1.68,1.39)
    if canopy=='folded':
        box(x,depth+.397,h-.16,width+1.467,.064,.093,brass)
    minor=True
    for i in range(steps):
        t=depth+(i+1)*.34
        for dt in (.043,.079):flat(x,t-dt,z+.004-.16*i,width+.64,.018,seam)
    minor=False

base=(-912.3,1080.9,radians(145.6))
entry(32.4,21.08,90,13.75,5.6,7,3.32,0,6)
entry(0,-34.,0,8.2,4.72,5,2.3,-1.8,3)
flush("central")
base=(-326.7,909.,radians(171.))
entry(0,-43.9,0,11.15,5.1,2,2.55,4.,5,'folded')
entry(30.2,0,90,11.15,5.1,2,2.55,0.,5,'folded')
entry(0,43.9,180,9.,4.28,2,1.91,0,4)
entry(-30.2,0,-90,9.,4.28,2,1.91,0,4)
flush("rixin")
band=paint('425e73',.49,.24)
base=(-902.6,795.2,radians(171.))
entry(7.3,16.8,0,9.17,4.33,4,2.2,10.7,4)
entry(7.3,38.2,180,9.17,4.33,4,2.2,10.7,4)
entry(-12.99,-6.12,-90,14.28,4.38,4,3.51,0,6)
entry(25.955,-16.91,90,6.84,4.39,4,2.12,0,3)
flush("yifu")
base=(-663.5,714.6,radians(171.))
entry(0,-32.74,0,11.8,4.71,4,2.63,0,5)
entry(29.29,-15.86,90,10.7,4.22,3,1.98,0,4)
flush("yifu_library")
base=(-1421.6,971.9,radians(147.4))
entry(0,-19.095,0,18.2,4.81,5,3.22,-4.61,8)
flush("lakeside")
base=(-1161.8,874.7,radians(145.6))
band=paint('7b3925',.44,.26)
entry(0,-26.,0,12.95,9.01,25,2.67,0,6,'tower')
flush("tang")
