"""Original student, model units in metres. Run from this folder with Numpy installed.
The model is sculpted from weighted cross sections. Local +Y up, -Z forward.
Use compile.gd inside temporary project to convert the raw arrays to an ArrayMesh."""
import numpy as np, math, random, struct
from math import sin,cos,pi,sqrt,radians
from functools import lru_cache
rng=random.Random(821)
U=rng.uniform; C=rng.choice
V=lambda *p:np.array(p,float)
T=2*pi
np.seterr(all='raise')
def unit(p):
    return p/max(np.linalg.norm(p),1e-12)
def rx(a):return np.array(((1,0,0),(0,cos(a),-sin(a)),(0,sin(a),cos(a))))
def ry(a):return np.array(((cos(a),0,sin(a)),(0,1,0),(-sin(a),0,cos(a))))
def rz(a):return np.array(((cos(a),-sin(a),0),(sin(a),cos(a),0),(0,0,1)))
bones=[]
def bone(k,xyz):
    bones.append((k,np.array(xyz,float)))
def use(k,kind=0,blend=None):
    global boneid,mode,weights
    boneid=[b[0] for b in bones].index(k)
    mode=kind;weights=blend
def bind(k,fn):
    return [b[0] for b in bones].index(k),fn
@lru_cache(maxsize=None)
def col(c):
    return np.array([(int(c[j:j+2],16)/255.)**2.2 for j in [0,2,4]],float)
def power(f,e):return math.copysign(abs(f)**e,f)
arr=[];tris=[];count=0
def mesh(v,f,c,kind=None):
    global count
    if kind is None:kind=mode
    p=np.asarray(v,float)
    n=len(v);fs=[]
    for t in f:
        if len(t)==3:fs.append(t);continue
        for j in range(1,len(t)-1):fs.append((t[0],t[j],t[j+1]))
    fs=np.array(fs,dtype=np.int32)
    dn=np.cross(p[fs[:,1]]-p[fs[:,0]],p[fs[:,2]]-p[fs[:,0]])
    N=np.zeros_like(p)
    for k in range(3):np.add.at(N,fs[:,k],dn)
    N=N/np.maximum(.000000001,np.linalg.norm(N,axis=1))[:,None]
    color=np.empty((n,3),float)
    if isinstance(c,str):color[:]=col(c)
    elif callable(c):color[:]=[c(*q) for q in p]
    else:color[:]=c
    data=np.zeros((n,12),dtype='<f4')
    data[:,:3]=p;data[:,3:6]=N;data[:,6:9]=np.clip(color,0,1)
    data[:,9]=kind;data[:,10]=boneid
    if weights:
        data[:,11]=[np.clip(weights[1](*q),0,1) for q in p]
        data[:,10]+=weights[0]*64
    arr.append(data);tris.append(fs[:,::-1]+count);count+=n
def connect(n,m):
    return [(j*n+k,(j+1)*n+k,(j+1)*n+(k+1)%n,j*n+(k+1)%n) for j in range(m-1) for k in range(n)]
def loft(seq,c,n=24,e=1,deform=None,kind=None,cap=True):
    # y, radius X, radius Z, centre X, centre Z
    v=[]
    for j,s in enumerate(seq):
        y,w,d,*p=s
        x0,z0=(p+[0,0])[:2]
        for i in range(n):
            a=T*i/n; x=x0+w*power(cos(a),e);z=z0+d*power(sin(a),e)
            v.append(deform(x,y,z,a,j) if deform else (x,y,z))
    f=connect(n,len(seq))
    if cap:f.extend((tuple(range(n)),tuple(range(len(v)-1,len(v)-n-1,-1))))
    mesh(v,f,c,kind)
def egg(p,w,c,rot=None,n=16,m=8,e=1,h=1,kind=None):
    v=[];p=np.array(p)
    for j in range(m+1):
        a=(j/m-.5)*(pi-.015)
        for k in range(n):
            b=T*k/n
            x=V(w[0]*power(cos(a),h)*power(cos(b),e),w[1]*power(sin(a),h),w[2]*power(cos(a),h)*power(sin(b),e))
            v.append(p+x if rot is None else p+rot@x)
    f=connect(n,m+1);f.extend((tuple(range(n)),tuple(range(len(v)-1,len(v)-n-1,-1))))
    mesh(v,f,c,kind)
def cub(p,w,c,r=None,kind=None,n=16,e=.24):
    egg(p,V(*w)/2,c,r,n,8,e,e,kind)
def rope(P,r,c,n=7,kind=None):
    P=np.array(P,float);v=[]
    for j,p in enumerate(P):
        axis=unit(P[min(j+1,len(P)-1)]-P[max(j-1,0)])
        if j==0:u=unit(np.cross(axis,V(0,0,1) if abs(axis[2])<.93 else V(1,0,0)))
        else:u=unit(u-np.dot(axis,u)*axis)
        b=np.cross(u,axis)
        for k in range(n):
            R=r[j] if type(r) in (list,tuple) else r
            v.append(p+(cos(T*k/n)*u+sin(T*k/n)*b)*R)
    f=connect(n,len(P));f.extend((tuple(range(n)),tuple(range(len(v)-1,len(v)-n-1,-1))))
    mesh(v,f,c,kind)
def ring(p,wh,r,c,n=32,kind=None):
    rope([(p[0]+wh[0]*cos(i*T/n),p[1],p[2]+wh[1]*sin(i*T/n)) for i in range(n+1)],r,c,6,kind)
def ribbon(P,w,d,c):
    P=np.array(P,float);v=[]
    for j,p in enumerate(P):
        a=unit(P[min(j+1,len(P)-1)]-P[max(j-1,0)])
        b=unit(np.cross(V(1,0,0),a));x=unit(np.cross(a,b))
        for i in range(12):
            t=i*T/12
            v.append(p+w*.5*power(cos(t),.45)*x+d*.5*power(sin(t),.5)*b)
    mesh(v,connect(12,len(P)),c)
skin='c58b6a';tan='ae6248';light='d89d78';hair='241b1a'
tee='d4cdbb';hems='bfb6a3';indigo='334361';denim='303f57';blue='4c5b72'
white='d7d4c8';carbon='20262a';gray='667071';rubber='d5c6aa';ink='132839';leather='8b4a29';badge='e0a450';zipper='a89a7e';tab='b36536'
# Surface kinds: 0 cotton, 1 skin, 2 leather, 3 metallic, 4 plastic, 5 screen.
bone('pelvis',(0,.94,0));bone('chest',(0,.99,0));bone('head',(0,1.5,-.023))
for s in [-1,1]:
    for k,p in [('thigh',(.093,.94,0)),('shin',(.093,.498,0)),('shoe',(.093,.083,0)),('upper',(.195,1.433,0)),('lower',(.195,1.14,0)),('hand',(.195,.879,0)),('grip',(.195,.803,0))]:
        bone(k+str(s),(p[0]*s,p[1],p[2]))
bone('phone',(.18,1.29,-.45))
for s in [-1,1]:bone('curl'+str(s),(.195*s,.796,0))
bone('bag',(0,1.395,.11))
def face():
    use('chest',1,bind('head',lambda x,y,z:(y-1.5)/.068))
    loft([(1.415,.075,.068,0,.004),(1.454,.061,.055,0,.001),(1.492,.057,.054,0,-.009),(1.555,.05,.045,0,-.02),(1.598,.043,.049,0,-.023)],skin)
    use('head',1)
    def sculpt(x,y,z,a,j):
        front=max(0,-sin(a))
        cheek=math.exp(-((abs(x)-.043)/.025)**2-((y-1.62)/.025)**2)
        brow=math.exp(-((abs(x)-.028)/.022)**2-((y-1.657)/.013)**2)
        jaw=math.exp(-((y-1.574)/.025)**2)
        bridge=math.exp(-(x/.011)**2-((y-1.624)/.027)**2)
        chin=math.exp(-(x/.028)**2-((y-1.556)/.013)**2)
        z-=front*(.004*cheek+.0035*brow+.0037*chin+.0078*bridge)
        y+=.026*jaw*(1-front)**1.4+.0007*sin(x*60.)
        return x,y,z
    def makeup(x,y,z):
        blush=math.exp(-((abs(x)-.04)/.026)**2-((y-1.613)/.022)**2)*max(0,-z*9)
        chin=math.exp(-((y-1.556)/.018)**2)
        return col('cf9373')*(1-.12*chin)*V(1+.104*blush,1-.097*blush,1-.077*blush+.082*chin)
    loft([(1.539,.014,.017,0,-.077),(1.542,.023,.026,0,-.075),(1.548,.036,.043,0,-.064),(1.556,.045,.053,0,-.056),(1.565,.053,.063,0,-.047),(1.577,.061,.076,0,-.037),(1.588,.064,.084,0,-.031),(1.608,.069,.094,0,-.019),(1.622,.073,.095,0,-.018),(1.638,.075,.096,0,-.016),(1.65,.074,.097,0,-.016),(1.668,.077,.099,0,-.015),(1.715,.077,.091,0,-.01),(1.766,.047,.057,0,-.01)],makeup,40,.92,sculpt)
    loft([(1.603,.004,.007,0,-.116),(1.609,.0135,.010,0,-.12),(1.616,.0115,.012,0,-.124),(1.625,.0085,.01,0,-.122),(1.659,.006,.006,0,-.112)],skin,16)
    for s in [-1,1]:
        egg((s*.009,1.607,-.125),(.004,.002,.0035),'714937',n=10,m=4)
        egg((s*.077,1.623,-.004),(.014,.031,.016),skin,rx(.22))
        egg((s*.085,1.626,-.005),(.006,.019,.010),'a65a44',rx(.22))
        egg((s*.084,1.613,-.008),(.006,.013,.009),skin)
        rope([(s*.011,1.585,-.1163),(s*.017,1.586,-.1158),(s*.023,1.588,-.112)],.0012,'905c49',6)
        rope([(s*.002,1.588,-.116),(s*.011,1.591,-.1171),(s*.021,1.588,-.112)],.0023,'b8755a',7)
        egg((s*.032,1.647,-.113),(.015,.004,.005),'ac9782',ry(-s*.22))
        egg((s*.032,1.648,-.116),(.004,.004,.004),hair)
        rope([(s*.012,1.662,-.117),(s*.027,1.665,-.116),(s*.044,1.665,-.109),(s*.055,1.66,-.101)],[.001,.0035,.003,.0006],hair)
        # Rounded acetate frames, tinted lenses and brushed temples
        egg((s*.036,1.643,-.117),(.032,.023,.0042),'1d2425',ry(-s*.17),n=24,m=8,e=.77,h=.83,kind=4)
        egg((s*.036,1.643,-.120),(.0286,.0197,.004),'363a3e',ry(-s*.17),n=24,m=8,e=.76,h=.89,kind=7)
        rope([(s*.062,1.652,-.112),(s*.076,1.652,-.098),(s*.08,1.649,.002),(s*.081,1.632,.009)],.0026,carbon,8,4)
        egg((s*.064,1.653,-.116),(.002,.0014,.002),zipper,n=8,m=4,kind=3)
        rope([(0,1.651,-.124),(s*.011,1.65,-.122)],.0025,carbon,8,4)
    rope([(-.019,1.588,-.114),(-.008,1.585,-.118),(0,1.585,-.118),(.008,1.585,-.118),(.019,1.588,-.114)],.00165,'864f45')
    egg((0,1.581,-.1155),(.013,.003,.003),'c37e68')
    # Hair with cut layers and sculpted locks.
    use('head',6)
    egg((0,1.674,.023),(.081,.095,.069),hair,rx(.1),n=28,m=12)
    for s in [-1,1]:egg((s*.072,1.67,-.027),(.011,.042,.033),hair,rx(-.39))
    for i in range(89):
        a=U(-.36,pi+.36);x=cos(a);z=sin(a);h=U(-.015,.011)
        y=1.644-.067*sin(a)
        rope([(.067*x,1.72,.069*z),(.079*x,1.666+h,.082*z),(.076*x+U(-.007,.007),y+.041+h,.084*z),(.069*x+U(-.011,.011),y+h,.074*z)],[.013,.013,.009,.0007],C(['231c19','201b19','2d211d','211a19','332420']),6)
    use('head',0)
    cap='243142';stitch='354357'
    loft([(1.671,.089,.102,0,-.012),(1.676,.093,.109,0,-.013),(1.691,.094,.112,0,-.014),(1.722,.093,.108,0,-.017),(1.753,.082,.098,0,-.015),(1.778,.064,.073,0,-.014),(1.791,.037,.041,0,-.014),(1.794,.004,.004,0,-.014)],cap,40,.91,lambda x,y,z,a,j:(x,y+(j<4)*max(0,sin(a))*.006,z))
    for i in range(6):
        a=(i+.5)*T/6
        rope([(power(cos(a),.91)*w,y,power(sin(a),.91)*d+z) for y,w,d,z in [(1.678+.006*max(0,sin(a)),.093,.110,-.013),(1.691,.095,.113,-.014),(1.722,.094,.109,-.017),(1.753,.083,.099,-.015),(1.778,.065,.074,-.014),(1.791,.037,.041,-.014),(1.795,.001,.001,-.014)]],.00087,stitch,5)
    egg((0,1.795,-.013),(.009,.004,.009),stitch)
    egg((0,1.68,-.119),(.084,.005,.074),cap,rx(-.114),n=30,m=8,e=.68,h=.6)
    egg((0,1.698,.092),(.042,.022,.011),hair)
    cub((0,1.686,.106),(.067,.013,.005),leather,kind=2)
    cub((-.019,1.686,.109),(.014,.015,.003),zipper,kind=3)
    # Embroidered varsity J on front
    rope([(.014,1.736,-.12),(-.01,1.736,-.12),(-.01,1.707,-.127),(-.005,1.701,-.127),(.008,1.701,-.127),(.014,1.71,-.127)],.0033,white)
    for s in [-1,1]:
        egg((.052*s,1.748,.07),(.004,.0035,.003),carbon,n=10,m=4)
def pants():
    use('pelvis')
    # pelvis, trouser waistband
    loft([(.823,.046,.041,0,-.003),(.837,.094,.075,0,.002),(.872,.144,.093,0,.008),(.914,.159,.106,0,.006),(.962,.145,.098,0,.002),(.977,.120,.082)],lambda x,y,z:col(denim)*(.70+abs(x)*1.4+(y-.82)),n=32,e=.95)
    rope([(.005,.84,-.084),(.004,.867,-.087),(.003,.914,-.101),(.004,.96,-.096)],.0023,indigo)
    rope([(.004,.857,-.086),(-.014,.87,-.087),(-.019,.906,-.10),(-.02,.95,-.097)],.00145,blue)
    rope([(0,.845,.083),(0,.87,.102),(0,.91,.114),(0,.941,.114)],.0023,indigo)

    for s in [-1,1]:
        q=str(s);x0=s*.093
        use('thigh'+q,blend=bind('shin'+q,lambda x,y,z:(.595-y)/.181))
        def crease(x,y,z,a,j):
            t=sin(5*a+1.77*j)+.68*sin(8*a+.34*j)
            c=(.0035 if 4<j<11 else .002)*t+.0043*cos(96*y+2*a+2.2*sin(4*a))*math.exp(-((y-.47)/.106)**2)
            return (x+c*cos(a),y+.007*sin(a*2+j*.88)+.007*cos(a*3+j*.31),z+c*sin(a))
        seq=[(.156,.055,.061,0,.003),(.172,.056,.061,0,.003),(.184,.055,.06,0,.001),(.207,.058,.067,0,.005),(.22,.054,.064,0,.004),(.262,.056,.065,0,.004),(.323,.062,.068,.004,.008),(.371,.064,.07,.006,.006),(.411,.06,.072,.004,.005),(.44,.064,.071,.003,.002),(.455,.067,.076,.002,0),(.471,.062,.07,0,0),(.488,.067,.076,0,0),(.509,.066,.075,0,0),(.542,.061,.074,0,-.002),(.574,.064,.079,0,-.002),(.596,.067,.081,-.001,-.002),(.657,.068,.089,-.003,0),(.717,.073,.097,-.006,.001),(.773,.077,.101,-.009,.007),(.83,.086,.106,-.013,.01),(.902,.085,.103,-.011,.009),(.936,.074,.089,-.011,.002),(.969,.041,.064,-.015,0)]
        tr=[(y,w,d,x0+s*x,z) for y,w,d,x,z in seq]
        loft(tr,lambda x,y,z:col(denim)*(.93+.18*sin(y*12.2)+.117*cos(17*z)+.149*cos(22*x)),26,.955,crease)
        # contrast side seams
        for a,r,c in [(0.,.0021,'47556b'),(.11,.0014,'3d475b')]:
            a=pi-a if s<0 else a
            rope([crease(x+w*power(cos(a),.955),y,z+d*power(sin(a),.955),a,j) for j,(y,w,d,x,z) in enumerate(tr[:-1])],r,c,5)
        # Posterior patch pockets and topstitching contoured to the fabric
        def pocket(u,y,lift=.0):
            j=next(k for k in range(len(tr)-1) if tr[k][0]<=y<tr[k+1][0])
            w,d,x,z=[np.interp(y,[tr[j][0],tr[j+1][0]],[tr[j][k],tr[j+1][k]]) for k in range(1,5)]
            return (x+s*u,y-.071*u,z+d*max(.1,1-(abs(u)/w)**2.1)**.47+.002+lift)
        dark='233049'
        v=[]
        for j in range(8):
            for i in range(11):
                u=(i-5)*.010
                y=.895-(.093-.024*abs(u/.05))*j/7.
                v.append(pocket(u,y))
        fs=[(i+j*11,i+(j+1)*11,i+1+(j+1)*11,i+1+j*11) for j in range(7) for i in range(10)]
        mesh(v,fs if s>0 else [e[::-1] for e in fs],lambda x,y,z:col('34445c')*(.9+.072*sin(y*32)))
        rope([v[k] for k in [*range(0,78,11),*range(78,88),*range(76,9,-11)]],.0023,dark,6)
        for y,c in [(.895,dark),(.889,'485369'),(.886,'475066')]:
            rope([pocket(u,y,.001) for u in np.linspace(-.05,.05,12)],.0018,c,5)
        for i,c in enumerate(('4f5660','414a58')):
            rope([pocket(u,.855-.008*abs(cos(u*49.))+.005*i,.001) for u in np.linspace(-.047,.047,17)],.0013,c,5)
        for u in [-.047,.047]:egg(pocket(u,.889,.0009),(.0034,.0034,.0034),'79624a',n=8,m=4,kind=3)
        for i in range(2):
            h=.475+.055*i
            rope([(x0+dx*s,h+.016*sin(26*dx+i)+.006*i, .073*sqrt(1-(dx/.066)**2)+.001) for dx in np.linspace(-.055,.055,13)],.0038,indigo,6)
        use('shin'+q)
        loft([(.154,.054,.06,x0,.003),(.158,.059,.065,x0,.003),(.189,.059,.065,x0,.003),(.194,.056,.063,x0,.003)],blue,n=22)
        ring((x0,.191,.003),(.057,.064),.0014,indigo)
        loft([(.045,.033,.035,x0,0),(.125,.042,.043,x0,0),(.188,.044,.048,x0,.003)],white,n=20)
        ring((x0,.147,0),(.042,.045),.003,ink);ring((x0,.137,0),(.042,.045),.002,tab)
        use('shoe'+q,2)
        # Stacked cup sole and perforated athletic upper
        def foot(x,y,z,a,j):
            toe=max(0,-sin(a));heel=max(0,sin(a))
            return (x+s*(.007*toe-.004*heel),(y+.016*toe**10+.004*heel**8 if j<3 else y),z)
        for y,h,c in [(.003,.012,'9b7457'),(.014,.022,'e5ded1')]:
            loft([(y,.05,.133,x0,-.071),(y+h*.18,.053,.137,x0,-.071),(y+h*.86,.053,.137,x0,-.071),(y+h,.051,.135,x0,-.071)],c,24,.686,foot)
        loft([(.033,.051,.135,x0,-.071),(.045,.052,.134,x0,-.071),(.06,.05,.127,x0,-.069),(.073,.048,.113,x0,-.056),(.089,.047,.089,x0,-.032),(.111,.046,.07,x0,-.018),(.117,.041,.065,x0,-.016),(.116,.035,.044,x0,0)],white,n=28,e=.784,deform=foot)
        egg((x0,.072,-.148),(.047,.01,.045),'ede2cb',rx(-.211),n=20)
        cub((x0,.076,.054),(.064,.065,.013),ink,n=14,e=.47)
        cub((x0,.088,.062),(.046,.012,.004),badge,n=10)
        for t in (-1,1):
            rope([(x0+.039*t,.1,.019),(x0+.049*t,.056,-.047),(x0+.051*t,.047,-.134)],[.007,.008,.002],ink,5)
            for j in range(2):
                rope([(x0+.05*t,.045,-.101+.025*j),(x0+.047*t,.083,-.061+.025*j)],[.007,.004],tab if j else ink,5)
        for i in range(6):
            z=-.126+.0127*i;y=.083+.006*i
            rope([(x0-.032,y-.006,z),(x0,y,z+.004),(x0+.032,y-.006,z+.002)],.0026,'e8e4da',6)
        for i in range(5):cub((x0,.012,-.162+i*.019),(.091,.01,.004),rubber,n=8)
def shirt():
    use('chest',blend=bind('pelvis',lambda x,y,z:(1.105-y)/.166))
    q=[(.945,.177,.136,0,.004),(.953,.181,.142,0,.003),(.965,.181,.142,0,.004),(.972,.179,.138,0,.003),(.989,.176,.136,0,.003),(1.018,.173,.129,0,0),(1.041,.17,.125,0,0),(1.067,.166,.119,0,.002),(1.129,.163,.113,0,.002),(1.211,.17,.116,0,.003),(1.273,.179,.119,0,.003),(1.337,.195,.124,0,.004),(1.387,.208,.118,0,.006),(1.425,.223,.099,0,.011),(1.457,.211,.085,0,.011),(1.478,.171,.077,0,.003),(1.502,.074,.068,0,-.009),(1.499,.059,.054,0,-.011)]
    def folds(x,y,z,a,j):
        f=.57+.43*min(1,abs(y-1.234)*4);f*=min(1,(1.519-y)*7)
        diagonal=.0094*sin(y*68+4.6*a+1.5*sin(4*a))*math.exp(-((y-1.055)/.102)**2)
        shoulder=.0061*sin(8.3*a-44*y+.61*sin(7*a))*math.exp(-((y-1.34)/.105)**2)
        c=f*(.0075*sin(11*a+y*5+.97*cos(14*y))+.0043*sin(18*a+y*4.45)+.0052*cos(7*a+y*3.1)+.0029*cos(y*67+a*4)+diagonal+shoulder)
        return (x+c*cos(a),y+f*(.008*cos(4*a+y*3)+.006*sin(7*a+y*4)) + min(0,sin(a))*.024*max(0,1-(1.501-y)/.09),z+c*sin(a))
    loft(q,lambda x,y,z:col(tee)*(.90+.10*min(1,(y-.9)*2)+.05*sin(21*x+5*y)),n=56,e=.91,deform=folds)
    for j in (1,2):
        y,w,d,x,z=q[j];rope([folds(w*power(cos(a),.91),y,d*power(sin(a),.91)+z,a,j) for a in np.linspace(0,T,65)],.0011,hems,4)
    use("chest")
    rope([(.075*cos(a),1.501+min(0,sin(a))*.024,-.009+.067*sin(a)) for a in np.linspace(0,T,41)],.0087,'d2c9b4',7)
    rope([(.065*cos(a),1.501+min(0,sin(a))*.024,-.009+.057*sin(a)) for a in np.linspace(0,T,41)],.004,tee,7)
    # Chest insignia
    egg((-.078,1.348,-.115),(.027,.025,.003),ink,ry(.34),n=18,m=6)
    rope([(-.091,1.341,-.114),(-.079,1.356,-.118),(-.066,1.341,-.123)],.0025,white)
    for s in (-1,1):
        use('upper'+str(s),0,bind('chest',lambda x,y,z: (y-1.306)/.172))
        x0=.195*s
        a=[(1.204,.068,.078,x0+s*.006,.001),(1.213,.071,.079,x0+s*.006,.001),(1.223,.071,.08,x0+.006*s,0),(1.236,.069,.079,x0+.006*s,0),(1.264,.071,.08,x0+.006*s,0),(1.293,.068,.081,x0+.006*s,0),(1.32,.074,.086,x0+.006*s,0),(1.39,.073,.092,x0,.003),(1.421,.071,.088,x0-.003*s,.005),(1.446,.068,.081,x0-.01*s,.006),(1.463,.058,.065,x0-.019*s,.011),(1.478,.029,.036,x0-.034*s,.01)]
        loft(a,tee,30,.97,lambda x,y,z,t,j:(x+.0043*sin(t*6+y*11)+.0038*sin(46*y+3*t),y+.006*cos(t*3+y*7)+.13*(x-x0)*s,z+.005*cos(t*7+y*5)+.0048*sin(51*y+3*t)))
        rope([(x0+s*.006+.072*cos(t),1.216+.009*s*cos(t)+.006*cos(t*3+8.47),.079*sin(t)+.004*cos(t*7+6.08)) for t in np.linspace(0,T,42)],.0015,hems,5)
def hands():
    for s in (-1,1):
        x=.195*s; a=str(s)
        use('upper'+a,1,bind('lower'+a,lambda x,y,z: (1.183-y)/.087))
        loft([(.847,.025,.031,x,0),(.871,.027,.031,x,0),(.898,.026,.032,x,0),(.957,.035,.041,x+.001*s,0),(1.014,.041,.049,x+.003*s,-.002),(1.05,.043,.051,x+.004*s,0),(1.097,.039,.042,x+.002*s,0),(1.122,.039,.042,x,.004),(1.139,.038,.044,x,.008),(1.156,.039,.041,x,.005),(1.183,.04,.047,x,0),(1.24,.048,.056,x,0),(1.31,.052,.056,x,0),(1.32,.043,.044,x,.003)],lambda x,y,z:col(skin)*(.93+.05*cos(y*23)),n=20)
        if s<0:
            use('lower'+a,4)
            loft([(.90,.028,.034,x,0),(.903,.032,.037,x,0),(.923,.034,.039,x,0),(.926,.031,.037,x,0)],carbon,n=16)
            egg((x-.032,.913,0),(.008,.021,.022),gray,n=16,kind=3)
            egg((x-.036,.913,0),(.006,.018,.019),ink,n=16)
        use('hand'+a,1)
        egg((x,.839,-.003),(.025,.058,.042),skin,rz(-s*.16))
        use('hand'+a,1,bind('curl'+a,lambda x,y,z: (.819-y)/.076))
        for i in range(4):
            u=x-s*.008;v=-.031+i*.018;h=[.062,.071,.068,.055][i]
            rope([(u,.824,v),(u-.003*s,.796,v),(u-.012*s,.808-h*.64,v),(u-.023*s,.808-h,v-.003)],[.012,.011,.009,.0075],skin)
            egg((u-.023*s,.808-h,v-.003),(.0076,.008,.0075),skin,n=8,m=4)
        use('hand'+a,1)
        rope([(x,.857,-.027),(x-.017*s,.825,-.046),(x-.039*s,.804,-.05)],[.017,.015,.011],skin,8)
        use('grip'+a,1)
        egg((x,.834,-.001),(.045,.031,.049),skin,rx(.12),n=18)
        for i in range(4):
            u=x+s*(.030-.020*i)
            rope([(u,.845,-.009),(u,.835,-.036),(u,.804,-.035),(u,.789,-.023),(u,.786,-.004)],[.011,.011,.01,.009,.009],skin,8)
        rope([(x-.032*s,.831,.012),(x-.041*s,.809,.025),(x-.036*s,.791,.015),(x-.022*s,.785,-.003)],[.018,.015,.012,.01],skin,7)
    use('phone',4)
    x,y,z=.18,1.29,-.45
    cub((x,y,z),(.081,.159,.011),carbon,n=24)
    cub((x,y,z+.004),(.074,.151,.004),'165458',kind=5)
    cub((x,y-.05,z+.0065),(.063,.012,.002),'5fc9b1',kind=5)
    for s in[-1,1]:
        for h in[-1,1]:
            rope([(x+.012*s,y+.023*h,z+.008),(x+.023*s,y+.023*h,z+.008),(x+.023*s,y+.013*h,z+.008)],.0011,white,5,5)
    for i in range(2):egg((x+.023,y+.059-.018*i,z-.006),(.008,.008,.0025),'242829',kind=3,n=12,m=6)
    # palm and curled fingertips wrap the phone
    egg((x+.039,y-.03,z-.016),(.035,.056,.026),skin,rz(.31),kind=1)
    for i in range(4):
        v=y+.015-.018*i
        rope([(x+.04,v,z-.022),(x+.011,v,z-.021),(x-.018,v,z-.016),(x-.038,v,z-.011)],[.011,.01,.009,.008],skin,7,1)
    rope([(x+.047,y-.041,z-.017),(x+.05,y-.018,z+.006),(x+.027,y+.004,z+.014)],[.015,.013,.01],skin,9,1)
def backpack():
    use('chest')
    # Burnt-sienna outer shell, padded suede base, webbed straps and climbing hardware
    rust='aa4925';foil='ce6234';panel='b54e24';shade='733721';cord='203031';web='2d4443'
    for s in [-1,1]:
        P=[(.12*s,1.355,.127),(.133*s,1.422,.098),(.135*s,1.465,.074),(.134*s,1.49,.013),(.129*s,1.481,-.039),(.118*s,1.461,-.068),(.115*s,1.397,-.102),(.124*s,1.327,-.106),(.149*s,1.237,-.065),(.166*s,1.194,-.006),(.155*s,1.156,.068),(.13*s,1.104,.169)]
        ribbon(P,.052,.016,cord)
        ribbon([(x,y+.003 if y>1.46 else y,z+(.007 if z>.01 else -.007)) for x,y,z in P[:9]],.046,.014,web)
        for h in [-1,1]:
            rope([(x+.02*h,y+.007 if y>1.46 else y,z+(.008 if z>.01 else -.008)) for x,y,z in P[:9]],.0016,'465957',5)
        cub((s*.126,1.302,-.106),(.051,.032,.021),carbon,rz(.29*s),kind=4)
        cub((s*.126,1.302,-.118),(.036,.015,.004),gray,rz(.29*s),kind=4)
    use('bag')
    ribbon([(-.048,1.403,.143),(-.034,1.466,.155),(-.021,1.471,.157),(.021,1.471,.157),(.034,1.466,.155),(.048,1.403,.143)],.018,.012,cord)
    cub((0,1.238,.145),(.312,.403,.116),cord,e=.43,n=24)
    def pleat(x,y,z,t,j):
        q=.0016*(sin(y*30+t*9)+cos(y*60-t*17))
        return x+q*cos(t),y+.0018*sin(6*t+y*20),z+q*sin(t)
    loft([(1.023,.117,.047,0,.191),(1.042,.144,.071,0,.188),(1.081,.152,.078,0,.187),(1.116,.155,.077,0,.19),(1.172,.151,.078,0,.188),(1.254,.147,.073,0,.187),(1.305,.15,.072,0,.185),(1.359,.141,.07,0,.181),(1.388,.13,.062,0,.179),(1.412,.11,.051,0,.173),(1.426,.059,.035,0,.165),(1.431,.012,.011,0,.161)],lambda x,y,z:col(rust)*(.97+.078*sin(y*23+x*8)),40,.48,pleat)
    loft([(1.009,.099,.056,0,.19),(1.016,.13,.069,0,.188),(1.036,.152,.079,0,.189),(1.081,.156,.082,0,.19),(1.092,.154,.08,0,.191)],leather,32,.45,kind=2)
    for s in [-1,1]:
        rope([(s*.154,1.092,.221),(s*.152,1.238,.222),(s*.154,1.322,.217),(s*.139,1.375,.217),(s*.112,1.406,.211),(s*.083,1.421,.203),(0,1.429,.192)],.0044,shade)
        rope([(s*.154,1.092,.215),(s*.151,1.238,.215),(s*.153,1.322,.209),(s*.138,1.375,.21),(s*.112,1.406,.204),(s*.083,1.421,.196),(0,1.428,.185)],.0028,foil)
        cub((s*.149,1.301,.213),(.022,.019,.025),gray,kind=3)
        rope([(s*.155,1.307,.221),(s*.17,1.283,.225),(s*.165,1.247,.216)],.0038,carbon)
        cub((s*.156,1.34,.176),(.012,.027,.064),cord)
        cub((s*.164,1.34,.195),(.012,.036,.029),carbon,kind=4)
        cub((s*.151,1.14,.171),(.048,.155,.112),shade,n=16,e=.52)
        cub((s*.157,1.209,.172),(.04,.017,.115),cord,kind=4)
    # Side bottle
    loft([(1.134,.031,.031,.15,.173),(1.254,.034,.034,.15,.173),(1.282,.03,.03,.15,.173),(1.298,.02,.02,.15,.173)],'6f8989',18,kind=3)
    loft([(1.291,.021,.021,.15,.173),(1.321,.021,.021,.15,.173)],carbon,16,kind=4)
    rope([(.15,1.317,.184),(.168,1.323,.181),(.175,1.295,.18)],.003,carbon)
    # External map pocket
    cub((0,1.156,.268),(.261,.182,.071),shade,e=.36,n=24)
    cub((0,1.154,.274),(.254,.167,.068),panel,e=.38,n=24)
    cub((0,1.206,.307),(.23,.008,.003),shade,n=12)
    rope([(-.11,1.204,.308),(.11,1.204,.308)],.0013,zipper,6,3)
    cub((.076,1.201,.309),(.011,.011,.012),zipper,kind=3)
    rope([(.076,1.2,.314),(.069,1.173,.319),(.062,1.17,.319),(.071,1.201,.314)],.0023,carbon)
    for x in [-.09,-.072,-.054,-.036,-.018,0,.018,.036,.054,.072,.09]:
        cub((x,1.092,.307),(.015,.019,.004),shade,n=8)
    cub((0,1.088,.31),(.216,.008,.006),tab)
    # Embroidered mountain patch
    cub((0,1.315,.259),(.108,.059,.01),shade)
    cub((0,1.315,.265),(.103,.055,.007),ink)
    cub((0,1.315,.269),(.097,.048,.003),'efe4ba')
    for p in [(-.018,.012),(.013,.007)]:
        x,h=p
        mesh([(x-.026,1.299,.272),(x+.024,1.299,.272),(x,1.314+h,.272)],[(0,1,2)],'2d5455')
        rope([(x-.007,1.307+h,.273),(x,1.315+h,.273),(x+.007,1.307+h,.273)],.0018,white)
    egg((.027,1.326,.272),(.007,.007,.002),rust,n=14,m=6)
    for i in range(6):cub((i*.012-.03,1.294,.272),(.007,.0019,.0014),ink,n=8)
    # Leather pass-through diamond with two narrow lash slots
    cub((-.065,1.146,.313),(.045,.045,.005),badge,rz(pi/4),2,n=12)
    for d in [-.006,.006]:cub((-.065+d,1.146,.317),(.004,.022,.003),shade,n=10)
    for s in [-1,1]:
        for i in range(9):cub((s*.103,1.109+.009*i,.308),(.0019,.005,.002),tab,n=8)
def details():
    use('head',1)
    for s in [-1,1]:
        # Helix and antihelix of the ear, nose wings and philtrum.
        rope([(.086*s,1.603,.005),(.089*s,1.615,.011),(.089*s,1.634,.012),(.086*s,1.646,.006),(.085*s,1.648,-.004),(.086*s,1.643,-.012),(.088*s,1.629,-.013)],[.002,.003,.0034,.003,.0029,.003,.0017],skin)
        rope([(.088*s,1.614,-.002),(.092*s,1.624,.005),(.092*s,1.634,.003),(.091*s,1.637,-.004)],[.003,.002,.0017,.0013],'cf8763')
        egg((.091*s,1.619,-.008),(.003,.005,.004),'c57e61',n=9,m=5)
        egg((.011*s,1.61,-.12),(.006,.0055,.006),'bd8164',n=12,m=6)
        rope([(.005*s,1.604,-.116),(.004*s,1.598,-.114),(.006*s,1.592,-.115)],[.0008,.0008,.0004],'d38d6a',6)
        rope([(.022*s,1.587,-.111),(.016*s,1.587,-.114),(.009*s,1.588,-.1155),(0,1.586,-.116)],[.0004,.0016,.002,.0019],'ae6255')
        rope([(.019*s,1.586,-.113),(.013*s,1.584,-.1157),(0,1.584,-.1165)],[.0007,.0021,.0027],'c87c67')
    # Contoured seam along the upper arm and dual-needle sleeve hems.
    for side in [-1,1]:
        use('upper'+str(side),0,bind('chest',lambda x,y,z:(y-1.306)/.172))
        x0=side*.195
        for h in (1.211,1.219):
            rope([(x0+side*.006+.072*cos(t)+.0043*sin(t*6+h*11)+.0038*sin(46*h+3*t),h+.006*cos(t*3+h*7)+.009*side*cos(t),.079*sin(t)+.005*cos(t*7+h*5)+.0048*sin(51*h+3*t)) for t in np.linspace(0,T,42)],.00075,'a39a86',4)
        rope([(.155*side,1.47,-.057),(.168*side,1.474,-.02),(.176*side,1.472,.034),(.173*side,1.451,.074),(.169*side,1.414,.094),(.171*side,1.351,.092)],.00158,hems,5)
    # Fine flyaways and overlapping tapered tufts. Keep hair clear of the cap.
    use('head',6)
    for i in range(183):
        a=U(-.43,pi+.43)
        v=max(0,sin(a))
        h=1.633-.066*v+U(-.008,.011)
        t=U(.00054,.00164)
        c=C(['34231c','211918','30221d','44302a','2c1d18','211a18'])
        q=U(-.024,.019)
        rope([(.079*cos(a),1.677,.082*sin(a)),(.085*cos(a+.049),1.665,.091*sin(a+.049)),(.083*cos(a+.08),h+.016,.088*sin(a+.08)),(.077*cos(a+.14)+q*.43,h,.08*sin(a+.14))],[t*.7,t,t*.7,.00013],c,4)
    use('head')
    # Six-panel cap with double stitching and inset adjustment clasp.
    for h in [1.678,1.682]:
        rope([(.0938*power(cos(a),.91),h+.006*max(0,sin(a)),.110*power(sin(a),.91)-.013) for a in np.linspace(0,T,72)],.00092,'495462',4)
    for s in [-1,1]:
        for k in range(4):
            cub((s*(.004+k*.007),1.685,.109),(.002,.003,.002),carbon,n=6)
    # Natural piping on the front pocket, zip pulls and top leather seams.
    use('bag')
    for side in [-1,1]:
        rope([(0,1.239,.294),(side*.08,1.239,.294),(side*.114,1.232,.292),(side*.126,1.208,.286),(side*.128,1.125,.286),(side*.118,1.084,.29),(side*.099,1.074,.293),(0,1.072,.294)],.0022,'783c25')
        rope([(0,1.08,.273),(side*.077,1.08,.271),(side*.121,1.08,.26),(side*.147,1.08,.24),(side*.156,1.08,.193)],.0019,'b57144',6,2)
        rope([(side*.154,1.283,.223),(side*.171,1.267,.227),(side*.174,1.235,.225)],.0045,'764829',6,2)
        for j in range(14):
            x=(.004+.0074*j)*side
            rope([(x,1.216,.306),(x+side*.004,1.216,.306)],.00092,'d28950',4)
    rope([(.071,1.199,.313),(.062,1.175,.32),(.054,1.15,.319)],[.002,.0043,.0047],'8e492a',7,2)
    cub((.054,1.15,.319),(.012,.022,.004),'69361e',rz(-.24),2,n=8)
    # Contrasting cord and functional thumb loop on the bottle.
    rope([(.151,1.32,.173),(.157,1.339,.175),(.171,1.335,.17),(.181,1.309,.167)],.003,carbon,6,4)
    ring((.15,1.285,.173),(.03,.029),.0018,'c6ba96',18,3)

def material_map():
    # Periodic four-channel grain. Independent signal bands survive mipmapping.
    rng=np.random.default_rng(16553)
    def grain(n):
        a=rng.standard_normal((256,256))
        f=np.fft.fftfreq(256)*256
        kernel=np.exp(-np.minimum(80.,(f[:,None]**2+f[None,:]**2)/(n*n)))
        z=np.fft.ifft2(np.fft.fft2(a)*kernel).real
        return z/z.std()
    y,x=np.indices((256,256))*T/256
    fibers=np.sin(x*87.+3.*np.sin(y*2.))*.71+np.cos(y*84.+.5*np.sin(x*7.))*.53
    cloud=.68*grain(5)+.47*grain(21)+.33*grain(60)+.18*grain(170)
    fleck=grain(140)
    weave=.72*fibers+.65*fleck
    scratches=grain(83)*.83+grain(28)*.59
    return np.clip(128.+49.*np.stack([weave,cloud,scratches,fleck],axis=-1),0,255).astype('uint8').tobytes()

def output(path="test/hero.bin"):
    face();pants();shirt();hands();backpack();details()
    a=np.concatenate(arr);t=np.concatenate(tris)
    with open(path,'wb') as f:
        f.write(struct.pack('<iii',len(a),len(t),len(bones)))
        for j,(name,anchor) in enumerate(bones):f.write(struct.pack('<fff',*anchor))
        f.write(a.tobytes());f.write(t.tobytes());f.write(material_map())
    print(len(a),'vertices',len(t),'faces',len(bones),'bones',[(i,b[0]) for i,b in enumerate(bones)])
if __name__=='__main__':output()
