"""MOCK-UP for docs/plans/biodome.html, not in the game. The Biodome: tiles, plants, containers, the boom, the seeder and the First seed.
blender -b --factory-startup -P biodome_mockup.py -- <job> <out>"""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True
import world
from world import *
cos,sin,pi=math.cos,math.sin,math.pi
PAL=dict(body='4a4c3c 626450 7c7e66 989a80 b8b89c',metal='14181a 20282a 2e3838 404c4a 566460 6e7c76 8c9a90',wall='3c4034 565a48 747860 92967a b0b294 ccccb0 e6e4cc',void='070a07',accent='5a8a1e c8ff6a',
  floor='141a14 141a14 141a14 141a14 1f281e 1f281e 1f281e 28332a',seam='0f140f',inset='0f140f 0f140f 0f140f 0f140f 182018 182018 182018 212b22',roof='060906 060906 060906 060906 0c110c 0c110c 0c110c 131a13',
  glass='0e2420 16382e 245240 5c9478',meat='0e2412 16381a 225224 34702c 4c9036 72b044 a4d05c',vein='2a1c10 463018',screen='c8ff6a',liquid='123a3c 1c5a58 2e8078 62b8a0',core='3a6a10 8ac82a c8ff6a f4ffd0',
  green='16381a 2a5e24 46862e 74b040 a8d85c',red='7a2c40 b04a5c dc7c84 f4b4ac',wood='2c1e12 463018 64482a 826440',pus='a07820 d0a838 f0d468 fff4b8',purple='5a2a58 8a4684 b870a8 e0a8cc',
  skin='1c2a10 34481a 567028 82983c b4c05c',skin2='3c2412 64401e 926432 c0925a',bone='8a7c50 c4b684 f0e6bc',maw='140a08 2c1210 4a1c18')
old=world.ramps
def ramps2(b):
    if b!='biodome': return old(b)
    r=old('science'); r.update({k:[hx(c) for c in v.split()] for k,v in PAL.items()}); return r
world.ramps=ramps2; B='biodome'
def leaf(k,p,a,l,w,z,role='green',lift=.25): # a long leaf that rises and bends over
    x,y=p; n=4; q=[(x+cos(a)*l*i/n,y+sin(a)*l*i/n,z+lift*sin(i/n*pi*.8)*l) for i in range(n+1)]
    for i in range(n): m=tuple((u+v)/2 for u,v in zip(q[i],q[i+1])); k.ball((l/n*.75,w*(1,1.25,1,.55)[i],.035),m,role,rz=a)
def face_biodome(k,v):
    k.box((3,.3,1.1),(0,-.35,.5),'void')
    for dx in REP:
        if v in(0,4) or dx: # a greenhouse wall: a low wall, glass over it, things growing behind
            k.plate((.96,.2,.28),(dx,-.42,.26),'wall',bev=.04); k.box((.9,.04,.46),(dx,-.46,.62),'glass')
            g=random.Random(v*9+dx); [k.ball((.13,.03,g.uniform(.10,.2)),(dx+g.uniform(-.34,.34),-.50,.48+g.uniform(0,.1)),'meat') for _ in range(4)]
            k.box((.06,.1,.56),(dx-.48,-.5,.62),'wall'); k.box((.04,.08,.5),(dx,-.5,.62),'wall')
    k.box((3,.40,.11),(0,-.36,.055),'metal'); k.box((3,.42,.14),(0,-.36,.94),'wall')
    if v==1: # a planting shelf
        k.box((.96,.2,.8),(0,-.44,.5),'metal')
        for z in(.2,.54):
            k.box((.94,.18,.10),(0,-.56,z),'wood')
            for i in range(5): k.ball((.10,.08,.13),(-.36+i*.18,-.58,z+.14),'green' if (i+round(z*10))%3 else 'red')
        k.box((.9,.06,.04),(0,-.60,.86),'core')
    elif v==2: # a broken pane, and what came through it
        k.plate((.96,.2,.28),(0,-.42,.26),'wall',bev=.04); k.box((.9,.04,.46),(0,-.46,.62),'void')
        for x,l in((-.34,.5),(-.1,.8),(.16,.62),(.36,.42)): k.pipe([(x*.5,-.5,.66),(x,-.62,.54),(x*1.1,-.62,.9-l)],.045,'green'); k.ball((.12,.05,.08),(x*1.1,-.66,.92-l),'meat'); k.ball((.10,.05,.07),(x,-.66,.56),'green')
    elif v==3: # water pipes and a valve
        k.box((.98,.1,.8),(0,-.42,.5),'wall')
        for z,r in((.72,.08),(.50,.05),(.28,.10)): k.pipe([(-.52,-.55,z),(.52,-.55,z)],r,'liquid' if z==.5 else 'metal')
        k.ring(.15,.03,(.2,-.68,.28),'red'); k.obs[-1][0].rotation_euler=UP
    elif v==4: k.box((.18,.16,.86),(0,-.52,.5),'wall'); k.box((.08,.05,.5),(0,-.62,.6),'core')
    elif v==5: # ivy
        k.plate((.96,.2,.74),(0,-.42,.5),'wall',bev=.04); g=random.Random(3)
        for _ in range(26): k.ball((g.uniform(.07,.12),.05,g.uniform(.06,.1)),(g.uniform(-.44,.44),-.54-g.random()*.05,g.uniform(.15,.95)),g.choice(('green','meat')))
world.face_biodome=face_biodome
def growth(i,n=96): # low growth over the floor: you walk on it, so it is dull and flat
    k=Kit(); g=random.Random(i*5+2)
    for _ in range(46): a=g.uniform(0,6.28); r=g.random()**.7*1.25; k.ball((g.uniform(.10,.26),g.uniform(.08,.2),.02),(r*cos(a),r*sin(a),.0),'roofgreen',rz=g.uniform(0,3))
    for _ in range(10): a=g.uniform(0,6.28); r=g.random()*1.1; k.ball((.035,.035,.03),(r*cos(a),r*sin(a),.05),'moss2')
    return k
def tall(k,i): # a tile of tall plants: nothing in it can be seen
    g=random.Random(i*13+1)
    for y in(.34,.0,-.34): # three rows of broad leaves, so the tile behind is covered
        for j in range(4):
            x=-.42+j*.28+g.uniform(-.05,.05); h=g.uniform(.72,1.05); k.pipe([(x,y,0),(x+g.uniform(-.06,.06),y,h)],.03,'vein')
            for q in range(4): leaf(k,(x,y),g.uniform(0,6.28),g.uniform(.24,.36),.12,h*(.2+q*.24),'meat' if q<2 else g.choice(('green','green','meat')))
    if i==1: k.ball((.11,.11,.10),(.1,-.1,1.1),'red'); k.ball((.05,.05,.05),(.1,-.17,1.14),'pus')
    if i==2: k.ball((.09,.09,.16),(-.16,0,1.14),'purple')
def cut(k,i):
    g=random.Random(i*3+7)
    for j in range(6): x,y=g.uniform(-.38,.38),g.uniform(-.3,.3); k.cyl(.035,g.uniform(.08,.2),(x,y,0),'green',8)
    for j in range(5): k.ball((.15,.06,.02),(g.uniform(-.35,.35),g.uniform(-.3,.3),.02),'meat',rz=g.uniform(0,3))
def planter(k):
    k.plate((1.8,.74,.36),(0,0,.19),'wall',bev=.05); k.box((1.64,.56,.04),(0,0,.37),'wood'); g=random.Random(4)
    for x in(-.62,-.2,.24,.64):
        for q in range(5): leaf(k,(x,.02),q*1.26+x,.28,.07,.42,'green' if q%2 else 'meat',.5)
        k.ball((.12,.11,.13),(x,-.08,.66),'red' if x*x>.2 else 'pus')
def tank(k): # glass column with something in leaf
    k.cyl(.42,.16,(0,0,0),'metal',24); k.cyl(.33,.86,(0,0,.16),'liquid',24); k.cyl(.40,.12,(0,0,1.02),'wall',24); k.pipe([(0,-.34,.2),(.06,-.35,.6),(-.02,-.34,.92)],.03,'green')
    for z,s in((.4,1),(.58,-1),(.76,1)): k.ball((.13,.03,.06),(s*.12,-.35,z),'green')
def sprayer(k):
    k.cyl(.36,.64,(-.45,0,.08),'green',24); k.cyl(.30,.08,(-.45,0,.72),'metal',24); k.plate((.8,.6,.5),(.42,0,.28),'wall',bev=.05); k.box((.4,.04,.2),(.42,-.32,.36),'glass'); k.box((.12,.05,.1),(.62,-.34,.2),'accent')
    k.pipe([(-.3,-.2,.7),(0,-.3,.9),(.3,-.2,.6)],.04,'metal'); k.box((1.84,.6,.08),(0,0,.04),'metal')
def pod_(k):
    k.ball((.4,.34,.1),(0,0,.03),'wood'); k.ball((.3,.28,.44),(0,0,.52),'green')
    for a in range(5): a=a*1.256+.4; leaf(k,(cos(a)*.1,sin(a)*.1),a,.5,.11,.1,'meat',.8)
    k.ball((.10,.05,.2),(0,-.27,.6),'pus')
def seeder(k,t,look=0):
    s=lambda p=0:S(t,p)
    for a,p in((.7,0),(-.7,.5),(2.4,.5),(-2.4,0),(1.57,.25),(-1.57,.75)): # it walks on roots
        r=.52+.05*s(p); k.pipe([(cos(a)*.2,sin(a)*.2,.34),(cos(a+.1)*.4,sin(a+.1)*.4,.40),(cos(a+.06*s(p))*r*1.25,sin(a+.06*s(p))*r*1.25,.03)],.055,'skin2')
    k.ball((.38,.36,.28),(-.06,0,.40),'skin'); 
    for i in range(7): a=i*6.283/7+.2; k.ball((.24,.11,.05),(-.06+cos(a)*.40,sin(a)*.40,.52+.02*s()),'green',rz=a) # a collar of leaves
    k.ball((.25+.02*s(),.25+.02*s(),.24),(-.06,0,.70),'skin2')
    if look==0: # a seed head, like a sunflower that has gone over
        for i in range(13): a=i*6.283/13; k.ball((.13,.05,.04),(-.06+cos(a)*.28,sin(a)*.28,.82),'pus',rz=a)
        for i in range(19): a=i*2.4; r=.05*math.sqrt(i); k.ball((.035,.035,.04),(-.06+cos(a)*r,sin(a)*r,.94),'maw' if i%2 else 'bone')
    elif look==1: # an open throat with teeth of thorn
        k.ball((.24,.24,.1),(-.06,0,.84),'red'); k.ball((.16,.16,.08),(-.06,0,.92),'maw')
        for i in range(10): a=i*.6283; k.pipe([(-.06+cos(a)*.24,sin(a)*.24,.88),(-.06+cos(a)*.12,sin(a)*.12,1.0)],.022,'bone')
    else: # somebody, still in there
        k.ball((.17,.14,.14),(.08,0,.84),'face'); [k.ball((.04,.03,.03),(.12,q*.06,.97),'maw') for q in(-1,1)]; k.ball((.05,.06,.03),(.20,0,.92),'maw')
        for i in range(8): a=i*.6+.9; k.ball((.16,.05,.04),(-.04+cos(a)*.22,sin(a)*.22,.86),'red',rz=a)
    k.pipe([(.30,.16,.40),(.52,.20+.03*s(),.46),(.66,.08,.36)],.045,'skin'); k.pipe([(.30,-.16,.40),(.52,-.20-.03*s(.5),.46),(.66,-.08,.36)],.045,'skin')
S=lambda t,p=0: sin((t+p)*math.tau)
def sprout(k,i): # 0 a seed in the floor, 1 half grown, 2 about to open
    h=(.12,.3,.46)[i]; k.ball((.16+.08*i,.15+.07*i,.03),(0,0,.01),'wood'); k.ball((h*.55,h*.5,h*.8),(0,0,h*.6),'skin' if i<2 else 'pus')
    for q in range(3+i): a=q*6.283/(3+i); leaf(k,(0,0),a,.16+.11*i,.05+.015*i,.04,'green',.9)
def seed(k,taken=0): # the First seed, in its cradle
    k.cyl(.95,.14,(0,0,0),'metal',8); k.cyl(.86,.12,(0,0,.14),'wall',8); k.cyl(.62,.06,(0,0,.26),'wood',24)
    for a in range(6):
        a=a*1.047+.3; k.pipe([(cos(a)*.8,sin(a)*.8,.2),(cos(a)*.74,sin(a)*.74,.9),(cos(a)*.44,sin(a)*.44,1.42)],.05,'wall')
    k.ring(.44,.05,1.44,'wall')
    if taken: [k.ball((.14,.1,.04),(.3*cos(a*1.3),.3*sin(a*1.3),.34),'skin2',rz=a) for a in range(5)]; return
    k.ball((.34,.34,.5),(0,0,.84),'core')
    for a in range(5): a=a*1.256+.5; k.pipe([(cos(a)*.1,sin(a)*.1,1.36),(cos(a)*.34,sin(a)*.34,1.0),(cos(a+.5)*.38,sin(a+.5)*.38,.6),(cos(a+.9)*.2,sin(a+.9)*.2,.32)],.045,'green')
def vines(k):
    g=random.Random(8); k.box((4,.3,.02),(0,-.1,0),'seam')
    for i in range(15): x=-1.85+i*.264; k.pipe([(x,g.uniform(-.2,.1),0),(x+g.uniform(-.3,.3),-.2,.4),(x+g.uniform(-.2,.2),-.1,1.0)],g.uniform(.05,.09),g.choice(('green','meat','vein')))
    for i in range(3): z=.25+i*.26; k.pipe([(-2+j*.5,-.28+.06*(j%2),z+g.uniform(-.12,.12)) for j in range(9)],.06,'green')
    for i in range(24): k.ball((.12,.05,.08),(g.uniform(-1.9,1.9),-.34,g.uniform(.1,1.0)),g.choice(('green','meat')))
    for x in(-1.1,.3,1.4): k.ball((.11,.06,.11),(x,-.4,.6),'red')
def boom(k): # the watering boom: a truss on wheels that swings round a post; blades on the outer half
    for y in(-.17,.17): k.box((5.6,.06,.08),(2.9,y,.5),'wall')
    for i in range(14): k.box((.05,.4,.05),(.3+i*.4,0,.5),'metal',rz=.5 if i%2 else -.5)
    k.pipe([(.2,0,.6),(5.6,0,.6)],.05,'liquid')
    for i in range(6): k.cyl(.06,.06,(.6+i*.4,0,.62),'accent',8)
    for i in range(7): k.box((.10,.74,.05),(3.1+i*.4,0,.44),'steel',rz=.35)
    k.box((2.7,.10,.05),(4.3,0,.66),'hazard')
    k.plate((.44,.62,.34),(5.6,0,.5),'wall',bev=.05); k.ball((.1,.1,.08),(5.6,0,.72),'core')
def post(k): k.cyl(.52,.14,(0,0,0),'hazard',8); k.cyl(.42,.3,(0,0,.14),'wall',20); k.cyl(.26,.2,(0,0,.44),'metal',20); k.ball((.16,.16,.12),(0,0,.68),'core')
def lily(k,i): [k.ball((r,r*.92,.02),(x,y,0),'green') for x,y,r in(((0,0,.3),(.3,.24,.16)) if i else ((-.1,.05,.26),))]; i and k.ball((.07,.07,.07),(.0,.02,.08),'red')
def r_(f,w,h,foot=16,*a,**o): k=Kit(); f(k,*a); k.obs=[(x,r,min(p,250)) for x,r,p in k.obs]; return raid(k,B,w,h,foot=foot,**o)
def t_(f,w,h,*a,size=1.,xoff=0.,outline='0c0c0e',light=(0,0,1)): k=Kit(); f(k,*a); k.obs=[(x,r,min(p,250)) for x,r,p in k.obs]; bpy.context.view_layer.update(); return pix(k.shoot(w,h,view='top',light=light,size=size,xoff=xoff),ramps2(B),outline=outline)
def growths():
    out=[]
    for i in range(3):
        k=growth(i); k.obs=[(o,{'roofgreen':'roof','moss2':'inset'}[r],p) for o,r,p in k.obs]
        R=ramps2(B); R['roof']=[hx(c) for c in '1a2a18 1e3019 24391c 2c4420'.split()]; R['inset']=[hx(c) for c in '3a5626 4c6c2e'.split()]
        out.append(pix(k.shoot(96,96,view='top',light=(0,0,1)),R,outline=None))
    return row(out)
JOBS=dict(tiles=lambda:tiles(B),growth=growths,
  tall=lambda:row([r_(tall,48,64,14,i) for i in range(4)]),cut=lambda:row([r_(cut,48,64,14,i) for i in range(2)]),
  props=lambda:row([r_(lambda k:crate(k,'science'),64,64,17),r_(lambda k:locker(k,'science'),64,64,17),r_(tank,64,64,17),r_(pod_,64,64,17),r_(planter,64,64,17),r_(sprayer,64,64,17)]),
  seeder=lambda:grid([row([t_(seeder,64,64,i/4,l) for i in range(4)]) for l in range(3)]),
  seeder_big=lambda:row([r_(seeder,160,160,60,.1,l,size=3.4) for l in range(3)]),
  sprout=lambda:row([t_(sprout,32,32,i) for i in range(3)]),seed=lambda:row([r_(seed,96,96,34,x) for x in(0,1)]),vines=lambda:r_(vines,128,48,10),
  boom=lambda:t_(boom,192,32,xoff=3.,light=(-.5,.5,1)),post=lambda:t_(post,48,48),lily=lambda:row([t_(lily,32,32,i) for i in range(2)]))
j,out=sys.argv[sys.argv.index('--')+1:][:2]; save(JOBS[j](),f'{out}/{j}.png',grid=False); print('BUILT',j)
