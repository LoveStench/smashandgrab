"""MOCK-UP for docs/plans/shoal-mouth.html, not in the game. The big one in Barnacles, with four mouths that open out of her body.
blender -b --factory-startup -P shoal_mouth_mockup.py -- <jaw|split|wide|feather> <out> [quick]
The chosen one, feather, in full: -- feather <out> frame <on|sunk> <0-13>   (0-3 walk, 4-8 opening, 9-12 raking, 13 close up), then -- stitch <out>"""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True
from shoal_mockup import *
def tooth(k,a,b,r=.05,role='bone'):
    v=Vector(b)-Vector(a); o=k.cyl(r,v.length,(Vector(a)+Vector(b))/2,role,7,0,rot=(.001,0,0),part=190); o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
def along(pts,u):
    u=max(0,min(.9999,u))*(len(pts)-1); i=int(u); return Vector(pts[i]).lerp(Vector(pts[i+1]),u-i)
def smooth(pts,n=14):
    """a rounded curve through the points"""
    P=[Vector(p) for p in pts]; P=[P[0]*2-P[1]]+P+[P[-1]*2-P[-2]]; out=[]
    for i in range(1,len(P)-2):
        for j in range(n//(len(P)-3)+1):
            u=j/(n//(len(P)-3)+1); a,b,c,d=P[i-1:i+3]; out.append(.5*((2*b)+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u**3))
    return [tuple(p) for p in out+[P[-2]]]
def body(k,t,o):
    def deco(x,y,z,s): barn(k,x,y,z-.02,.085); barn(k,x-.10,y-s*.10,z-.04,.06); barn(k,x+.10,y-s*.06,z-.05,.055)
    her_arms(k,t,'skin',.15,.22,'bone',1.,'open' if o>=1 else '',deco)
    k.ball((.62,.50,.40),(-.62,0,.46),'skin'); k.ball((.50,.58,.40),(.20,0,.58),'skin',part=9)
    c,r=(-.40,0,.50),(.86,.66,.52); k.ball(r,c,'wall'); d=dome(c,r); big=((-.62,.26,.24),(-.18,-.30,.26),(-.86,-.20,.19),(.10,.24,.18))
    for x,y,s in big:
        z=d(x,y); k.cyl(s,s*.75,(x,y,z-.10),'bone',14,s*.16)
        for i in range(8): a=i/8*math.tau; k.pipe([(x+s*.98*cos(a),y+s*.98*sin(a),z-.08),(x+s*.2*cos(a),y+s*.2*sin(a),z-.10+s*.75)],.016,'wall',part=146)
    crust(k,c,r,26,12,.045,.10,.92,keep=lambda x,y:all(math.hypot(x-u,y-v)>q+.02 for u,v,q in big))
    for x,y,a in((-.40,-.02,.3),(-1.02,.12,2.6),(-.46,.50,1.7),(-.50,-.52,-1.8)):
        z=d(x,y)
        for j in(-.5,0,.5): k.pipe([(x,y,z-.05),(x+.12*cos(a),y+.12*sin(a),z+.14),(x+.25*cos(a+j),y+.25*sin(a+j),z+.24)],.032,'purple',part=147)
RAKE=0; SUNK=False
def head(k,t,x,z,s=.19):
    if SUNK: return sunk_head(k,t,x,z,s)
    face(k,x,0,z,s,mouth=False); strands(k,x-.16,z+.02,9,1.0,'hair',t,.036,.42)
def sunk_head(k,t,x,z,s):
    """the same face, grown over: her flesh has closed round it and the shells have started on it"""
    x-=.02; k.ball((.34,.36,.24),(x-.02,0,z-.16),'skin',part=9); face(k,x,0,z-.05,s*1.08,mouth=False)
    for i in range(18):
        a=i/18*math.tau; q=1+.10*sin(i*2.4); k.ball((.085,.085,.075),(x+.04+.235*q*cos(a),.20*q*sin(a),z+.0),'skin',part=9)
    for a,r in((.9,.05),(1.5,.04),(-2.2,.055),(-.6,.035)): barn(k,x+.04+.27*cos(a),.24*sin(a),z+.06,r)
    strands(k,x-.20,z+.06,9,1.0,'hair',t,.036,.42)
def jaw(k,t,o):
    """a real head: the skull tips back and a long under-jaw drops out from beneath it"""
    b=.24*o; f=1.16+.40*o; w=.36+.10*o
    L=smooth([(.40,-.40,.42),(.86,-w,.40),(f-.14,-w*.66,.38),(f,0,.38),(f-.14,w*.66,.38),(.86,w,.40),(.40,.40,.42)],26)
    worm(k,L,[.12]*len(L),'skin',part=150); k.ball((f-.56,w*.95,.10),(.56,0,.34),'maw',part=193)
    if o: k.pipe(smooth([(.66,0,.42),(.98,.03,.45),(f-.24,-.03+.05*S1(t),.44)],8),.13,'gut',part=192); k.pipe([(.84,0,.56),(f-.28,0,.565)],.014,'maw',part=191)
    for i in range(11):
        u=.16+.68*i/10; p=along(L,u); q=Vector((p.x-.16*(1 if .3<u<.7 else .2),p.y*.62,.60)); long=1+.5*(i%2)
        tooth(k,(p.x,p.y*.92,.46),tuple(Vector((p.x,p.y*.92,.46)).lerp(q,.62*long)),.045)
    k.ball((.46,.44,.27),(.62-b,0,.76),'skin',part=151); k.ball((.20,.33,.15),(.96-b,0,.72),'skin',part=151)                    # skull and upper lip
    for i in range(7): a=(i-3)*.36; x,y=.96-b+.17*cos(a),.31*sin(a); tooth(k,(x,y,.66),(x+.15*cos(a)*(.5+o*.5),y+.03*sin(a),.56),.042)
    for x,y,r in((.90,.24,.06),(.80,-.30,.07),(1.00,-.16,.045),(.66,.36,.055)): barn(k,x-b,y,.90-.3*abs(y),r)
    for i in(5,9,17,21): p=L[min(i,len(L)-1)]; barn(k,p[0],p[1]*1.12,.48,.05)
    head(k,t,.58-b*.9,1.02)
def split(k,t,o):
    """a snout with a seam down it, and the two halves swing apart"""
    k.ball((.42,.36,.10),(.74,0,.44),'maw',part=193)
    if o: k.ball((.20,.20,.08),(.60,0,.50),'gut',part=192); k.ball((.11,.12,.06),(.62,0,.57),'maw',part=191)
    for s in(-1,1):
        A=s*.62*o; H=(.42,s*.34); rot=lambda p:(H[0]+(p[0]-H[0])*cos(A)-(p[1]-H[1])*sin(A),H[1]+(p[0]-H[0])*sin(A)+(p[1]-H[1])*cos(A),p[2])
        P=smooth([(.40,s*.30,.58),(.74,s*.27,.60),(1.02,s*.20,.56),(1.26,s*.09,.48)],12); n=len(P); rs=[.27+(.26-.27)*min(1,i/(n*.4)) if i<n*.4 else .26-.17*((i-n*.4)/(n*.6)) for i in range(n)]
        worm(k,[rot(p) for p in P],rs,'skin',part=150+s)
        G=[rot((p[0],p[1]-s*r*.80,p[2]+.02)) for p,r in zip(P,rs)]; 
        if o:
            k.pipe(G[2:],.055,'gut',part=188+s)
            for i in range(7): u=.22+.74*i/6; a=along(G,u); q=rot((.44+.86*u,s*(.10-.34*o*(1 if i%2 else .7)),.60)); v=(Vector(q)-a); tooth(k,tuple(a),tuple(a+v.normalized()*(.24-.10*u)),.05)
        for u,l,r in((.25,.10,.075),(.5,.14,.055),(.42,-.02,.05),(.78,.05,.045)): p=along(P,u); barn(k,*rot((p[0],p[1]+s*l,0))[:2],p[2]+.25-.14*u,r)
    head(k,t,.34,1.0)
def wide(k,t,o):
    """no head at all: her whole front is the mouth, and it hangs open under her"""
    f=.74+.62*o; L=smooth([(.18,-.60,.42),(.50+.25*o,-.62,.36),(f-.06,-.34,.32),(f,0,.31),(f-.06,.34,.32),(.50+.25*o,.62,.36),(.18,.60,.42)],26)
    worm(k,L,[.115]*len(L),'skin',part=150); k.ball((f-.30,.60,.08),(.32,0,.28),'maw',part=193)
    if o:
        for i in range(5): y=(i-2)*.19; k.pipe([(.66,y,.37),(f-.16-.03*abs(i-2)**2,y*.86,.35)],.042,'gut',part=185+i%2)                # ridges running down the throat
        k.ball((.13,.40,.05),(.70,0,.37),'maw',part=191)
        for i in range(15): u=.12+.76*i/14; p=along(L,u); v=(Vector((.55,0,.5))-p); v.z=.10; tooth(k,(p.x,p.y,.40),tuple(Vector((p.x,p.y,.40))+v.normalized()*(.20 if i%2 else .13)),.045)
    k.ball((.34,.62,.25),(.42,0,.70),'skin',part=9)                                                                                     # the brow it hangs from
    for i in range(11): y=(i-5)*.105; x=.42+.32*math.sqrt(max(0,1-(y/.62)**2)); tooth(k,(x-.03,y,.62),(x+(.20 if i%2 else .13)*(.45+.55*o),y*1.02,.52),.045)
    for i in range(9): y=(i-4)*.125; x=.42+.27*math.sqrt(max(0,1-(y/.62)**2)); k.ball((.085,.075,.07),(x,y,.80),'wall',part=160+i%4)
    for u in(.2,.34,.63,.82): p=along(L,u); barn(k,p.x+.02,p.y*1.05,.42,.05)
    head(k,t,.36,1.02)
def feather(k,t,o):
    """a true barnacle: two shell plates part and long feathered legs rake the food in"""
    k.ball((.34,.34,.10),(.70,0,.42),'maw',part=193)
    if o: k.ball((.16,.15,.06),(.66,0,.50),'gut',part=192)
    for i in range(-3,4):
        if not o or not i: continue
        s=1 if i>0 else -1; q=abs(i); reach=(.66+.16*(3-q))*o*(1-RAKE*(.24+.24*S1(t,q*.12))); c=.16*S1(t,q*.15); B=(.72,s*.07*q,.50)
        C=smooth([B,(.72+reach*.5,s*(.13+.19*q*o),.60),(.72+reach*.95,s*(.12+.20*q*o+c*.2),.56),(.72+reach*1.16,s*(.02+.13*q*o),.46),(.72+reach*1.02,s*(-.02+.07*q),.42)],16)
        k.pipe(C,.034,'gut',part=170+i)
        for j in range(3,len(C)-1): a=Vector(C[j]); d=(Vector(C[j+1])-a).normalized(); m=Vector((d.y,-d.x,0))*s; [k.pipe([tuple(a),tuple(a+m*.11*w+d*.07)],.013,'gut',part=180+i) for w in(-1,1)]
    for s in(-1,1):
        A=s*.60*o; H=(.40,s*.30); rot=lambda p:(H[0]+(p[0]-H[0])*cos(A)-(p[1]-H[1])*sin(A),H[1]+(p[0]-H[0])*sin(A)+(p[1]-H[1])*cos(A),p[2])
        for j,(l,w) in enumerate(((.84,.27),(.68,.26),(.50,.23),(.32,.18))):                                                             # the plate, in growth rings
            c=rot((.38+l*.5,s*w*1.02,.50+.07*j)); k.ball((l*.52,w*.98,.20),c,'wall' if j%2==0 else 'bone',rz=A-s*.12,part=150+j+(s>0)*5)
        for u in(.0,.22,.44): k.pipe([rot((.42,s*(.16+u*.5),.86)),rot((.74,s*(.13+u*.6),.80)),rot((1.06,s*(.10+u*.42),.64))],.016,'wall',part=165)
    for i in range(9): a=(i-4)*.33; barn(k,.44+.10*cos(a)-.06,.56*sin(a),.84-.16*abs(sin(a)),.06)
    head(k,t,.30,1.04)
def make_m(v,t,o): 
    k=Kit(); body(k,t,o); globals()[v](k,t,o); k.obs=[(a,r,min(p,250)) for a,r,p in k.obs]; bpy.context.view_layer.update(); return k
def close(k,path,R):
    w,size,x=SHEETS['her']; n=Vector((0,1,1)).normalized(); Q=Matrix.Identity(4)
    for i in range(3):
        for j in range(3): Q[i][j]-=(1-1/math.sqrt(2))*n[i]*n[j]
    M=Q@Matrix.Rotation(math.radians(-62),4,'Z')@Matrix.Translation((-x,0,0))
    for o,_,_ in k.obs: o.data.transform(M@o.matrix_world); o.matrix_world=Matrix.Identity(4)
    save(pix(k.shoot(w*2,w*2,view='raid',size=size*2*1.04,yoff=.18),R),path,grid=False)
def frame_m(out,kind,i):
    global RAKE,SUNK
    SUNK=kind=='sunk'; w,size,x=SHEETS['her']; R=ramps_of('b')
    if i==13: return close(make_m('feather',.1,1),f'{out}/f_{kind}_big.png',R)
    t,o=(i/4,0) if i<4 else (0,(i-3)/5) if i<9 else ((i-9)/4,1); RAKE=i>=9
    save(pix(make_m('feather',t,o).shoot(w,w,view='top',light=(0,0,1),size=size,xoff=x),R),f'{out}/f_{kind}_{i}.png',grid=False)
def stitch(out):
    for kind in('on','sunk'): save(np.concatenate([load(f'{out}/f_{kind}_{i}.png') for i in range(13)],axis=1),f'{out}/f_{kind}.png',grid=False)
def main_m():
    a=sys.argv[sys.argv.index('--')+1:]; v,out=a[:2]
    if v=='stitch': return stitch(out)
    if a[2:3]==['frame']: return [frame_m(out,a[3],int(i)) for i in a[4:]]
    quick=len(a)>2; w,size,x=SHEETS['her']; R=ramps_of('b')
    S=[(i/4,0) for i in range(4)]+[(0,.5),(0,1),(.5,1)]
    if quick: S=[S[0],S[4],S[5]]
    sh=np.zeros((w,w*len(S),4),np.float32)
    for i,(t,o) in enumerate(S): sh[:,i*w:i*w+w]=pix(make_m(v,t,o).shoot(w,w,view='top',light=(0,0,1),size=size,xoff=x),R)
    save(sh,f'{out}/m_{v}.png',grid=False)
    close(make_m(v,.1,1),f'{out}/m_{v}_big.png',R); print('BUILT',v)
main_m()
