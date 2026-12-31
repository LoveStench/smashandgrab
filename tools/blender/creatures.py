"""The raid creatures (docs/art-bible.md), modelled facing +x, 1 unit = 32 px.
Each takes t, 0 to 1 through its loop. P: skin ramps, X: other ramps it changes."""
import random
from kit import *
P={'swarmer':('2a0f1e 4a1c38 6b2f4f 8d4a6c b87092','1a0a14 3a1530 5a2744'),'spitter':('1c220a 3a441a 5d6a2c 8a9a44 b4c26a','6a2a64 9a4590 c25bb8'),
'drifter':('182030 33415c 4a5a7a 697ca2 93a6c8','182030 2a3650 3f4f70'),'bloater':('2f3a1a 55632f 8a9a5b b5c27a d6dea0','4a1c38 6b2f4f 8d4a6c'),
'lasso':('22142a 402650 603f71 7f5c97 a585ba','5a1c44 a0407a d070a4'),'howler':('2d2a26 5a564e 8f8a80 b9b3a6 e8e2d0','3a1016 6e2026 9a3a38'),
'brute':('2a120a 4a261a 6a3a2a 94583f b87a58','3a1a1a 6a2a2a 98443e'),'follower':('37303f 6a6276 9189a0 b9b3c4 e6e1ee','2a2432 4a4254 6a6276'),'nest':('1e0814 40152c 622744 85405e a86080','8a7a40 d8cf8c f4eec0')}
def leg(k,a,b,c,r,role='skin'): k.pipe([a,b],r,role); k.pipe([b,c],r*.75,role)
def wing(k,pts,z,role):
    m=bpy.data.meshes.new('w'); n=len(pts); m.from_pydata([(x,y,z+zz) for x,y,zz in pts]+[(x,y,z+zz-.05) for x,y,zz in pts],[],[list(range(n)),list(range(2*n-1,n-1,-1))]+[[i,i+n,(i+1)%n+n,(i+1)%n] for i in range(n)])
    o=bpy.data.objects.new('w',m); k.sc.collection.objects.link(o); k.reg(o,role,None)
P.update({'swarmer':('2a0c18 541a30 86304c b04f6a d68a98','1c0812 401426 6a2440'),'spitter':P['spitter'],'drifter':('1e2838 3d4c66 647695 94a6c0 c6d2e0','4a2036 843a58 b8607e'),
'bloater':('4a2230 855060 bd8a8c dcb4a8 f2dcc8','5a1c48 86306a a8508a'),'lasso':('1c1a24 383344 5a5268 80768f a89eb4','7a2444 c04a70 ee8aa0'),
'nest':('1e0610 4c1428 7c2840 a84a5a cf8080','8a7a40 d8cf8c f4eec0')})
X={'bloater':dict(gun='2a0c18 541a30 86304c b04f6a',wall='4a5a1a 7c8f2c b0c044 dde878',body='4a3a38 7a625c a89084 cfbcab'),'nest':dict(gut='5a2438 8a3a50 b85a6c e08a8a f8c0b4',body='2a1222 4a2440 6e3c5e 94587e',wall='3a060c 54080f 6e0b14 84101a',metal='3a2420 6a4438 98685a c09482',gun='2a0c18 541a30 86304c b04f6a'),'spitter':dict(wall='5a1c58 9a3a90 c25bb8 e490dc'),'drifter':{}}
def eyes(k,x,y,z,r=.035):
    for s in(-1,1): k.ball((r,r,r),(x,s*y,z),'eye')
def spitter(k,t):
    b=1+.12*S1(t)
    for s in(-1,1):
        k.ball((.20,.12,.14),(-.24,s*.27,.22),'skin'); leg(k,(-.24,s*.32,.24),(-.02,s*.45,.2),(-.20,s*.52,0),.06); leg(k,(.14,s*.22,.2),(.20,s*.42,.26),(.36,s*.44,0),.05)
        for j in(-1,0,1): k.pipe([(.36,s*.44,.02),(.45,s*.44+j*.06,.01)],.02,'skin')
    k.ball((.30,.28,.24),(-.14,0,.30),'skin'); k.ball((.20,.29,.17),(.18,0,.32),'skin')
    k.ball((.12,.24,.08),(.31,0,.27),'maw'); k.ball((.10*b,.15*b,.10),(.35,0,.31),'wall')
    for y,l in((-.17,.10),(.13,.14),(.02,.18)): k.pipe([(.38,y,.24),(.38+l*b,y+.01,.05)],.022,'wall')
    for i,(x,y,r) in enumerate(((-.33,.08,.06),(-.22,-.13,.07),(-.10,.12,.055),(-.02,-.07,.045),(-.30,-.04,.04),(-.13,.0,.05),(.05,.16,.04))): k.ball((r,r,r),(x,y,.50-.35*(x+.1)**2),'skin2' if i%3==1 else 'bone')
    for s in(-1,1): k.ball((.07,.07,.07),(.16,s*.19,.46),'skin'); k.ball((.042,.042,.04),(.18,s*.19,.52),'eye')
def drifter(k,t):
    b=1+.13*S1(t)
    for s in(-1,1):
        k.ball((.26,.17*b,.12),(-.02,s*.20*b,.5),'skin'); k.ball((.14,.12*b,.11),(.14,s*.15*b,.53),'skin'); k.ball((.12,.10*b,.09),(-.20,s*.30*b,.47),'skin')
        k.pipe([(.10,s*.03,.62),(.02,s*.16*b,.63),(-.08,s*.26*b,.61)],.018,'skin2'); k.pipe([(.02,s*.16*b,.63),(-.14,s*.16*b,.61)],.014,'skin2')
        for j,(y,l) in enumerate(((.10,.30),(.22,.38),(.34,.24))): k.pipe([(-.20,s*y,.42),(-.32,s*(y+.04*S1(t,j*.3)),.36),(-.24-l,s*(y-.03+.05*S1(t,j*.3+.2)),.3)],.02,'skin2')
    for i in range(5): k.ball((.045,.055,.05),(.10+.075*i,.012*S1(t,-i*.15)*i,.56),'bone')
    k.ball((.05,.07,.05),(.44,.05*S1(t,-.7),.55),'maw')
def bloater(k,t):
    b=1+.035*S1(t); f=.05*S1(t)
    # the host: a wasted body dragging the sack, arms clawing forward, head thrown back
    for s in(-1,1):
        k.pipe([(.34,s*.13,.3),(.44+f*s,s*.27,.3),(.62+f*s,s*.24,.03)],.038,'body')
        for j in(-1,0,1): k.pipe([(.62+f*s,s*.24,.03),(.69+f*s,s*.24+j*.04,.02)],.014,'body')
    k.ball((.14,.15,.12),(.34,0,.32),'body'); k.ball((.105,.09,.10),(.50,0,.38),'body'); k.ball((.04,.045,.03),(.545,0,.47),'maw')
    for s in(-1,1): k.ball((.018,.018,.02),(.47,s*.04,.48),'maw')
    # ducts round the sack, and the young feeding from them
    for i,(a,on) in enumerate(((60,1),(105,0),(145,1),(180,1),(220,0),(258,1),(300,1))):
        a=math.radians(a); cx,cy=math.cos(a),math.sin(a); R=.44*b; k.cyl(.085,.16,(-.10+cx*R,cy*R,.3),'skin',10,.04,rot=(0,math.pi/2,a))
        k.ball((.05,.05,.05),(-.10+cx*(R+.07),cy*(R+.07),.3),'skin2')
        if on:
            for j in range(4): w=.05*S1(t,i*.21-j*.2)*j/2; r=.058-.010*j; q=R+.13+.06*j; k.ball((r,r,r),(-.10+cx*q-cy*w,cy*q+cx*w,.26),'gun')
    k.ball((.43*b,.42*b,.42),(-.10,0,.40),'skin')
    k.ball((.22*b,.17*b,.08),(-.14,.06,.77),'wall'); k.ball((.10,.08,.05),(.08,-.17,.74),'wall')
    z=lambda x,y:.40+.42*math.sqrt(max(0,1-((x+.10)/.43)**2-(y/.42)**2))+.012
    for p in([(.24,.02),(.12,.10),(.10,.22),(-.02,.30)],[(.22,-.06),(.14,-.02),(-.02,-.14),(-.10,-.27)],[(-.02,-.14),(-.22,-.14),(-.36,-.18)],[(-.36,.10),(-.40,.02),(-.44,-.04)]): k.pipe([(x,y,z(x,y)) for x,y in p],.018,'skin2')
def lasso(k,t):
    f=.10*S1(t); b=.02*S1(t*2)
    for s in(-1,1):
        k.plate((.18,.12,.08),(-.26-f*s,s*.15,.05),'skin2' if 0 else 'skin',bev=.03)
        k.pipe([(.02,s*.30,.5),(.16+f*s,s*.47,.42),(.38+f*s,s*.40,.10)],.065,'skin'); k.ball((.09,.085,.08),(.41+f*s,s*.39,.09),'skin')
        for j in(-1,0,1): k.ball((.03,.024,.03),(.48+f*s,s*.39+j*.05,.10),'bone')
    k.ball((.30+b,.34-b,.34),(-.04,0,.48),'skin'); k.ball((.22,.30,.22),(.14,0,.54),'skin')
    k.ball((.17,.25,.08),(.25,0,.66),'maw')
    for i in range(9): a=math.radians(-80+i*20); k.cyl(.026,.07,(.25+.17*math.cos(a),.25*math.sin(a),.68),'bone',6,0)
    k.pipe([(.22,0,.74),(.36,.0,.76),(.48,.05*S1(t),.6),(.60,.10*S1(t,-.15),.4),(.70,.10*S1(t,-.3),.3)],.05,'skin2'); k.ball((.075,.075,.06),(.71,.10*S1(t,-.3),.32),'skin2')
    for s in(-1,1): k.ball((.032,.032,.03),(.05,s*.15,.76),'eye'); k.cyl(.05,.18,(-.10,s*.22,.70),'skin',6,0)
    for i in range(4): k.cyl(.035,.09,(-.30+.08*i,0,.70+.03*i),'bone',6,0)
def howler(k,t):
    j=1+.14*S1(t)
    for s in(-1,1):
        for i,(x,kx,fx) in enumerate(((.08,.20,.42),(.0,.05,.12),(-.12,-.14,-.20),(-.26,-.34,-.52))):
            f=.08*S1(t,(i%2)*.5+(s>0)*.5); sp=(.40,.50,.50,.38)[i]
            k.pipe([(x,s*.10,.35),(kx+f*.5,s*sp*.72,.50)],.036,'skin'); k.pipe([(kx+f*.5,s*sp*.72,.50),(fx+f,s*(sp+.06),.0)],.027,'skin')
    k.ball((.24,.10,.13),(-.22,0,.34),'skin'); k.ball((.15,.18,.14),(.0,0,.38),'skin')
    for i in range(4): k.pipe([(-.32+.09*i,-.12,.38),(-.33+.09*i,0,.49),(-.32+.09*i,.12,.38)],.02,'bone')
    k.ball((.20*j,.21*j,.14),(.27,0,.38),'skin'); k.cyl(.15*j,.03,(.30,0,.51),'maw',20); k.cyl(.07*j,.03,(.28,0,.53),'skin2',14)
    for i in range(10): a=i*math.tau/10; k.ball((.028,.028,.04),(.30+.15*j*math.cos(a),.16*j*math.sin(a),.56),'bone')
    eyes(k,.10,.11,.52,.026)
def brute(k,t):
    f=.09*math.sin(t*math.tau)
    for s in(-1,1): k.ball((.17,.11,.1),(-.28+f*s,s*.24,.1),'skin')
    k.ball((.34,.36,.32),(-.12,.0,.38),'skin'); k.ball((.22,.30,.26),(.10,-.30,.46),'skin'); k.ball((.15,.17,.18),(.10,.34,.42),'skin')
    k.ball((.26,.17,.17),(.36+f,-.42,.40),'skin2'); k.ball((.22,.21,.18),(.56+f,-.36,.36),'plate')
    for j in(-1,0,1): k.ball((.07,.04,.05),(.74+f,-.36+j*.12,.38),'bone')
    leg(k,(.12,.38,.4),(.30-f,.46,.4),(.52-f,.36,.2),.09)
    k.ball((.12,.11,.11),(.30,.06,.42),'skin2'); eyes(k,.38,.05,.50,.026)
    for x,y,a in((-.34,.02,.0),(-.18,-.03,.1),(-.02,-.08,.2)): k.plate((.12,.46,.10),(x,y,.70),'plate',rz=a,bev=.03)
    for i,(x,y) in enumerate(((.08,-.42),(.16,-.24),(.0,-.30))): k.cyl(.05,.18,(x,y,.68),'bone',6,0)
def follower(k,t):
    for s in(-1,1):
        f=.13*s*S1(t); sh=(.14,s*.21,.62); el=(.20+f*.4,s*.68,.60); wr=(.66+f,s*(.62-.06*s*S1(t)),.22); hd=(.80+f,s*.56,.06)
        k.pipe([sh,el],.058,'skin'); k.ball((.062,.062,.06),el,'skin'); k.pipe([el,wr],.045,'skin'); k.pipe([wr,hd],.045,'skin'); k.ball((.075,.075,.04),hd,'skin')
        for a in(-62,-28,0,28,75): 
            r=math.radians(a*s); l=.24 if abs(a)<50 else .17; m=(hd[0]+.5*l*math.cos(r),hd[1]+.5*l*math.sin(r),.12); k.pipe([hd,m,(hd[0]+l*math.cos(r*1.12),hd[1]+l*math.sin(r*1.12),.0)],.019,'bone')
        hp=(-.50,s*.13,.42); kn=(-.30-f*.6,s*.46,.22); an=(-.74-f*.6,s*.50,.12); ft=(-.86-f*.6,s*.40,.02)
        k.pipe([hp,kn],.062,'skin'); k.pipe([kn,an],.042,'skin2'); k.pipe([an,ft],.034,'skin2')
        for a in(150,180,210): k.pipe([ft,(ft[0]+.11*math.cos(math.radians(a)),ft[1]+.11*math.sin(math.radians(a)),0)],.015,'bone')
    k.ball((.17,.15,.14),(-.48,0,.44),'skin'); k.ball((.23,.14,.17),(-.24,0,.54),'skin'); k.ball((.24,.25,.20),(.05,0,.60),'skin')
    for i in range(6): x=-.34+.085*i; w=.12+.022*i; k.pipe([(x-.03,-w,.60),(x,0,.755),(x-.03,w,.60)],.016,'skin2')
    k.pipe([(-.60,0,.56),(-.4,0,.64),(-.2,0,.74),(.0,0,.81),(.18,0,.76)],.030,'mag')
    for i in range(8): x=-.54+.095*i; k.ball((.024,.04,.03),(x,0,.62+.20*math.sin((x+.6)*2)),'bone')
    hy=.03*S1(t); k.ball((.15,.115,.12),(.37,hy,.66),'skin'); k.ball((.10,.08,.05),(.50,hy,.60),'maw')
    for s in(-1,1): k.ball((.03,.028,.03),(.42,hy+s*.055,.765),'maw'); k.pipe([(.44,hy+s*.075,.62),(.60,hy+s*.045,.56)],.020,'bone')
def nest(k,t):
    """a clutch: eggs in a bed of flesh, rooted to the deck. One is open and a swarmer climbs out"""
    g=random.Random(3); q=lambda a,r,z=0.:(r*math.cos(a),r*math.sin(a),z)
    for i in range(9): k.ball((.42*g.uniform(.8,1.2),.36,.02),q(math.tau*i/9,1.12*g.uniform(.55,.8)),'wall')
    k.ball((.95,.90,.02),(0,0,0),'wall'); g=random.Random(11)
    for i in range(8):                                                                     # roots over the floor
        a=math.tau*(i+g.uniform(-.25,.25))/8; e=1.40*g.uniform(.82,1.); b=a+g.uniform(-.35,.35); m=((a+b)/2,(.6+e)/2)
        k.pipe([q(a,.6,.16),q(*m,.09)],.06,'gut'); k.pipe([q(*m,.09),q(b,e,.02)],.036,'gut'); k.pipe([q(*m,.07),q(b+g.choice((-1,1))*.32,e*.92,.02)],.024,'gut')
    for i,(x,y,s) in enumerate(EGGS):
        b=1+.06*S1(t,i*.37); k.ball((s*1.2,s*1.2,.10),(x,y,.05),'skin')
        if i==1:                                                                           # the open one
            for j in range(7): c,n=math.cos(math.tau*j/7),math.sin(math.tau*j/7); k.pipe([(x+s*.75*c,y+s*.75*n,.2),(x+s*1.12*c,y+s*1.12*n,.34)],.05,'skin2')
            k.ball((s*.8,s*.8,.08),(x,y,.2),'maw'); continue
        k.ball((s*b,s*b,s*1.2),(x,y,.26),'skin2'); k.ball((s*.62*b,s*.5*b,.06),(x+.02,y,.26+s*1.12),'pus')
        k.ball((s*.32,s*.2,.05),(x+.03*S1(t,i*.2),y,.32+s*1.14),'maw'); k.pipe([(x-s*.9,y+s*.3,.3),(x-s*.4,y+s*.7,.26+s*.8)],.022,'wall')
    o=(-.04,.12,.30,.46)[int(t*4)%4]; c,n=math.cos(.2),math.sin(.2); at=lambda f,l,h:(.56+c*f-n*l,.10+n*f+c*l,.40+h)
    for i in range(4): k.ball((.12-.012*i,)*3,at(o-.11*i,0,.04),'gut' if i%2 else 'skin2')
    for d in(-1,1):
        k.pipe([at(o+.06,d*.05,.08),at(o+.18,d*.10,.06),at(o+.24,d*.02,.04)],.024,'bone')
        k.pipe([at(o-.02,d*.08,.06),at(o+.06,d*.28,.02),at(o+.24,d*.30,-.1)],.034,'gut')
EGGS=((0,0,.34),(.56,.10,.28),(.22,.56,.29),(-.34,.52,.25),(-.62,.04,.29),(-.32,-.52,.28),(.26,-.54,.26),(.80,-.42,.18),(-.80,-.46,.17),(-.86,.46,.18),(.76,.58,.18))
def nest_looks(k,look):
    """1: eggs held in steel collars, fed by pipes. 2: spent eggs, sunk in and blistered."""
    if look==1:
        for i in(0,3,5,7): x,y,s=EGGS[i]; [k.ball((.07,.07,.07),(x+s*1.08*math.cos(math.tau*j/8),y+s*1.08*math.sin(math.tau*j/8),.34),'steel') for j in range(8)]
        for a,b in((.9,2.3),(3.4,4.4),(5.2,6.2)): k.pipe([(1.30*math.cos(a),1.30*math.sin(a),.05),(1.0*math.cos((a+b)/2),1.0*math.sin((a+b)/2),.42),(.45*math.cos(b),.45*math.sin(b),.62)],.05,'steel')
    if look==2:
        for i in(2,4,6): x,y,s=EGGS[i]; k.ball((s*.72,s*.66,.10),(x,y,.30+s*1.1),'gut'); k.ball((s*.45,s*.4,.06),(x,y,.38+s*1.12),'maw')
        for i in(0,3,5): x,y,s=EGGS[i]; [k.ball((.05,.05,.05),(x+s*.7*math.cos(a),y+s*.7*math.sin(a),.30+s*.9),'bone') for a in(.6,2.4,4.1)]
S1=lambda t,p=0:math.sin((t+p)*math.tau)
def tube(k,pts,rs,role):
    """overlapping balls, so worms and guts taper"""
    for (x,y,z),r in zip(pts,rs): k.ball((r*1.15,r,r),(x,y,z),role)
def swarmer(k,t):
    n=7; pts=[]; rs=[]
    for i in range(n): x=.14-.08*i; pts.append((x,.055*S1(t,-i*.13)*(i/4),.22-.012*i)); rs.append(.165-.018*i)
    for i,(p,r) in reversed(list(enumerate(zip(pts,rs)))): k.ball((r*.72,r,r),p,'skin' if i%2==0 else 'skin2')
    k.ball((.14,.15,.14),(.24,0,.27),'skin')
    for s in(-1,1):
        f=.09*s*S1(t); h=(.47+f,s*(.21-.04*s*S1(t)),.03)          # one arm reaches while the other pulls
        k.pipe([(.16,s*.13,.28),(.24+f*.4,s*.30,.36)],.045,'skin'); k.pipe([(.24+f*.4,s*.30,.36),h],.036,'skin')
        k.pipe([h,(h[0]+.06,h[1]-s*.03,.02)],.022,'bone')
        c=.02*S1(t*2); k.pipe([(.33,s*.07,.26),(.41,s*(.11+c),.25),(.47,s*(.03+c),.24)],.03,'bone')

# frame px, size (1 = as modelled), camera x so the body the game hits sits in the middle
SHEETS={'swarmer':(32,.85,.11),'spitter':(64,.82,0),'drifter':(64,.80,-.08),'bloater':(64,.88,-.04),'lasso':(64,.88,.08),
    'howler':(64,.84,-.04),'brute':(64,.92,.08),'follower':(64,.82,0),'nest':(96,1.0,0)}
LOOPS=4
def pale(ramp): return [tuple(c*.72+w*.28 for c,w in zip(x,(.85,.80,.74))) for x in ramp]
STEEL={'bloater':2}  # which third turns to steel: never the sack
def dress(k,look,name):
    """The looks-only variants: 1 cyborg crew (steel for every third piece of skin), 2 blistered."""
    if name=='nest': nest_looks(k,look); return
    skins=[i for i,(o,r,p) in enumerate(k.obs) if r=='skin' and o.type=='MESH']
    if look==1:
        for n,i in enumerate(skins):
            if n%3==STEEL.get(name,1): o,r,p=k.obs[i]; k.obs[i]=(o,'steel',p)
    if look==2:
        big=sorted(skins,key=lambda i:-max(k.obs[i][0].dimensions))[:5]
        for n,i in enumerate(sorted(big)):
            o=k.obs[i][0]; d=o.dimensions; a=n*2.4
            for q in (0,2.6): k.ball((.045,.045,.04),(o.location.x+.24*d.x*math.cos(a+q),o.location.y+.24*d.y*math.sin(a+q),o.location.z+.46*d.z),'bone')
def ramps_of(name,look):
    r=ramps(); r.update({a:[hx(c) for c in b.split()] for a,b in dict(skin=P[name][0],skin2=P[name][1],**X.get(name,{})).items()})
    if look==2: r['skin']=pale(r['skin'])
    return r
def sheet(name):
    """Looks left to right, the loop top to bottom."""
    w,size,x=SHEETS[name]; out=np.zeros((w*LOOPS,w*3,4),np.float32)
    for look in range(3):
        for i in range(LOOPS):
            k=Kit(); globals()[name](k,i/LOOPS); bpy.context.view_layer.update(); dress(k,look,name)
            out[i*w:i*w+w,look*w:look*w+w]=pix(k.shoot(w,w,view='top',light=(0,0,1),size=size,xoff=x),ramps_of(name,look))
    return out
