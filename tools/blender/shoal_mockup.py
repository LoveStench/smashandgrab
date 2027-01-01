"""MOCK-UP for docs/plans/shoal-looks.html, not in the game. The Shoal, three directions each (g grotesque, s streamline, b barnacles).
blender -b --factory-startup -P shoal_mockup.py -- <unit> <dir g|s|b> <out> [quick]"""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True
from kit import *
import random
from mathutils import Matrix
S1=lambda t,p=0:math.sin((t+p)*math.tau); cos,sin,pi=math.cos,math.sin,math.pi
R0=dict(
 g=dict(skin='2b2030 574259 8f7484 c9aca6 efdccb',skin2='2a1530 4e2850 7a4470 a8688e',bone='a8957a e0d0b0 f6ecd6',maw='0c0405 2a0a10 4a101c',gut='5a1420 8e2430 c24a4c e88a7c',eye='c8f078',hair='0e0c12 1c1822 2e2836',body='8a6a72 c0a09a e8ccbc f8e8d8',core='c86a1a ffb040 ffe08a fffbe0',glint='fffbe0'),
 s=dict(skin='060d16 0f1f2e 1b384c 32596f 6393a4',skin2='4a6674 86a6b0 c0d8d8 eef6f2',bone='a8c0c4 d8e8e8 ffffff',maw='04060a 14101c 3a1428',gut='5a1830 8e2c48 c2566c e8909a',eye='7ff0dc',hair='060a10 0e1822 1a2c3a',body='86a6b0 c0d8d8 e6f0ee ffffff',core='c87a1a ffc040 ffe89a fffbe0',glint='fffbe0'),
 b=dict(skin='1a2622 30463e 4f6c5c 7c9a7e b0c49c',skin2='4a1c14 7e3422 b45a34 de8e58',bone='8a7d66 c6b999 f2ead2',maw='0a0806 1c1410 30201a',gut='5a1c14 923c26 c86a3e eda36a',eye='8ff0c0',hair='14200e 263c18 3e6226 5f8c38',body='7c8a78 b0b89c dcdcc0 f4f2e0',wall='2e2a26 544c40 82765f b4a684 e0d5b2',core='c86a1a ffb040 ffe08a fffbe0',glint='fffbe0',purple='4a2444 7c3e68 b0608a dc96ac'))
def limb(k,pts,r0,r1,role,joints=True,part=None):
    n=len(pts)-1
    for i in range(n):
        r=r0+(r1-r0)*i/max(1,n-1 or 1); k.pipe([pts[i],pts[i+1]],r,role,part)
        if joints: k.ball((r*1.12,)*3,pts[i+1],role,part=part)
def worm(k,pts,rs,role,part=None):
    """balls strung along a path, close enough to read as one smooth body"""
    for a,b,ra,rb in zip(pts,pts[1:],rs,rs[1:]):
        d=(Vector(b)-Vector(a)).length; n=max(1,int(d/(max(min(ra,rb),.02)*.5)))
        for i in range(n): u=i/n; p=Vector(a).lerp(Vector(b),u); r=ra+(rb-ra)*u; k.ball((r,r,r),p,role,part=part or 200)
    k.ball((rs[-1],)*3,pts[-1],role,part=part or 200)
def hand(k,x,y,z,a,s,role='skin',nail='bone',n=4,spread=.34,curl=0,part=None,long=1.):
    """a human hand, palm down; a = way it points, s = palm radius"""
    k.ball((s,s*.92,s*.55),(x,y,z),role,rz=a,part=part); side=1 if y>=0 else -1
    for i in range(n+1):
        if i<n: b=a+(i-(n-1)/2)*spread; l=s*(2.1 if i in(1,2) else 1.75)*long
        else: b=a-side*1.35; l=s*1.5
        m=(x+cos(b)*l*.62,y+sin(b)*l*.62,z+.05); e=(x+cos(b+curl*side)*l,y+sin(b+curl*side)*l,z-.03)
        k.pipe([(x+cos(b)*s*.6,y+sin(b)*s*.6,z),m],s*.25,role,part); k.ball((s*.27,)*3,m,role,part=part); k.pipe([m,e],s*.2,role,part)
        if nail: k.ball((s*.2,s*.15,s*.14),(e[0],e[1],e[2]+s*.12),nail,rz=b,part=199)
def dome(c,r): return lambda x,y:c[2]+r[2]*math.sqrt(max(0,1-((x-c[0])/r[0])**2-((y-c[1])/r[1])**2))
def barn(k,x,y,z,r,h=1.1):
    k.cyl(r,r*h,(x,y,z-r*.3),'bone',9,r*.55,part=198); k.ball((r*.42,r*.42,r*.16),(x,y,z-r*.3+r*h),'maw',part=197)
def crust(k,c,r,n,seed,lo=.035,hi=.08,lim=.8,keep=None):
    g=random.Random(seed); f=dome(c,r); done=[]; tries=0
    while len(done)<n and tries<900:
        tries+=1; a=g.uniform(0,math.tau); q=math.sqrt(g.random())*lim; x=c[0]+r[0]*q*cos(a); y=c[1]+r[1]*q*sin(a); s=g.uniform(lo,hi)
        if keep and not keep(x,y): continue
        if any(math.hypot(x-u,y-v)<(s+w)*.95 for u,v,w in done): continue
        done.append((x,y,s)); barn(k,x,y,f(x,y),s,g.uniform(.9,1.5))
def beads(k,pts,r=.03): 
    for p in pts: k.ball((r,r,r),p,'eye',part=196)
def face(k,x,y,z,s,role='body',mouth=True,tilt=0):
    """a small, human, wrong face, looking up and forward"""
    k.ball((s*1.15,s*.9,s*.7),(x,y,z),role,rz=tilt)
    c,n=cos(tilt),sin(tilt); at=lambda f,l:(x+c*f-n*l,y+n*f+c*l)
    u=at(s*.72,0); k.ball((s*.55,s*.56,s*.46),(*u,z-s*.02),role,rz=tilt)                       # jaw
    for q in(-1,1): u=at(s*.22,q*s*.42); k.ball((s*.36,s*.31,s*.2),(*u,z+s*.58),'maw',part=195)
    if mouth: u=at(s*.92,0); k.ball((s*.22,s*.33,s*.16),(*u,z+s*.34),'maw',part=195)
def jaws(k,x,z,rx,ry,teeth,lip,n=18,flat=False,tooth='bone',inner=True):
    """the big mouth, seen from above: a ring of lip, a hole, teeth pointing in"""
    for i in range(28): a=i/28*math.tau; k.ball((.10,.10,.09),(x+rx*cos(a),ry*sin(a),z),lip,part=194)
    k.ball((rx,ry,.05),(x,0,z-.02),'maw',part=193)
    if inner: k.ball((rx*.42,ry*.42,.04),(x-.02,0,z+.02),'gut',part=192); k.ball((rx*.24,ry*.24,.04),(x-.02,0,z+.05),'maw',part=191)
    for row,(q,l) in enumerate(((.97,teeth),(.66,teeth*.7)) if not flat else ((.95,teeth),)):
        for i in range(n if row==0 else n-4):
            a=(i+.5*row)/(n if row==0 else n-4)*math.tau; ex=(x+rx*(q-l)*cos(a),ry*(q-l)*sin(a),z+.10); st=(x+rx*q*cos(a),ry*q*sin(a),z+.07)
            if flat: k.ball((.055,.075,.06),((ex[0]+st[0])/2,(ex[1]+st[1])/2,z+.10),tooth,rz=a,part=180+i%8)
            else:
                v=Vector(ex)-Vector(st); o=k.cyl(.06,v.length,(Vector(st)+Vector(ex))/2,tooth,7,0,rot=(0.001,0,0),part=190); o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
# ---------------------------------------------------------------- Tug: the shover
def tug_g(k,t):
    b=1+.03*S1(t); f=.05*S1(t)
    for s in(-1,1): limb(k,[(-.35,s*.24,.2),(-.52-f*s,s*.40,.16),(-.72-f*s,s*.34,.03)],.09,.06,'skin')
    k.ball((.40,.50*b,.34),(-.08,0,.38),'skin'); k.ball((.30,.34,.30),(.06,-.34,.50),'skin'); k.ball((.25,.27,.25),(.10,.36,.46),'skin'); k.ball((.20,.24,.18),(-.30,.16,.54),'skin2')
    for i in range(7): x=-.44+.10*i; k.ball((.05,.07,.06),(x,.05*sin(i*1.1),.70+.05*sin(i*.5)),'bone')
    for s,y in((-1,.34),(1,.34)):
        limb(k,[(.16,s*y,.46),(.40+f*s,s*.56,.38),(.58+f*s,s*.34,.24)],.12,.10,'skin'); hand(k,.64+f*s,s*.30,.20,0,.13,part=150+s,spread=.30)
    limb(k,[(.20,.02,.48),(.42-f,-.04,.40)],.08,.07,'skin2'); hand(k,.50-f,-.05,.34,.1,.10,'skin2',part=160)      # the one that should not be there
    face(k,.27,.14,.60,.12,tilt=.5)
    for x,y in((-.02,-.42),(.10,-.28),(-.14,-.30)): k.ball((.04,.04,.03),(x,y,.78-.3*abs(y+.34)),'gut')
def tug_s(k,t):
    w=.07*S1(t)
    worm(k,[(-.30,0,.34),(-.60,w*.5,.28),(-.86,w*1.4,.22)],[.26,.13,.05],'skin')
    for s in(-1,1): k.ball((.13,.05,.03),(-.92,w*1.5+s*.10,.20),'skin',rz=s*-.7)
    k.ball((.56,.48,.34),(-.02,0,.38),'skin',part=10); k.ball((.34,.55,.28),(.14,0,.40),'skin',part=10)
    k.ball((.15,.52,.20),(.44,0,.40),'hair')                                                 # the ram: one black hammer of a brow, scarred white
    for y,l in((-.30,.12),(-.24,.16),(.10,.14),(.32,.10)): k.pipe([(.42-l*.5,y,.585-.35*y*y),(.42+l*.6,y+.05,.56-.35*y*y)],.014,'skin2',part=170)
    face(k,.06,0,.70,.105,'skin2')                                                           # someone is still in there
    for s in(-1,1):
        limb(k,[(.02,s*.48,.30),(.28,s*(.66+w*.3),.24),(.52,s*.56,.18)],.10,.09,'skin'); hand(k,.58,s*.54,.17,s*-.25,.11,'skin',None,long=1.15,part=172+s)
        d=dome((.0,0,.40),(.56,.55,.30)); beads(k,[(.16-.13*i,s*(.30+.035*i-.014*i*i),d(.16-.13*i,.30)+.01) for i in range(5)],.032)
    k.ball((.22,.035,.09),(-.28,0,.66),'skin',part=11)
def tug_b(k,t):
    f=.06*S1(t)
    for s in(-1,1):
        for x,a in((-.30,2.5),(-.06,1.9)): limb(k,[(x,s*.34,.2),(x+.34*cos(a)+f*s*.5,s*(.34+.34*sin(a)),.2),(x+.46*cos(a)+f*s,s*(.40+.42*sin(a)),.0)],.06,.04,'skin2')
        limb(k,[(.20,s*.34,.3),(.44+f*s,s*.52,.26),(.60+f*s,s*.36,.18)],.11,.11,'skin2'); k.ball((.17,.19,.15),(.66+f*s,s*.30,.18),'wall'); barn(k,.64+f*s,s*.36,.30,.055); barn(k,.72+f*s,s*.24,.27,.045)
    k.ball((.14,.15,.12),(.44,0,.34),'body'); [k.ball((.032,.032,.03),(.49,s*.06,.45),'maw') for s in(-1,1)]
    c,r=(-.06,0,.26),(.54,.55,.50); k.ball(r,c,'wall'); d=dome(c,(r[0]*1.02,r[1]*1.02,r[2]*1.02)) 
    for i in range(11):
        a=i/11*math.tau+.2; k.pipe([(c[0]-.06+.5*q*cos(a),.5*q*sin(a),d(c[0]-.06+.5*q*cos(a),.5*q*sin(a))-.005) for q in(.25,.5,.75,.98)],.026,'bone' if i%3==0 else 'wall',part=20+i)
    k.ball((.10,.10,.06),(c[0]-.06,0,d(c[0]-.06,0)),'bone'); crust(k,c,r,15,4,.045,.09,.86,keep=lambda x,y:math.hypot(x+.12,y)>.16)
    for a in(2.5,3.1,3.7): k.pipe([(-.50,.16*(a-3.1)*2,.34),(-.66,.3*(a-3.1)+.04*S1(t,a),.2),(-.86,.5*(a-3.1)+.08*S1(t,a),.06)],.032,'hair')
# ---------------------------------------------------------------- Gaffer: the hooker
def hookpts(x,y,s,r,z=.2,n=9,a0=-.5,a1=3.5): return [(x+r*sin(a0+(a1-a0)*i/n),y+s*r*(1-cos(a0+(a1-a0)*i/n))*-.9,z) for i in range(n+1)]
def gaffer_g(k,t):
    f=.07*S1(t)
    for s in(-1,1): limb(k,[(-.42,s*.09,.28),(-.60+f*s,s*.24,.2),(-.86+f*s,s*.14,.03)],.055,.04,'skin')
    k.ball((.15,.13,.12),(-.40,0,.32),'skin'); k.ball((.28,.17,.17),(-.10,0,.38),'skin')
    for i in range(5): x=-.28+.09*i; k.pipe([(x-.04,-.17,.38),(x,-.07,.535),(x,.07,.535),(x-.04,.17,.38)],.02,'bone',part=30+i)
    for i in range(6): k.ball((.03,.03,.03),(-.46+.11*i,0,.47+.08*sin(i*.55)),'bone')
    for s in(-1,1):                                                                          # two elbows each, and the forearm bone splits out as the hook
        g=f*s; limb(k,[(.08,s*.16,.42),(.12+g,s*.46,.44),(.42+g,s*.58,.38),(.60+g,s*.36,.30)],.062,.042,'skin'); k.ball((.07,.06,.05),(.62+g,s*.35,.30),'gut')
        h=[(.62+g+.34*sin(a),s*(.35-.16+.16*cos(a)*1.0),.30) for a in(0,.5,1.,1.5,2.,2.5,3.)]; k.pipe([(p[0],p[1],p[2]) for p in h],.034,'bone'); k.pipe(h[-2:],.02,'bone')
        for j in(-.3,.15): k.pipe([(.60+g,s*.38,.32),(.72+g,s*(.46+j*.15),.30),(.80+g,s*(.48+j*.3),.24)],.02,'skin')
    k.pipe([(.14,0,.44),(.28,.02,.46)],.06,'skin'); face(k,.36,.02,.48,.125); k.ball((.05,.06,.03),(.53,.02,.42),'gut')
def gaffer_s(k,t):
    w=[.09*S1(t,-i*.14)*i/3 for i in range(6)]
    worm(k,[(.26,0,.36),(.05,0,.36),(-.25,w[2],.32),(-.55,w[3],.27),(-.85,w[4],.22),(-1.1,w[5],.18)],[.09,.145,.115,.08,.05,.02],'skin')
    k.ball((.22,.09,.10),(.36,0,.37),'skin2'); k.ball((.09,.045,.05),(.55,0,.35),'skin2')
    for s in(-1,1):
        k.ball((.035,.03,.03),(.36,s*.075,.45),'maw'); g=.05*S1(t)*s
        limb(k,[(.10,s*.10,.38),(.02+g,s*.44,.42),(.50+g,s*.50,.36)],.042,.034,'skin',part=40+s)
        k.pipe([(.50+g,s*.50,.36),(.70+g,s*.48,.34),(.86+g,s*.38,.32),(.90+g,s*.24,.30),(.80+g,s*.13,.28),(.70+g,s*.12,.27)],.032,'skin2',part=44+s); k.ball((.04,)*3,(.50+g,s*.50,.37),'skin2')
        k.ball((.10,.02,.05),(-.30,w[2]+s*.11,.33),'skin',rz=s*.6)
    beads(k,[(.02-.2*i,[0,0,w[2],w[3],w[4]][i],.505-.05*i) for i in range(5)],.026)
def gaffer_b(k,t):
    f=.06*S1(t)
    for s in(-1,1):
        for i,(x,a) in enumerate(((.02,1.5),(-.14,1.9),(-.30,2.35))): g=f*(1 if (i%2)^(s>0) else -1); limb(k,[(x,s*.10,.3),(x+.28*cos(a)+g,s*(.10+.30*sin(a)),.4),(x+.52*cos(a)+g,s*(.10+.52*sin(a)),.0)],.035,.024,'wall')
    worm(k,[(.10,0,.34),(-.14,0,.34),(-.38,0,.30),(-.56,.05*S1(t),.24)],[.14,.16,.12,.06],'skin2'); 
    c,r=(-.12,0,.32),(.30,.19,.20); k.ball(r,c,'wall'); crust(k,c,r,7,8,.035,.065,.85)
    face(k,.24,0,.42,.10,mouth=False); 
    for j in(-1,0,1): k.pipe([(.32,j*.05,.40),(.42,j*.08+.03*S1(t,j*.2),.32),(.50,j*.08,.22)],.018,'hair')
    for s,z in((-1,1.0),(1,.62)):                                                            # one great claw, one small
        g=f*s; limb(k,[(.10,s*.14,.36),(.16+g,s*.42,.42),(.42+g,s*(.52+.04*z),.36)],.06*z+.02,.05*z+.02,'skin2'); k.ball((.13*z,.11*z,.11*z),(.46+g,s*.54,.36),'wall'); barn(k,.44+g,s*.57,.36+.10*z,.05*z)
        q=[(.50+g+.42*z*sin(a),s*(.54-.20*z*(1-cos(a))),.34) for a in(0,.45,.9,1.35,1.8,2.3,2.8)]
        for i in range(6): k.pipe(q[i:i+2],(.070-.009*i)*z,'bone' if i>2 else 'wall',part=60+(i>2)+(s>0)*2)
# ---------------------------------------------------------------- Netter: the net
def sheet_(k,pts,z,role,th=.03,part=None):
    m=bpy.data.meshes.new('w'); n=len(pts); m.from_pydata([(x,y,z+q) for x,y,q in pts]+[(x,y,z+q-th) for x,y,q in pts],[],[list(range(n)),list(range(2*n-1,n-1,-1))]+[[i,i+n,(i+1)%n+n,(i+1)%n] for i in range(n)])
    o=bpy.data.objects.new('w',m); k.sc.collection.objects.link(o); k.reg(o,role,part); return o
def netter_g(k,t):
    f=.05*S1(t)
    for s in(-1,1):
        tips=[(.34+f,s*.98),(.12+f*.6,s*1.02),(-.14,s*.92),(-.40-f*.5,s*.70)]
        edge=[(.10,s*.10,.0),(.24,s*.52,.0),(tips[0][0],tips[0][1],0),(.16,s*.86,0),(tips[1][0],tips[1][1],0),(-.04,s*.80,0),(tips[2][0],tips[2][1],0),(-.24,s*.64,0),(tips[3][0],tips[3][1],0),(-.44,s*.40,0),(-.46,s*.10,0)]
        sheet_(k,edge,.30,'skin2'); limb(k,[(.10,s*.12,.38),(.20,s*.42,.40),(.10,s*.62,.38)],.055,.04,'skin')
        for x,y in tips: k.pipe([(.10,s*.62,.37),((.10+x)/2+.03,(s*.62+y)/2,.37),(x,y,.32)],.022,'skin',part=70+s); k.ball((.03,.03,.03),(x,y,.33),'bone',part=199)
        for a,b in(((.0,.20),(-.20,.52)),((-.14,.18),(-.36,.44)),((-.02,.34),(.02,.74))): k.pipe([(a[0],s*a[1],.325),((a[0]+b[0])/2+.04,s*(a[1]+b[1])/2,.33),(b[0],s*b[1],.32)],.012,'gut',part=74)
        limb(k,[(-.44,s*.07,.32),(-.62,s*(.16+f),.24),(-.82,s*.12,.1)],.045,.03,'skin')
    k.ball((.28,.14,.13),(-.14,0,.38),'skin')
    for i in range(5): x=-.28+.08*i; k.pipe([(x-.03,-.14,.40),(x,0,.52),(x-.03,.14,.40)],.018,'bone',part=80+i)
    face(k,.26,0,.44,.13); 
def netter_s(k,t):
    f=.10*S1(t)
    for s in(-1,1):
        P=[(.44,.10),(.36,.34),(.16,.66),(-.06+f*.5,.98),(-.14+f*.5,1.03),(-.20,.80),(-.30,.50),(-.40,.22),(-.48,.06)]
        sheet_(k,[(x,s*y,.05*sin(y*2)+f*.6*y*y) for x,y in P],.34,'skin',.05,part=90)
        k.pipe([(.44,s*.10,.37),(.36,s*.34,.385),(.16,s*.66,.39+f*.3),(-.06+f*.5,s*.98,.38+f*.6)],.03,'skin2',part=91)
        beads(k,[(.20-.09*i,s*(.24+.15*i),.43+f*.6*(.24+.15*i)**2) for i in range(5)],.027)
        k.pipe([(.44,s*.10,.36),(.58,s*.13,.34),(.66,s*.08,.32)],.035,'skin2'); k.ball((.03,.03,.03),(.40,s*.15,.43),'maw')
    k.ball((.46,.17,.13),(-.02,0,.37),'hair',part=92); face(k,.24,0,.46,.10,'skin2'); w=.10*S1(t,-.3); k.pipe([(-.44,0,.34),(-.70,w*.4,.30),(-.96,w,.26),(-1.18,w*.4,.22)],.022,'skin'); beads(k,[(-.1,0,.51),(-.24,0,.48),(-.7,w*.4,.33)],.026)
def netter_b(k,t):
    f=.05*S1(t)
    for s in(-1,1):                                                                          # sea fan: struts and cross threads, and you can see the floor through it
        C=(.06,s*.12); A=[1.05,1.35,1.65,1.95,2.25,2.6]; L=[.92,1.0,.98,.90,.78,.60]; P=lambda a,l:(C[0]+l*cos(a)+f*l,C[1]+s*l*sin(a)*.92,.32)
        for a,l in zip(A,L): k.pipe([P(a,.05),P(a,l*.5),P(a+.05,l)],.032,'purple',part=100+s)
        for q in(.34,.54,.74,.93): k.pipe([P(a+.03*(j%2),l*q) for j,(a,l) in enumerate(zip(A,L))],.019,'purple',part=104+s)
        for a,l in list(zip(A,L))[:5:2]: barn(k,*P(a+.05,l)[:2],.34,.05)
        limb(k,[(.10,s*.10,.34),(.28+f,s*.24,.32),(.44+f,s*.16,.24)],.045,.035,'skin2')
    c,r=(-.10,0,.32),(.38,.18,.20); k.ball(r,c,'wall'); crust(k,c,r,9,3,.035,.07,.88); face(k,.28,0,.40,.11,mouth=False)
    for j in(-1,0,1): k.pipe([(-.44,j*.06,.3),(-.62,j*.10+.04*S1(t,j*.2),.22),(-.80,j*.10+.07*S1(t,j*.2-.2),.08)],.026,'hair')
# ---------------------------------------------------------------- Lantern: the bait
def bulb(k,x,y,z,r): k.ball((r,r,r),(x,y,z),'core'); k.ball((r*.45,)*3,(x-.01,y,z+r*.7),'glint')
def lantern_g(k,t):
    b=1+.07*S1(t)
    for s in(-1,1): limb(k,[(-.14,s*.10,.30),(-.20,s*.28,.28),(-.02+.04*S1(t)*s,s*.34,.18)],.035,.025,'skin'); hand(k,.02+.04*S1(t)*s,s*.34,.16,0,.045,nail=None,part=110+s); limb(k,[(-.36,s*.06,.26),(-.50,s*(.14+.03*S1(t)),.2),(-.64,s*.08,.1)],.03,.022,'skin')
    worm(k,[(.0,0,.34),(-.18,0,.32),(-.38,0,.28)],[.10,.10,.065],'skin'); [k.ball((.022,.03,.03),(-.10-.07*i,0,.43-.02*i),'bone') for i in range(4)]
    r=.25*b; x=.26                                                                            # the whole head has swollen into the lamp; what is left of a face hangs off the front
    bulb(k,x,0,.42,r)
    for a in(.5,1.3,2.2,3.3,4.1,5.1,5.9): k.pipe([(x+r*1.0*cos(a),r*1.0*sin(a),.42),(x+r*.80*cos(a+.2),r*.80*sin(a+.2),.42+r*.64),(x+r*.52*cos(a),r*.52*sin(a),.42+r*.88)],.016,'gut',part=112)
    for i in range(16): a=i/16*math.tau; k.ball((.045,.045,.05),(x+r*.98*cos(a),r*.98*sin(a),.38),'skin',part=113)
    k.ball((.07,.10,.06),(x+r+.03,0,.40),'body'); [k.ball((.022,.02,.02),(x+r+.05,q*.045,.455),'maw') for q in(-1,1)]
def lantern_s(k,t):
    w=.07*S1(t); y=.10*S1(t,.1)
    worm(k,[(.06,0,.34),(-.10,0,.34),(-.34,w*.5,.30),(-.56,w,.26)],[.10,.135,.08,.03],'skin')
    for s in(-1,1): k.ball((.13,.03,.05),(-.64,w*1.1+s*.08,.25),'skin2',rz=-s*.55); k.ball((.11,.03,.08),(-.06,s*.17,.32),'skin2',rz=s*-.9)
    face(k,.10,0,.38,.095,'skin2')
    for s in(-1,1): limb(k,[(-.02,s*.10,.30),(.06,s*.26,.26),(.20+.04*S1(t)*s,s*.24,.2)],.028,.02,'skin'); hand(k,.22+.04*S1(t)*s,s*.24,.2,0,.035,'skin2',None,part=174+s)
    k.pipe([(-.06,0,.46),(.08,y*.1,.60),(.28,y*.5,.64),(.44,y,.56)],.022,'skin2'); bulb(k,.50,y,.50,.15); beads(k,[(-.16,0,.465),(-.28,w*.3,.42),(-.4,w*.6,.36)],.024)
def lantern_b(k,t):
    f=.04*S1(t)
    for s in(-1,1):
        for i,(x,a) in enumerate(((.18,1.0),(.04,1.5),(-.10,2.0))): g=f*(1 if (i+(s>0))%2 else -1); limb(k,[(x,s*.10,.18),(x+.20*cos(a)+g,s*(.10+.24*sin(a)),.24),(x+.34*cos(a)+g,s*(.10+.38*sin(a)),.0)],.032,.022,'skin2')
    k.ball((.16,.13,.12),(.22,0,.24),'skin2'); face(k,.33,0,.28,.075,mouth=False)
    for i in range(9): a=i*.72; q=.27*(1-i*.085); k.ball((.19*(1-i*.07),)*2+(.17*(1-i*.06),),(-.14-.04*i+q*.42*cos(a),q*.42*sin(a),.30+.008*i),'wall',part=120+i%3)   # a whelk, and the lamp lives in it
    bulb(k,.02,0,.46,.155)
    for i in range(12): a=i/12*math.tau; k.ball((.045,.045,.05),(.02+.165*cos(a),.165*sin(a),.47),'bone',part=124)
    barn(k,-.30,.14,.42,.05); barn(k,-.20,-.19,.40,.055); barn(k,-.40,-.05,.38,.042); barn(k,-.05,.24,.34,.04)
# ---------------------------------------------------------------- Second pass on two of the Barnacles: people first, shells second
def weed(k,x,z,n,l,t,r=.028,w=.2):
    for i in range(n): b=(i-(n-1)/2)/(n-1)*2; q=l*(.8+.2*((i*7)%5)/4); k.pipe([(x,b*.07,z),(x-.35*q,b*w*.8,z+.05),(x-.7*q,b*w+.03*S1(t,i*.13),z),(x-q,b*w*1.1+.05*S1(t,i*.13-.2),z-.08)],r,'hair',part=140+i%3)
def crab_legs(k,t,at,y,l,r0,z=.26):
    """jointed crab legs: up to a knee, then down to a pale point; neighbours step in turn"""
    for s in(-1,1):
        for i,(x,a) in enumerate(at):
            a+=.16*S1(t,(i+(s>0))*.5); K=(x+l*.52*cos(a),s*(y+l*.52*sin(a)),z+.20); a2=a+.34; F=(K[0]+l*.56*cos(a2),K[1]+s*l*.56*sin(a2),.05); M=tuple((u*.45+v*.55) for u,v in zip(K,F))
            limb(k,[(x,s*y*.7,z),K],r0,r0,'skin2',part=170+i*2+(s>0)); k.pipe([K,M],r0*.78,'skin2',180+i*2+(s>0)); k.pipe([M,F],r0*.50,'bone',188+i%2)
def tug_b3(k,t): tug_b2(k,t,True)
def gaffer_b3(k,t): gaffer_b2(k,t,True)
def tug_b2(k,t,crab=False):
    """a huge hunched back under a limpet shell, leaning its weight on two great human arms"""
    f=.05*S1(t)
    if crab: crab_legs(k,t,((-.14,1.75),(-.32,2.15),(-.48,2.62)),.40,.62,.075)
    for s in(-1,1):
        if not crab: limb(k,[(-.40,s*.20,.24),(-.62-f*s,s*.36,.18),(-.84-f*s,s*.27,.05)],.10,.07,'skin'); k.ball((.10,.06,.05),(-.92-f*s,s*.28,.05),'skin',rz=s*.3)
        k.ball((.25,.22,.22),(.14,s*.42,.42),'skin',part=9)                                                         # shoulders like boulders
        limb(k,[(.16,s*.46,.42),(.40+f*s,s*.66,.36),(.66+f*s,s*.44,.20)],.155,.13,'skin'); hand(k,.74+f*s,s*.38,.18,s*-.28,.18,part=150+s,spread=.32,long=.80)
        for u,v,z,q in((.34,.68,.50,.06),(.45,.62,.47,.05),(.27,.60,.54,.045),(.56,.53,.38,.045)): barn(k,u+f*s,s*v,z,q)
    k.ball((.46,.46,.34),(-.06,0,.36),'skin',part=9)
    c,r=(-.20,0,.34),(.42,.46,.44); k.ball(r,c,'wall'); d=dome(c,(r[0]*1.02,r[1]*1.02,r[2]*1.02))
    for i in range(11): a=i/11*math.tau+.2; k.pipe([(c[0]-.05+.40*q*cos(a),.43*q*sin(a),d(c[0]-.05+.40*q*cos(a),.43*q*sin(a))-.005) for q in(.25,.5,.75,.96)],.024,'bone' if i%3==0 else 'wall',part=20+i)
    crust(k,c,r,11,4,.04,.08,.86,keep=lambda x,y:x<-.12 or abs(y)>.22)
    k.ball((.17,.16,.14),(.34,0,.56),'skin',part=9); face(k,.38,0,.68,.125,mouth=False); weed(k,.27,.80,7,.55,t)
def gaffer_b2(k,t,crab=False):
    """a starved, stretched swimmer: one endless human arm reaching, the other grown into a shell hook"""
    f=.06*S1(t)
    if crab: crab_legs(k,t,((-.06,1.72),(-.18,1.98),(-.30,2.28),(-.42,2.62)),.14,.62,.042); k.ball((.12,.09,.08),(-.54,0,.27),'wall',part=46); k.ball((.08,.06,.06),(-.66,0,.25),'bone',part=47)
    else:
      for s in(-1,1): limb(k,[(-.42,s*.08,.26),(-.66+f*s,s*.20,.20),(-.94+f*s,s*.11,.08)],.058,.042,'skin'); k.ball((.09,.04,.035),(-1.02+f*s,s*.11,.07),'skin')
    k.ball((.14,.12,.11),(-.38,0,.29),'skin',part=9); k.ball((.27,.17,.16),(-.10,0,.35),'skin',part=9); k.ball((.12,.24,.11),(.06,0,.38),'skin',part=9)
    for i in range(4): x=-.28+.085*i; k.pipe([(x-.04,-.16,.36),(x,-.06,.50),(x,.06,.50),(x-.04,.16,.36)],.017,'skin2' if 0 else 'body',part=30+i)
    for i in range(5): x=.02-.115*i; k.ball((.085,.125-.012*i,.07),(x,0,.50-.022*i),'wall' if i%2==0 else 'bone',part=40+i)       # shell plates down the spine
    for x,y,q in((.06,-.20,.075),(-.02,-.13,.055),(-.14,-.10,.05),(.13,-.28,.05),(-.34,.05,.05),(-.25,.11,.04)): barn(k,x,y,.49-abs(y)*.25,q)
    limb(k,[(.08,.20,.40),(.16+f,.52,.42),(.56+f,.50,.34)],.060,.046,'skin'); hand(k,.62+f,.49,.32,-.35,.078,part=151,spread=.34,long=1.35)
    limb(k,[(.08,-.20,.40),(.14-f,-.50,.42),(.42-f,-.56,.38)],.075,.07,'skin'); k.ball((.12,.12,.11),(.46-f,-.56,.37),'wall',part=60)
    q=smooth_hook(f)
    for i in range(len(q)-1): k.pipe(q[i:i+2],.085-.0062*i,'wall' if i<5 else 'bone',part=60+i%2 if i<5 else 64)
    for i in(1,3): barn(k,q[i][0],q[i][1]-.03,.42,.045)
    k.pipe([(.14,0,.41),(.24,0,.44)],.07,'skin'); face(k,.30,0,.48,.11,mouth=False); weed(k,.22,.58,5,.30,t,.022,.12)
def netter_b3(k,t):
    """arms flung wide, a sea fan grown from each: the arm is the front edge and the hand grips the tip"""
    f=.05*S1(t); crab_legs(k,t,((-.34,2.62),(-.44,2.86),(-.52,3.06)),.12,.58,.045,.20)
    for s in(-1,1):
        C=(.04,s*.14); A=[1.38,1.64,1.90,2.16,2.42]; L=[1.0,1.06,1.04,.98,.86]; P=lambda a,l:(C[0]+l*cos(a)+f*l,C[1]+s*l*sin(a)*.92,.33)
        for a,l in zip(A,L): k.pipe([P(a,.05),P(a,l*.5),P(a+.05,l)],.032,'purple',part=100+s)
        for q in(.34,.54,.74,.93): k.pipe([P(a+.03*(j%2),l*q) for j,(a,l) in enumerate(zip(A,L))],.019,'purple',part=104+s)
        k.ball((.12,.11,.11),(.06,s*.17,.38),'skin',part=9); limb(k,[(.06,s*.17,.40),(.20+f*.6,s*.58,.44),(.25+f,s*.98,.40)],.070,.052,'skin'); hand(k,.25+f,s*1.03,.40,s*1.75,.085,part=150+s,spread=.34,long=1.0)
        for u,v,q in((.19,.50,.045),(.24,.72,.038),(.12,.34,.04)): barn(k,u+f*v,s*v,.49,q)
    k.ball((.34,.16,.17),(-.16,0,.34),'skin',part=9)
    for i in range(5): x=-.04-.115*i; k.ball((.085,.135-.012*i,.07),(x,0,.50-.024*i),'wall' if i%2==0 else 'bone',part=40+i)
    for x,y,q in((-.10,-.12,.045),(-.24,.11,.04),(-.36,-.07,.035)): barn(k,x,y,.46,q)
    k.pipe([(.08,0,.41),(.20,0,.44)],.075,'skin'); face(k,.27,0,.48,.12,mouth=False); weed(k,.18,.59,5,.30,t,.024,.13)
def lantern_b3(k,t):
    """small enough to pity: a crawling thing on two thin hands, with the light living in the shell on its back"""
    f=.05*S1(t); crab_legs(k,t,((-.02,1.70),(-.14,2.10),(-.26,2.55)),.12,.44,.036,.14)
    for s in(-1,1): limb(k,[(.14,s*.10,.24),(.24+f*s,s*.27,.24),(.42+f*s,s*.20,.12)],.042,.032,'skin'); hand(k,.46+f*s,s*.19,.11,s*-.15,.055,part=150+s,spread=.34,long=1.1)
    k.ball((.20,.15,.14),(.10,0,.22),'skin',part=9); face(k,.29,0,.30,.10,mouth=False)
    for i in range(9): a=i*.72; q=.27*(1-i*.085); k.ball((.19*(1-i*.07),)*2+(.17*(1-i*.06),),(-.20-.04*i+q*.42*cos(a),q*.42*sin(a),.30+.008*i),'wall',part=120+i%3)
    bulb(k,-.06,0,.46,.155)
    for i in range(12): a=i/12*math.tau; k.ball((.045,.045,.05),(-.06+.165*cos(a),.165*sin(a),.47),'bone',part=124)
    for x,y,z,q in((-.36,.14,.42,.05),(-.26,-.19,.40,.055),(-.46,-.05,.38,.042),(-.11,.24,.34,.04)): barn(k,x,y,z,q)
def smooth_hook(f): return [(.48-f+.42*sin(a),-.56+.21*(1-cos(a)),.36) for a in [i*.265 for i in range(12)]]
# ---------------------------------------------------------------- Her
def walk(t,i): a=S1(t,i*.5); return .20*a
def her_arms(k,t,role,r,sz,nail,long,st,deco=None,back=True):
    op=st=='open'
    for s in(-1,1):
        f=walk(t,s>0) if not op else 0; fx,fy=(1.12+f,s*1.02) if not op else(1.18,s*1.16); ex,ey=.52+f*.4,s*1.18
        limb(k,[(.30,s*.44,.62),(ex,ey,.70),(fx,fy,.18)],r,r*.82,role); hand(k,fx+.06,fy,.14,s*(-.16 if not op else .1),sz,role,nail,part=130+s,long=long)
        if deco: deco(ex,ey,.70+r,s)
        if back: f=walk(t,s<0) if not op else 0; limb(k,[(-.66,s*.30,.48),(-.80+f*.4,s*.92,.56),(-1.16+f,s*.86,.14)],r*.84,r*.66,role); hand(k,-1.14+f,s*.90,.12,pi-s*.5 if 0 else s*1.9,sz*.74,role,nail,part=134+s,long=long)
def strands(k,x,z,n,l,role,t,r=.024,w=.30,lift=.1):
    for i in range(n): b=(i-(n-1)/2)/(n-1)*2; q=l*(.8+.2*((i*7)%5)/4); k.pipe([(x,b*.16,z),(x-.3*q,b*w,z+lift),(x-.68*q,b*w*1.25+.04*S1(t,i*.13),z+lift*.3),(x-q,b*w*1.35+.08*S1(t,i*.13-.2),z-.10)],r,role,part=140+i%4)
def her_g(k,t,st):
    op=st=='open'; her_arms(k,t,'skin',.155,.22,'bone',1.,st)
    for s,x,y in((1,-.12,.62),(-1,-.34,.60),(-1,.10,.66)): limb(k,[(x,s*.44,.66),(x+.10,s*(y+.10),.66),(x+.28,s*(y+.02+.03*S1(t,x)),.56)],.055,.04,'skin2'); hand(k,x+.32,s*(y+.01),.55,.2,.07,'skin2',None,part=144)   # arms that never finished growing
    k.ball((.72,.50,.42),(-.52,0,.52),'skin'); k.ball((.60,.62,.46),(.14,0,.60),'skin'); k.ball((.30,.34,.22),(-.72,-.18,.74),'skin2'); k.ball((.26,.24,.2),(-.16,.34,.84),'skin')
    for i in range(6): x=-.95+.17*i; w=.30+.16*sin(i*.55); k.pipe([(x-.05,-w,.72+.05*i),(x,-.05,.96+.03*i),(x,.05,.96+.03*i),(x-.05,w,.72+.05*i)],.03,'skin2',part=145)
    for i in range(10): x=-1.06+.145*i; k.ball((.065,.085,.07),(x,.03*sin(i),.90+.19*sin(i*.3)),'bone')
    if op: jaws(k,.86,.78,.50,.60,.24,'gut',20,True); face(k,.20,0,1.06,.20)
    else: k.pipe([(.60,-.26,.94),(.74,0,.90),(.60,.26,.94)],.03,'gut'); face(k,.82,0,.86,.22)
    strands(k,.10 if op else .74,1.12 if op else 1.02,11,.95,'hair',t,.022)
def her_s(k,t,st):
    op=st=='open'; her_arms(k,t,'skin',.115,.19,None,1.25,st); w=.10*S1(t)
    worm(k,[(.30,0,.60),(-.20,0,.60),(-.70,w*.3,.52),(-1.20,w*.8,.42),(-1.70,w*1.4,.32),(-2.05,w*1.2,.26)],[.40,.44,.34,.21,.10,.04],'skin')
    for s in(-1,1): k.ball((.24,.05,.05),(-2.05,w*1.3+s*.14,.25),'skin2',rz=-s*.6); k.ball((.34,.05,.06),(-.28,s*.46,.60),'skin2',rz=-s*.35)
    k.ball((.62,.05,.22),(-.35,0,.94),'skin')
    for s in(-1,1): beads(k,[(.24-.20*i,s*(.27-.012*i*i*.6)+w*.3*(i>4),.985-.018*i*i*.62) for i in range(8)],.038)
    if op:
        jaws(k,.84,.76,.48,.54,.40,'skin2',22); k.ball((.30,.17,.13),(.16,0,1.02),'body'); ex,ez=.24,1.12
    else: k.ball((.40,.25,.22),(.66,0,.72),'body'); k.ball((.16,.14,.12),(.96,0,.66),'body'); ex,ez=.80,.90
    for s in(-1,1): k.ball((.095,.06,.05),(ex,s*.10,ez),'maw',rz=-s*.35)
    strands(k,ex-.20,ez,9,1.25,'hair',t,.026,.20,.06)
def her_b(k,t,st):
    op=st=='open'
    def deco(x,y,z,s): barn(k,x,y,z-.02,.085); barn(k,x-.10,y-s*.10,z-.04,.06); barn(k,x+.10,y-s*.06,z-.05,.055)
    her_arms(k,t,'skin',.15,.22,'bone',1.,st,deco)
    k.ball((.62,.50,.40),(-.62,0,.46),'skin'); k.ball((.50,.58,.40),(.20,0,.58),'skin'); c,r=(-.40,0,.50),(.86,.66,.52); k.ball(r,c,'wall'); d=dome(c,r)
    for x,y,s in((-.62,.26,.24),(-.18,-.30,.26),(-.86,-.20,.19),(.10,.24,.18)):                # limpets as big as plates
        z=d(x,y); k.cyl(s,s*.75,(x,y,z-.10),'bone',14,s*.16); [k.pipe([(x+s*.98*cos(a),y+s*.98*sin(a),z-.08),(x+s*.2*cos(a),y+s*.2*sin(a),z-.10+s*.75)],.016,'wall',part=146) for a in [i/8*math.tau for i in range(8)]]
    crust(k,c,r,26,12,.045,.10,.92,keep=lambda x,y:all(math.hypot(x-u,y-v)>q for u,v,q in((-.62,.26,.26),(-.18,-.30,.28),(-.86,-.20,.21),(.10,.24,.20))))
    for x,y,a in((-.40,-.02,.3),(-1.02,.12,2.6),(-.46,.50,1.7),(-.50,-.52,-1.8)):              # coral
        z=d(x,y)
        for j in(-.5,0,.5): k.pipe([(x,y,z-.05),(x+.12*cos(a),y+.12*sin(a),z+.14),(x+.25*cos(a+j),y+.25*sin(a+j),z+.24)],.032,'purple',part=147)
    if op:
        jaws(k,.86,.76,.50,.60,.34,'gut',16); [k.ball((.13,.11,.07),(.86+.60*cos(a),.70*sin(a),.80),'wall',rz=a,part=150+i%3) for i,a in enumerate([j/14*math.tau for j in range(14)])]; face(k,.24,0,1.04,.19,mouth=False)
    else: face(k,.80,0,.84,.21); [k.ball((.12,.10,.08),(.62+.05*abs(q),q*.16,.92-.04*abs(q)),'wall',part=150+i%3) for i,q in enumerate((-2,-1,0,1,2))]
    strands(k,.06 if op else .62,1.06,9,1.0,'hair',t,.036,.42)
# unit: frame px, size, camera x
SHEETS=dict(tug=(64,.92,-.02),gaffer=(64,.88,-.06),netter=(96,1.0,-.08),lantern=(64,1.0,-.04),her=(160,1.0,-.18))
def ramps_of(d): r=ramps(); r.update({a:[hx(c) for c in b.split()] for a,b in R0[d[0]].items()}); return r
def make(u,d,t,st=''):
    k=Kit(); f=globals()[u+'_'+d]; f(k,t,st) if u=='her' else f(k,t); k.obs=[(o,r,min(p,250)) for o,r,p in k.obs]; bpy.context.view_layer.update(); return k
def main():
    a=sys.argv[sys.argv.index('--')+1:]; u,d,out=a[:3]; quick=len(a)>3; w,size,x=SHEETS[u]; R=ramps_of(d); states=[(i/4,'') for i in range(4)]+([(0,'open')] if u=='her' else [])
    if quick: states=states[:1]+states[4:]
    sh=np.zeros((w,w*len(states),4),np.float32)
    for i,(t,st) in enumerate(states): sh[:,i*w:i*w+w]=pix(make(u,d,t,st).shoot(w,w,view='top',light=(0,0,1),size=size,xoff=x),R)
    save(sh,f'{out}/{u}_{d}.png',grid=False)
    z=2 if u=='her' else 3; W=w*z
    for st in (['open'] if u=='her' else ['']):                                                # close up, turned to face you
        k=make(u,d,.1,st); n=Vector((0,1,1)).normalized(); Q=Matrix.Identity(4)
        for i in range(3):
            for j in range(3): Q[i][j]-=(1-1/math.sqrt(2))*n[i]*n[j]
        M=Q@Matrix.Rotation(math.radians(-62),4,'Z')@Matrix.Translation((-x,0,0))
        for o,_,_ in k.obs: o.data.transform(M@o.matrix_world); o.matrix_world=Matrix.Identity(4)   # baked: an object cannot hold a skew
        H=W; save(pix(k.shoot(W,H,view='raid',size=size*z*1.04,yoff=.18),R),f'{out}/{u}_{d}_big.png',grid=False)
    print('BUILT',u,d)
if __name__=='__main__': main()
