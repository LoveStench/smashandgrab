"""The raid's world: walls, floors, props, doors, pods, vents, held guns, the wreck and the hulk's machines.
MOCK-UPS (docs/plans/blender-world.html): nothing here is in the game yet.
Raid view: a point (x,y,z) lands at x across and y+z up, 32 px a unit, so a wall face one unit tall fills one tile."""
from kit import *
import random
UP=(math.pi/2,0,0); ALONG=(0,math.pi/2,0)
def raid(k,b,w,h,foot=16,**o):
    """foot = px from the bottom of the frame to the middle of the object's footprint"""
    out=o.pop('outline','0c0c0e'); g=o.pop('gain',1.); return pix(k.shoot(w,h,yoff=(h/2-foot)/32,**o),ramps(b),outline=out,gain=g)
def top(k,b,w=32,h=32,outline=None,light=(-.5,.5,1.),**o): return pix(k.shoot(w,h,view='top',light=light,**o),ramps(b),outline=outline)
def turn(k,a):
    from mathutils import Matrix
    bpy.context.view_layer.update(); R=Matrix.Rotation(a,4,'Z')
    for o,_,_ in k.obs: o.matrix_world=R@o.matrix_world
def row(l): return np.concatenate(l,1)
def grid(rows):
    w=max(r.shape[1] for r in rows); return np.concatenate([np.pad(r,((0,0),(0,w-r.shape[1]),(0,0))) for r in rows],0)
REP=(-1,0,1)
# ---------------------------------------------------------------- 1. walls and floors
def floor(b,v):
    k=Kit(); k.box((4,4,.1),(0,0,-.12),'seam')
    for dx in REP:
        for dy in REP:
            x,y=dx-.016,dy+.016
            if v==2 and b!='flesh':
                k.plate((.969,.969,.1),(x,y,-.05),'inset',bev=.02)
                for i in range(5): k.box((.72,.063,.03),(x,y-.31+i*.156,.0),'seam')
            elif v==1: k.plate((.969,.969,.1),(x,y,-.05),'floor',bev=.02); k.plate((.70,.70,.02),(x,y,.0),'inset',bev=.02)
            elif v==3:
                k.plate((.969,.969,.1),(x,y,-.05),'floor',bev=.02)
                for i in(-1,1):
                    for j in(-1,1): k.box((.0625,.0625,.02),(x+i*.36,y+j*.36,.0),'inset')
            else: k.plate((.969,.969,.1),(x,y,-.05),'floor',bev=.02)
    if v==4: # one mark a biome: a worn stripe, a dim light strip, a crack with a vein in it
        if b=='industrial':
            for i in range(4): k.box((.12,.2,.01),(-.375+i*.25,-.28,.005),'paint' if i%2 else 'inset')
        elif b=='science': k.box((1.2,.094,.01),(0,0,.005),'inset'); k.box((.5,.032,.02),(0,0,.01),'accent')
        else: k.pipe([(-.5,.1,.0),(-.2,.02,.0),(.0,.16,.0),(.22,-.1,.0),(.5,.0,.0)],.03,'vein')
    if v==5 and b!='flesh': k.cyl(.33,.04,(-.016,.016,-.01),'inset',20); k.box((.3,.063,.03),(-.016,.016,.03),'seam')
    return top(k,b)
def bolts(k,x,zs,role='metal',y=-.52):
    for z in zs: k.box((.05,.04,.05),(x,y,z),role)
def face_industrial(k,v):
    k.box((3,.3,1.1),(0,-.35,.5),'void')
    for dx in REP:
        if v in(0,4) or dx: k.plate((.96,.2,.70),(dx,-.42,.50),'wall',bev=.035); bolts(k,dx-.40,(.26,.72),'wall',-.53); bolts(k,dx+.40,(.26,.72),'wall',-.53)
    k.box((3,.40,.13),(0,-.36,.065),'metal'); k.box((3,.42,.12),(0,-.36,.94),'body'); k.box((3,.44,.03),(0,-.36,1.0),'wall')
    if v==1: # pipes that come out of the wall and go back in
        k.box((.98,.1,.8),(0,-.42,.5),'body')
        for z,r in((.70,.085),(.46,.11),(.24,.06)):
            k.pipe([(-.52,-.55,z),(.52,-.55,z)],r,'wall')
            for x in(-.3,.28): k.cyl(r+.035,.07,(x,-.55,z),'metal',16,rot=ALONG)
    elif v==2: # fan
        k.plate((.96,.16,.74),(0,-.42,.50),'body',bev=.04); k.cyl(.33,.06,(0,-.52,.50),'metal',28,rot=UP); k.cyl(.27,.08,(0,-.53,.50),'void',28,rot=UP)
        for a in range(5): a=a*math.tau/5+.3; k.pipe([(0,-.58,.5),(.22*math.cos(a),-.58,.5+.22*math.sin(a))],.045,'metal')
        k.cyl(.07,.06,(0,-.6,.5),'wall',12,rot=UP)
    elif v==3: # control panel
        k.plate((.94,.2,.74),(0,-.44,.50),'body',bev=.04); k.box((.62,.06,.30),(-.08,-.56,.62),'glass')
        for i,l in enumerate((.42,.26,.36)): k.box((l,.02,.035),(-.32+l/2,-.60,.71-i*.085),'screen')
        for i in range(4): k.box((.07,.04,.07),(-.30+i*.15,-.57,.30),('accent','metal','metal','lampR')[i])
        k.box((.10,.05,.32),(.36,-.56,.60),'metal')
    elif v==4: # girder with a lamp on it
        for x in(-.13,.13): k.box((.07,.16,.92),(x,-.54,.48),'metal')
        k.box((.2,.1,.92),(0,-.50,.48),'body'); k.box((.18,.14,.2),(0,-.58,.62),'metal'); k.ball((.07,.06,.09),(0,-.67,.62),'accent')
    elif v==5: # valve and gauge
        k.plate((.96,.16,.74),(0,-.42,.5),'wall',bev=.035); k.pipe([(-.52,-.55,.36),(.0,-.55,.36),(.0,-.55,.9)],.08,'metal'); k.ring(.17,.035,(-.24,-.68,.36),'hazA'); k.obs[-1][0].rotation_euler=UP; k.cyl(.04,.12,(-.24,-.64,.36),'metal',10,rot=UP)
        k.cyl(.13,.06,(.28,-.54,.62),'metal',20,rot=UP); k.cyl(.10,.07,(.28,-.545,.62),'sign',20,rot=UP); k.pipe([(.28,-.60,.60),(.33,-.60,.68)],.018,'void')
def face_science(k,v):
    k.box((3,.3,1.1),(0,-.35,.5),'wall')
    for dx in REP:
        if v in(0,4) or dx: k.plate((.96,.2,.60),(dx,-.42,.46),'body',bev=.05)
    k.box((3,.38,.13),(0,-.36,.065),'metal'); k.box((3,.38,.16),(0,-.36,.92),'body'); k.box((3,.40,.045),(0,-.36,.80),'accent')
    if v==1: # a tank behind glass, something in it
        k.plate((.94,.2,.62),(0,-.43,.45),'metal',bev=.05); k.box((.80,.06,.48),(0,-.54,.45),'glass')
        k.ball((.15,.02,.11),(-.05,-.57,.47),'thing'); k.pipe([(.06,-.58,.44),(.18,-.58,.34),(.15,-.58,.27)],.03,'thing'); k.pipe([(-.14,-.58,.40),(-.22,-.58,.30)],.025,'thing'); k.box((.032,.02,.032),(-.10,-.61,.50),'eye'); k.box((.03,.02,.34),(.30,-.58,.47),'liquid')
    elif v==2: # readouts
        k.plate((.94,.2,.62),(0,-.43,.45),'metal',bev=.05); k.box((.78,.06,.30),(0,-.55,.54),'glass')
        pts=[(-.34,.48),(-.22,.50),(-.16,.62),(-.08,.44),(0,.52),(.12,.50),(.18,.60),(.32,.55)]; k.pipe([(x,-.59,z) for x,z in pts],.017,'accent')
        for i in range(5): k.box((.08,.04,.06),(-.30+i*.15,-.56,.25),('body','body','accent','body','lampR')[i])
    elif v==3: # cupboard doors
        for x in(-.24,.24): k.plate((.46,.2,.60),(x,-.45,.46),'body',bev=.04); k.box((.04,.05,.18),(x*.35,-.57,.46),'metal')
        k.box((.16,.03,.10),(-.28,-.56,.62),'liquid'); k.box((.16,.03,.10),(.28,-.56,.62),'liquid')
    elif v==4:
        k.box((.22,.22,.80),(0,-.44,.47),'metal'); k.box((.06,.05,.58),(0,-.57,.45),'accent')
    elif v==5: # warning sign and a hose
        k.plate((.96,.2,.60),(0,-.42,.46),'body',bev=.05); k.box((.34,.04,.30),(-.18,-.54,.50),'hazA'); k.cyl(.08,.03,(-.18,-.57,.52),'hazB',12,rot=UP); k.box((.05,.02,.05),(-.18,-.60,.40),'hazB')
        k.ring(.12,.035,(.26,-.55,.50),'red'); k.obs[-1][0].rotation_euler=UP; k.pipe([(.26,-.56,.40),(.30,-.56,.2),(.24,-.56,.14)],.03,'red')
def face_flesh(k,v):
    k.box((3,.3,1.1),(0,-.35,.5),'void')
    for dx in REP:
        if v in(0,5) or dx: k.plate((.96,.2,.70),(dx,-.42,.50),'body',bev=.035); bolts(k,dx-.40,(.26,.72),'body',-.53)
    k.box((3,.40,.13),(0,-.36,.065),'metal'); k.box((3,.42,.12),(0,-.36,.94),'body')
    rnd=random.Random(v*7+3)
    def drip(x,l,r=.05): k.pipe([(x,-.56,1.0),(x+.02,-.57,1.0-l*.5),(x-.01,-.57,1.0-l)],r,'meat'); k.ball((r*1.35,r,r*1.6),(x-.01,-.57,1.0-l),'meat')
    if v==0: drip(-.3,.3); drip(.18,.44,.045); drip(.32,.22,.04)
    elif v==1: # ribs through the wall
        k.box((.98,.12,.8),(0,-.47,.5),'meat')
        for i,x in enumerate((-.34,-.02,.30)): k.pipe([(x+.07,-.50,.08),(x-.02,-.60,.28),(x-.05,-.62,.52),(x+.02,-.58,.76),(x+.12,-.48,.94)],.05,'bone')
    elif v==2: # muscle
        for i in range(7): x=-.45+i*.15; k.pipe([(x,-.50,.06),(x+.04,-.55,.35),(x-.02,-.56,.66),(x+.03,-.50,.96)],.095,'meat')
        k.pipe([(-.5,-.66,.62),(-.2,-.66,.52),(.05,-.66,.60),(.26,-.66,.40),(.5,-.66,.44)],.028,'vein'); k.pipe([(.05,-.66,.60),(.1,-.66,.82)],.022,'vein')
    elif v==3: # an eye that opened in the plating
        k.ball((.42,.14,.34),(0,-.50,.50),'meat'); k.ball((.26,.06,.17),(0,-.62,.53),'bone'); k.ball((.11,.03,.11),(.03,-.68,.57),'pus'); k.box((.035,.02,.17),(.03,-.72,.60),'void'); drip(-.38,.3); drip(.38,.4)
    elif v==4: # sores
        k.box((.98,.12,.8),(0,-.47,.5),'meat')
        for x,z,r in((-.28,.62,.15),(.02,.40,.19),(.30,.66,.12),(.30,.26,.13),(-.32,.26,.10)): k.ball((r,.1,r),(x,-.52,z),'meat'); k.ball((r*.55,.08,r*.5),(x,-.60,z+.01),'pus')
    elif v==5: # an old screen, half swallowed
        k.box((.62,.08,.36),(-.06,-.54,.58),'glass'); k.box((.3,.02,.04),(-.15,-.60,.66),'screen'); k.box((.18,.02,.04),(-.2,-.60,.57),'screen')
        for x,z,r in((.34,.62,.17),(.22,.40,.15),(.40,.30,.16),(.0,.34,.12)): k.ball((r,.12,r),(x,-.57,z),'meat')
        drip(.1,.3,.045); drip(-.42,.5,.05)
def wall_top(b,n,w,e):
    k=Kit(); k.box((4,4,.1),(0,0,-.05),'roof')
    k.plate((.60,.60,.03),(0,0,.0),'roof',bev=.02)
    def side(horizontal,c):
        for d in REP:
            s=lambda a,z:(a,z) if horizontal else (z,a)
            sz=(1.0,.19) if horizontal else (.19,1.0); at=(d,c) if horizontal else (c,d)
            k.box((*sz,.24),(*at,.12),'wall' if b!='flesh' else 'body')
            lip=c+(.075 if c>0 else -.075); at2=(d,lip) if horizontal else (lip,d); k.box(((1.0,.05,.3) if horizontal else (.05,1.0,.3)),(*at2,.15),'wall' if b!='flesh' else 'body')
            if b=='industrial':
                for q in(-.3,.2): p=(d+q,c-.02) if horizontal else (c,d+q); k.box((.07,.07,.28),(*p,.14),'metal')
            elif b=='science': p=(d,c-(.02 if c>0 else -.02)); p=p if horizontal else p[::-1]; k.box(((.5,.04,.28) if horizontal else (.04,.5,.28)),(*p,.14),'accent')
            else:
                for q,r in((-.36,.15),(-.08,.11),(.2,.17)): p=(d+q,c-(.03 if c>0 else -.03)) ; p=p if horizontal else p[::-1]; k.ball((r,r*.8,.2),(*p,.2),'meat')
    if n: side(True,.40)
    if w: side(False,-.40)
    if e: side(False,.40)
    return top(k,b)
def growth(i):
    """Flesh over the floor, bigger than a tile so it does not look stamped."""
    rnd=random.Random(20+i); k=Kit(); R=[1.2,.95,1.1,.7][i]
    for q in range([16,11,14,7][i]):
        a=rnd.uniform(0,math.tau); d=rnd.uniform(0,R*.8); r=rnd.uniform(.16,.36)*(1.15-d/R*.6); k.ball((r*1.25,r,.09),(d*math.cos(a),d*math.sin(a)*.8,0),'meat',rz=a,part=1)
    for q in range(5):
        a=q*math.tau/5+rnd.uniform(-.4,.4); p=[(0,0,.11)]; x=y=0
        for s in range(4): a+=rnd.uniform(-.5,.5); x+=R*.27*math.cos(a); y+=R*.22*math.sin(a); p.append((x,y,.11-.025*s))
        k.pipe(p,.035,'vein',part=2)
    for q in range(3): a=rnd.uniform(0,math.tau); d=rnd.uniform(.2,.6)*R; k.ball((.08,.08,.08),(d*math.cos(a),d*math.sin(a)*.8,.1),'pus')
    return top(k,'flesh',96,96,outline='160a0e')
def tiles(b):
    F=globals()['face_'+b]; f=[floor(b,v) for v in range(6)]; w=[]
    for v in range(6): k=Kit(); F(k,v); w.append(raid(k,b,32,32,outline=None))
    t=[wall_top(b,i&4,i&2,i&1) for i in range(8)]; return grid([row(f),row(w),row(t)])
# ---------------------------------------------------------------- 2. containers and props
def crate(k,b,broken=0):
    if broken:
        k.plate((.88,.80,.10),(0,0,.05),'metal',bev=.03)
        for x,y,z,a in((-.30,-.2,.16,.5),(.25,.1,.14,-.4),(.1,-.28,.13,1.2)): k.plate((.34,.22,.06),(x,y,z),'wood' if b=='industrial' else 'body',rz=a,bev=.02)
        k.box((.10,.74,.30),(-.40,0,.2),'metal'); k.box((.7,.08,.22),(.02,.36,.16),'metal'); return
    m={'industrial':'wood','science':'body','flesh':'body'}[b]
    k.plate((.84,.60,.52),(0,.04,.29),m if b!='flesh' else 'wood',bev=.02)
    for z in(.05,.53): # a steel frame along every edge, the panels showing between
        for y in(-.27,.35): k.box((.92,.09,.09),(0,y,z),'metal')
        for x in(-.415,.415): k.box((.09,.70,.09),(x,.04,z),'metal')
    for x in(-.415,.415): k.box((.09,.09,.52),(x,-.27,.29),'metal')
    if b=='industrial':
        k.pipe([(-.36,-.28,.12),(.36,-.28,.47)],.032,'metal')
        for y in(-.06,.14): k.box((.76,.03,.012),(0,y,.552),'void')
    else: k.box((.76,.03,.10),(0,-.27,.29),'liquid' if b=='science' else 'metal'); k.box((.30,.24,.03),(0,.04,.56),'metal')
    k.box((.13,.05,.12),(0,-.32,.46),'metal'); k.box((.07,.04,.05),(0,-.35,.46),'accent')
    if b=='flesh':
        for x,y,z,r in((.30,-.26,.50,.16),(.36,-.32,.30,.13),(.18,-.02,.56,.17),(.34,.16,.56,.15),(.30,-.34,.10,.13)): k.ball((r,r*.8,r*.8),(x,y,z),'meat')
        k.ball((.06,.06,.06),(.20,-.10,.72),'pus')
def locker(k,b,broken=0):
    h=1.12; k.box((.90,.56,.08),(0,.05,.04),'metal')
    if broken:
        k.box((.88,.10,h*.75),(0,.28,.42),'metal'); k.box((.80,.4,.03),(0,.05,.10),'void')
        for x in(-.42,.0,.42): k.box((.06,.5,.5 if x else .3),(x,.05,.30 if x else .2),'body')
        k.plate((.40,.06,.72),(-.20,-.34,.10),'body',rz=.35,bev=.02,ry=1.3); k.box((.3,.3,.04),(.2,.05,.34),'metal'); return
    k.plate((.90,.56,h),(0,.05,h/2+.05),'body',bev=.03)
    for x in(-.215,.215):
        k.plate((.40,.06,h*.86),(x,-.26,h/2+.05),'body',bev=.03); k.box((.04,.05,.16),(x*.32,-.31,.56),'accent')
        for i in range(3): k.box((.22,.03,.032),(x,-.295,.98-i*.075),'void')
    k.box((.76,.36,.03),(0,.06,h+.06),'body')
    if b=='flesh':
        for x,y,z,r in((-.34,-.30,.2,.18),(-.14,-.32,.12,.14),(-.40,-.28,.44,.13),(.34,-.1,1.14,.16),(.36,-.3,1.0,.13)): k.ball((r,r*.7,r),(x,y,z),'meat')
        k.pipe([(-.40,-.40,.44),(-.22,-.40,.66),(-.28,-.38,.90)],.03,'vein')
def vending(k,kind,broken=0):
    c={'stim':'liquid','nade':'green'}[kind]
    k.box((.92,.60,.1),(0,.05,.05),'metal'); k.plate((.90,.60,1.22),(0,.05,.70),'red' if kind=='stim' else 'green',bev=.04); k.box((.80,.40,.05),(0,.06,1.33),'body')
    k.box((.78,.05,.18),(0,-.27,1.18),'sign' if not broken else 'glass'); k.box((.70,.04,.03),(0,-.30,1.18),'hazB')
    k.box((.80,.05,.68),(0,-.265,.70),'metal'); k.box((.72,.05,.60),(0,-.28,.71),'glass')
    k.box((.44,.05,.10),(-.12,-.29,.22),'void'); k.box((.09,.05,.09),(.30,-.29,.24),'lampR' if broken else 'lampG')
    if broken:
        k.pipe([(-.2,-.33,.55),(.0,-.33,.75),(-.05,-.33,.9)],.018,'sign'); k.pipe([(.0,-.33,.75),(.25,-.33,.66)],.018,'sign'); k.pipe([(.1,-.33,.74),(.16,-.33,.5)],.018,'sign')
def bits(k,kind,b,i):
    """Broken-off pieces, seen from above so the game can spin them."""
    rnd=random.Random(i+len(kind)*5)
    m={'crate':'wood' if b=='industrial' else 'body','locker':'body','vend_stim':'red','vend_nade':'green'}[kind]
    if i==0: k.plate((.42,.24,.08),(0,0,.1),m,rz=.3,bev=.03); k.box((.1,.26,.1),(-.12,0,.12),'metal',.3)
    elif i==1: k.plate((.30,.20,.06),(0,0,.1),m,rz=-.5,bev=.02); k.pipe([(.05,.1,.12),(.2,.2,.1)],.03,'metal')
    elif i==2: k.box((.44,.09,.09),(0,0,.1),'metal',.8); k.box((.08,.08,.12),(.12,.12,.1),'metal')
    else: k.plate((.2,.2,.08),(0,.03,.1),'metal' if kind!='vend_stim' else 'sign',rz=.7,bev=.03); k.box((.12,.08,.06),(-.14,-.12,.1),m,.2)
def barrel(k,x,y,role,h=.62,r=.20):
    k.cyl(r,h,(x,y,0),role,20)
    for z in(.04,h-.06): k.cyl(r+.012,.04,(x,y,z),'metal',20)
    k.cyl(r+.006,.02,(x,y,h*.5),'void',20)
    k.cyl(r*.75,.02,(x,y,h),'metal',20); k.cyl(.035,.03,(x+.07,y,h+.01),'void',8)
def prop(k,b,i,broken=0):
    if b=='industrial':
        if i==0: # drums
            if broken: barrel(k,-.55,.12,'wall'); k.cyl(.20,.62,(.1,-.1,.20),'red',20,rot=ALONG); k.cyl(.17,.03,(.43,-.1,.20),'void',20,rot=ALONG); [k.cyl(.215,.04,(q,-.1,.20),'metal',20,rot=ALONG) for q in(-.18,.1,.38)]; k.ball((.42,.18,.02),(.62,-.2,.0),'pus')
            else: barrel(k,-.55,.12,'wall'); barrel(k,-.10,.16,'red'); barrel(k,-.30,-.24,'wall',.56); barrel(k,.52,-.02,'wall',.60); k.box((.22,.02,.12),(-.10,-.05,.34),'hazA')
        elif i==1: # generator
            k.box((1.8,.8,.12),(0,0,.06),'metal'); k.plate((1.1,.66,.72),(-.28,.02,.48),'body',bev=.05)
            for q in range(6): k.box((.07,.05,.42),(-.68+q*.15,-.33,.46),'void' if not broken else 'char')
            k.cyl(.30,.50,(.52,0,.42),'wall',28,rot=ALONG); k.cyl(.34,.07,(.40,0,.42),'metal',28,rot=ALONG); k.cyl(.34,.07,(.70,0,.42),'metal',28,rot=ALONG)
            k.pipe([(-.6,.1,.84),(-.6,.1,1.08),(-.2,.1,1.08),(.2,.1,.98),(.52,.05,.74)],.07,'wall')
            if broken: k.ball((.3,.12,.2),(-.2,-.32,.55),'char'); k.pipe([(-.1,-.36,.6),(.05,-.44,.4),(.0,-.46,.2)],.03,'red'); k.box((.06,.04,.06),(-.2,-.44,.55),'fire')
            else: k.box((.18,.05,.10),(.14,-.34,.72),'accent')
        elif i==2: # workbench
            k.box((1.7,.7,.09),(0,0,.52),'wood'); k.box((1.7,.7,.04),(0,0,.46),'metal')
            for x in(-.75,.75): k.box((.10,.60,.46),(x,0,.23),'metal')
            k.box((1.4,.5,.05),(0,0,.14),'metal'); k.box((.5,.4,.24),(-.35,.0,.28),'wall'); k.box((.34,.3,.2),(.3,-.05,.26),'body')
            if not broken: k.box((.24,.2,.16),(-.55,.1,.64),'metal'); k.box((.10,.28,.10),(-.55,.0,.74),'metal'); k.cyl(.10,.05,(.05,.1,.57),'wall',12); k.pipe([(.25,-.1,.6),(.55,.05,.6)],.035,'metal'); k.box((.2,.14,.12),(.62,.12,.62),'red'); k.cyl(.05,.04,(.15,-.18,.57),'accent',6)
            else: k.plate((.7,.6,.07),(.4,-.12,.44),'wood',ry=.35,bev=.02)
        else: # pump, from the first test
            import props; props.pump(k)
            if broken: k.ball((.34,.1,.22),(-.2,-.34,.56),'char'); k.ball((.5,.2,.02),(-.1,-.5,.0),'pus')
    elif b=='science':
        if i==0: # specimen jar
            k.cyl(.42,.16,(0,0,0),'metal',24); k.cyl(.36,.06,(0,0,.16),'body',24)
            if broken: k.cyl(.30,.16,(0,0,.22),'glass',24); k.pipe([(-.28,-.1,.2),(-.3,-.1,.55)],.03,'liquid'); k.pipe([(.24,-.16,.2),(.27,-.16,.42)],.03,'liquid'); k.ball((.55,.26,.015),(.08,-.36,0),'liquid'); k.ball((.16,.1,.07),(.2,-.36,.05),'thing')
            else:
                k.cyl(.30,.80,(0,0,.22),'liquid',28); k.ball((.15,.06,.17),(0,-.29,.70),'thing'); k.ball((.12,.06,.10),(.0,-.29,.48),'thing'); k.box((.035,.03,.035),(-.05,-.36,.74),'eye'); k.box((.035,.03,.035),(.05,-.36,.74),'eye'); k.box((.035,.03,.5),(.21,-.23,.62),'glint'); k.cyl(.36,.12,(0,0,1.02),'body',24); k.cyl(.20,.06,(0,0,1.14),'metal',16); k.box((.12,.04,.06),(0,-.40,.08),'accent')
        elif i==1: # lab bench
            k.plate((1.8,.72,.50),(0,0,.27),'body',bev=.04); k.box((1.86,.78,.06),(0,0,.55),'metal')
            for x in(-.6,0,.6): k.box((.50,.03,.34),(x,-.37,.26),'body'); k.box((.16,.04,.035),(x,-.39,.36),'metal')
            if broken: k.ball((.5,.2,.02),(.1,-.05,.58),'liquid'); k.box((.3,.2,.05),(-.5,.1,.6),'metal',.5); k.pipe([(.4,.0,.6),(.5,-.1,.62)],.04,'glint')
            else:
                k.cyl(.10,.16,(-.70,.1,.58),'liquid',14); k.cyl(.04,.12,(-.70,.1,.74),'glint',10); k.cyl(.12,.20,(-.36,.12,.58),'pus',14,.05); k.cyl(.06,.22,(-.1,.05,.58),'red',12); k.cyl(.06,.17,(.06,.1,.58),'liquid',12)
                k.box((.40,.30,.05),(.52,.05,.60),'metal'); k.box((.10,.12,.34),(.62,.14,.78),'body'); k.cyl(.06,.26,(.48,.04,.70),'metal',12); k.box((.2,.14,.04),(.48,.04,.65),'accent')
        elif i==2: # scanner bed
            k.plate((1.86,.62,.36),(0,-.04,.2),'body',bev=.06); k.box((1.5,.44,.08),(-.12,-.04,.42),'metal'); k.box((1.36,.36,.04),(-.12,-.04,.47),'liquid' if not broken else 'glass')
            k.ring(.50,.11,(.34,0,.46),'body'); k.obs[-1][0].rotation_euler=ALONG
            if not broken: k.ring(.42,.03,(.24,0,.46),'accent'); k.obs[-1][0].rotation_euler=ALONG
            else: k.ball((.2,.1,.1),(.2,-.1,.95),'char')
        else: # gas bottles
            k.box((.94,.5,.08),(0,.05,.04),'metal'); k.box((.94,.06,.10),(0,.26,.70),'metal')
            for q,(x,c) in enumerate(((-.30,'liquid'),(0,'pus'),(.30,'red'))):
                if broken and q==1: k.cyl(.12,.7,(.1,-.38,.13),c,16,rot=ALONG); continue
                k.cyl(.135,.72,(x,.05,.08),c,18); k.ball((.135,.135,.11),(x,.05,.80),c); k.cyl(.045,.12,(x,.05,.88),'metal',10)
            k.box((.94,.05,.07),(0,-.10,.46),'metal')
    else:
        if i==0: # egg cluster
            k.ball((.9,.42,.10),(0,0,.02),'meat')
            for x,y,r in((-.52,.12,.24),(-.1,.16,.30),(.40,.10,.26),(-.32,-.18,.22),(.16,-.16,.25),(.62,-.16,.18)):
                if broken: k.cyl(r,.14,(x,y,.02),'bone',18,r*1.05); k.cyl(r*.85,.02,(x,y,.16),'maw',18)
                else: k.ball((r,r,r*1.35),(x,y,r*1.0),'bone'); k.pipe([(x-r*.5,y-r*.8,r*.7),(x-r*.1,y-r*1.0,r*1.2),(x+r*.4,y-r*.7,r*1.7)],.028,'meat')
        elif i==1: # rib cage with something still in it
            k.ball((.95,.36,.12),(0,0,.02),'meat'); k.pipe([(-.85,.28,.30),(-.3,.32,.56),(.3,.32,.56),(.85,.28,.30)],.08,'bone')
            for q in range(5):
                x=-.6+q*.3
                if broken and q in(1,2): k.pipe([(x,.30,.5),(x,.1,.66)],.05,'bone'); continue
                k.pipe([(x,.30,.5),(x,.05,.72),(x+.02,-.26,.62),(x+.03,-.40,.30),(x,-.34,.06)],.05,'bone')
            if not broken: k.ball((.34,.16,.22),(.0,-.04,.32),'pus')
        elif i==2: # sack on a stalk
            k.ball((.44,.34,.10),(0,0,.02),'meat')
            if broken: k.cyl(.20,.18,(0,0,.05),'meat',16,.24); k.cyl(.19,.02,(0,0,.23),'maw',16); k.ball((.42,.18,.02),(.02,-.36,.0),'pus')
            else:
                k.ball((.36,.32,.42),(0,0,.56),'meat'); k.ball((.22,.12,.24),(-.03,-.24,.56),'pus')
                for a in(-1,0,1): k.pipe([(a*.30,-.18,.1),(a*.34,-.26,.5),(a*.16,-.16,.95)],.035,'vein')
                k.pipe([(0,.0,.95),(.05,0,1.12),(-.04,0,1.22)],.07,'meat')
        else: # a terminal, eaten
            k.plate((.80,.56,.90),(0,.06,.48),'body',bev=.04); k.box((.56,.05,.36),(0,-.23,.66),'glass')
            if not broken: k.box((.3,.03,.05),(-.08,-.26,.74),'screen'); k.box((.2,.03,.05),(-.13,-.26,.63),'screen')
            for x,y,z,r in((.34,-.2,.2,.2),(.12,-.28,.1,.17),(.36,-.18,.5,.15),(-.34,-.22,.12,.15),(.3,.0,.96,.2),(.0,.05,.98,.14)): k.ball((r,r*.8,r),(x,y,z),'meat')
            k.pipe([(.36,-.34,.5),(.2,-.32,.78),(.22,-.2,.98)],.03,'vein')
WIDE={'industrial':(1,1,1,1),'science':(0,1,1,0),'flesh':(1,1,0,0)}
def props_sheet(b):
    """64x64 cells: each thing whole, then broken; then a row of loose pieces."""
    rows=[]
    for f in(lambda k,x:crate(k,b,x),lambda k,x:locker(k,b,x),*[(lambda k,x,i=i:prop(k,b,i,x)) for i in range(4)]):
        c=[]
        for x in(0,1): k=Kit(); f(k,x); c.append(raid(k,b,64,64))
        rows.append(row(c))
    p=[]
    for kind in('crate','locker'):
        for i in range(4): k=Kit(); bits(k,kind,b,i); p.append(top(k,b,16,16,outline='0c0c0e',light=(0,0,1)))
    return grid([row(rows[:3]),row(rows[3:]),row(p)])
def vend_sheet():
    r=[]
    for n in('stim','nade'):
        for x in(0,1): k=Kit(); vending(k,n,x); r.append(raid(k,'industrial',64,80))
    p=[]
    for n in('vend_stim','vend_nade'):
        for i in range(4): k=Kit(); bits(k,n,'industrial',i); p.append(top(k,'industrial',16,16,outline='0c0c0e',light=(0,0,1)))
    return grid([row(r),row(p)])
# ---------------------------------------------------------------- 3. doors, pods, vents
def shutter(k,o,state=''):
    """A door four tiles wide in a wall that faces us. o = how far open."""
    k.box((4.0,.3,.02),(0,-.32,.0),'seam')
    if state=='broken':
        for i in range(16):
            l=(.18,.34,.10,.42,.24,.5,.14,.30)[i%8]; k.box((.24,.06,l),(-1.88+i*.25,-.42,.86-l/2),'steel')
        k.plate((.8,.3,.06),(-.7,-.72,.05),'steel',rz=.2,bev=.02); k.plate((.5,.3,.06),(.9,-.80,.05),'steel',rz=-.5,bev=.02)
    else:
        z0=o*.78
        for i in range(8):
            z=z0+.13+i*.105
            if z<.9: k.plate((3.9,.07,.10),(0,-.42,z),'steel',bev=.03)
        k.box((3.9,.12,.12),(0,-.43,z0+.06),'hazard')
        if state=='hurt':
            for x,z,r in((-1.1,.5,.2),(.5,.35,.24),(1.3,.62,.14)): k.ball((r,.05,r*.7),(x,-.45,z),'char'); k.pipe([(x-r,-.5,z+.05),(x,-.52,z-.06),(x+r*1.2,-.5,z+.08)],.02,'void')
    for x in(-1.93,1.93): k.box((.14,.36,.98),(x,-.40,.49),'metal'); k.box((.05,.04,.2),(x,-.60,.55),'accent')
    k.box((4.0,.36,.20),(0,-.40,.93),'body')
    for x in(-1.5,-.5,.5,1.5): k.box((.25,.04,.05),(x,-.60,.93),'sign' if o<.9 else 'lampG')
def blade(k,o,state=''):
    """The same door in a wall that runs away from us: it rises out of a slot, four tiles long."""
    k.box((.44,4.0,.03),(0,0,.0),'body'); k.box((.20,3.9,.04),(0,0,.01),'void'); h=max(.0,(1-o)*.62)
    if state=='broken':
        for y,l in((-1.7,.3),(-1.0,.12),(.1,.2),(.9,.1),(1.7,.36)): k.box((.16,.34,l),(0,y,l/2),'steel')
    elif h>.02:
        k.box((.18,3.86,h),(0,0,h/2),'steel')
        for i in range(8): k.box((.19,.2,.02),(0,-1.75+i*.5,h),'hazA' if state!='hurt' or i%3 else 'char',rz=0)
        k.box((.20,.03,h*.9),(0,-1.94,h/2),'hazard')
    for y in(-1.9,1.9): k.box((.56,.18,.34),(0,y,.17),'metal'); k.box((.2,.12,.03),(0,y,.35),'accent')
def bit_door(k,o):
    k.box((4,.3,.02),(0,-.32,0),'seam'); s=o*1.62
    for d in(-1,1):
        x=d*(.95+s); k.plate((1.86,.12,.86),(x,-.42,.46),'metal',bev=.05)
        if abs(x)<1.9:
            for q in(-.55,.2): k.plate((.5,.05,.60),(x+q*d,-.50,.46),'steel',bev=.04)
    if o<.1:
        k.cyl(.40,.10,(0,-.52,.48),'steel',8,rot=UP); k.cyl(.30,.10,(0,-.56,.48),'void',8,rot=UP); k.box((.27,.08,.27),(0,-.64,.48),'bit',ry=math.pi/4)
        for a in range(4): a=a*math.pi/2; k.box((.10,.05,.10),(.34*math.cos(a),-.6,.48+.34*math.sin(a)),'bit')
    for x in(-1.93,1.93): k.box((.16,.38,.98),(x,-.42,.49),'body'); k.box((.06,.04,.6),(x,-.62,.48),'bit')
    k.box((4.0,.38,.18),(0,-.42,.94),'body')
def pod(k,s):
    """The hatch of a life pod, three tiles wide, standing out of the wall. s: 0 idle, 1 called, 2 called (lamps swapped), 3 ready"""
    k.box((3.0,.5,.10),(0,-.28,.05),'metal'); k.plate((2.9,.42,1.34),(0,-.22,.72),'body',bev=.10); k.box((2.7,.05,.12),(0,-.45,.14),'hazard')
    k.cyl(.62,.12,(0,-.46,.74),'metal',32,rot=UP); k.cyl(.54,.14,(0,-.47,.74),'sign' if s!=3 else 'lampG',32,rot=UP); k.cyl(.48,.16,(0,-.48,.74),'steel' if s!=3 else 'void',32,rot=UP)
    if s!=3:
        k.box((.62,.05,.24),(0,-.59,.86),'glass'); k.box((.10,.10,.42),(0,-.60,.52),'yellow'); k.box((.42,.10,.10),(0,-.60,.52),'yellow')
    else:
        k.cyl(.36,.06,(0,-.55,.72),'char',24,rot=UP); k.box((.36,.05,.34),(0,-.60,.56),'red'); k.box((.24,.05,.16),(0,-.60,.82),'red'); k.box((.40,.04,.04),(0,-.64,.60),'sign')
    for d in(-1,1):
        k.cyl(.16,.94,(d*1.05,-.42,.24),'sign',20); k.cyl(.18,.08,(d*1.05,-.42,.40),'red',20); k.cyl(.18,.08,(d*1.05,-.42,.92),'red',20)
        on='lampG' if s==3 else ('lampR' if s in(1,2) and (d>0)==(s==1) else 'char'); k.ball((.12,.12,.12),(d*1.05,-.42,1.30),on)
    k.box((.9,.06,.14),(0,-.44,1.32),'sign'); k.box((.7,.03,.04),(0,-.48,1.32),'red' if s!=3 else 'green')
def pod_side(k,s):
    """The same pod in a wall to the west, facing east: seen from its side."""
    k.box((.5,3.0,.08),(-.28,0,.04),'metal'); k.plate((.44,2.8,.80),(-.26,0,.44),'body',bev=.10); k.box((.05,2.6,.03),(.0,0,.09),'hazard')
    k.cyl(.62,.14,(-.02,0,.50),'metal',32,rot=ALONG); k.cyl(.52,.18,(.0,0,.50),'steel' if s!=3 else 'lampG',32,rot=ALONG)
    for y in(-1.05,1.05): k.cyl(.16,.70,(-.02,y,.08),'sign',20); k.cyl(.18,.08,(-.02,y,.55),'red',20); k.ball((.11,.11,.11),(-.02,y,.86),'lampG' if s==3 else ('lampR' if s==1 else 'char'))
    k.box((.2,.8,.03),(-.26,0,.86),'sign')
def vent(b,f):
    """A tile of duct with its grate on. f: 1 and 2 rattle."""
    k=Kit(); k.box((1.2,1.2,.05),(0,0,-.3),'roof')
    for x in(-.44,.44): k.box((.12,1.0,.3),(x,0,.0),'wall' if b!='flesh' else 'body')
    d=(0,.03,-.03)[f]
    for i in range(6): k.box((.76,.08,.06),(d,-.42+i*.167,.05),'metal',rz=d*1.5)
    for x in(-.26,.26): k.box((.06,1.0,.05),(x+d,0,.10),'metal')
    for x in(-.44,.44): k.box((.063,.063,.05),(x,.0,.16),'metal')
    if b=='flesh': k.ball((.16,.2,.06),(-.3,.2,.12),'meat'); k.ball((.12,.1,.06),(-.2,.34,.12),'meat')
    return top(k,b)
def doors_sheet():
    S=[(1,''),(.6,''),(.25,''),(0,''),(0,'hurt'),(0,'broken')]; a=[]
    for o,s in S: k=Kit(); shutter(k,o,s); a.append(raid(k,'industrial',128,48,foot=24,outline=None))
    c=[]
    for o,s in S: k=Kit(); blade(k,o,s); c.append(raid(k,'industrial',32,160,foot=68,outline=None))
    d=[]
    for o in(0,.5,1): k=Kit(); bit_door(k,o); d.append(raid(k,'industrial',128,48,foot=24,outline=None))
    return dict(doors=grid([row(a[:3]),row(a[3:]),row(d)]),doors_side=row(c))
def pods_sheet():
    a=[]
    for s in range(4): k=Kit(); pod(k,s); a.append(raid(k,'industrial',96,64,foot=16,outline=None))
    c=[]
    for s in(0,1,3): k=Kit(); pod_side(k,s); c.append(raid(k,'industrial',32,128,foot=52,outline=None))
    v=grid([row([vent(b,f) for f in range(3)]) for b in('industrial','science','flesh')]); return dict(pods=grid([row(a[:2]),row(a[2:])]),pods_side=row(c),vents=v)
# ---------------------------------------------------------------- 4. the gun in the player's hands
GUNS=('pistol','smg','rifle','shotgun','launcher','heavy','sprayer','living','twin')
def gun(k,n,gy):
    X=lambda x,r,h,role,y=0,z=.46,v=10: k.cyl(r,h,(x,gy+y,z),role,v,rot=ALONG)
    if n in('pistol','twin'): k.plate((.24,.09,.10),(.50,gy,.50),'steel',bev=.02); X(.68,.035,.16,'steel',z=.5); k.cyl(.06,.10,(.46,gy,.52),'gun',10,rot=ALONG); k.plate((.08,.08,.08),(.37,gy,.48),'wood',bev=.02)
    elif n=='smg': k.plate((.40,.14,.12),(.40,gy,.50),'gun',bev=.02); X(.67,.045,.16,'steel',z=.5); k.plate((.09,.26,.08),(.46,gy-.12,.48),'steel',bev=.02); k.plate((.10,.05,.05),(.34,gy,.545),'trim',bev=.01)
    elif n=='rifle': k.plate((.46,.10,.12),(.40,gy,.46),'gun',bev=.02); X(.76,.032,.30,'steel'); k.plate((.16,.10,.10),(.12,gy,.46),'wood',bev=.03); X(.40,.045,.22,'steel',z=.56); k.box((.05,.05,.03),(.50,gy,.60),'visor')
    elif n=='shotgun': k.plate((.30,.13,.12),(.30,gy,.46),'gun',bev=.02); X(.66,.045,.44,'steel',.035); X(.66,.045,.44,'steel',-.045); k.plate((.24,.17,.12),(.60,gy,.45),'wood',bev=.03)
    elif n=='launcher': X(.22,.13,.98,'gun',-.10,.66,16); X(.26,.145,.10,'steel',-.10,.66,16); X(-.22,.145,.08,'steel',-.10,.66,16); X(.74,.15,.10,'trim',-.10,.66,16); X(.82,.09,.10,'red',-.10,.66,16); k.box((.12,.08,.10),(.38,gy+.05,.70),'gun')
    elif n=='heavy': k.plate((.36,.30,.24),(.26,gy-.04,.44),'gun',bev=.04); k.plate((.20,.22,.20),(.16,gy-.24,.42),'yellow',bev=.03); [X(.68,.032,.54,'steel',y,.46+z) for y,z in((-.08,.02),(.0,.07),(.08,.02),(.0,-.04))]; X(.60,.13,.05,'gun',v=16); X(.88,.12,.05,'gun',v=16)
    elif n=='sprayer': k.plate((.36,.12,.12),(.38,gy,.46),'gun',bev=.02); X(.70,.04,.30,'trim'); X(.88,.06,.06,'gun'); k.ball((.05,.04,.04),(.95,gy,.46),'flame'); X(.30,.10,.26,'red',-.15,.48,16); k.pipe([(-.18,-.22,.6),(.02,-.34,.5),(.20,gy-.15,.52)],.03,'red'); [k.cyl(.085,.28,(-.30,s*.10,.42),'red',14) for s in(-1,1)]
    elif n=='living':
        k.ball((.19,.15,.14),(.34,gy-.02,.48),'gut'); k.ball((.10,.08,.08),(.24,gy+.08,.54),'gut'); k.pipe([(.46,gy,.5),(.62,gy,.5),(.78,gy,.5)],.07,'gut'); k.ball((.075,.075,.05),(.36,gy-.03,.62),'bone'); k.ball((.035,.035,.03),(.38,gy-.03,.67),'eye')
        for y in(-.06,.0,.06): k.pipe([(.76,gy+y,.52),(.88,gy+y*1.5,.52)],.02,'bone')
        k.pipe([(.28,gy-.1,.5),(.12,gy-.2,.46),(.0,-.26,.5)],.03,'vein')
def hero(k,n,t,run,dash=0):
    s=math.sin(t*math.tau) if run else 0; A,B='armA','armB'
    for sd in(-1,1):
        f=.30*s*sd-(.24 if dash else 0); k.pipe([(-.02,sd*.12,.35),(f*.7,sd*.14,.12)],.085,'suit'); k.plate((.25,.15,.15),(f+.05,sd*.14,.12),A,bev=.05)
    tw=.05*s; k.ball((.19,.28,.20),(-.01,0,.48),A); k.plate((.17,.34,.24),(-.21,0,.54),'gun',bev=.05); k.plate((.08,.10,.05),(-.21,0,.68),'trim',bev=.015)
    for sd in(-1,1): k.cyl(.065,.12,(-.31,sd*.11,.52),'gun',12,rot=ALONG)
    gy=-.07; gun(k,n,gy if n!='twin' else -.20)
    if n=='twin': gun(k,n,.20)
    H={'pistol':((.36,gy),(.12,.32)),'twin':((.36,-.20),(.36,.20)),'launcher':((.30,-.10),(.44,.06)),'heavy':((.12,gy-.16),(.34,gy+.18)),'smg':((.26,gy-.03),(.40,gy+.10)),'shotgun':((.24,gy-.04),(.54,gy+.08)),'rifle':((.24,gy-.04),(.50,gy+.06))}.get(n,((.28,gy-.03),(.46,gy+.05)))
    for sd,h in zip((-1,1),H):
        sh=(-tw*sd,sd*.27); el=(.17,sd*.33) if n not in('twin','pistol') or sd<0 else (.10,sd*.36); k.pipe([(*sh,.5),(*el,.48)],.075,'suit'); k.pipe([(*el,.49),(*h,.5)],.07,A); k.ball((.12,.095,.10),(*sh,.56),A); k.ball((.06,.06,.06),(*h,.53),B)
    k.ball((.20,.175,.19),(.04,0,.72),B); k.ball((.10,.145,.10),(.145,0,.76),'visor'); k.plate((.20,.05,.05),(-.05,0,.90),A,bev=.015)
def guns_sheet(part):
    out=[]
    for n in GUNS[part*3:part*3+3]:
        c=[]
        for i in range(5):
            k=Kit(); hero(k,n,(i-1)/4,i>0)
            for q,(o,r,p) in enumerate(k.obs):
                if r=='gut': k.obs[q]=(o,'red',p)
            c.append(pix(k.shoot(64,64,view='top',light=(0,0,1)),ramps()))
        out.append(row(c))
    return grid(out)
# ---------------------------------------------------------------- 5. the wreck and small things
def ship(k):
    """The drop ship, nose first into the hull (+x), torn open."""
    k.plate((1.7,.62,.34),(-.25,0,.30),'ship',bev=.12); k.plate((1.2,.30,.16),(-.35,0,.52),'ship',bev=.06)
    k.plate((.5,.50,.28),(.78,.05,.28),'ship',rz=.25,bev=.10); k.plate((.36,.34,.2),(1.10,-.02,.26),'char',rz=-.4,bev=.08)
    for a,p in((.0,[(-.95,.25),(-.95,1.05),(-.62,1.05),(.30,.25)]),(0,[(-.98,-.25),(-.90,-.78),(-.66,-.70),(-.2,-.56),(.15,-.25)])):
        me=bpy.data.meshes.new('w'); n=len(p); me.from_pydata([(x,y,.18) for x,y in p]+[(x,y,.30) for x,y in p],[],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]); me.update(); o=bpy.data.objects.new('w',me); k.sc.collection.objects.link(o); k.reg(o,'ship2',None)
    k.plate((.42,.26,.06),(.18,-.92,.10),'ship2',rz=.7,bev=.02) # the wing tip that came off
    k.plate((.10,.30,.2),(-.88,.80,.26),'ship',bev=.03); k.ball((.26,.16,.12),(.42,0,.50),'visor'); k.pipe([(.24,-.06,.62),(.42,.02,.64),(.54,-.05,.6)],.018,'void'); k.pipe([(.42,.02,.64),(.46,.12,.6)],.015,'void')
    for x,y,r in((.05,-.18,.17),(.62,-.18,.16),(-.5,.2,.12)): k.ball((r*1.3,r,.05),(x,y,.50 if x<.5 else .40),'char')
    k.box((.22,.12,.03),(-.35,-.2,.58),'char',.3); k.pipe([(-.1,-.22,.56),(.05,-.36,.5),(.0,-.46,.3)],.025,'red')
    for y in(-.18,.18): k.cyl(.13,.22,(-1.16,y,.32),'gun',18,rot=ALONG); k.cyl(.10,.03,(-1.28,y,.32),'fire',18,rot=ALONG)
    for x,y in((-.62,.62),(-.75,-.5)): k.box((.12,.12,.02),(x,y,.31),'yellow')
def breach(k):
    """The hole it made: hull plates peeled inwards, along a wall to the east."""
    rnd=random.Random(5)
    for i in range(9):
        y=-1.35+i*.34; l=rnd.uniform(.20,.46)*(1.1 if abs(y)<1 else .6); k.plate((l,.26,.08),(.40-l*.4,y,.2+rnd.uniform(0,.1)),'wall' if i%3 else 'metal',rz=rnd.uniform(-.5,.5),bev=.02)
def small_sheet():
    r=[]
    def add(f,w=32,**o): k=Kit(); f(k); r.append(np.pad(top(k,'industrial',w,w,outline='0c0c0e',light=(0,0,1)),((0,32-w),(0,32-w),(0,0))) if w<32 else top(k,'industrial',32,32,outline='0c0c0e',light=(0,0,1)))
    def legs(k):
        for a in range(3): a=a*math.tau/3+math.pi; k.pipe([(0,0,.12),(.34*math.cos(a),.34*math.sin(a),.05)],.05,'gun'); k.ball((.08,.08,.05),(.36*math.cos(a),.36*math.sin(a),.05),'steel')
        k.cyl(.18,.14,(0,0,.1),'gun',12)
    def head(k):
        k.plate((.34,.28,.2),(-.03,0,.3),'steel',bev=.05); [k.cyl(.035,.30,(.28,y,.32),'gun',10,rot=ALONG) for y in(-.07,.07)]; k.box((.10,.10,.03),(-.05,0,.42),'liquid'); k.plate((.12,.12,.14),(-.20,-.16,.3),'yellow',bev=.03)
    def mine(k,on):
        k.cyl(.26,.08,(0,0,0),'gun',8); k.cyl(.20,.06,(0,0,.08),'steel',8,.15)
        for a in range(4): a=a*math.pi/2+.4; k.box((.1,.08,.08),(.25*math.cos(a),.25*math.sin(a),.05),'yellow',a)
        k.cyl(.075,.05,(0,0,.14),'lampR' if on else 'char',10)
    def nade(k,on,a):
        k.ball((.17,.14,.14),(0,0,.2),'green'); k.pipe([(-.02,-.13,.26),(-.02,.13,.26)],.02,'hazB'); k.pipe([(.07,-.11,.24),(.07,.11,.24)],.02,'hazB'); k.cyl(.05,.10,(.20,0,.2),'steel',10,rot=ALONG); k.pipe([(.22,.0,.3),(.05,.12,.34)],.02,'steel'); k.box((.07,.07,.04),(-.10,0,.34),'yellow' if on else 'char'); turn(k,a)
    add(legs); add(head); add(lambda k:mine(k,0)); add(lambda k:mine(k,1)); add(lambda k:nade(k,0,0)); add(lambda k:nade(k,1,1.57))
    k=Kit(); ship(k); a=top(k,'industrial',96,96,outline='0c0c0e'); k=Kit(); breach(k); c=top(k,'industrial',32,96,outline='0c0c0e')
    return dict(small=row(r),wreck=row([a,c]))
# ---------------------------------------------------------------- 6. the hulk's machines
def hauler(k,lamp=1):
    """184 px long, two tiles wide, the same both ways round because it comes back."""
    L=2.72
    k.box((5.2,1.30,.18),(0,0,.24),'metal')
    for x in(-2.0,-1.3,1.3,2.0,-.4,.4): k.cyl(.20,.12,(x,-.62,.20),'metal',18,rot=UP); k.cyl(.08,.14,(x,-.63,.20),'wall',10,rot=UP)
    for d in(-1,1):
        k.plate((.16,1.62,.50),(d*L,0,.33),'hazard',bev=.04); k.plate((.86,1.36,.92),(d*2.16,0,.76),'wall',bev=.10); k.box((.05,.98,.28),(d*2.60,0,.98),'glass')
        k.box((.50,.05,.28),(d*2.16,-.69,.94),'glass'); k.box((.36,.02,.05),(d*2.16,-.72,1.03),'accent')
        k.box((.30,.7,.08),(d*2.1,0,1.26),'metal'); k.ball((.10,.10,.10),(d*2.16,-.32,1.33),'lampR'); k.ball((.10,.10,.10),(d*2.16,.32,1.33),'lampR')
        for y in(-.48,.48): k.cyl(.11,.08,(d*2.80,y,.50),'accent',14,rot=ALONG)
    for i,x in enumerate((-1.12,0,1.12)): # open bins of scrap
        k.plate((1.04,1.30,.60),(x,0,.62),'body' if i%2 else 'wall',bev=.05); k.box((.88,1.10,.04),(x,0,.93),'void')
        for q in(-.36,0,.36): k.box((.07,.06,.52),(x+q,-.67,.62),'metal')
        rnd=random.Random(i+2)
        for q in range(9): k.plate((rnd.uniform(.15,.4),rnd.uniform(.12,.3),.14),(x+rnd.uniform(-.26,.26),rnd.uniform(-.38,.38),1.0+rnd.uniform(0,.1)),('metal','steel','wall','body')[q%4],rz=rnd.uniform(0,3),bev=.02)
        k.pipe([(x-.3,-.2,1.1),(x+.2,.3,1.16)],.05,'wall')
def rail(horizontal,lamp):
    k=Kit(); k.box((3,3,.1),(0,0,-.12),'seam')
    for d in range(-3,4): k.box((.30,1.84,.05),(d*.5,0,-.04),'inset'); 
    for y in(-.55,.55): k.box((3,.13,.10),(0,y,.02),'metal'); k.box((3,.05,.12),(0,y,.03),'steel')
    for y in(-.92,.92):
        k.box((3,.10,.06),(0,y,.0),'inset')
        for d in REP: k.box((.16,.10,.10),(d,y,.02),'accent' if lamp else 'char')
    if not horizontal: turn(k,math.pi/2)
    return top(k,'industrial',32,64) if horizontal else top(k,'industrial',64,32)
def hauler_sheet():
    k=Kit(); hauler(k); a=raid(k,'industrial',192,96,foot=32); k=Kit(); hauler(k); turn(k,math.pi/2); b=raid(k,'industrial',64,240,foot=96)
    return dict(hauler=a,hauler_v=b,rail=row([rail(1,0),rail(1,1)]),rail_v=grid([rail(0,0),rail(0,1)]))
def fire_sheet():
    g=[]
    for s in range(3): # the grate: off, warning, burning
        k=Kit(); k.box((4,1,.1),(0,0,-.2),'void'); k.box((4,.10,.2),(0,.45,-.05),'metal'); k.box((4,.10,.2),(0,-.45,-.05),'hazard'); k.pipe([(-2,0,-.08),(2,0,-.08)],.13,'wall' if s<2 else 'fire')
        for i in range(8): k.box((.09,.86,.06),(-1.75+i*.5,0,.05),'metal')
        for i in range(4): k.cyl(.10,.08,(-1.5+i,0,.03),'metal',12); k.cyl(.06,.09,(-1.5+i,0,.04),('char','accent','fire')[s],12)
        g.append(top(k,'industrial',128,32))
    f=[]
    for p in range(4):
        k=Kit(); rnd=random.Random(p*3+1)
        for i in range(4):
            x=-1.5+i; h=rnd.uniform(.9,1.35)
            for z,r in((.05,.30),(.3,.36),(.58,.28),(.84,.18)): k.ball((r*1.15,.2,.26*h),(x+rnd.uniform(-.07,.07),0,z*h+.1),'fire',part=1)
            for q in range(3): k.ball((.06,.05,.09),(x+rnd.uniform(-.35,.35),0,h+rnd.uniform(.0,.35)),'fire',part=1)
        f.append(raid(k,'industrial',128,64,foot=10,outline=None,phase=p*.6))
    v=[]
    for s in(0,1): k=Kit(); k.box((3,.2,1.1),(0,-.40,.5),'body'); k.pipe([(0,-.55,-.1),(0,-.55,.5),(0,-.5,1.1)],.11,'wall'); k.cyl(.15,.08,(0,-.55,.28),'metal',16); k.ring(.26,.045,(0,-.74,.56),'red'); k.obs[-1][0].rotation_euler=UP; [k.pipe([(0,-.74,.56),(.25*math.cos(a),-.74,.56+.25*math.sin(a))],.03,'red') for a in(.5,2.6,4.7)]; k.ball((.08,.06,.08),(.34,-.55,.82),'accent' if s else 'char'); v.append(raid(k,'industrial',32,32,outline=None))
    return dict(fire_grate=grid(g),fire=grid(f),valve=row(v))
def coil_sheet():
    r=[]
    for lit in range(6): # 0-4 corners lit, 5 firing
        k=Kit(); k.plate((1.92,1.92,.16),(0,0,.08),'metal',bev=.08); k.plate((1.5,1.5,.12),(0,0,.22),'body',bev=.06); k.cyl(.52,.10,(0,0,.28),'metal',28)
        for i in range(7): k.ring(.36-i*.018,.05,.44+i*.115,'char' if i%2 else 'steel')
        k.cyl(.26,.9,(0,0,.38),'glass',20); k.cyl(.30,.08,(0,0,1.22),'metal',24); k.ring(.42,.12,1.38,'steel'); k.ball((.22,.22,.15),(0,0,1.44),'char' if lit<4 else ('liquid' if lit<5 else 'glint'))
        for i,(x,y) in enumerate(((-.76,-.76),(.76,-.76),(.76,.76),(-.76,.76))): k.cyl(.13,.42,(x,y,.12),'glass',14); k.ball((.12,.12,.12),(x,y,.60),'glint' if lit>i else 'char')
        k.box((.5,.04,.10),(0,-.97,.09),'hazard'); r.append(raid(k,'science',64,112,foot=32))
    return row(r)
def maw_sheet():
    r=[]
    for o in(1,.86,.45,.0): # open, teeth shaking, closing, shut
        k=Kit(); rnd=random.Random(4)
        for i in range(22): a=i*math.tau/22; q=rnd.uniform(.20,.30); k.ball((q*1.2,q,.14),(1.20*math.cos(a),1.12*math.sin(a),.02),'meat',rz=a,part=1)
        for i in range(14): a=i*math.tau/14; k.pipe([(1.42*math.cos(a),1.32*math.sin(a),.02),(1.2*math.cos(a+.1),1.1*math.sin(a+.1),.14),(1.0*math.cos(a),.92*math.sin(a),.14)],.035,'vein',part=2)
        k.ring(.92,.17,.10,'meat'); R=.80*o+.04
        if o>.1: k.cyl(.86,.02,(0,0,.10),'gum',40); k.cyl(R*.92,.02,(0,0,.13),'maw',40); k.cyl(max(R*.55,.05),.02,(0,0,.15),'void',32)
        else: k.cyl(.86,.05,(0,0,.10),'gum',40)
        n=14
        for i in range(n): # teeth lean over the hole as it shuts
            a=i*math.tau/n+(.07*(-1)**i if o==.86 else 0); L=.80-.80*o*.62-(.06 if i%2 else 0); b=.92; e=max(b-L*(1.0 if o<.1 else .9),.06); p0=Vector((b*math.cos(a),b*math.sin(a),.24)); p1=Vector((e*math.cos(a),e*math.sin(a),.34 if i%2 else .30)); d=p1-p0; bpy.ops.mesh.primitive_cone_add(vertices=10,radius1=.13,radius2=.012,depth=d.length,location=(p0+p1)/2,rotation=d.to_track_quat('Z','Y').to_euler()); k.add('bone',None)
        for q,(ob,ro,p) in enumerate(k.obs):
            if ro=='gum': k.obs[q]=(ob,'maw' if o>.1 else 'vein',p)
        r.append(top(k,'flesh',96,96,outline='160a0e'))
    return row(r)
JOBS={**{'tiles_'+b:(lambda b=b:tiles(b)) for b in('industrial','science','flesh')},**{'props_'+b:(lambda b=b:props_sheet(b)) for b in('industrial','science','flesh')},
  'growth':lambda:row([growth(i) for i in range(4)]),'vending':vend_sheet,'doors':doors_sheet,'pods':pods_sheet,**{f'guns_{i}':(lambda i=i:guns_sheet(i)) for i in range(3)},'small':small_sheet,'hauler':hauler_sheet,'fire':fire_sheet,'coil':coil_sheet,'maw':maw_sheet}
def build(job,out):
    a=JOBS[job]()
    for n,s in (a.items() if isinstance(a,dict) else [(job,a)]): save(s,os.path.join(os.path.abspath(out),n+'.png')); print('BUILT',n,s.shape[1],'x',s.shape[0])
