"""Rebuild the campus roads in the in-memory scene, in layout metres.
Street nodes use the transformed JLU map grid. See references/routes.md.
"""
import json
from math import atan2, cos, sin, ceil
from pathlib import Path
import bmesh
import court_layout
import yifu25
import roads26
import bpy
import numpy as np
from core import Batch, asphalt, assets, line, mat, paving, plinth, sidewalk, silver, steel, yellow
from align_qing import wood_surface, beam


def strip_mesh(ob, drop):
    bm=bmesh.new()
    bm.from_mesh(ob.data)
    remove=[f for f in bm.faces if drop(f,ob.data.materials[f.material_index].name)]
    assert remove,ob.name
    bmesh.ops.delete(bm,geom=remove,context='FACES')
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()


def length(p):
    return float(np.linalg.norm(p))


def curve(points,radius=19.,step=6.,junctions=None):
    """Quadratic corner fillets, then sample at a bounded interval for the grade."""
    p=np.asarray(points,dtype=float)
    result=[p[0]]
    for a,b,c in zip(p,p[1:],p[2:]):
        d=min(radius,.44*length(b-a),.44*length(c-b))
        if junctions is not None and np.min(np.linalg.norm(junctions-b,axis=1))<7.:d=min(5.,d)
        l=b+(a-b)*d/length(a-b)
        r=b+(c-b)*d/length(c-b)
        n=max(3,ceil(2*d/min(step,3.4)))
        for t in np.linspace(0,1,n+1):
            result.append((1-t)**2*l+2*t*(1-t)*b+t*t*r)
    result.append(p[-1])
    pts=[]
    for a,b in zip(result,result[1:]):
        n=max(1,ceil(length(a-b)/step))
        pts.extend(a+(b-a)*j/n for j in range(n))
    return np.array(pts+[p[-1]])


def frame(p):
    d=np.diff(p,axis=0)
    lengths=np.linalg.norm(d,axis=1)
    assert lengths.min()>.01
    d/=lengths[:,None]
    n=np.column_stack((-d[:,1],d[:,0]))
    sides=(n[1:]+n[:-1])/np.maximum(.48,1+(n[1:]*n[:-1]).sum(axis=1)[:,None])
    return np.vstack([n[0],sides,n[-1]]),np.r_[0.,lengths.cumsum()]


def quad(b,u,v,c,d,h,m):
    b.face([(*p,h) for p in (u,v,c,d)],m)


def ribbon(b,p,n,lo,hi,h,m,mask=None):
    left=p+n*lo
    right=p+n*hi
    for j in range(len(p)-1):
        if mask is None or mask[j]:
            quad(b,left[j],left[j+1],right[j+1],right[j],h,m)


def imported_lanes(ob,shorten):
    # Recover centre lines from the original lane strips in drawing order.
    routes=[]
    for f in ob.data.polygons:
        if not ob.data.materials[f.material_index].name.startswith('柏油'):continue
        p=np.array([ob.data.vertices[i].co[:2] for i in f.vertices])
        a,c=(p[0]+p[3])*.5,(p[1]+p[2])*.5
        width=round(length(p[3]-p[0]),2)
        e=(c-a)/length(c-a)*shorten(width)*.5
        a+=e;c-=e
        if routes and routes[-1][0]==width and length(routes[-1][1][-1]-a)<.05:
            routes[-1][1].append(c)
        else:
            routes.append((width,[a,c]))
    return routes


def network():
    lines=json.loads((Path(assets)/'layout.json').read_text(encoding='utf8'))['lines']
    ob=bpy.data.objects['校园路网 · 透水路面与标线']
    # Keep the two off-campus streets and the forecourt. Regenerate the
    # on-campus paths, road paint and lights only.
    def old(f,m):
        z=f.calc_center_median().z
        if m.startswith('火烧花岗岩'):
            return -.0186<z<.008
        if m.startswith('柏油'):return z>.0092
        if m.startswith(('交通黄','道路标线')):
            p=f.calc_center_median()
            return p.y>-24 and p.x<374-.146*p.y
        return m.startswith(('红陶步道','铸铁'))
    strip_mesh(ob,old)
    # Qinghu Road is one S bend, not two roads running beside each other.
    lines.update({
        '鼎新前一路':[(164,440),(-142.8,438.6)],
        '鼎新前二路':[(269.,523.4),(160,520.1),(15,518),(-145.3,513.8),(-256.,518.)],
        '鼎新前三路':[(165,562.3),(15.,558),(-143.,559),(-183.,559.8),(-203,563),(-224,568.5),(-244.,581),(-265.4,594.3)],
        '湖畔西路':[(160.,520.1),(155,564),(144.,667),(135.6,777.5),(131.2,793.9)],
        '湖畔东路':[(15.,518.),(15.,558.),(17.,628.),(16.,652.),(11.,664.),(1.,671.),(-12.,678.),
                    (-18.,685.),(-21.6,699.),(-18.4,783.),(-14.,796.),(-.3,809.5)],
        '体育场北侧':[(-265.4,594.3),(-427.3,623.5),(-483.,632.),(-534.,642.)],
        '体育场西侧':[(-112,1132),(-126,1041),(-159,937),(-199,827),(-221,730),(-242,661),(-247,583),(-256,518)],
        '体育场东侧':[(-378,875),(-387,783),(-427.3,623.5)],
        '体育馆南路':[(131.2,793.9),(50.,801.),(10.,813.),(-.3,809.5),(-18.,801.),(-118,811),
                      (-201,824.8),(-385,844)],
        '清湖路':[(211.2,995.2),(128.,1001.2),(72.,919.),(1.,817.5),(-.3,809.5)],
        '东支路':[(-175.9,-29.4),(-172.1,206.),(-182.2,511.7),(-183,559.8)],
        # Map tiles 44_156 and 45_156: the dining annex closes the direct
        # north-south line. Turn west into the parking court instead.
        '东侧公寓路':[(-291.,-31.),(-293.2,170.),(-293.5,184.),(-172.45,184.)],
        '基础园林间小径':[(-263.,248.),(-274.,246.),(-285.,238.),(-288.5,232.),(-302.6,228.)],
        '基础园庭园小径':[(-263.,262.),(-275.,262.),(-288.,258.),(-302.,259.)],
        '鼎新广场西小径':[(67.4,320.),(53.,339.),(51.,351.),(43.,364.),(27.,382.),(25.7,404.8),(38.4,439.7)],
        '鼎新广场东小径':[(-38.4,321.),(-46.,348.),(-64.3,366.),(-79.,378.),(-82.5,390.),(-103.,406.),(-119.,416.),(-127.6,438.6)],
        '鼎新广场横向小径':[(70.25,415.8),(61.,414.),(53.,412.),(48.,413.),(24.2,401.4),(12.,397.4),(-19.8,396.5),(-49.,390.),(-75.5,378.7),(-87.,368.),(-123.8,337.6)],
        '鼎新广场柳荫小径':[(-82.,385.),(-87.,385.5)],
        '鼎新广场南小径':[(48.,413.),(59.,422.),(73.,439.6)],
        '鼎新广场斜小径':[(-14.,396.),(-28.,407.),(-49.,419.),(-57.,439.1)],
        '清湖小径':[(141.,624.),(117.,629.),(101.,633.),(95.,642.)],
    })
    widths={'西环路':8.5,'鼎新西路':10.5,'鼎新东路':10.4,'鼎新南路':9.2,'鼎新前一路':5.2,
            '鼎新前二路':7.7,'鼎新前三路':10.3,'湖畔西路':6.5,'湖畔东路':7.6,'体育馆南路':8.4,
            '敬信北侧':6.1,'清湖路':9.6,'体育场西侧':8.6,'体育场东侧':6.7,'体育场北侧':10.3,
            '体育场南路':7.2,'东支路':5.8,'东侧公寓路':6.1}
    roads=[(name,w,lines[name]) for name,w in widths.items()]
    # Mid-campus service roads and the Nanyuan lanes have their own widths.
    mid=bpy.data.objects['中区 · 车行道、人行道及校门']
    for i,(w,path) in enumerate(imported_lanes(mid,lambda w:1.)):
        if i==3:
            # Mingzhi Road ties into the north side of the track at this point.
            path=[[-534.,642.],[-606.,662.]]+path[3:]
        elif i==14:
            # Pass inside the gate, leaving its portals unobstructed.
            path=path[:2]+[(-777,1252),(-817,1249),(-854,1264)]+path[3:]
        elif i==15:
            path=[(-813,1287),(-813,1270),(-817,1249)]+path[1:]
        elif i==20:
            # The old service lane cut through the rebuilt round arena.
            path=[(-521.,899.5),(-520.,914.),(-518.,958.),(-509.,1007.),(-493.,1036.)]
        roads.append(('中区'+str(i),w,path))
    strip_mesh(mid,lambda f,m:m.startswith(('柏油','红陶步道','交通黄','道路标线')) or
               (m.startswith(('铸铁','拉丝铝')) and (f.calc_center_median().y<1245 or f.calc_center_median().z>2.50 or not (-856.<f.calc_center_median().x<-770.))))
    south=bpy.data.objects['南苑 · 楼间街巷与中央花径']
    for i,(w,path) in enumerate(imported_lanes(south,lambda w:w*.1)):
        if i==1:
            path[1]=[35.,1117.5]
            path[-1]=[-112.,1131.]
        elif i==6:
            path[0]=[-112.,1131.]
        elif i==8:
            path=[(-112,1131),(-100,1130),(-94,1156),(-80,1209),(-72,1255)]
        roads.append(('南苑'+str(i),w,path))
    # Keep the existing segment order, since road height offsets depend on it.
    # The southern lane turns around the garden before meeting the north court.
    roads.extend([
        ('北苑南段',6.1,[(-299.,445.),(-295.3,307.),(-295.,286.),(-263.,286.),(-263.,184.)]),
        ('基础园南侧',6.1,[(-295.,286.),(-396.,286.),(-398.,225.),(-379.,225.)]),
        ('北苑停车北侧',5.9,[(-263.,206.),(-172.1,206.)]),
        ('北苑停车南侧',5.9,[(-263.,234.),(-173.,234.)]),
    ])
    # Its decorative walkway begins at a separate height and is retained.
    strip_mesh(south,lambda f,m:m.startswith(('柏油','道路标线','灰石压顶','琥珀门灯')) or
               (m.startswith(('火烧花岗岩','铸铁')) and abs(f.calc_center_median().z-.028)>.0001
                and abs(f.calc_center_median().z-.03)>.0001))
    b=Batch('校园路网 · 树阵慢行道')
    for name,pts in lines.items():
        if '小径' in name:
            p=curve(pts,13.,2.5)
            n,_=frame(p)
            w=.85 if name.startswith('鼎新广场') else (1.08 if name=='清湖小径' else 1.29)
            ribbon(b,p,n,-w-.12,w+.12,.061,paving)
            ribbon(b,p,n,-w,w,.065,sidewalk)
    b.finish()
    # Replace the old east loop including its buried, full-width walk.
    # The boulevard outside the gates and the gate platform stay intact.
    strip_mesh(bpy.data.objects['前进大街 · 东门环路'],
               lambda f,m: m.startswith(('柏油','火烧花岗岩','红陶步道','交通黄','道路标线'))
               and .0098<f.calc_center_median().z<.047)
    strip_mesh(bpy.data.objects['西北门 · 硅谷大街'],lambda f,m:
               (m.startswith('柏油') and .039<f.calc_center_median().z<.042)
               or (m.startswith(('道路标线','交通黄')) and abs(f.calc_center_median().x)>25 and f.calc_center_median().y<9))
    # The old cross streets had a lamp placed on both axes of the ring
    # road. Move the entire lamp, head and pedestal onto the outer verge.
    def relocate(name,points,radius):
        ob=bpy.data.objects[name]
        mesh=ob.data
        xyz=np.empty((len(mesh.vertices),3),'f')
        mesh.vertices.foreach_get('co',xyz.ravel())
        for x,y,dx,dy in points:
            at=np.sum((xyz[:,:2]-[x,y])**2,axis=1)<radius**2
            xyz[at,:2]+=[dx,dy]
        mesh.vertices.foreach_set('co',xyz.ravel())
        mesh.update()
    relocate('西北门 · 硅谷大街',[(x,12.,0.,8.) for x in [-25.,25.]],1.07)
    from east import world,A
    relocate('前进大街 · 东门环路',[(*world(181,s*60.3)[:2],7*cos(A),7*sin(A)) for s in [-1,1]],.86)
    from streets17 import amend
    from streets24 import correct
    import garden25, beiyuan25
    for update in (amend,correct,yifu25.amend,garden25.amend,beiyuan25.amend,roads26.amend):
        roads=update(roads)
    return roads

def streets(routes,root):
    from align_dorm18 import on_approach
    edges=[]
    layers=[]
    crossings=[]
    b=Batch('校园路网 · 变宽沥青路与退让路口')
    curves=[]
    starts=[];ends=[];owner=[];radii=[]
    junctions=np.array([q for _,_,pts in routes for q in (pts[0],pts[-1])])
    for i,(name,w,pts) in enumerate(routes):
        p=curve(pts,23. if w>=8 else 13.,4.2,junctions)
        n,d=frame(p)
        curves.append((p,n,d))
        starts.extend(p[:-1]);ends.extend(p[1:])
        owner.extend([i]*(len(p)-1));radii.extend([w/2]*(len(p)-1))
    owner=np.array(owner);radii=np.array(radii)
    starts=np.array(starts);extent=np.array(ends)-starts
    inv=1/(extent**2).sum(axis=1)
    walk_widths=[1.87 if w>=7.4 else 1.34 for name,w,pts in routes]
    turns=roads26.elbow(routes,curves,walk_widths)
    for i,((name,w,_),(p,n,d)) in enumerate(zip(routes,curves)):
        z=.039+i*.00046 if i<52 else .042+(i-52)*.00039
        if name=='文苑路':z=.0472  # level crossing on Mingzhi Road
        r=w/2
        sidewalk_width=walk_widths[i]
        if name=='体育场北侧':
            np.column_stack((p,n)).astype('<f4').tofile(root/'qa'/'mingzhi.xy')
        def cap(width):
            if i not in turns:return p
            index,road_corner,walk_corner=turns[i]
            adjusted=p.copy()
            adjusted[index]=(road_corner if width==r else walk_corner)+n[index]*width
            return adjusted
        def contour(width):
            path=cap(width)
            return np.concatenate([path-n*width,(path+n*width)[::-1]]).round(5).tolist()
        layers.append([name,z,contour(r),contour(r+sidewalk_width),w>=7.4])

        ribbon(b,cap(r),n,-r,r,z,asphalt)
        # Remove markings and curbs inside crossing lanes, including T junctions.
        candidates=np.flatnonzero((owner!=i)&((starts>p.min(0)-22)&(starts<p.max(0)+22)).all(1))
        mid=(p[:-1]+p[1:])*.5
        if len(candidates):
            a=mid[:,None,:]-starts[candidates]
            v=extent[candidates]
            distance=(a*v).sum(axis=2)*inv[candidates]
            gap=np.linalg.norm(a-v*distance.clip(0,1)[:,:,None],axis=2)-radii[candidates]
            free=gap.min(axis=1)
        else:free=np.full(len(mid),80.)
        open_lane=free>2.35
        for sign in (-1,1):
            edge=(p+n*(sign*r))*[1,-1]
            pieces=np.column_stack((edge[:-1],edge[1:],-sign*(n[1:]+n[:-1])*.5*[1,-1],
                                    np.full(len(free),z),np.full(len(free),w)))
            edges.append(pieces[open_lane])
            if w>=6.2 and name!=roads26.COURT_ROAD:
                k=sign*(r-.225)
                ribbon(b,p,n,k-.055,k+.055,z+.01,line,open_lane)
        def pose(u):
            j=min(len(p)-2,max(0,np.searchsorted(d,u)-1))
            t=p[j+1]-p[j]
            a=atan2(t[1],t[0])
            pt=p[j]+t*(u-d[j])/(d[j+1]-d[j])
            b.at(*pt,0.,a)
            return j
        if name==roads26.LAKE_STUB:
            # The narrow approach crosses the foot traffic along Mingzhi.
            pose(d[-1]-8.)
            crossings.append([b.tr(0,-r-2)[:2],b.tr(0,r+2)[:2]])
            for k in range(8):
                b.flat(0,(k-3.5)*.75,z+.016,2.93,.397,line)
        if w>=7.25 or name==roads26.COURT_ROAD:
            for u in np.arange(4.5,d[-1]-3.,7.6):
                j=pose(u)
                if free[j]>5.:b.flat(0,0,z+.012,3.61,.125,yellow)
        if (w>=7 or name==roads26.COURT_ROAD) and d[-1]>50:
            for j in range(1,len(free)):
                if not free[j-1]<=4.<free[j]:continue
                if d[j]<5. or d[j]>d[-1]-5.:continue
                pose(d[j])
                crossings.append([b.tr(0,-r-2)[:2],b.tr(0,r+2)[:2]])
                count=int((w-.87)/.75)
                for k in range(count):
                    b.flat(0,(k-(count-1)*.5)*.75,z+.016,2.93,.397,line)
        for u in np.arange(16.,d[-1]-5.,32.):
            if free[pose(u)]<6.8:continue
            # The gate drive flares into the library junction. No pole or
            # separate foundation on this short approach between crossings.
            if name==yifu25.DRIVE and d[-1]-u<36.:continue
            if name==roads26.COURT_ROAD and abs(roads26.local(b.origin)[0])<15.:continue
            h=7.54 if w>=7 else 5.78
            s=r+.245
            # Slide the complete light along its original kerb. Never put
            # the mast or its shadow directly in front of a residence door.
            if on_approach(*b.tr(0,s)[:2]):
                for shifted in (u+6.8,u-6.8):
                    if shifted<5. or shifted>d[-1]-5.:continue
                    if free[pose(shifted)]>=6.8 and not on_approach(*b.tr(0,s)[:2]):break
                else:continue
            b.tube((0,s,0),(0,s,h),.083,steel,6,.046)
            b.tube((0,s,h),(0,s-1.31,h+.4),.043,steel,5)
            b.box(0,s-1.46,h+.39,.31,.93,.11,silver)
            b.box(0,s-1.46,h+.327,.25,.81,.034,bulb)
        b.at()
    crossings.append([(101.5,790.),(102.45,803.)])
    (root/'qa'/'ribbons17.json').write_text(json.dumps([layers,crossings],ensure_ascii=False))
    (root/'qa'/'routes17.json').write_text(json.dumps(routes,default=lambda a:a.tolist(),ensure_ascii=False))
    np.save(root/'qa'/'edges.npy',np.concatenate(edges))
    print("Updated roads",len(curves),"length",int(sum(c[2][-1] for c in curves)))
    b.finish()


def courts():
    ob=bpy.data.objects['足球训练场 · 蓝红篮球场']
    strip_mesh(ob,lambda f,m:m.startswith('铸铁') and
               min(abs(abs(f.calc_center_median().x+116)-115),abs(abs(f.calc_center_median().y-620)-40),
                   abs(abs(f.calc_center_median().x+116)-72),abs(abs(f.calc_center_median().y-730)-51))<.08)
    court_layout.refit(ob.data)
    # Continuous aprons close the seams between individual court surfaces.
    apron=Batch('运动场 · 明志路北侧球场缓冲带')
    base=mat('运动场 · 靛蓝弹性边带','335c87',.84)
    for x,y,w,d,a in (court_layout.BASKETBALL,court_layout.SMALL):
        apron.at(x,y,0.,a)
        apron.flat(0,0,.058,2*w,2*d,base)
    apron.finish()
    fence=Batch('运动场 · 包塑网、钢柱和斜撑')
    grille=mat('球场 · 包塑菱网','247264',.41,.51)
    green=mat('球场 · 墨绿烤漆','255b51',.42,.38)
    rails=mat('球场 · 钢网横档','43796a',.46,.43)
    def span(a,c,h,openings):
        tangent=c-a
        width=length(tangent)
        tangent/=width
        cuts=[0.]
        for x in openings:cuts.extend([width*.5+x-1.66,width*.5+x+1.66])
        cuts.append(width)
        for l,r in zip(cuts[::2],cuts[1::2]):
            count=max(1,ceil((r-l)/3.71))
            posts=np.linspace(l,r,count+1)
            for j,t in enumerate(posts):
                u=a+tangent*t
                if t<width-.01:
                    fence.tube((*u,.038),(*u,h+.035),.062,green,7)
                    fence.tube((*u,h+.02),(*u,h+.084),.071,rails,7,.055)
                    fence.box(*u,.169,.198,.196,.285,plinth)
                if not j:continue
                v=a+tangent*posts[j-1]
                fence.face([(*v,.19),(*u,.19),(*u,h),(*v,h)],grille)
                for z in [.208,h*.505,h]:beam(fence,v,u,z,.042,.055,rails)
                if j==1 or j==count:
                    fence.tube((*v,.33),(*u,h*.48),.027,green,5)
    def surround(x,y,w,d,angle,height,doors,other):
        u=np.array([cos(angle),sin(angle)])
        v=np.array([-u[1],u[0]])
        base=np.array([x,y])
        for s in (-1,1):
            a=base+v*s*d
            span(a-u*w,a+u*w,height,doors)
            a=base+u*s*w
            span(a-v*d,a+v*d,height,other)
    surround(-116,620,115,40.4,0.,5.1,[-99.,0.,99.],[0.])
    surround(-116,730,72,51.5,0.,4.26,[-54.,0.,54.],[-17.,17.])
    surround(*court_layout.BASKETBALL,4.02,[-20.,20.],[0.])
    surround(*court_layout.SMALL,3.71,[0.],[0.])
    fence.finish()


def promenade(root):
    # Meandering walks north and south of the football pitches and through
    # the strip of trees west of the basketball courts.
    # Route alongside the mature tree rows at Y=572 and Y=669; the long
    # north and lake edges share vertices through their sweeping corner.
    paths=[
        [(-217,575.3),(-198,576.6),(-181,574.9),(-155,576.5),(-139,575.0),(-119,576.6),
         (-102,575.),(-80,576.9),(-61,575.1),(-34,576.45),(-12,575.),(0,575.5),(5.,579.),
         (5.,593),(2.,613),(5.,638),(4.,658),(-2.,664),(-17.,666),(-24.,672),(-34.,677),
         (-35.,684),(-38.,698),(-35.8,709),(-39.6,719),(-37.2,740),(-40.,758),(-40.6,779.),(-39.6,792.8)],
        [(-34.,677),(-53.,672.5),(-78.,673.8),(-94.,672.),(-115.,673.8),(-128.,672.),
         (-157.,673.6),(-174.,672.1),(-211.,673.1),(-221.,672.3)]
    ]
    track=Batch('球场 · 透水混凝土健走道')
    p=curve([(-31,793),(-55,793),(-96,795),(-127,798),(-168,802),(-189,808)],12,2.2)
    n,_=frame(p)
    ribbon(track,p,n,-1.34,1.34,.121,plinth)
    ribbon(track,p,n,-1.25,1.25,.126,sidewalk)
    for x in [-215,-17,-116]:
        track.flat(x,570.,.134,2.85,20.5,sidewalk)
    for x in [-170,-116,-62]:
        track.flat(x,670.,.136,2.8,19.5,sidewalk)
        track.flat(x,792.,.133,2.8,22.5,sidewalk)
    track.finish()
    from align_qing import deck,honey
    strips=Batch('球场 · 曲线木栈道')
    timbers=Batch('球场 · 木栈道栏杆与桩基')
    anchors=[];uv=[]
    for index,route in enumerate(paths):
        q=curve(route,8.,1.24)
        _,s=frame(q)
        ticks=np.linspace(0,s[-1],round(s[-1]/.98)+1)
        p=np.column_stack([np.interp(ticks,s,v) for v in q.T])
        anchors.extend(p)
        n,d=frame(p)
        lower=p-n*1.08;upper=p+n*1.08
        gaps=np.array([[-215.,575],[-17.,575],[-116.,576],[-170.,673],[-116.,673],[-62.,673],[-34.,677],
                       [-37.,713],[-39.,747],[4.,620]])
        for j in range(len(p)-1):
            quad(strips,lower[j],lower[j+1],upper[j+1],upper[j],.212+index*.003,deck)
            uv.append([(0,j*6),(0,j*6+6),(2.16,j*6+6),(2.16,j*6)])
            for side in (-1,1):
                beam(timbers,p[j]+n[j]*side,p[j+1]+n[j+1]*side,.136,.146,.147,honey)
                if j%2 or j+2>=len(p):continue
                x=p[j]+n[j]*.966*side
                y=p[j+2]+n[j+2]*.966*side
                if np.linalg.norm(gaps-(x+y)*.5,axis=1).min()<2.5:continue
                timbers.box(*x,.297,.118,.118,.417,honey)
                timbers.box(*x,.496,.132,.132,.036,honey)
                beam(timbers,x,y,.348,.078,.086,honey)
    wood_surface(strips,uv)
    timbers.finish()
    np.array(anchors,'<f').tofile(root/'qa'/'sportwalk.xy')
    print('Sports walks',len(anchors))


def apply(root):
    global bulb
    bulb=mat('路灯 · 乳白玻璃','efe1cb')
    roads=network()
    streets(roads,root)
    roads26.finish()
    from align_beiyuan import landscape
    landscape()
    courts()
    promenade(root)
    bpy.context.view_layer.update()
