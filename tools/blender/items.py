"""Every item, gun and mod as a small model: the loot icons, the gun pictures, the player's body in the launch bay.
Jobs: icons_16 icons_32 icons_48 icons_64, guns_1 guns_2 guns_3 guns_4, body.
Guns and most mods are built from the block lists in tools/gun_art.json (the looks the owner approved in Draft 53)."""
from frontend import *
import re
ART=json.load(open(os.path.join(REPO,'..','tools','gun_art.json')))
def names(path): return re.findall(r'"(\w+)",',re.search(r'const NAMES: Array\[String\] = \[(.*?)\n\]',open(REPO+path,encoding='utf8').read(),re.S).group(1))
ROLE=dict(d='gun',m='plate',l='steel',h='tier0',o='trim',y='yellow',c='visor',w='wood',k='char',r='red',g='green',b='pus',f='gut',F='red',p='face',n='bone',u='purple',v='red',Y='pus',W='sign',t='lampG')
SOFT='fFpuY'
def blocks(k,text,W,H,u):
    """Blocks become plates, long thin ones barrels, discs drums; living colours are round. Later ones stand further out."""
    round_=[] # what already bulges out, so a pupil sits on its eye
    for i,t in enumerate(text.split(';')):
        q=t.split(); c=q[0]; a=[float(v) for v in q[1:]]; ro=ROLE[c]; z=i*.035; X=lambda x:(x-W/2)/u; Y=lambda y:(H/2-y)/u
        if len(a)==3:
            x,y,r=X(a[0]+.5),Y(a[1]+.5),(a[2]+.3)/u
            for X0,Y0,R0,Z0 in round_:
                if r<R0 and math.hypot(x-X0,y-Y0)<R0: z=max(z,Z0-r*.35)
            round_.append((x,y,r,z+(r*.8 if c in SOFT or c in 'vW' else .18)))
            if c in SOFT or c in 'vWt': k.ball((r,r,r*.8),(x,y,z),ro)
            else: k.cyl(r,.34,(x,y,z+.02),ro,28,rot=(0,0,.01)); k.cyl(r*.8,.36,(x,y,z+.02),ro,28,rot=(0,0,.01)) if r>.3 else 0
            continue
        x,y,w,h=a; cx,cy=X(x+w/2),Y(y+h/2); w/=u; h/=u
        if c in SOFT or (c=='v' and h>.25): k.ball((w*.56,h*.56,min(w,h)*.55+.04),(cx,cy,z),ro)
        elif c=='n' and h>=w: k.cyl(max(w,.12)*.6,h,(cx,cy,z+.12),ro,8,r2=.02,rot=(-math.pi/2,0,0))
        elif w>2.2*h and h<.65: k.cyl(h/2,w,(cx,cy,z+.30-h/2 if h<.3 else z+.05),ro,16,rot=ALONG)
        elif h>2.2*w and h<1.2 and w<.35: k.plate((w,h,.44+z*.4),(cx,cy,z*.5),ro,bev=.03)
        else: k.plate((w,h,.40),(cx,cy,z),ro,bev=min(.07,w*.2,h*.2))
def gunmodel(k,n): blocks(k,ART['guns'][n],56,24,10.)
U=(math.pi/2,0,0); T=lambda t:'tier%d'%t
# ---------------------------------------------------------------- what you wear; t is how rare
def helmet(k,t):
    k.ball((.62,.64,.62),(0,.05,0),'plate' if t<2 else 'armB'); k.plate((1.0,.34,.9),(0,-.48,.05),'gun',bev=.08)
    if t==0: k.plate((.86,.22,.3),(0,.06,.52),'char',bev=.04); k.pipe([(-.55,.5,.1),(0,.74,.2),(.55,.5,.1)],.07,T(t)); k.plate((.22,.16,.2),(.2,-.44,.52),'wood',bev=.02)
    else:
        k.ball((.50,.27,.30),(0,.05,.46),'visor'); k.plate((.16,.8,1.0),(0,.42,.02),T(t),bev=.04); k.plate((.36,.22,.3),(0,-.44,.48),'steel',bev=.04)
        if t>1: [k.plate((.18,.5,.5),(s*.64,.02,.05),T(t),bev=.05) for s in(-1,1)]
        if t>2: [k.plate((.12,.5,.12),(s*.50,.62,.0),'steel',bev=.03,rz=-s*.35) for s in(-1,1)]
def armour(k,t):
    A='wood' if t==0 else 'armA' if t<3 else 'steel'; k.plate((1.05,1.05,.6),(0,0,0),A,bev=.16); k.plate((.8,.34,.5),(0,-.60,.02),A,bev=.08); k.ball((.22,.14,.3),(0,.55,.2),'char')
    [k.plate((.40,.46,.10),(s*.26,.12,.33),'gun' if t==0 else 'armB',bev=.05) for s in(-1,1)]; k.plate((.2,.62,.10),(0,.0,.40),T(t),bev=.03)
    if t: [k.ball((.32,.27,.34),(s*.66,.40,0),A) for s in(-1,1)]; [k.plate((.34,.09,.40),(s*.68,.30,.16),T(t),bev=.03) for s in(-1,1)]
    else: k.pipe([(-.5,.45,.36),(.5,-.4,.36)],.05,'bone'); k.pipe([(.5,.45,.36),(-.5,-.4,.36)],.05,'bone')
    if t>1: k.plate((.9,.10,.52),(0,-.44,.05),T(t),bev=.03)
    if t>2: k.ball((.13,.13,.1),(0,.16,.46),'core')
def gauntlets(k,t):
    for s in(-1,1):
        x=s*.40; A='wood' if t==0 else 'armA'; k.plate((.52,.62,.42),(x,.36,0),A,bev=.09); k.plate((.56,.12,.48),(x,.62,0),T(t),bev=.03); k.plate((.50,.40,.34),(x,-.18,.02),'gun' if t else 'wood',bev=.08)
        [k.plate((.10,.36,.16),(x-.18+i*.12,-.50,.02),'steel' if t>1 else 'gun',bev=.03) for i in range(4)]; k.plate((.12,.30,.16),(x-s*.32,-.22,.05),'steel' if t>1 else 'gun',bev=.03,rz=-s*.5)
        if t>1: k.plate((.30,.30,.12),(x,.32,.24),T(t),bev=.04); 
        if t>2: k.plate((.46,.12,.2),(x,-.10,.20),'steel',bev=.03); k.ball((.07,.07,.05),(x,.32,.32),'core')
def boots(k,t):
    for s in(-1,1):
        A='wood' if t==0 else 'armA'; x=s*.36; k.plate((.44,.80,.5),(x,.14,0),A,bev=.07); k.plate((.48,.32,.90),(x,-.36,.16),A,bev=.08); k.plate((.52,.12,.96),(x,-.54,.16),'char',bev=.02); k.plate((.48,.12,.56),(x,.44,0),T(t),bev=.03)
        if t: k.plate((.34,.26,.12),(x,-.0,.27),'armB',bev=.04)
        if t>1: k.cyl(.11,.3,(x+s*.24,-.02,-.2),'steel',12,rot=U); k.ball((.09,.13,.09),(x+s*.24,-.24,-.2),'fire')
        if t>2: k.plate((.50,.10,.92),(x,-.30,.18),T(t),bev=.03); k.plate((.10,.5,.4),(x+s*.27,.3,-.12),'steel',bev=.03,rz=-s*.3)
def clamp(k,t,y=0,r=.5):
    if t: k.cyl(r,.13,(0,y,0),T(t),24,rot=U); k.plate((.2,.24,.2),(0,y,r*.95),'steel',bev=.03)
    if t>1: k.plate((.16,.7,.16),(r*.95,y,.1),'steel',bev=.03); k.ball((.08,)*3,(r*.95,y+.2,.22),'lampG')
def adrenal(k,t): k.ball((.52,.46,.42),(-.08,-.12,0),'gut'); k.ball((.30,.24,.26),(.26,.22,.05),'gut'); k.ball((.17,.15,.14),(-.22,.12,.32),'pus'); k.pipe([(.3,.35,0),(.42,.6,.05),(.22,.78,.05)],.08,'purple'); k.pipe([(-.5,-.2,.2),(-.2,-.38,.38),(.2,-.3,.38)],.035,'red'); clamp(k,t,-.14,.50)
def clot(k,t): k.ring(.46,.17,0,'red'); k.ball((.30,.30,.16),(0,0,-.1),'gut'); [k.pipe([(-.62,y,.16),(0,y*.6,.22),(.62,y,.16)],.045,'bone') for y in(-.26,0,.26)]; [k.pipe([(x,-.5,.2),(x,.5,.2)],.045,T(t)) for x in((0,) if t<2 else(-.2,.2))]; k.ball((.10,)*3,(0,0,.3),'core') if t>2 else 0
def heart(k,t,dark=False):
    a,b=('purple','thing') if dark else('red','red'); k.ball((.36,.36,.34),(-.21,.14,0),a); k.ball((.34,.34,.34),(.22,.16,0),b); k.ball((.42,.44,.36),(-.02,-.14,.02),a); k.ball((.20,.26,.2),(.06,-.44,.02),b)
    k.pipe([(-.12,.4,0),(-.16,.72,0)],.10,'gut' if not dark else 'purple'); k.pipe([(.10,.42,0),(.18,.70,0),(.44,.72,0)],.09,'purple'); k.pipe([(-.35,.1,.3),(-.1,-.15,.38),(-.05,-.42,.2)],.03,'purple' if not dark else 'red'); clamp(k,t,-.06,.47) if t>=0 else 0
def lure(k,t): k.ball((.46,.38,.38),(0,-.28,0),'purple'); k.ball((.28,.22,.2),(0,-.26,.24),'gut'); [k.pipe([(s*.2,.0,0),(s*.42,.3,.05),(s*.34,.62,.1)],.075,'gut') for s in(-1,1)]; [k.ball((.13,)*3,(s*.33,.66,.12),'core') for s in(-1,1)]; clamp(k,t,-.30,.44)
def stim_gland(k,t): k.ball((.46,.42,.40),(0,-.22,0),'green'); k.ball((.14,.14,.1),(-.16,-.1,.34),'lampG'); k.cyl(.17,.5,(0,.34,0),'gut',16,rot=U); k.cyl(.22,.14,(0,.6,0),T(t),16,rot=U); k.pipe([(.3,-.2,.2),(.55,.1,.1),(.4,.5,0)],.05,'purple'); clamp(k,t,-.24,.46)
def nerve(k,t):
    k.ball((.26,.26,.24),(0,.36,0),'visor'); k.ball((.15,.15,.12),(0,.36,.18),'eye'); k.pipe([(0,.2,0),(-.06,-.1,.05),(.04,-.4,0),(0,-.72,0)],.09,'bone'); [k.pipe([(0,y,0),(s*.22,y-.1,.05),(s*.44,y+.06,.05)],.05,'bone') for y,s in((.05,-1),(-.1,1),(-.3,-1),(-.42,1))]
    [k.pipe([(s*.2,.5,0),(s*.38,.62,.05),(s*.40,.8,.05)],.03,'yellow') for s in(-1,1)]; [k.cyl(.15,.10,(0,y,0),T(t),16,rot=U) for y in(-.2,-.52)[:max(1,min(t,2))]] ; k.plate((.5,.14,.2),(0,-.72,0),'steel',bev=.03) if t>1 else 0
# ---------------------------------------------------------------- parts and odds
def bits(k): [k.ball((r,r*.9,r*.8),(x,y,z),c) for x,y,z,r,c in((0,.26,0,.34,'bone'),(-.34,-.24,.1,.36,'sign'),(.34,-.22,.15,.34,'bone'),(0,-.05,-.1,.3,'bone'))]
def stim(k): k.cyl(.20,.80,(0,-.02,0),'glass',18,rot=U); k.cyl(.17,.52,(0,-.12,.06),'green',18,rot=U); k.cyl(.26,.10,(0,.40,0),'steel',18,rot=U); k.cyl(.07,.3,(0,.56,0),'steel',12,rot=U); k.cyl(.22,.09,(0,.72,0),'red',18,rot=U); k.cyl(.11,.16,(0,-.50,0),'steel',12,rot=U); k.cyl(.035,.34,(0,-.74,0),'tier0',8,rot=U); [k.box((.14,.03,.04),(.06,-.3+i*.14,.20),'sign') for i in range(4)]
def grenade(k): k.ball((.44,.50,.44),(0,-.16,0),'green'); [k.cyl(.455,.05,(0,y,0),'char',24,rot=U) for y in(-.32,-.12)]; k.cyl(.20,.22,(0,.38,0),'steel',16,rot=U); k.plate((.16,.62,.12),(.32,.18,.12),'steel',bev=.03,rz=.25); k.pipe([(.0+.17*math.cos(a*.7),.58+.17*math.sin(a*.7),.05) for a in range(10)],.035,'yellow')
def scrap(k): k.plate((1.05,.80,.14),(0,-.10,0),'plate',bev=.03,rz=.2); k.plate((.66,.60,.14),(.22,.16,.16),'steel',bev=.03,rz=-.3); k.plate((.3,.16,.06),(-.22,-.2,.10),'hazA',bev=.01,rz=.2); [k.ball((.06,.06,.05),(x,y,z),'gun') for x,y,z in((-.40,.14,.08),(-.28,-.42,.08),(.42,.02,.25),(.06,.32,.25))]
def servo(k): k.cyl(.40,.8,(-.06,0,0),'gun',22,rot=ALONG); [k.cyl(.415,.05,(x,0,0),'plate',22,rot=ALONG) for x in(-.25,-.1,.05)]; k.cyl(.43,.14,(-.44,0,0),'yellow',22,rot=ALONG); k.cyl(.14,.34,(.46,0,0),'steel',14,rot=ALONG); k.plate((.6,.16,.4),(-.06,-.45,0),'steel',bev=.03); k.pipe([(-.3,.38,.1),(-.16,.62,.1),(.24,.52,.1),(.24,.34,.1)],.05,'red')
def gyro(k): k.ball((.27,)*3,(0,0,0),'core'); k.ring(.60,.075,0,'steel'); n=len(k.obs); k.ring(.48,.07,0,'yellow'); put(k,n,0,0,0,rx=1.15); n=len(k.obs); k.ring(.54,.055,0,'steel'); put(k,n,0,0,0,ry=1.2)
def reagent(k): k.cyl(.24,.80,(0,-.12,0),'glass',18,rot=U); k.cyl(.21,.46,(0,-.28,.07),'green',18,rot=U); k.box((.05,.6,.03),(-.12,-.1,.24),'glint'); k.cyl(.14,.16,(0,.36,0),'steel',14,rot=U); k.cyl(.19,.15,(0,.50,0),'wood',14,rot=U)
def catalyst(k): k.ball((.36,.38,.34),(0,-.24,0),'trim'); k.ball((.10,.12,.06),(-.12,-.12,.30),'sign'); k.cyl(.12,.62,(0,.28,0),'steel',14,rot=U); k.ball((.15,)*3,(0,.62,0),'sign'); k.cyl(.17,.08,(0,.10,0),'gun',14,rot=U)
def isotope(k): k.cyl(.34,.72,(0,0,0),'lampG',20,rot=U); k.cyl(.22,.74,(0,0,.14),'core',16,rot=U); [k.cyl(.46,.20,(0,y,0),'yellow',20,rot=U) for y in(-.44,.44)]; [k.cyl(.40,.12,(0,y,0),'char',20,rot=U) for y in(-.60,.60)]; [k.plate((.09,.8,.10),(x,0,z),'gun',bev=.02) for x,z in((-.38,.12),(.38,.12))]
def tissue(k): k.plate((1.0,.84,.18),(0,0,0),'steel',bev=.05); k.plate((.84,.68,.08),(0,0,.11),'sign',bev=.02); k.ball((.28,.20,.13),(.02,0,.18),'red'); k.ball((.12,.10,.08),(-.18,.12,.2),'gut'); k.pipe([(-.3,-.2,.18),(-.12,-.06,.2)],.03,'red')
def gland(k): k.ball((.44,.44,.40),(.02,-.14,0),'pus'); k.ball((.26,.25,.25),(-.30,.18,.1),'pus'); k.pipe([(.05,.20,0),(.14,.48,0),(.36,.56,0)],.11,'gut'); k.pipe([(-.2,-.4,.28),(.1,-.2,.42),(.34,-.3,.3)],.035,'trim')
def neural(k): [k.ball((.27,.24,.27),(math.cos(i*1.05)*.31,math.sin(i*1.05)*.22+.08,.1*(i%2)),'gut') for i in range(6)]; k.ball((.24,.22,.24),(0,.08,.2),'gut'); [k.pipe([(x,-.12,0),(x*1.3,-.4,.1),(x*1.1,-.66,.1)],.045,'purple') for x in(-.22,0,.22)]; [k.ball((.055,)*3,(x,y,.42),'visor') for x,y in((-.2,.18),(.16,.02),(.05,.28))]
def gold(k): k.cyl(.44,.66,(0,0,0),'yellow',22,rot=U); [k.cyl(.455,.03,(0,y,0),'pus',22,rot=U) for y in(-.2,-.07,.07,.2)]; [k.cyl(.56,.12,(0,y,0),'wood',22,rot=U) for y in(-.40,.40)]; k.pipe([(.3,.1,.34),(.5,-.1,.44),(.54,-.4,.36),(.7,-.56,.3)],.035,'yellow')
def shard(k): k.plate((.44,1.1,.26),(-.06,-.02,0),'bone',bev=.09,rz=.25); k.plate((.70,.24,.24),(.0,.18,.02),'bone',bev=.05,rz=.25); k.ball((.12,.12,.08),(-.02,.17,.18),'red'); k.pipe([(-.12,-.1,.15),(-.02,-.5,.15)],.03,'wood')
def pearl(k): k.ball((.48,)*3,(0,.10,0),'sign'); k.ball((.34,.30,.2),(.12,-.04,.33),'tier0'); k.ball((.14,.12,.08),(-.18,.30,.40),'glint'); k.cyl(.36,.26,(0,-.50,0),'gun',20,r2=.54,rot=(-math.pi/2,0,0)); k.cyl(.40,.08,(0,-.64,0),'yellow',20,rot=U)
def blueprint(k): k.plate((1.05,.82,.05),(0,0,0),'tier2',bev=.01); [k.box((.05,.82,.02),(x,0,.03),'visor') for x in(-.45,)]; k.ring(.20,.03,(-.05,.0,.05),'sign'); k.box((.7,.03,.02),(.08,-.28,.04),'sign'); k.box((.4,.03,.02),(.2,.28,.04),'sign'); [k.cyl(.10,.86,(x,0,.06),'tier2',14,rot=U) for x in(-.55,.55)]; [k.cyl(.05,.90,(x,0,.06),'sign',14,rot=U) for x in(-.55,.55)]
def recorder(k): k.plate((1.05,.70,.55),(0,-.10,0),'trim',bev=.07); [k.plate((1.08,.09,.58),(0,y,0),'sign',bev=.02) for y in(-.26,.06)]; k.pipe([(-.3,.24,0),(-.3,.50,0),(.3,.50,0),(.3,.24,0)],.07,'gun'); k.ball((.07,.07,.05),(.38,-.10,.30),'lampR')
def rust(k): [k.plate((.24,.34,.24),(x,y,0),r,bev=.06,rz=z) for x,y,z,r in((-.22,-.42,.35,'wall'),(-.10,-.06,.28,'wood'),(.02,.28,.2,'wall'))]; [k.ball((.15,)*3,(x,y,.02),'steel') for x,y in((-.16,-.25),(-.04,.11))]; k.cyl(.12,.3,(.10,.56,0),'steel',10,r2=.02,rot=(-math.pi/2,0,0)); k.pipe([(-.38,-.62,0),(-.22,-.5,.1),(-.30,-.34,.14)],.04,'red')
def glass(k): k.ball((.52,)*3,(0,.02,0),'sign'); k.ball((.30,.30,.20),(.08,.0,.40),'visor'); k.ball((.15,.15,.12),(.10,-.0,.55),'char'); k.ball((.06,.07,.04),(.0,.12,.62),'glint'); [k.pipe([(-.46,y,.1),(-.3,y*.6,.40),(-.16,y*.5,.48)],.025,'red') for y in(-.25,.05,.28)]; k.pipe([(-.4,-.2,-.2),(-.62,-.45,0),(-.5,-.66,.1)],.08,'gut')
def tongue(k): k.pipe([(-.5,.42,0),(-.15,.30,.1),(.1,.0,.15),(.18,-.3,.1)],.22,'gut'); k.ball((.25,.30,.2),(.20,-.42,.1),'gut'); k.pipe([(-.4,.44,.2),(-.1,.28,.32),(.14,-.05,.36),(.2,-.4,.30)],.03,'red'); k.ball((.30,.26,.28),(-.5,.44,-.05),'red'); [k.cyl(.05,.16,(x,y,.24),'bone',8,r2=.01,rot=(0,0,.01)) for x,y in((-.62,.56),(-.42,.60),(-.60,.32))]
def dark_heart(k): heart(k,-1,True)
def flywheel(k): k.cyl(.62,.28,(0,0,0),'plate',30,rot=(0,0,.01)); k.cyl(.48,.32,(0,0,0),'gun',30,rot=(0,0,.01)); [k.plate((.13,1.0,.36),(0,0,0),'steel',bev=.02,rz=i*math.pi/3) for i in range(3)]; k.cyl(.19,.56,(0,0,0),'red',18,rot=(0,0,.01))
def long_barrel(k): k.cyl(.17,1.1,(.1,0,0),'steel',18,rot=ALONG); k.cyl(.26,.34,(-.52,0,0),'gun',18,rot=ALONG); k.cyl(.24,.16,(.62,0,0),'gun',18,rot=ALONG); [k.cyl(.185,.05,(x,0,0),'plate',18,rot=ALONG) for x in(-.15,.1,.35)]
def wide_bore(k): k.cyl(.24,.6,(-.36,0,0),'plate',20,rot=ALONG); k.cyl(.26,.56,(.22,0,0),'steel',24,r2=.52,rot=ALONG); k.cyl(.44,.04,(.50,0,0),'void',24,rot=ALONG); k.hoop(.50,.05,.50,'trim')
def chip(k):
    """The water filtration chip: a board with a green heart and a wet tube through it."""
    k.plate((1.1,.86,.12),(0,0,0),'green',bev=.05); k.plate((.52,.44,.16),(-.12,.02,.12),'gun',bev=.04); k.box((.28,.22,.08),(-.12,.02,.22),'lampG')
    for i in range(7): k.box((.07,.16,.10),(-.45+i*.15,-.46,.0),'yellow')
    k.pipe([(.34,-.34,.14),(.34,.10,.18),(.34,.40,.14)],.09,'liquid'); k.cyl(.11,.08,(.34,-.30,.14),'steel',14,rot=U); k.cyl(.11,.08,(.34,.36,.14),'steel',14,rot=U)
def scorcher(k): k.cyl(.22,.7,(-.36,0,0),'gun',18,rot=ALONG); k.cyl(.28,.2,(-.02,0,0),'trim',18,rot=ALONG); [k.ball((.26-i*.05,.24-i*.045,.24-i*.045),(.2+i*.19,.02*i,0),'fire') for i in range(4)]
def splitter(k): k.cyl(.20,.5,(-.44,0,0),'gun',18,rot=ALONG); k.plate((.34,.6,.4),(-.08,0,0),'plate',bev=.08); [(k.pipe([(.02,y*.4,0),(.55,y,0)],.10,'steel'),k.ball((.09,)*3,(.60,y*1.05,0),'core')) for y in(-.42,0,.42)]
def bloodrush(k): k.plate((.95,.80,.36),(0,-.05,0),'plate',bev=.09); k.plate((.70,.50,.1),(0,-.02,.18),'char',bev=.03); k.pipe([(-.32,-.05,.26),(-.14,-.05,.26),(-.05,.16,.26),(.06,-.20,.26),(.14,-.05,.26),(.32,-.05,.26)],.04,'red'); [k.pipe([(s*.3,.34,0),(s*.4,.62,0),(s*.16,.70,0)],.07,'red') for s in(-1,1)]
def tractor(k): k.pipe([(.44*math.cos(math.pi+a*math.pi/10),.44*math.sin(math.pi+a*math.pi/10)-.05,0) for a in range(11)],.19,'red'); [k.cyl(.19,.36,(s*.44,.12,0),'red',18,rot=U) for s in(-1,1)]; [k.cyl(.20,.26,(s*.44,.42,0),'steel',18,rot=U) for s in(-1,1)]; [k.ball((.07,)*3,(x,y,0),'bone') for x,y in((0,.5),(-.08,.2),(.1,.28))]
def chain(k): P=((-.46,-.34),(0,.36),(.46,-.34)); k.pipe([(-.46,-.34,0),(0,.36,0),(.46,-.34,0)],.05,'gun'); [(k.ball((.24,)*3,(x,y,0),'red'),k.cyl(.10,.12,(x,y+.22,0),'steel',12,rot=U),k.ball((.09,)*3,(x,y,.2),'core')) for x,y in P]
def overload(k): k.plate((.9,.36,.5),(0,-.42,0),'gun',bev=.06); k.plate((.7,.1,.3),(0,-.22,0),'trim',bev=.02); [k.box((.20,.42,.16),(x,y,.05),'visor',rz=r) for x,y,r in((.12,.52,-.35),(-.04,.24,.85),(.02,.0,-.35))]
def third_bell(k): k.cyl(.52,.62,(0,.0,0),'pus',24,r2=.24,rot=(-math.pi/2,0,0)); k.cyl(.58,.12,(0,-.34,0),'pus',24,rot=U); k.ball((.25,.18,.25),(0,.34,0),'pus'); k.ball((.13,)*3,(0,-.46,.05),'gun'); k.ring(.12,.04,(0,.56,0),'gun'); k.cyl(.50,.05,(0,-.16,0),'red',24,rot=U)
def crown(k): k.cyl(.55,.26,(0,-.32,0),'pus',26,rot=U); k.cyl(.56,.06,(0,-.32,0),'red',26,rot=U); [k.cyl(.12,.30+.26*(i%2),(math.cos(i*math.tau/9)*.46,-.02+.10*(i%2),math.sin(i*math.tau/9)*.46),'bone',10,r2=.02,rot=(-math.pi/2,0,0)) for i in range(9)]
# ---------------------------------------------------------------- torn off the Scorpion, and what Mabel makes of it
def spike(k,x,y,z,dx,dy,l=.3,r=.075): k.pipe([(x,y,z),(x+dx*l*.6,y+dy*l*.6,z+.03),(x+dx*l,y+dy*l,z)],r,'bone'); k.ball((r*.7,)*3,(x+dx*l*1.1,y+dy*l*1.1,z),'bone')
def scorpion_hood(k):
    k.ball((.60,.62,.60),(0,.08,0),'purple'); k.ball((.47,.25,.30),(0,.02,.44),'visor'); k.plate((.9,.26,.7),(0,-.50,.08),'gun',bev=.08)
    for s in(-1,1): k.pipe([(s*.30,-.30,.50),(s*.34,-.55,.52),(s*.14,-.72,.50)],.085,'bone'); k.pipe([(s*.55,.30,.1),(s*.72,.0,.15),(s*.50,-.35,.3)],.07,'gut'); spike(k,s*.38,.52,.1,s*.5,.9)
    for i in range(4): k.ball((.13-.012*i,.11,.11),(0,.34+.11*i,.46-.17*i),'bone')
def scorpion_carapace(k):
    k.plate((.95,1.0,.5),(0,-.02,-.05),'gun',bev=.14)
    for i in range(4): k.ball((.60-.05*i,.19,.34),(0,.42-.27*i,.16),'purple'); k.pipe([(-.46+.04*i,.36-.27*i,.34),(0,.28-.27*i,.50),(.46-.04*i,.36-.27*i,.34)],.045,'bone')
    for s in(-1,1): k.ball((.34,.30,.34),(s*.66,.42,.05),'steel'); spike(k,s*.80,.55,.1,s*.8,.6); spike(k,s*.86,.36,.1,s,-.05,.24)
    k.ball((.15,.17,.12),(0,.12,.52),'visor')
def scorpion_grips(k):
    for s in(-1,1):
        x=s*.42; k.ball((.27,.36,.24),(x,.34,0),'purple'); [k.ball((.28,.09,.25),(x,.56-.19*i,.05),'gut' if i%2 else 'purple') for i in range(3)]; k.ball((.24,.24,.22),(x,-.10,.04),'steel')
        for i in range(3): k.pipe([(x-.15+.15*i,-.24,.06),(x-.17+.17*i,-.48,.14),(x-.12+.12*i,-.70,.08)],.06,'bone')
        k.ball((.13,.13,.1),(x,.34,.24),'green'); k.ball((.06,.06,.05),(x-.03,.38,.33),'lampG')
def scorpion_legs(k):
    for s in(-1,1):
        x=s*.36; k.ball((.24,.42,.26),(x,.20,0),'purple'); k.ball((.27,.10,.28),(x,.50,0),'bone'); k.ball((.26,.20,.44),(x,-.36,.14),'gun'); k.plate((.46,.10,.86),(x,-.54,.14),'char',bev=.03)
        for i in range(3): k.pipe([(x+s*.16,.30-.24*i,.1),(x+s*.40,.38-.26*i,.14),(x+s*.48,.06-.26*i,.1)],.05,'gut'); k.ball((.05,.07,.05),(x+s*.48,.02-.26*i,.1),'bone')
        [k.pipe([(x-.12+.12*i,-.42,.5),(x-.13+.13*i,-.52,.66)],.05,'bone') for i in range(3)]
def club_plate(k):
    k.ball((.56,.50,.40),(0,-.02,0),'steel'); k.plate((.5,.34,.2),(.12,.05,.34),'plate',bev=.05,rz=.4); k.pipe([(-.35,.25,.28),(-.05,-.05,.42),(.3,-.32,.28)],.05,'red')
    for a in(20,75,130,190,250,310): r=math.radians(a); spike(k,.46*math.cos(r),.42*math.sin(r)-.02,.05,math.cos(r),math.sin(r),.28,.085)
def venom_gland(k):
    for x,y,r in((-.22,.05,.40),(.26,.16,.32),(.06,-.34,.30)): k.ball((r,r,r*.9),(x,y,0),'green'); k.ball((r*.34,r*.34,r*.25),(x-.06,y+.10,r*.8),'lampG')
    k.pipe([(.30,.42,0),(.40,.62,.05),(.60,.66,.05)],.10,'gut'); k.ball((.13,.10,.12),(.64,.66,.05),'purple'); k.pipe([(-.5,-.2,.2),(-.1,-.2,.42),(.35,-.15,.3)],.035,'purple')
def merc_core(k):
    k.ball((.34,.40,.34),(0,.04,0),'visor'); k.ball((.13,.15,.1),(-.10,.18,.30),'glint'); k.cyl(.40,.13,(0,-.34,0),'steel',22,rot=U); k.cyl(.36,.12,(0,.44,0),'steel',22,rot=U)
    for s in(-1,1): k.pipe([(s*.30,.46,.1),(s*.56,.25,.15),(s*.48,-.15,.2),(s*.66,-.5,.1)],.055,'red'); k.pipe([(s*.15,-.38,.1),(s*.28,-.62,.1),(s*.10,-.80,.05)],.055,'gut')
    k.pipe([(0,.5,0),(.06,.70,0),(.24,.78,0)],.07,'gut')
SHAPES=dict(bits=bits,stim=stim,grenade=grenade,scrap_plating=scrap,servo_motor=servo,gyro_core=gyro,reagent_vial=reagent,catalyst_ampoule=catalyst,volatile_isotope=isotope,tissue_sample=tissue,glandular_sac=gland,neural_cluster=neural,gold_filament=gold,reliquary_shard=shard,star_pearl=pearl,blueprint=blueprint,flight_recorder=recorder,filtration_chip=chip,part_rust=rust,part_glass=glass,part_meat=tongue,black_heart=dark_heart,
  flywheel=flywheel,long_barrel=long_barrel,wide_bore=wide_bore,scorcher=scorcher,splitter=splitter,bloodrush=bloodrush,tractor_coil=tractor,daisy_chain=chain,overload=overload,third_bell=third_bell,crown_of_teeth=crown,
  club_plate=club_plate,venom_gland=venom_gland,merc_core=merc_core,scorpion_hood=scorpion_hood,scorpion_carapace=scorpion_carapace,scorpion_grips=scorpion_grips,scorpion_legs=scorpion_legs)
WORN=dict(helmet=helmet,armour=armour,gauntlets=gauntlets,boots=boots,adrenal=adrenal,clot=clot,heart=heart,lure=lure,stim_gland=stim_gland,nerve=nerve); TIERS=['common','uncommon','rare','epic']
def bounds(k):
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); P=[]
    for o,_,_ in k.obs:
        e=o.evaluated_get(dg); m=e.to_mesh(); P+=[e.matrix_world@v.co for v in m.vertices]; e.to_mesh_clear()
    x=[p.x for p in P]; y=[p.y for p in P]; return min(x),max(x),min(y),max(y)
def icon(id,S):
    """Fills its square, less a pixel all round for the outline."""
    k=Ship(); k.use('industrial'); base,_,last=id.rpartition('_')
    if id in SHAPES: SHAPES[id](k); k.turn((0,.32,0),(.32,0,0))
    elif last in TIERS: WORN[base](k,TIERS.index(last)); k.turn((0,.30,0),(.22,0,0))
    elif id in ART['guns']: gunmodel(k,id); k.turn((0,.25,0),(.25,0,0),(0,0,.62))
    else: blocks(k,ART['mods'][id],16,16,10.); k.turn((0,.36,0),(.34,0,0))
    a,b,c,d=bounds(k); s=(S-2.2)/max(b-a,d-c)/32
    return shot(k,S,S,s,amb=.13,ss=max(4,192//S),outline='0c0c0e',centre=((a+b)/2,(c+d)/2),samples=12,lines=S>16)
def icons(S): return np.concatenate([icon(n,S) for n in names('scripts/loot/loot_icons.gd')],1)
def guns_at(z):
    r=[]
    for n in names('scripts/loot/gun_looks.gd'):
        k=Ship(); k.use('industrial'); gunmodel(k,n); k.turn((0,.16,0),(.30,0,0)); a,b,c,d=bounds(k); s=min(10./32*z,(56*z-3)/(b-a)/32,(24*z-3)/(d-c)/32)
        r.append(shot(k,56*z,24*z,s,amb=.13,ss=max(4,16//z),outline='0c0c0e',centre=((a+b)/2,(c+d)/2),samples=12,lines=z>1))
    return np.concatenate(r,1)
# ---------------------------------------------------------------- the player in the launch bay
def person(worn):
    """worn: piece -> tier. Bare is a dark undersuit and a cyborg's face; the raid's marine once all of it is on."""
    k=Ship(); k.use('industrial'); b=lambda s,l,r,bev=.05,rz=0: k.plate(s,l,r,rz=rz,bev=bev); C='suit'; hd,ar,ga,bo=[worn.get(i) for i in range(4)]
    b((1.05,1.35,.42),(0,1.0,-.55),'gun',.1); [k.cyl(.15,.45,(s*.38,.25,-.6),'steel',14,rot=(math.pi/2,0,0)) for s in(-1,1)]
    b((1.12,1.0,.62),(0,1.05,0),C,.20); b((.84,.8,.52),(0,.25,0),C,.14); b((.9,.35,.5),(0,-.18,0),'gun',.06); b((.24,.20,.1),(0,-.18,.28),'yellow',.03); b((.5,.10,.1),(0,1.02,.32),'gun',.02); b((.10,.7,.06),(0,.7,.33),'gun',.02); k.ball((.06,.06,.04),(.3,1.25,.33),'lampR')
    for s in(-1,1):
        k.pipe([(s*.30,-.35,0),(s*.38,-1.5,.06),(s*.42,-2.75,0)],.25,C); b((.44,.5,.42),(s*.40,-1.55,.08),'gun',.08); b((.56,.30,.76),(s*.44,-3.0,.12),'gun',.10)
        if s<0: k.pipe([(s*.76,1.32,0),(s*.98,.55,.02),(s*.92,-.25,.22)],.19,C); k.ball((.15,.20,.15),(s*.92,-.42,.26),'face')
        else: k.ball((.27,.27,.27),(s*.76,1.34,0),'steel'); k.pipe([(s*.78,1.2,0),(s*.98,.6,.02)],.14,'gun'); k.ball((.17,)*3,(s*.98,.55,.04),'steel'); k.pipe([(s*.98,.5,.04),(s*.92,-.22,.22)],.12,'steel'); k.pipe([(s*1.08,.95,.05),(s*1.12,.55,.12),(s*1.02,.1,.2)],.035,'red'); k.ball((.15,.19,.15),(s*.92,-.42,.26),'steel')
    k.cyl(.20,.3,(0,1.72,0),'steel',14,rot=(math.pi/2,0,0)); [k.pipe([(s*.14,1.85,.1),(s*.22,1.66,.2),(s*.2,1.45,.3)],.035,'red') for s in(-1,1)]
    k.ball((.36,.46,.38),(0,2.22,0),'face'); b((.46,.26,.4),(0,1.92,.06),'steel',.07); [k.box((.05,.12,.04),(x,1.92,.27),'char') for x in(-.12,0,.12)]; k.ball((.37,.30,.38),(0,2.46,-.04),'hair')
    b((.32,.46,.36),(.21,2.28,.08),'steel',.07); k.cyl(.12,.16,(.17,2.26,.27),'gun',16,rot=(0,0,.01)); k.ball((.075,.075,.06),(.17,2.26,.37),'lampR'); k.box((.12,.05,.04),(-.15,2.26,.35),'sign'); k.box((.05,.05,.04),(-.14,2.26,.37),'char'); b((.18,.05,.06),(-.15,2.35,.34),'hair',.01); b((.10,.16,.10),(-.03,2.15,.36),'face',.03); k.pipe([(.37,2.4,.05),(.5,2.2,.0),(.36,1.95,.05)],.035,'gun')
    if bo is not None:
        A='wood' if bo==0 else 'armA'
        for s in(-1,1): b((.52,1.0,.52),(s*.42,-2.36,.06),A,.10); b((.64,.38,.86),(s*.44,-3.0,.13),A,.10); b((.68,.12,.90),(s*.44,-3.16,.13),'char',.03); b((.56,.13,.58),(s*.41,-1.92,.06),T(bo),.03); b((.24,.5,.1),(s*.42,-2.4,.32),'armB' if bo else 'gun',.04); b((.44,.12,.2),(s*.44,-2.92,.52),T(bo),.03) if bo>1 else 0; [k.cyl(.10,.4,(s*.74,-2.6,-.05),'steel',12,rot=U),k.ball((.09,.18,.09),(s*.74,-2.9,-.05),'fire')] if bo>2 else 0
    if ar is not None:
        A='wood' if ar==0 else 'armA'; b((1.20,1.02,.74),(0,1.10,.04),A,.16); [b((.43,.55,.10),(s*.29,1.18,.42),'armB' if ar else 'gun',.05) for s in(-1,1)]; b((.78,.42,.62),(0,.38,.04),A,.10); b((.16,.66,.10),(0,1.1,.46),T(ar),.03)
        for s in(-1,1): k.ball((.34,.36,.36),(s*.82,1.40,0),A); b((.36,.10,.44),(s*.85,1.24,.16),T(ar),.03) if ar else 0; b((.52,.92,.48),(s*.36,-.98,.06),A,.10); b((.2,.4,.08),(s*.36,-.95,.31),'armB' if ar else 'gun',.03)
        if ar>1: b((.80,.10,.66),(0,.60,.05),T(ar),.03)
        if ar>2: [b((.16,.5,.6),(s*.72,1.72,-.05),'steel',.05,rz=-s*.3) for s in(-1,1)]; k.ball((.10,.10,.07),(0,1.2,.52),'core')
    if ga is not None:
        A='wood' if ga==0 else 'armA'
        for s in(-1,1): b((.44,.72,.44),(s*.95,.10,.14),A,.08); b((.47,.12,.47),(s*.96,.42,.12),T(ga),.03); k.ball((.21,.24,.21),(s*.92,-.42,.27),'gun' if ga==0 else 'armB'); b((.26,.3,.1),(s*.95,.06,.36),T(ga),.03) if ga>1 else 0; k.ball((.07,.07,.05),(s*.95,.06,.42),'core') if ga>2 else 0
    if hd is not None:
        k.ball((.47,.52,.48),(0,2.25,0),'armB' if hd>1 else 'plate'); b((.34,.16,.24),(0,1.88,.38),'gun',.04)
        if hd==0: b((.62,.18,.2),(0,2.25,.42),'char',.04); b((.98,.10,.6),(0,2.44,.12),T(0),.03)
        else: k.ball((.37,.21,.22),(0,2.24,.34),'visor'); b((.14,.62,.84),(0,2.53,0),T(hd),.05)
        if hd>1: [b((.14,.4,.4),(s*.47,2.22,.05),T(hd),.04) for s in(-1,1)]
        if hd>2: [b((.10,.42,.10),(s*.40,2.76,-.05),'steel',.03,rz=-s*.35) for s in(-1,1)]
    k.turn((0,-.30,0),(.05,0,0)); return shot(k,128,224,1.02,amb=.14,ss=6,light=(-.6,.6,.8),outline='0c0c0e',centre=(0,-.27))
def keep(m):
    """Drops loose specks: a changed pixel stays only among others."""
    for _ in range(3): p=np.pad(m,1).astype(int); m=m&(sum(np.roll(p,(j,i),(0,1)) for j in(-1,0,1) for i in(-1,0,1) if i or j)[1:-1,1:-1]>=4)
    return m
def body():
    """The bare body, then for each piece at each rarity only what it changes, so they stack."""
    bare=person({}); r=[bare]
    for piece in range(4):
        for t in range(4): a=person({piece:t}); a[~keep((np.abs(a-bare)>.004).any(2))]=0; r.append(a)
    return np.concatenate(r,1)
JOBS={**{'icons_%d'%s:(lambda s=s:icons(s)) for s in(16,32,48,64)},**{'guns_%d'%z:(lambda z=z:guns_at(z)) for z in(1,2,3,4)},'body':body}
PLACES=dict(icons_16='../loot/loot_icons',body='../loot/body_parts',guns_1='../loot/gun_looks',**{'icons_%d'%s:'../loot/loot_icons_%d'%s for s in(32,48,64)},**{'guns_%d'%z:'../loot/gun_looks_%d'%z for z in(2,3,4)})
def build(job,out):
    a=JOBS[job](); out=os.path.abspath(out); game=os.path.isdir(os.path.join(out,'..','tiles')); save(a,os.path.normpath(os.path.join(out,(PLACES[job] if game else job)+'.png')),grid=False) # a frame is as tall as its sheet
    print('BUILT',job,a.shape[1],'x',a.shape[0])
