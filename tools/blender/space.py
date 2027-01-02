"""The launch: hulks, the rift they come through, the cannon's barrel, the drop ship, hull close-ups and the breach.
Each hulk also writes data/hulk_looks/<id>.json: where the drop ship hits it and where its prize shows.
A hulk is built of sections, one biome each, so its picture says what is inside. Bow towards +x, up is +z."""
from kit import *
import random
from mathutils import Matrix, Euler
ALONG=(0,math.pi/2,0); BIOMES=['industrial','science','flesh','biodome']; STEP=63 # four fit in the part number's 255
class Ship(Kit):
    """The part number says which biome's colours a piece takes."""
    def __init__(s): super().__init__(); s.b=0; s.n=0
    def reg(s,o,role,part): s.n+=1; s.obs.append((o,role,s.b*STEP+1+(s.n if part is None else part)%(STEP-2)))
    def use(s,b): s.b=BIOMES.index(b); return s
    def turn(s,*eulers):
        bpy.context.view_layer.update(); M=Matrix()
        for e in eulers: M=Euler(e).to_matrix().to_4x4()@M
        for o,_,_ in s.obs: o.matrix_world=M@o.matrix_world
        return s
    def hoop(s,R,r,x,role,seg=32): bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=seg,minor_segments=6,location=(x,0,0),rotation=ALONG); return s.add(role)
def shot(k,w,h,scale=1.,persp=None,light=(-.7,.55,.6),amb=.05,sun=3.2,ss=4,phase=0.,gain=1.,outline=None,lines=True,samples=16,centre=(0,0),clean=False):
    """Looks straight down -z. persp=focal length in px, with the camera at the origin; else 32*scale px a unit."""
    W,H=w*ss,h*ss; c=k.cam; c.rotation_euler=(0,0,0)
    if persp: c.data.type='PERSP'; c.data.sensor_fit='HORIZONTAL'; c.data.sensor_width=36; c.data.lens=36*persp/w; c.location=(0,0,0); c.data.clip_start=.02; c.data.clip_end=200
    else: c.data.type='ORTHO'; c.data.ortho_scale=max(w,h)/32/scale; c.location=(*centre,50); c.data.clip_end=200
    k.sc.cycles.use_denoising=False; L=Vector(light).normalized(); k.sun.rotation_euler=L.to_track_quat('Z','Y').to_euler()
    k.sun.data.energy=0; k.world.color=(0,)*3; k._mats(k.idmat); ids=k._render('id',W,H,1)
    k.sc.cycles.use_denoising=clean; k.sun.data.energy=sun; k.world.color=(amb,)*3; k._mats(lambda r,p:k.shmat(r,phase)); sh=k._render('sh',W,H,samples)
    blk=lambda a:a.reshape(h,ss,w,ss).swapaxes(1,2).reshape(h*w,ss*ss)
    al=blk(ids[...,3])>.5; key=blk(np.round(ids[...,1]*255).astype(int)*100+np.round(ids[...,0]*255/4).astype(int)); key[~al]=-1; sh=blk(sh[...,0])
    best=np.zeros(h*w,int); mode=np.full(h*w,-1)
    for j in range(ss*ss):
        n=((key==key[:,j:j+1])&al).sum(1)*al[:,j]; m=n>best; best[m]=n[m]; mode[m]=key[m,j]
    solid=(al.mean(1)>=.5)&(mode>=0); same=key==mode[:,None]; lum=np.sqrt(np.maximum((sh*same).sum(1)/np.maximum(same.sum(1),1),0))*gain
    part=np.where(solid,mode//100,0).reshape(h,w); role=np.where(solid,mode%100,0).reshape(h,w); lum=lum.reshape(h,w); solid=solid.reshape(h,w)
    out=np.zeros((h,w,4),np.float32); up=np.zeros((h,w),bool); up[1:]=solid[:-1]&(part[1:]!=part[:-1])
    glow=[ROLES.index(r) for r in('core','flame','fire','eye')]
    v=np.where(np.isin(role,glow),lum,(lum-.22)/.70)
    for b,name in enumerate(BIOMES):
        R=ramps(name)
        for ri in np.unique(role[solid]):
            m=solid&(role==ri)&((part-1)//STEP==b)
            if not m.any(): continue
            r=np.array(R[ROLES[ri]]); i=np.clip((v[m]*len(r)).astype(int),0,len(r)-1)
            if lines and ri not in glow: i=np.where(up[m],np.maximum(i-1,0),i)
            out[m,:3]=r[i]; out[m,3]=1
    if outline:
        e=np.zeros_like(solid)
        for ax in(0,1):
            for d in(-1,1): e|=np.roll(solid,d,ax)
        out[e&~solid]=(*hx(outline),1)
    return out
# ---------------------------------------------------------------- hulks
def windows(k,rnd,x0,x1,r,n,side=-1):
    for i in range(n):
        x=rnd.uniform(x0,x1); z=rnd.choice((-.18,.0,.18))*r*1.6; m=rnd.randint(2,5)
        for j in range(m):
            if x+j*.07<x1: k.box((.04,.05,.05),(x+j*.07,side*(r+.02),z),'screen' if rnd.random()<.75 else 'void')
def industrial(k,x0,x1,r,rnd):
    k.use('industrial'); L=x1-x0; m=(x0+x1)/2
    k.plate((L,r*1.7,r*1.5),(m,0,0),'metal',bev=.06)
    for i in range(int(L/.34)+1): k.plate((.07,r*2.05,r*1.9),(x0+.06+i*.34,0,0),'wall',bev=.03)
    for i in range(int(L/.3)): # containers, stacked badly
        for t in range(rnd.randint(0,3)): k.plate((.27,rnd.uniform(.3,.5),.2),(x0+.2+i*.3,rnd.uniform(-.25,.25)*r*2,r*.95+.1+t*.2),rnd.choice(('wall','body','wall','red','paint')),rz=rnd.uniform(-.06,.06),bev=.015)
    for z in(-.35,.35): k.pipe([(x0,-r*1.0,z*r),(x1,-r*1.0,z*r)],.05,'body')
    for i in range(int(L/.7)): k.cyl(.15,.5,(x0+.4+i*.7,-r*1.12,-.02),'wall' if i%2 else 'metal',16,rot=ALONG)
    x=rnd.uniform(x0+.3,x1-.3); k.pipe([(x,0,r*.9),(x,0,r+.95),(x+.75,-.1,r+.85)],.045,'accent'); k.pipe([(x+.6,-.1,r+.86),(x+.6,-.1,r+.45)],.02,'metal'); k.box((.14,.14,.1),(x+.6,-.1,r+.42),'yellow')
    k.plate((L*.8,r*.5,r*.5),(m,0,-r*1.0),'body',bev=.05); windows(k,rnd,x0+.1,x1-.2,r,int(L*3))
    if rnd.random()<.6: wound(k,m+rnd.uniform(-.2,.2),r)
def science(k,x0,x1,r,rnd):
    k.use('science'); L=x1-x0; m=(x0+x1)/2
    k.cyl(r*.92,L,(m,0,0),'wall',28,rot=ALONG)
    for i in range(int(L/.45)+1): k.hoop(r*.95,.045,x0+.05+i*.45,'body')
    k.hoop(r*1.55,.10,m,'wall',40); k.hoop(r*1.55,.04,m-.12,'accent',40)
    for a in range(6): a=a*math.tau/6+.3; k.pipe([(m,0,0),(m,r*1.55*math.cos(a),r*1.55*math.sin(a))],.045,'metal')
    for i in range(max(1,int(L/.8))): x=x0+.35+i*.8; k.ball((.24,.24,.22),(x,0,r*.95),'glass'); k.ball((.12,.12,.12),(x,-.1,r*1.06),'core'); k.cyl(.27,.08,(x,0,r*.88),'body',20)
    x=x1-.3; k.cyl(.02,.6,(x,0,r*.9),'metal',8); k.cyl(.05,.16,(x,0,r*.9+.55),'wall',20,.30)
    for s in(-1,1): k.plate((.5,.9,.03),(x0+.35,s*(r+.6),-.1),'glass',bev=.01); k.box((.5,.03,.05),(x0+.35,s*(r+.6),-.08),'accent')
    windows(k,rnd,x0+.1,x1-.2,r*.93,int(L*3))
def flesh(k,x0,x1,r,rnd):
    k.use('flesh'); L=x1-x0; m=(x0+x1)/2
    k.plate((L,r*1.4,r*1.3),(m,0,0),'void',bev=.1)
    for i in range(int(L/.26)): # hull plates, some gone
        for a in range(7):
            if rnd.random()<.42: continue
            t=a*math.tau/7; o=k.plate((.27,.62*r*1.3,.05),(x0+.13+i*.26,0,0),'wall' if rnd.random()<.7 else 'metal',bev=.015); o.rotation_euler=(t+rnd.uniform(-.1,.1),rnd.uniform(-.15,.15),0); o.location=(x0+.13+i*.26,-math.sin(t)*r*.98,math.cos(t)*r*.98)
    for i in range(int(L*26)):
        t=rnd.uniform(0,math.tau); d=r*rnd.uniform(.75,1.22); s=rnd.uniform(.10,.27)*(r/.5)**.5; k.ball((s*1.1,s,s*.9),(rnd.uniform(x0,x1),-math.sin(t)*d,math.cos(t)*d),rnd.choice(('red','meat','meat','meat','vein')))
    for i in range(int(L*3)): t=rnd.uniform(-.4,2.2); d=r*1.12; k.ball((.07,.07,.07),(rnd.uniform(x0,x1),-math.sin(t)*d,math.cos(t)*d),'pus')
    for i in range(int(L/.4)): # ribs grown through the hull
        x=x0+.2+i*.4; k.pipe([(x,-r*1.15*math.sin(a/8*2.6-.2),r*1.15*math.cos(a/8*2.6-.2)) for a in range(9)],.035,'bone')
    for i in range(5):
        x=rnd.uniform(x0,x1); t=rnd.uniform(-1,3.4); d=rnd.uniform(.25,.7); p=[(x+q*q*.05,-math.sin(t+q*.12)*(r+d*q/4),math.cos(t+q*.12)*(r+d*q/4)) for q in range(5)]; k.pipe(p[:3],.07,'meat'); k.pipe(p[2:],.04,'meat')
def biodome(k,x0,x1,r,rnd):
    """Greenhouses on a hull: ribbed domes with what is inside pushed up against the glass, and out through it."""
    k.use('biodome'); L=x1-x0; m=(x0+x1)/2
    k.plate((L,r*1.6,r*1.2),(m,0,-r*.25),'body',bev=.08)
    for i in range(int(L/.3)+1): k.plate((.06,r*1.95,r*1.35),(x0+.08+i*.3,0,-r*.25),'wall',bev=.03)
    k.pipe([(x0,-r*1.0,-r*.5),(x1,-r*1.0,-r*.5)],.06,'liquid'); k.plate((L,r*1.9,.08),(m,0,r*.42),'metal',bev=.02)
    n=max(2,int(L/.62)); w=L/n
    for i in range(n):
        x=x0+w*(i+.5); R=w*.56*rnd.uniform(.9,1.1); z=r*.44; k.ball((R,R*1.25,R*1.35),(x,0,z),'glass')
        for _ in range(15): a=rnd.uniform(0,math.tau); h=rnd.uniform(.0,.95); q=math.sqrt(1-h*h)*1.0; k.ball((.10,.10,.09),(x+R*q*math.cos(a),R*1.25*q*math.sin(a),z+R*1.3*h),rnd.choice(('meat','meat','green','green','red' if h>.5 else 'green')))
        for a in range(4): a=a*math.pi/4+.2; k.pipe([(x+R*1.06*math.cos(a)*math.cos(t/8*math.pi),R*1.32*math.sin(a)*math.cos(t/8*math.pi),z+R*1.42*math.sin(t/8*math.pi)) for t in range(9)],.028,'wall')
        k.ball((.07,.07,.07),(x,0,z+R*1.45),'core')
    for i in range(int(L*5)): # what has got out, hanging down the side
        x=rnd.uniform(x0+.05,x1-.05); d=rnd.uniform(.3,1.0); k.pipe([(x,-r*.96,r*.42),(x+.03,-r*1.04,r*.42-d*.5),(x-.02,-r*1.02,r*.42-d)],.03,'green'); k.ball((.08,.05,.07),(x,-r*1.06,r*.42-d*.6),'meat')
    windows(k,rnd,x0+.1,x1-.2,r*.92,int(L*3))
def stern(k,b,x,r,rnd):
    k.use(b); k.plate((.55,r*2.1,r*1.8),(x-.25,0,0),'metal',bev=.10); k.plate((.16,r*2.3,r*2.0),(x-.02,0,0),'wall',bev=.05)
    for i,(y,z) in enumerate(((-.42*r*1.3,.36*r),(.42*r*1.3,.36*r),(-.42*r*1.3,-.40*r),(.42*r*1.3,-.40*r))): k.cyl(.10*r/.5,.34,(x-.66,y,z),'body',20,.22*r/.5,rot=(0,-math.pi/2,0)); k.cyl(.17*r/.5,.03,(x-.835,y,z),'fire' if i==0 else 'char',20,rot=ALONG)
    k.plate((.5,.06,.7*r/.5),(x-.25,0,r*1.2),'body',ry=-.35,bev=.02)
def bow(k,b,x,r,rnd):
    """A heavy ram of a prow, bitten open, with the bridge behind it."""
    k.use(b); k.plate((.8,r*2.15,r*1.75),(x+.36,0,-.02),'body',bev=.16); k.plate((.18,r*2.35,r*2.0),(x+.04,0,0),'metal',bev=.05)
    k.plate((.75,r*1.7,r*.55),(x+1.05,0,r*.36),'wall',bev=.12); k.plate((.95,r*1.5,r*.50),(x+1.12,0,-r*.52),'metal',bev=.12); k.box((.7,r*1.2,r*.5),(x+.95,0,-.08),'void')
    for q in(-.4,0,.4): k.box((.6,.05,.3),(x+1.0,q*r*1.4,-.06),'body')
    k.ball((.10,.10,.10),(x+1.0,-r*.5,-.1),'fire')
    k.plate((.62,r*1.3,.30),(x+.1,0,r*1.0),'body',bev=.05); k.plate((.40,r*1.0,.26),(x+.06,0,r*1.0+.27),'wall',bev=.04); k.plate((.24,r*1.35,.12),(x+.12,0,r*1.0+.45),'metal',bev=.03)
    for i in range(6): k.box((.03,.07,.06),(x+.43,-.28+i*.11,r+.03),'screen'); k.box((.06,.03,.05),(x-.12+i*.09,-r*.66,r+.03),'screen'); k.box((.05,.03,.05),(x-.06+i*.06,-r*.51,r+.28),'screen')
    k.pipe([(x+.05,0,r+.5),(x-.02,0,r+1.15)],.025,'metal'); k.ball((.05,.05,.05),(x-.02,0,r+1.18),'lampR'); k.pipe([(x-.2,.1,r+.5),(x-.3,.1,r+.95)],.02,'metal')
    for i in range(4): k.ball((.16,.1,.14),(x+rnd.uniform(.1,1.2),-r*1.0+rnd.uniform(0,.1),rnd.uniform(-.3,.3)),'char')
def wound(k,x,r):
    """The side torn open: dark decks, bent ribs, something still burning."""
    k.box((.62,.08,r*1.15),(x,-r*1.02,-.02),'void')
    for q in range(3): k.box((.58,.10,.035),(x,-r*1.04,-r*.4+q*r*.4),'metal')
    for q in range(5): k.pipe([(x-.3+q*.15,-r*1.0,r*.6),(x-.32+q*.16,-r*1.22,r*.2*(q%3)),(x-.3+q*.15,-r*1.05,-r*.6)],.022,'body')
    k.ball((.12,.06,.08),(x+.1,-r*1.05,-r*.2),'fire'); k.ball((.07,.05,.05),(x-.18,-r*1.05,r*.2),'fire')
def hulk(biomes,seed,r=.5,sec=1.5,split=None):
    k=Ship(); rnd=random.Random(seed); n=len(biomes); L=n*sec; x=-L/2
    stern(k,biomes[0],x,r,rnd)
    for i,b in enumerate(biomes):
        gap=.45 if split==i else 0
        if gap: # snapped: the spine and cables are all that hold it
            k.use('industrial')
            for y,z in((-.15,.1),(.15,-.12),(0,.25)): k.pipe([(x-.1,y,z),(x+gap*.5,y+.05,z-.06),(x+gap+.1,y-.03,z+.02)],.04,'metal')
            for _ in range(12): k.plate((rnd.uniform(.06,.22),rnd.uniform(.05,.2),.04),(x+rnd.uniform(-.1,gap+.1),rnd.uniform(-.8,.8),rnd.uniform(-.9,.9)),rnd.choice(('metal','wall','body')),rz=rnd.uniform(0,3),ry=rnd.uniform(0,3),bev=.01)
            k.ball((.1,.1,.1),(x+.05,-.2,-.1),'fire'); x+=gap
        globals()[b](k,x,x+sec,r*rnd.uniform(.92,1.12),rnd); x+=sec
    bow(k,biomes[-1],x,r,rnd)
    for o,_,_ in k.obs: o.location.x-=(split is not None)*.22
    k.use('industrial')
    for _ in range(10): k.plate((rnd.uniform(.05,.14),rnd.uniform(.04,.12),.03),(rnd.uniform(-L/2,L/2),rnd.uniform(-1.7,1.7),rnd.uniform(-1.6,1.6)),rnd.choice(('metal','wall')),rz=rnd.uniform(0,3),ry=rnd.uniform(0,3),bev=.01)
    return k
# id: sections stern to bow (industrial, science, flesh), seed, radius, section length, split before, yaw, roll
HULKS=dict(hulk_fi_1=('iff',23,.64,1.35,1,.30,-.10),hulk_fi_2=('fif',5,.66,1.35,None,-.44,.14),hulk_fi_3=('iif',31,.58,1.45,2,.40,.16),
  hulk_fs_1=('fsf',11,.64,1.35,None,-.38,-.16),hulk_fs_2=('sfs',8,.60,1.42,None,.36,.10),hulk_fs_3=('ssf',17,.64,1.35,2,-.30,.12),
  hulk_is_1=('isi',4,.64,1.40,None,.42,.12),hulk_is_2=('sis',14,.60,1.42,1,-.40,-.12),hulk_is_3=('iis',27,.66,1.35,None,.28,-.16),
  hulk_fis_1=('isf',6,.64,1.38,None,-.34,.16),hulk_fis_2=('fis',19,.62,1.40,2,.40,-.12),hulk_fis_3=('sfi',37,.64,1.38,None,.30,.12),
  # with a greenhouse section
  hulk_bi_1=('bib',41,.64,1.38,2,0.32,0.12),hulk_bi_2=('ibi',48,.62,1.4,1,-0.38,-0.14),hulk_bi_3=('iib',55,.60,1.36,None,0.28,0.16),
  hulk_bs_1=('sbs',62,.64,1.38,2,0.32,0.12),hulk_bs_2=('bsb',69,.62,1.4,1,-0.38,-0.14),hulk_bs_3=('ssb',76,.60,1.36,None,0.28,0.16),
  hulk_bf_1=('bfb',83,.64,1.38,2,0.32,0.12),hulk_bf_2=('fbf',90,.62,1.4,1,-0.38,-0.14),hulk_bf_3=('bbf',97,.60,1.36,None,0.28,0.16),
  hulk_bis_1=('ibs',104,.64,1.38,2,0.32,0.12),hulk_bis_2=('bsi',111,.62,1.4,1,-0.38,-0.14),hulk_bis_3=('sib',118,.60,1.36,None,0.28,0.16),
  hulk_bfi_1=('ibf',125,.64,1.38,2,0.32,0.12),hulk_bfi_2=('fbi',132,.62,1.4,1,-0.38,-0.14),hulk_bfi_3=('bif',139,.60,1.36,None,0.28,0.16),
  hulk_bfs_1=('sbf',146,.64,1.38,2,0.32,0.12),hulk_bfs_2=('bfs',153,.62,1.4,1,-0.38,-0.14),hulk_bfs_3=('fsb',160,.60,1.36,None,0.28,0.16),
  hulk_event_1=('ifbsfi',7,.92,1.50,3,.36,.14),hulk_event_2=('sbfisb',12,.92,1.50,3,-.34,-.12))
def build_hulk(name,out):
    """One sheet: 4x on top, 2x under it, 1x beside that. The game picks the size nearest to what it draws."""
    letters,seed,r,sec,split,yaw,roll=HULKS[name]; b=[next(n for n in BIOMES if n[0]==c) for c in letters]; event='event' in name; w,h=(416,256) if event else (256,160)
    k=hulk(b,seed,r,sec,split); marks=[]
    for i in range(len(b)): # the front of each section, to find it again on the picture
        o=bpy.data.objects.new('mark',None); L=len(b)*sec; o.location=(-L/2+sec*(i+.5)+(.45 if split is not None and i>=split else 0)-(.22 if split is not None else 0),-r*.8,.1); k.sc.collection.objects.link(o); marks.append(o)
    n=len(k.obs); k.obs+=[(o,'void',1) for o in marks]; k.turn((-1.02,0,0),(0,yaw,0),(0,0,roll)); del k.obs[n:]
    bpy.context.view_layer.update(); c=[o.matrix_world@Vector(v) for o,_,_ in k.obs[:-10] for v in o.bound_box] # the ship in the middle, not its loose bits
    mid=[(min(v[i] for v in c)+max(v[i] for v in c))/2 for i in(0,1)]
    at=[[round((o.matrix_world.translation.x-mid[0])*32),round((mid[1]-o.matrix_world.translation.y)*32)] for o in marks]
    order=sorted(range(len(b)),key=lambda i:abs(i-(len(b)-1)/2)); hits={x:at[next(i for i in order if b[i]==x)] for x in sorted(set(b))}
    lights={x:at[next(i for i in reversed(order) if b[i]==x)] for x in hits}
    a=np.zeros((h*6,w*4,4),np.float32)
    for s,x,y in((4,0,0),(2,0,h*4),(1,w*2,h*4)): a[y:y+h*s,x:x+w*s]=shot(k,w*s,h*s,s,ss={1:6,2:4,4:3}[s],centre=mid)
    data=os.path.join(REPO,'data','hulk_looks') if out else TMP; os.makedirs(data,exist_ok=True)
    with open(os.path.join(data,name+'.json'),'w',newline='\n') as f: json.dump(dict(id=name,event=event,biomes=sorted(set(b)),width=w,height=h,hits=hits,lights={x:[v[0],v[1]-6] for x,v in lights.items()}),f,indent='\t'); f.write('\n')
    return a
# ---------------------------------------------------------------- the barrel, seen from inside
def barrel(lit):
    k=Ship(); k.use('industrial'); R=2.0; f=750; N=24
    def seg(d,l,rr,t,n,role,w=.97,off=0.):
        for i in range(n):
            a=(i+off)*math.tau/n; k.box((t,2*math.pi*(rr+t/2)/n*w,l),((rr+t/2)*math.cos(a),(rr+t/2)*math.sin(a),-d),role(i) if callable(role) else role,rz=a)
    for j,d in enumerate((2.6,3.45,4.3,5.15)):
        seg(d+.1,.60,R+.16,.1,N,lambda i:'metal' if (i+j)%6 else 'body'); seg(d+.02,.72,R+.24,.05,N,'void',1.02)
        k.ring(R+.12,.13,(0,0,-d+.32),'wall'); k.ring(R+.05,.045,(0,0,-d+.32),'fire' if lit else 'gun')
    seg(4.0,4.6,R+.5,.05,48,'void',1.06)
    for i in range(6): a=(i+.5)*math.tau/6; k.box((.10,.16,3.4),((R+.10)*math.cos(a),(R+.10)*math.sin(a),-4.1),'gun',rz=a)
    seg(5.72,.36,R+.02,.2,48,lambda i:'hazA' if i%2 else 'hazB',1.0); seg(6.0,.18,R-.0,.3,N,'body',.99)
    seg(5.96,.10,R-.02,.06,48,lambda i:('lampR' if lit else 'char') if i%2 else 'metal',.8,.5)
    return shot(k,960,540,persp=f,light=(-.5,.8,-.75),amb=.16,sun=3.0,ss=3,clean=True)
# ---------------------------------------------------------------- the drop ship from behind
def dropship(flame,phase):
    k=Ship(); k.use('industrial')
    def slab(p,z,t,role):
        me=bpy.data.meshes.new('w'); n=len(p); me.from_pydata([(x,y,z) for x,y in p]+[(x,y,z+t) for x,y in p],[],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]); me.update(); o=bpy.data.objects.new('w',me); k.sc.collection.objects.link(o); k.reg(o,role,None)
    k.plate((1.9,.56,.34),(-.1,0,.1),'ship',bev=.12); k.plate((.8,.34,.24),(1.15,0,.06),'ship',bev=.10); k.plate((.5,.16,.14),(1.7,0,.04),'ship',bev=.05); k.plate((1.3,.28,.18),(-.35,0,.32),'ship',bev=.07)
    k.ball((.34,.16,.15),(.55,0,.30),'visor')
    for s in(1,-1):
        p=[(-1.0,.22*s),(-1.05,1.35*s),(-.72,1.35*s),(.55,.24*s)]; slab(p if s>0 else p[::-1],.02,.10,'ship2'); k.box((.16,.16,.02),(-.72,.86*s,.13),'yellow'); k.box((.5,.05,.12),(-.86,1.36*s,.08),'ship')
        slab([(-1.05,.30*s),(-1.05,.36*s),(-.55,.36*s),(-.55,.30*s)] if s>0 else [(-1.05,.36*s),(-1.05,.30*s),(-.55,.30*s),(-.55,.36*s)],.2,.42,'ship2')
        k.cyl(.17,.34,(-1.12,.20*s,.12),'gun',18,rot=ALONG); k.cyl(.12,.03,(-1.30,.20*s,.12),'fire',18,rot=ALONG)
        if flame:
            for q in range(5): w=.13*(1-q/5.5)*(1+.12*math.sin(phase*3+q)); k.ball((.16*flame,w,w),(-1.38-q*.17*flame,.20*s,.12),'fire')
    return k
def ship_sheet():
    rows=[]
    for flame in(1.,2.6):
        r=[]
        for bank in(-.42,0,.42):
            for ph in(0,1.1): k=dropship(flame,ph); k.turn((bank,0,0),(0,0,math.pi/2),(-.98,0,0)); r.append(shot(k,128,128,phase=ph,amb=.12,ss=6,outline='0c0c0e',centre=(0,-.35 if flame<2 else -.35)))
        rows.append(np.concatenate(r,1))
    return np.concatenate(rows,0)
# ---------------------------------------------------------------- the hull, close up, and what is behind it
def mesh(k,v,f,role):
    me=bpy.data.meshes.new('m'); me.from_pydata(v,[],f); me.update(); o=bpy.data.objects.new('m',me); k.sc.collection.objects.link(o); k.reg(o,role,None)
def hullwall(b,hole):
    """Long plates in bands with two trenches of machinery between them; `hole` tears the middle open."""
    k=Ship(); k.use(b); rnd=random.Random(5); A,B=5.2,3.5; inside=lambda x,y,m=1.: hole and (x/A)**2+(y/B)**2<m*m
    bands=[(-8.6,1.5,'metal'),(-6.4,2.2,None),(-3.55,2.9,'wall'),(-.55,2.9,'wall'),(2.45,2.9,'wall'),(5.05,2.0,None),(7.3,2.2,'metal')]
    if not hole: k.box((60,40,.1),(0,0,-1.6),'void')
    for y,h,role in bands:
        if role is None: # a trench
            for sy in(-1,1): k.box((60,.12,1.5),(0,y+sy*h/2,-.7),'body')
            x=-16
            while x<16:
                w=rnd.uniform(.8,2.4); z=rnd.uniform(-1.4,-.7); q=rnd.random()
                if not inside(x+w/2,y,1.25):
                    if q<.45: k.plate((w-.1,h*.7,.7),(x+w/2,y,z),rnd.choice(('metal','body','wall')),bev=.05); [k.box((.10,h*.72,.05),(x+.3+t*.3,y,z+.38),'inset') for t in range(int((w-.4)/.3))]
                    elif q<.75: k.cyl(.36,w-.1,(x+w/2,y,z+.3),'wall',20,rot=ALONG); k.cyl(.40,.12,(x+w/2,y,z+.3),'accent',20,rot=ALONG)
                    else: k.box((w*.8,h*.5,.3),(x+w/2,y,z),'metal'); [k.box((.22,.3,.05),(x+.35+t*.4,y,z+.2),'screen') for t in range(int((w-.4)/.4))]
                x+=w
            continue
        x=-17+rnd.uniform(0,2)
        while x<17:
            w=rnd.choice((2.4,3.4,4.6)); t=rnd.random(); lo,hi=x,x+w; x+=w; cut=A*1.3*math.sqrt(max(1-(y/(B*1.45))**2,0)) if hole else 0
            if cut and lo<0: hi=min(hi,-cut) if (lo+hi)/2<0 else hi # plates stop where the hull was torn away
            if cut and hi>0 and (lo+hi)/2>=0: lo=max(lo,cut)
            if cut and lo<cut and hi>-cut or hi-lo<.3: continue
            w=hi-lo; cx=(lo+hi)/2
            k.plate((w-.07,h-.07,.2),(cx,y,rnd.choice((0,0,.10))),role if t<.86 else 'body',bev=.05)
            if inside(cx,y,1.5): continue
            for dx in(-w/2+.22,w/2-.22):
                for dy in(-h/2+.22,h/2-.22): k.box((.09,.09,.06),(cx+dx,y+dy,.18),'metal')
            q=rnd.random()
            if q<.26:
                for u in range(int(w/.42)): k.box((.24,.34,.05),(cx-w/2+.4+u*.42,y+h*.18,.17),'screen' if rnd.random()<.6 else 'void')
            elif q<.40: k.cyl(.62,.16,(cx,y,.1),'metal',24); k.ring(.48,.05,(cx,y,.28),'accent'); k.box((.7,.08,.06),(cx,y,.28),'body')
            elif q<.52: k.box((w*.6,h*.4,.06),(cx,y,.12),'inset'); [k.box((w*.56,.05,.06),(cx,y-h*.16+u*h*.08,.16),'metal') for u in range(5)]
            elif q<.62: k.box((w*.55,.16,.03),(cx,y-h*.25,.15),'hazA')
            elif q<.82 and b=='flesh':
                for _ in range(9): k.ball((rnd.uniform(.25,.7),rnd.uniform(.25,.6),.4),(cx+rnd.uniform(-1,1),y+rnd.uniform(-1,1),.1),rnd.choice(('red','meat','meat')))
                for _ in range(2): k.ball((.14,.14,.16),(cx+rnd.uniform(-.6,.6),y+rnd.uniform(-.6,.6),.5),'pus')
    if b=='biodome': # the trenches have grown over, and it is spreading
        for _ in range(150):
            x,y=rnd.uniform(-15,15),rnd.choice((-6.4,-6.4,5.05,5.05,1.0))+rnd.gauss(0,.75); g=rnd.uniform(.16,.5)
            if not inside(x,y,1.5): k.ball((g,g*.8,.3),(x,y,.12),rnd.choice(('meat','meat','green')))
        for _ in range(12):
            x,y=rnd.uniform(-14,14),rnd.uniform(-7,7)
            if not inside(x,y,1.6): k.ball((.16,.16,.16),(x,y,.4),'red'); k.pipe([(x+q*.6,y+math.sin(q+x)*.3,.24) for q in range(5)],.07,'green')
    for y,rr in((-1.95,.10),(-1.65,.10),(8.6,.2)):
        for sx in(-1,1): k.pipe([(sx*x,y,.22) for x in range(int(A*1.7) if hole and abs(y)<4 else 0,18)],rr,'body')
    if b=='flesh':
        for _ in range(16):
            x,y=rnd.uniform(-14,14),rnd.uniform(-8,8)
            if not inside(x,y,1.6): k.pipe([(x+q*.7,y+math.sin(q+x)*.35,.2) for q in range(6)],.08,'vein')
    if not hole: return shot(k,960,540,1.,amb=.07,sun=3.0,light=(-.7,.5,.5),ss=3,clean=True)
    N=40; e=[(math.cos(i*math.tau/N),math.sin(i*math.tau/N)) for i in range(N)]
    rim=[rnd.uniform(1.42,1.72) for _ in e]; lip=[rnd.uniform(.94,1.05) for _ in e]
    v=[(A*l*c,B*l*q,-.05) for (c,q),l in zip(e,lip)]+[(A*m*c,B*m*q,.24) for (c,q),m in zip(e,rim)]
    for i in range(N): mesh(k,[v[i],v[(i+1)%N],v[N+(i+1)%N],v[N+i]],[(0,3,2,1)],'char' if i%3 else 'metal') # scorched hull, buckled in
    for i in range(N): # torn tongues of plate, folded in
        c,q=e[i]; c2,q2=e[(i+1)%N]; d=rnd.uniform(.58,.84); z=-rnd.uniform(.5,1.6); tip=(A*d*(c+c2)/2,B*d*(q+q2)/2,z); mesh(k,[v[i],v[(i+1)%N],tip],[(0,1,2),(2,1,0)],'wall' if i%2 else 'metal')
        if i%2: m=rnd.uniform(.0,.06); mesh(k,[tip,(tip[0]*(1.13+m)-q*.2,tip[1]*(1.13+m)+c*.2,z*.8+.06),(tip[0]*(1.13+m)+q*.2,tip[1]*(1.13+m)-c*.2,z*.8+.06)],[(0,1,2),(2,1,0)],'fire')
    for i in range(11): # cracks, still hot
        a=rnd.uniform(0,math.tau); m=1.35; p=[]
        for _ in range(6): p.append((A*m*math.cos(a),B*m*math.sin(a),.30)); m+=rnd.uniform(.08,.26); a+=rnd.uniform(-.10,.10)
        k.pipe(p[:4],.07,'fire'); k.pipe(p[3:],.045,'char')
    for z,s in((-3,1.05),(-7,.80),(-11,.62),(-15,.46)): # a corridor going in
        w,h=5.6*s,3.8*s
        for sx in(-1,1): k.box((.45,2*h,1.6),(sx*w,0,z),'wall'); k.box((.14,.9*h,.3),(sx*(w-.3),.1,z+.8),'screen')
        k.box((2*w,.45,1.6),(0,h,z),'metal'); k.box((2*w,.45,1.6),(0,-h,z),'metal'); k.box((2*w,.1,.12),(0,-h+.3,z+.8),'body')
    k.box((14,10,.1),(0,0,-17),'void'); k.box((1.5,1.7,.1),(0,-.5,-16.8),'screen'); k.box((.12,1.7,.1),(0,-.5,-16.7),'void')
    return shot(k,960,540,1.,amb=.10,sun=3.0,light=(-.5,.4,.9),ss=3,clean=True)
# ---------------------------------------------------------------- small things
def ship_top():
    """From above, nose to the right, the size of the wreck it becomes."""
    k=dropship(1.6,0); return shot(k,128,96,.85,light=(0,0,1),amb=.12,ss=8,outline='0c0c0e')
def chunks():
    r=[]
    for i,b in enumerate(('industrial','science','flesh','industrial','flesh','industrial')):
        k=Ship(); k.use(b); rnd=random.Random(i+40)
        if i in(0,3): k.plate((1.2,.8,.1),(0,0,0),'wall',bev=.03); k.plate((.5,.9,.1),(.5,.1,.15),'metal',ry=.6,bev=.03); k.pipe([(-.8,.2,.1),(.2,.3,.2),(.9,.1,.0)],.06,'body')
        elif i==1: k.cyl(.5,.7,(0,0,0),'wall',20,rot=ALONG); k.hoop(.52,.06,.2,'accent'); k.ball((.2,.2,.2),(-.1,0,.45),'glass')
        elif i==5: [k.box((1.5,.08,.08),(0,y,z),'metal') for y in(-.3,.3) for z in(0,.4)]; [k.box((.08,.7,.5),(x,0,.2),'body') for x in(-.6,0,.6)]
        else: [k.ball((rnd.uniform(.2,.5),)*3,(rnd.uniform(-.4,.4),rnd.uniform(-.4,.4),0),rnd.choice(('red','meat'))) for _ in range(6)]; k.pipe([(-.7,0,.3),(0,.2,.5),(.7,-.1,.2)],.07,'bone'); k.ball((.14,)*3,(.2,.2,.45),'pus')
        k.turn((.6,.5,i)); r.append(shot(k,64,64,1.1,amb=.10,ss=8))
    return np.concatenate(r,1)
RIFT=(384,544,6)
def rift():
    """The tear the hulks come through: a hot torn edge, and light that keeps pouring outwards. Six frames, looping."""
    W,H,F=RIFT; rng=np.random.default_rng(9); y,x=np.mgrid[0:H,0:W].astype(float); cy=(y-H/2)/(H*.46); cx=x-W/2
    def noise(p,cut):
        fy=np.fft.fftfreq(H)[:,None]*H; fx=np.fft.fftfreq(W)[None]*W; q=np.sqrt(fx**2+fy**2); q[0,0]=1
        n=np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(H,W)))*(q**-p)*(q<cut))); return (n-n.mean())/n.std()
    def jag(step,amp): # corners joined by straight lines, one value a row
        n=H//step+2; return np.interp(np.arange(H),np.arange(n)*step,rng.uniform(-amp,amp,n))[:,None]
    mid=jag(58,26)+jag(17,6); wide=lambda:np.maximum(92*np.clip(1-np.abs(cy),0,1)**.85*(1+jag(31,.30)+jag(9,.13)),0)
    L,R=mid-wide(),mid+wide(); half=np.maximum((R-L)/2,.01); d=np.abs(cx-(L+R)/2)/half; inside=(cx>L)&(cx<R)&(R-L>1.5)
    edge=np.minimum(cx-L,R-cx); swirl=noise(1.6,14); fine=noise(1.1,40); fog=noise(1.7,30)
    tone=[hx(c) for c in('150a26','2a1450','46228a','7040c8','a878f0','dcc4ff','fbf4ff')]; halo=[hx(c) for c in('0e0a20','1a1038','2c1858')]
    B=np.tile(np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16,(H//4,W//4))
    cracks=[] # thin tears running off the edge
    for k in range(16):
        row=rng.integers(int(H*.10),int(H*.90)); s=rng.choice((-1,1)); q=[float((R if s>0 else L)[row,0]+W/2),float(row)]; path=[tuple(q)]
        for _ in range(rng.integers(3,7)): q=[q[0]+s*rng.uniform(6,19),q[1]+rng.uniform(-15,15)]; path.append(tuple(q))
        cracks.append(path)
    out=[]
    for f in range(F):
        a=np.zeros((H,W,4),np.float32); ph=f/F
        away=np.maximum(np.maximum(L-cx,cx-R),0)+np.maximum(np.abs(cy)-.93,0)*230; g=1.25-away/62+fog*.16+.06*math.sin(ph*math.tau); lv=np.clip(np.floor(g*3+B-.5),0,3).astype(int)
        for n in range(3): a[(lv==n+1)&~inside]=(*halo[n],1)
        flow=(np.log(d*.95+.09)*.85+swirl*.20+fine*.05-ph)%1. # rings that travel from the middle to the edge
        v=np.select([flow<.10,flow<.24,flow<.48,flow<.74],[4,3,2,1],0)+(d<.16+.05*swirl)*2
        for n in range(7): a[inside&(np.clip(v,0,6)==n)]=(*tone[n],1)
        for w,n in((9+2.5*fine,4),(5.5+1.5*fine,5),(2.5,6)): a[inside&(edge<w)]=(*tone[n],1)
        for k,path in enumerate(cracks):
            if (k+f)%F==0: continue # each one goes out for a frame
            for u in range(len(path)-1):
                (x0,y0),(x1,y1)=path[u],path[u+1]; n=int(max(abs(x1-x0),abs(y1-y0)))+1
                for t in range(n):
                    X,Y=int(x0+(x1-x0)*t/n),int(y0+(y1-y0)*t/n); th=2 if u<2 else 1
                    if 0<=X<W-2 and 0<=Y<H-2: a[Y:Y+th,X:X+th]=(*tone[6 if u<1 else 5 if u<3 else 3],1)
        out.append(a)
    return np.concatenate(out,1)
def sky():
    """Dark gas in four flat colours, dithered; wraps both ways."""
    rng=np.random.default_rng(3); H,W=736,960; fy=np.fft.fftfreq(H)[:,None]*H; fx=np.fft.fftfreq(W)[None]*W; q=np.sqrt(fx**2+fy**2); q[0,0]=1
    n=np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(H,W)))*(q**-1.9)*(q<70))); n=(n-n.min())/(n.max()-n.min())
    B=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16; v=np.clip((n-.46)*7+np.tile(B,(H//4,W//4)),0,3).astype(int)
    c=np.array([hx(x) for x in('05060a','080a12','0c0f1b','121428')]); a=np.ones((H,W,4),np.float32); a[...,:3]=c[v]; return a
def two(a,b): return np.concatenate([pad(a),pad(b)],0)
JOBS={**{n:(lambda o,n=n:build_hulk(n,o)) for n in HULKS},'barrel':lambda o:two(barrel(0),barrel(1)),'dropship':lambda o:ship_sheet(),'ship_top':lambda o:ship_top(),
  'chunks':lambda o:chunks(),'rift':lambda o:rift(),'sky':lambda o:sky(),**{f'hull_{b}':(lambda o,b=b:two(hullwall(b,0),hullwall(b,1))) for b in BIOMES}}
def build(job,out):
    """Into godot/assets/art/entry when `out` is the game's raid folder, else straight into `out`."""
    out=os.path.abspath(out); game=os.path.isdir(os.path.join(out,'..','tiles')); a=JOBS[job](game)
    if game: out=os.path.join(out,'..','entry','hulks' if job in HULKS else ''); os.makedirs(out,exist_ok=True)
    save(a,os.path.normpath(os.path.join(out,job+'.png'))); print('BUILT',job,a.shape[1],'x',a.shape[0])
