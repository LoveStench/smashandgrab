"""The Biodome (docs/art-bible.md): wall faces, growth, plants, containers, the watering boom, the First seed, its vines, the
Seeder's seeds, lilies. Part of world.py, which loads it last; the Seeder itself is in creatures.py, the hulk section in space.py."""
import world
from world import *
cos,sin,pi=math.cos,math.sin,math.pi; B='biodome'
def leaf(k,p,a,l,w,z,role='green',lift=.25):
    """A long leaf that rises and bends over."""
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
def moss(i):
    """Low growth over the floor, a patch three tiles square: you walk on it, so it is dull and flat."""
    k=Kit(); g=random.Random(i*5+2)
    for _ in range(46): a=g.uniform(0,6.28); r=g.random()**.7*1.25; k.ball((g.uniform(.10,.26),g.uniform(.08,.2),.02),(r*cos(a),r*sin(a),.0),'mould',rz=g.uniform(0,3),part=1)
    for _ in range(10): a=g.uniform(0,6.28); r=g.random()*1.1; k.ball((.035,.035,.03),(r*cos(a),r*sin(a),.05),'mouldvein',part=2)
    return top(k,B,96,96,light=(0,0,1))
def ivy(i):
    """Ivy hanging down a wall face, over whatever biome the wall is."""
    g=random.Random(60+i); k=Kit()
    for q in range(3+i%2):
        x=-.36+q*.26+g.uniform(-.05,.05); l=g.uniform(.3,.85); k.pipe([(x,-.56,1.0),(x+.04,-.57,1.0-l*.5),(x-.02,-.57,1.0-l)],.022,'vein')
        for j in range(int(l/.13)): z=1.0-j*.13; k.ball((.10,.04,.07),(x+(.07 if j%2 else -.07),-.60,z),'green' if (j+q)%3 else 'meat')
    return raid(k,B,32,32,outline=None)
def growth_sheet(): return grid([row([moss(i) for i in range(4)]),row([ivy(i) for i in range(4)])])
# ---------------------------------------------------------------- plants
def tall(k,i):
    """A tile of tall plants: nothing in it can be seen."""
    g=random.Random(i*13+1)
    for y in(.34,.0,-.34): # three rows of broad leaves, so the tile behind is covered
        for j in range(4):
            x=-.42+j*.28+g.uniform(-.05,.05); h=g.uniform(.72,1.05); k.pipe([(x,y,0),(x+g.uniform(-.06,.06),y,h)],.03,'vein')
            for q in range(4): leaf(k,(x,y),g.uniform(0,6.28),g.uniform(.24,.36),.12,h*(.2+q*.24),'meat' if q<2 else g.choice(('green','green','meat')))
    if i==1: k.ball((.11,.11,.10),(.1,-.1,1.1),'red'); k.ball((.05,.05,.05),(.1,-.17,1.14),'pus')
    if i==2: k.ball((.09,.09,.16),(-.16,0,1.14),'purple')
def stubble(k,i):
    g=random.Random(i*3+7)
    for j in range(6): x,y=g.uniform(-.38,.38),g.uniform(-.3,.3); k.cyl(.035,g.uniform(.08,.2),(x,y,0),'green',8)
    for j in range(5): k.ball((.15,.06,.02),(g.uniform(-.35,.35),g.uniform(-.3,.3),.02),'meat',rz=g.uniform(0,3))
def scrap(k,i):
    """What flies off a plant: leaves, a stalk, a petal."""
    if i<3: leaf(k,(-.16,0),0,.34,(.10,.07,.12)[i],.05,'green' if i!=1 else 'meat',.2)
    elif i==3: k.pipe([(-.18,-.05,.1),(.0,.04,.1),(.18,.0,.1)],.03,'vein'); k.ball((.09,.05,.03),(.12,.05,.12),'green')
    elif i==4: k.ball((.12,.08,.04),(0,0,.1),'red')
    else: k.ball((.09,.06,.04),(0,0,.1),'green'); k.ball((.06,.05,.04),(.08,.05,.1),'meat')
def parts(k): k.obs=[(x,r,min(p,250)) for x,r,p in k.obs]; return k
def stand(f,w,h,foot,*a): k=Kit(); f(k,*a); return raid(parts(k),B,w,h,foot=foot)
def above(f,w,h,*a,light=(0,0,1),**o):
    k=Kit(); f(k,*a); parts(k); bpy.context.view_layer.update(); return pix(k.shoot(w,h,view='top',light=light,**o),ramps(B))
def plants_sheet():
    """48x64 cells with the tile's middle 14 px up: four kinds standing, then two cut. Under them six scraps, 16x16."""
    return grid([row([stand(tall,48,64,14,i) for i in range(4)]+[stand(stubble,48,64,14,i) for i in range(2)]),np.pad(row([above(scrap,16,16,i) for i in range(6)]),((0,16),(0,0),(0,0)))])
# ---------------------------------------------------------------- containers, whole and broken
def rags(k,n,seed,w=.6,role='green'):
    g=random.Random(seed)
    for _ in range(n): leaf(k,(g.uniform(-w,w),g.uniform(-.2,.2)),g.uniform(0,6.28),g.uniform(.2,.4),.07,.06,g.choice((role,'meat')),.1)
def planter(k,x=0):
    k.plate((1.8,.74,.36),(0,0,.19),'wall',bev=.05); k.box((1.64,.56,.04),(0,0,.37),'wood'); g=random.Random(4)
    if x: k.plate((.5,.16,.3),(-.3,-.42,.12),'wall',rz=.3,bev=.03); k.ball((.34,.2,.12),(-.3,-.24,.30),'wood'); [k.cyl(.03,g.uniform(.08,.2),(q*.25-.6,g.uniform(-.1,.15),.38),'green',8) for q in range(6)]; return
    for x in(-.62,-.2,.24,.64):
        for q in range(5): leaf(k,(x,.02),q*1.26+x,.28,.07,.42,'green' if q%2 else 'meat',.5)
        k.ball((.12,.11,.13),(x,-.08,.66),'red' if x*x>.2 else 'pus')
def tank(k,x=0):
    """A glass column with something in leaf."""
    k.cyl(.42,.16,(0,0,0),'metal',24)
    if x:
        k.cyl(.33,.14,(0,0,.16),'glass',24); [k.pipe([(c*.31,-.12-s*.1,.2),(c*.33,-.12-s*.1,.2+h)],.03,'liquid') for c,s,h in((-1,0,.36),(1,.3,.22),(-.3,1,.14))]; rags(k,5,3,.3); return
    k.cyl(.33,.86,(0,0,.16),'liquid',24); k.cyl(.40,.12,(0,0,1.02),'wall',24); k.pipe([(0,-.34,.2),(.06,-.35,.6),(-.02,-.34,.92)],.03,'green')
    for z,s in((.4,1),(.58,-1),(.76,1)): k.ball((.13,.03,.06),(s*.12,-.35,z),'green')
def sprayer(k,x=0):
    """A tank on a pump: what the boom drinks from."""
    k.box((1.84,.6,.08),(0,0,.04),'metal'); k.cyl(.36,.64 if not x else .34,(-.45,0,.08),'green',24); k.plate((.8,.6,.5),(.42,0,.28),'wall',bev=.05)
    if x: k.cyl(.33,.03,(-.45,0,.41),'void',24); k.ball((.26,.06,.16),(.42,-.30,.32),'char'); k.pipe([(-.3,-.2,.4),(-.05,-.38,.3),(.02,-.44,.06)],.04,'metal'); return
    k.cyl(.30,.08,(-.45,0,.72),'metal',24); k.box((.4,.04,.2),(.42,-.32,.36),'glass'); k.box((.12,.05,.1),(.62,-.34,.2),'accent'); k.pipe([(-.3,-.2,.7),(0,-.3,.9),(.3,-.2,.6)],.04,'metal')
def seed_pod(k,x=0):
    k.ball((.4,.34,.1),(0,0,.03),'wood')
    if x:
        k.cyl(.24,.2,(0,0,.06),'green',16,.30); k.cyl(.27,.02,(0,0,.26),'maw',16)
        for a in range(5): a=a*1.256+.4; leaf(k,(cos(a)*.22,sin(a)*.2),a,.34,.11,.22,'green' if a%2<1 else 'meat',-.3)
        return
    k.ball((.3,.28,.44),(0,0,.52),'green')
    for a in range(5): a=a*1.256+.4; leaf(k,(cos(a)*.1,sin(a)*.1),a,.5,.11,.1,'meat',.8)
    k.ball((.10,.05,.2),(0,-.27,.6),'pus')
# ---------------------------------------------------------------- what the Seeder throws
def sprout(k,i):
    """0 a seed in the floor, 1 half grown, 2 about to open."""
    h=(.12,.3,.46)[i]; k.ball((.16+.08*i,.15+.07*i,.03),(0,0,.01),'wood'); k.ball((h*.55,h*.5,h*.8),(0,0,h*.6),'skin' if i<2 else 'pus')
    for q in range(3+i): a=q*6.283/(3+i); leaf(k,(0,0),a,.16+.11*i,.05+.015*i,.04,'green',.9)
def flying(k): k.ball((.13,.10,.10),(0,0,.1),'skin'); k.ball((.05,.04,.05),(.08,0,.15),'pus'); k.pipe([(-.10,0,.1),(-.22,.03,.1)],.02,'vein')
def seeds_sheet(): return row([above(sprout,32,32,i) for i in range(3)]+[above(flying,32,32)])
# ---------------------------------------------------------------- the prize and its vines
def first_seed(k,taken=0):
    """In its cradle; taken, the cradle is empty."""
    k.cyl(.95,.14,(0,0,0),'metal',8); k.cyl(.86,.12,(0,0,.14),'wall',8); k.cyl(.62,.06,(0,0,.26),'wood',24)
    for a in range(6): a=a*1.047+.3; k.pipe([(cos(a)*.8,sin(a)*.8,.2),(cos(a)*.74,sin(a)*.74,.9),(cos(a)*.44,sin(a)*.44,1.42)],.05,'wall')
    k.ring(.44,.05,1.44,'wall')
    if taken: [k.ball((.14,.1,.04),(.3*cos(a*1.3),.3*sin(a*1.3),.34),'skin2',rz=a) for a in range(5)]; return
    k.ball((.34,.34,.5),(0,0,.84),'core')
    for a in range(5): a=a*1.256+.5; k.pipe([(cos(a)*.1,sin(a)*.1,1.36),(cos(a)*.34,sin(a)*.34,1.0),(cos(a+.5)*.38,sin(a+.5)*.38,.6),(cos(a+.9)*.2,sin(a+.9)*.2,.32)],.045,'green')
def vine(k,i,cut):
    """One tile of a doorway grown shut, in any direction. cut 0 to 2: how much of it is gone."""
    g=random.Random(8+i*5); n=(9,6,3)[cut]; k.box((1.0,1.0,.02),(0,0,-.02),'vein')
    for j in range(n): x=-.44+j*.88/max(n-1,1); y=g.uniform(-.3,.3); k.pipe([(x,y,0),(x+g.uniform(-.2,.2),y-.1,.4),(x+g.uniform(-.25,.25),y-.05,(1.05,.8,.5)[cut])],g.uniform(.05,.09),g.choice(('green','meat','vein')))
    for j in range(3-cut): z=.25+j*.3; k.pipe([(-.55+q*.28,-.3+.08*(q%2),z+g.uniform(-.1,.1)) for q in range(5)],.055,'green')
    for j in range((15,8,4)[cut]): k.ball((.12,.05,.08),(g.uniform(-.42,.42),g.uniform(-.42,-.3),g.uniform(.1,(1.,.7,.4)[cut])),g.choice(('green','meat')))
    if cut<2: k.ball((.10,.06,.10),(-.2+.2*i,-.44,.6),'red')
    if cut: rags(k,3,i,.35)
def vines_sheet():
    """32x56 cells, the tile's middle 16 px up: three kinds across, whole, cut once and cut twice going down."""
    return grid([np.pad(row([stand(vine,32,56,16,i,c) for i in range(3)]),((0,8),(0,0),(0,0))) for c in range(3)])
# ---------------------------------------------------------------- the watering boom
def arm(k):
    """A truss on wheels that swings round a post; blades on the outer half. The post is at the sheet's left edge."""
    for y in(-.17,.17): k.box((5.6,.06,.08),(2.9,y,.5),'wall')
    for i in range(14): k.box((.05,.4,.05),(.3+i*.4,0,.5),'metal',rz=.5 if i%2 else -.5)
    k.pipe([(.2,0,.6),(5.6,0,.6)],.05,'liquid')
    for i in range(6): k.cyl(.06,.06,(.6+i*.4,0,.62),'accent',8)
    for i in range(7): k.box((.10,.74,.05),(3.1+i*.4,0,.44),'steel',rz=.35)
    k.box((2.7,.10,.05),(4.3,0,.66),'hazard'); k.plate((.44,.62,.34),(5.6,0,.5),'wall',bev=.05); k.ball((.1,.1,.08),(5.6,0,.72),'core')
def post(k): k.cyl(.52,.14,(0,0,0),'hazard',8); k.cyl(.42,.3,(0,0,.14),'wall',20); k.cyl(.26,.2,(0,0,.44),'metal',20); k.ball((.16,.16,.12),(0,0,.68),'core')
def boom_sheets(): return dict(boom=above(arm,192,32,light=(-.5,.5,1),xoff=3.),boom_post=above(post,64,64))
def lily(k,i): [k.ball((r,r*.92,.02),(x,y,0),'green') for x,y,r in(((0,0,.3),(.3,.24,.16)) if i else ((-.1,.05,.26),))]; i and k.ball((.07,.07,.07),(.0,.02,.08),'red')
world.face_biodome=face_biodome
pump=lambda k,x:prop(k,'industrial',3,x)
LOOKS[B]=(seed_pod,tank,lambda k,x:small_prop(k,'science','console',x),planter,sprayer,pump)
JOBS.update(growth_biodome=growth_sheet,plants=plants_sheet,seeds=seeds_sheet,first_seed=lambda:row([stand(first_seed,96,96,34,x) for x in(0,1)]),vines=vines_sheet,boom=boom_sheets,lilies=lambda:row([above(lily,32,32,i) for i in range(2)]))
PLACES.update(growth_biodome='../tiles/biodome/growth',boom='machines/boom',boom_post='machines/boom_post')
