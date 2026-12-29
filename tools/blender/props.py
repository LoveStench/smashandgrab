"""Fixed things, seen from the south: the prizes a hulk holds (docs/art-bible.md), and a pump that is only a mock-up."""
from kit import *
def reactor(k,lit=True):
    k.cyl(.84,.14,(0,0,0),'metal',8); k.cyl(.80,.24,(0,0,.14),'hazard',8); k.cyl(.83,.07,(0,0,.38),'body',8)
    k.cyl(.50,.08,(0,0,.45),'metal',24)
    if lit: k.cyl(.36,1.06,(0,0,.5),'core',32)
    else:
        k.cyl(.40,.03,(0,0,.52),'void',24)
        for x,l in((-.17,.3),(.02,.5),(.18,.2)): k.pipe([(x,-.2,1.5),(x+.03,-.22,1.5-l)],.03,'wall')
    for z in(.86,1.2): k.ring(.44,.035,z,'body')
    for a in(20,160,215,325):
        a=math.radians(a); k.box((.1,.1,1.1),(.5*math.cos(a),.5*math.sin(a),1.0),'body',a)
    k.cyl(.54,.13,(0,0,1.5),'body',8); k.cyl(.38,.06,(0,0,1.63),'metal',8,.32)
    if lit: k.cyl(.15,.04,(0,0,1.69),'core',16)
    else: k.cyl(.15,.02,(0,0,1.69),'void',16)
    for x in(-1,1): k.pipe([(x*.78,-.05,.4),(x*.80,-.05,1.1),(x*.72,-.03,1.36),(x*.46,0,1.56)],.06,'wall')
def pump(k):
    k.box((1.75,.75,.14),(0,0,.07),'metal'); r=(0,math.pi/2,0)
    k.cyl(.36,1.15,(-.18,.02,.55),'body',32,rot=r)
    for x in(-.62,-.18,.26): k.cyl(.40,.08,(x,.02,.55),'metal',32,rot=r)
    k.box((.42,.62,.62),(.64,0,.45),'body'); k.box((.28,.04,.2),(.64,-.32,.52),'core'); k.box((.44,.64,.06),(.64,0,.79),'metal')
    k.pipe([(-.4,.02,.9),(-.4,.02,1.05),(.5,.02,1.05),(.64,.02,.95),(.64,.02,.8)],.07,'wall'); k.pipe([(-.78,-.05,.55),(-.84,-.1,.5),(-.84,-.1,.05)],.07,'wall')
def vault(k,wide_open=False,rise=0.):
    """Four tubes, each inside its own 16 px, so the game can show any of them open."""
    k.box((1.98,.72,.22),(0,0,.11),'metal'); k.box((1.98,.05,.10),(0,-.37,.12),'hazard'); k.box((1.98,.20,1.30),(0,.26,.85),'metal')
    k.box((1.98,.66,.16),(0,0,1.46),'body'); k.box((1.90,.50,.05),(0,.02,1.56),'metal')
    for i in range(4):
        x=-.75+.5*i; k.cyl(.225,.08,(x,-.08,.22),'body',20); k.cyl(.225,.09,(x,-.08,1.30),'body',20)
        k.pipe([(x,.05,1.56),(x,.05,1.66),(x+(.10 if i%2 else -.10),.22,1.66)],.04,'wall')
        if wide_open:
            k.cyl(.20,1.0,(x,-.02,.30),'void',20); k.cyl(.20,.14,(x,-.08,.30),'liquid',20)
            for j,h in enumerate((.34,.16,.26,.12)): a=math.radians(200+j*47); k.cyl(.05,h,(x+.17*math.cos(a),-.08+.17*math.sin(a),.38),'glint',4,0)
            k.ball((.11,.10,.03),(x+.03,-.42,.02),'liquid'); k.box((.12,.03,.05),(x,-.36,.24),'eye')
            continue
        k.cyl(.20,1.0,(x,-.08,.30),'liquid',24); specimen(k,i,x,.03*math.sin(i*2+rise*3))
        k.pipe([(x-.13,-.27,.42),(x-.13,-.27,1.18)],.018,'glint')
        for j in range(3): k.ball((.022,.02,.022),(x+.09-.05*j,-.30,.36+((j*.31+i*.17+rise*.30)%.86)),'glint')
def specimen(k,i,x,z):
    """What floats in each tube: the creature it lets out, unborn."""
    b=lambda dx,dz,rx,rz,role='thing': k.ball((rx,.07,rz),(x+dx,-.24,.78+z+dz),role)
    if i==0: [b(.05*math.sin(j*1.1),-.20+.09*j,.05+.010*j,.06) for j in range(5)]; [k.pipe([(x+.02,-.29,1.0+z),(x+s*.10,-.30,.90+z)],.02,'thing') for s in(-1,1)]
    if i==1: b(0,-.05,.13,.16); b(.0,.15,.10,.08); [k.pipe([(x+s*.08,-.28,.66+z),(x+s*.12,-.29,.52+z)],.025,'thing') for s in(-1,1)]; b(.05,.18,.02,.02,'eye')
    if i==2: b(0,.05,.13,.14); b(.0,.0,.07,.05,'maw'); k.pipe([(x,-.33,.78+z),(x+.05,-.33,.62+z),(x-.02,-.33,.50+z)],.025,'skin2')
    if i==3: b(-.02,.10,.15,.20); b(.03,-.18,.11,.16); b(-.10,-.05,.07,.13); b(.05,.24,.022,.02,'eye')
HEART=dict(skin='2a0610 5a1020 8a1c30 b83446 e06a6e',skin2='24102e 4a2048 74385f',body='8a6040 c29a68 ecd0a0',wall='3a060c 54080f 6e0b14 84101a',metal='3a1420 6a2a3c 9a4a58 c87a80')
def heart(k,beat=0.,dead=False):
    q=lambda x,y,z,a,c,d,role='skin':k.ball((a,c,d),(x,y,z),role); b=1+.09*beat
    q(-.1,-.1,0,1.05 if not dead else 1.3,.62 if not dead else .85,.02,'wall'); q(.6,-.4,0,.5,.3,.02,'wall')
    if dead:
        q(-.15,0,.10,.80,.50,.22); q(.42,-.1,.08,.55,.42,.17); q(-.45,.25,.12,.36,.30,.2,'skin2'); q(.05,-.35,.05,.42,.24,.13)
        for p in([(-.3,.3,.2),(-.8,.5,.12),(-1.2,.3,.05)],[(.3,.3,.2),(.8,.45,.1),(1.25,.2,.04)],[(.0,.3,.2),(.15,.8,.08),(-.1,1.0,.04)]): k.pipe(p,.11,'metal')
        k.pipe([(-.62,.12,.27),(-.40,-.02,.33),(-.34,-.22,.30),(-.14,-.30,.24)],.05,'maw'); k.pipe([(.30,.12,.28),(.42,-.05,.26),(.62,-.10,.22)],.035,'skin2'); q(.12,.16,.26,.16,.10,.06,'body'); return
    # arteries: out of the top, over, and into the floor
    for p,r,ro in(([(-.10,.15,1.0),(-.22,.25,1.38),(-.62,.30,1.40),(-1.0,.25,1.0),(-1.22,.15,.35),(-1.25,.10,0)],.13,'metal'),([(.22,.15,1.0),(.36,.25,1.32),(.78,.28,1.22),(1.10,.18,.75),(1.20,.05,.0)],.115,'metal'),
        ([(.05,.3,1.0),(.10,.55,1.28),(.30,.80,1.0),(.34,.95,.3)],.10,'skin2'),([(-.55,-.1,.45),(-.92,-.25,.30),(-1.12,-.50,.02)],.075,'skin2'),([(.68,-.1,.40),(1.0,-.32,.22),(1.12,-.62,.02)],.07,'skin2')): k.pipe(p,r,ro)
    for x,z in((-.62,1.40),(.78,1.22)): k.ring(.14,.035,(x,.29,z),'body')
    q(-.18,0,.56,.62*b,.50*b,.58*b); q(.36,-.04,.50,.46*b,.42*b,.50*b); q(.06,-.18,.24,.40*b,.34*b,.32*b)
    q(-.48,.16,1.0,.28,.26,.24*(2-b)); q(.30,.18,.98,.26,.24,.23*(2-b),'skin2')
    f=lambda x,z:-.51*b*math.sqrt(max(.05,1-((x+.10)/.80)**2-((z-.50)/.66)**2))-.05
    for p in([(-.02,1.02),(.05,.80),(.0,.55),(.10,.30),(.04,.10)],[(.04,.72),(-.22,.60),(-.42,.40),(-.50,.24)],[(.02,.55),(.28,.44),(.46,.22)],[(-.20,.61),(-.28,.84)]): k.pipe([(x,f(x,z),z) for x,z in p],.032,'body' if p[0][0]<0 else 'skin2')
    for x,z,r in((-.40,.78,.10),(.34,.74,.085),(.18,.16,.07)): q(x,f(x,z)+.03,z,r,.05,r*.7,'body')
    for x,z in((-.46,.52),(-.34,.36)): k.pipe([(x-.07,f(x,z)-.02,z+.05),(x+.07,f(x,z)-.02,z-.05)],.02,'maw')
def flesh(k):
    """One floor tile grown over: strands pulled taut."""
    import random; rng=random.Random(4); k.box((1.1,1.1,.1),(0,0,0),'wall')
    for i in range(15):
        a=rng.uniform(-.55,.55)+(math.pi/2 if i%3==0 else 0); x,y=rng.uniform(-.4,.4),-.5+i/14; dx,dy=math.cos(a),math.sin(a)
        k.pipe([(x-dx,y-dy,.10),(x,y+rng.uniform(-.06,.06),.16+.02*(i%4)),(x+dx,y+dy,.10)],rng.uniform(.05,.10),'skin' if i%3 else 'metal')
    for i in range(5): k.ball((.07,.07,.05),(rng.uniform(-.4,.4),rng.uniform(-.4,.4),.26),'body')
def flesh_ramps():
    r=ramps(); r.update({a:[hx(c) for c in b.split()] for a,b in HEART.items()}); return r
W,H,FOOT=64,96,69   # a machine's frame, and how far down it the middle of its base is (PrizeView)
def machine(fn,size=1.,phase=0.,gain=1.):
    k=Kit(); fn(k); return pix(k.shoot(W,H,size=size,yoff=(FOOT-H/2)/32/size,phase=phase),ramps(),gain=gain)
def prize_sheet():
    """Rows: reactor core (lit, brighter, gone), specimen vault (shut, bubbles moved, open), and a dead heart with the flesh tile beside it."""
    out=np.zeros((H*3,W*3,4),np.float32); put=lambda a,x,y:out.__setitem__((slice(y,y+a.shape[0]),slice(x,x+a.shape[1])),a)
    for i,a in enumerate((machine(reactor,.92),machine(reactor,.92,phase=.8,gain=1.12),machine(lambda k:reactor(k,False),.92))): put(a,i*W,0)
    for i,a in enumerate((machine(vault),machine(lambda k:vault(k,rise=1.)),machine(lambda k:vault(k,True)))): put(a,i*W,H)
    k=Kit(); heart(k,dead=True); put(pix(k.shoot(96,96,yoff=.2,size=.98),flesh_ramps()),0,H*2)
    k=Kit(); flesh(k); put(pix(k.shoot(32,32,view='top',light=(-.4,.5,1)),flesh_ramps(),outline=None),96,H*2)
    return out
def heart_sheet():
    """Laid out like a creature's sheet: the beat top to bottom. One look, three times over, so nothing changes when it wakes."""
    rows=[]
    for beat in(0.,1.,.45,.1): k=Kit(); heart(k,beat); a=pix(k.shoot(96,96,yoff=.5,size=.98),flesh_ramps()); rows.append(np.concatenate((a,a,a),1))
    return np.concatenate(rows,0)
