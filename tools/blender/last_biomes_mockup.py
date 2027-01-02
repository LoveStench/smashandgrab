"""Mock-up art for docs/plans/last-biomes.html: Cryolab, Mycelium, Church. Not game art: nothing here writes into godot/.
blender -b --factory-startup -P last_biomes_mockup.py -- <job> <out folder>"""
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import world, creatures
from world import *
from kit import _flat
cos,sin,pi=math.cos,math.sin,math.pi; CUR='cryolab'
def q(t): return t.split()
PAL=dict(
 cryolab=dict(floor=_flat('141b24','202a36','2c3846'),seam=['101720'],inset=_flat('111922','1a2430','26323f'),roof=['06090e']*4+['0c121a']*3+['131b26'],wall=q('28323f 3c4a5a 56687a 748a9c 93a9b9 b4c8d4 e2f0f6'),body=q('4a5a6a 60748a 7a92a8 98b0c2 bcd0dc'),metal=q('12171e 1e262f 2c3641 3e4a57 54626f 6e7d8a 8e9ca8'),
  accent=q('1c6a94 7ce0ff'),core=q('1a5a8a 3ab4e8 a0ecff f4feff'),glass=q('0c1c2a 16324a 2a5a7c 78b8d8'),meat=q('5a7a92 7c9eb4 9cbccc b8d4e0 d0e6ee e6f4f8 ffffff'),vein=q('2a5a7c 4a8ab0'),liquid=q('2a6a94 52a4cc 94d8f0 dcf8ff'),skin=q('1c3044 34526c 557a96 82aac0 b4d4e0'),skin2=q('3a3040 5a4a5c 8a7484 b8a0a8'),bone=q('7a98ac b0ccd8 eefaff'),maw=q('0a1018 16202c 28364a'),red=q('5a1420 9a2030 d8404a ff8a80'),eye=['ff5a4a'],void=['04070b'],green=q('2a5a7c 4a8ab0 7cc4e0 b0e8f8 f0ffff')),
 mycelium=dict(floor=_flat('1a171c','262229','322d36'),seam=['141116'],inset=_flat('161318','201c23','2b2630'),roof=['08070a']*4+['100d13']*3+['18141c'],wall=q('2a2528 3f383a 5a5050 766a66 92857c b0a294 d6c8b6'),body=q('3e3638 564c4c 706462 8c7e78 aa9c90'),metal=q('141214 211e22 302c32 433e46 5a545c 736c74 8e878e'),
  accent=q('6a4a94 c8a0ff'),core=q('5a2a8a a060e0 d8b0ff fbf0ff'),glass=q('120e18 221a30 3c2e54 7a66a0'),meat=q('3a2c34 54404a 705862 90767a b09690 ccb4a4 ecdcc4'),vein=q('4a3a5c 7a64a0'),liquid=q('4a3a6a 7458a4 a88ad8 dcc8ff'),skin=q('3a2c38 584456 7a6274 a08a94 ccb8b4'),skin2=q('4a2a5c 74488c a070bc d0a8e4'),bone=q('9a8c74 d0c4a4 fbf4da'),maw=q('100a14 20142a 382444'),red=q('6a2430 a4404a d86a68 f4a89c'),eye=['d8ffb0'],void=['060408'],green=q('4a3a5c 6a5484 9078b0 b8a0d8 e4d4ff'),pus=q('8a7a30 c4b04a ece08a fffbd0'),mould=q('2c2436 342a42 3c304c 443858'),mouldvein=q('54466c 665884')),
 church=dict(floor=_flat('1a1614','28221e','362f29'),seam=['120f0d'],inset=_flat('161210','221b18','30271f'),roof=['080605']*4+['100c0a']*3+['181210'],wall=q('2c2522 443a34 62544a 82725f a3917a c4b296 e8dabe'),body=q('4a3c2c 66543a 86704c a88f62 ccb484'),metal=q('3a2608 6a460e 9c6c16 c89424 e8bc40 f8dc78 fff6c8'),
  accent=q('a87414 ffd65a'),core=q('a85a08 ffb02a ffe27a fffbe0'),glass=q('1a0e20 3c1a44 7a2a4a d86a4a'),meat=q('6a460e 9c6c16 c89424 e8bc40 f8dc78 fff6c8 ffffff'),vein=q('6a460e c89424'),liquid=q('7a1420 b02834 e05a50 ffb49a'),skin=q('2c1a14 4c3024 745040 a07a60 ccaa88'),skin2=q('2a0c10 4c141a 741e26 a03438'),bone=q('a08c64 dccca0 fffae0'),maw=q('0c0806 1a100c 2c1c14'),red=q('3a0a10 64101a 942028 c84440'),eye=['ffe27a'],void=['060404'],green=q('3a0a10 64101a 942028 c84440 e87060'),wood=q('241408 3e2410 5e3a1c 82562e')))
def ramps_(b=None):
    r=ramps('science'); r.update({k:[hx(c) for c in v] for k,v in PAL[CUR].items()}); return r
world.ramps=ramps_
def cone(k,a,b,r,role,r2=.0,v=6):
    a,b=Vector(a),Vector(b); bpy.ops.mesh.primitive_cone_add(vertices=v,radius1=r,radius2=r2,depth=(b-a).length,location=(a+b)/2,rotation=(b-a).to_track_quat('Z','Y').to_euler()); return k.add(role)
def parts(k): k.obs=[(x,r,min(p,250)) for x,r,p in k.obs]; bpy.context.view_layer.update(); return k
def stand(f,w,h,foot,*a,**o): k=Kit(); f(k,*a); return raid(parts(k),CUR,w,h,foot=foot,**o)
def above(f,w,h,*a,light=(0,0,1),**o): k=Kit(); f(k,*a); return pix(parts(k).shoot(w,h,view='top',light=light,**o),ramps_())
# ---------------------------------------------------------------- walls
def face_cryolab(k,v):
    face_science(k,0); g=random.Random(v)
    if v==1: # somebody in a pod, behind frost
        k.plate((.9,.2,.84),(0,-.46,.5),'metal',bev=.05); k.box((.66,.06,.72),(0,-.58,.5),'liquid'); k.ball((.11,.03,.13),(0,-.62,.70),'skin2'); k.ball((.17,.03,.24),(0,-.62,.38),'skin'); k.box((.66,.03,.12),(0,-.64,.2),'meat')
    elif v==2: k.plate((.94,.2,.62),(0,-.43,.45),'metal',bev=.05); k.box((.78,.06,.40),(0,-.55,.5),'glass'); k.pipe([(-.3,-.6,.5),(-.1,-.6,.5),(0,-.6,.62),(.08,-.6,.42),(.16,-.6,.5),(.32,-.6,.5)],.018,'red')
    elif v==3:
        for z in(.72,.5,.28): k.pipe([(-.52,-.55,z),(.52,-.55,z)],.08,'metal'); k.ball((.2,.06,.10),(g.uniform(-.3,.3),-.62,z+.05),'meat')
    for i in range(4 if v else 6): x=-.45+i*.17+g.uniform(-.05,.05); cone(k,(x,-.6,.98),(x,-.6,.98-g.uniform(.2,.5)),.055,'liquid')
    for i in range(4): k.ball((.2,.07,.07),(-.45+i*.3,-.56,1.0),'meat')
def shroom(k,x,y,z,r,h,cap='red',lean=0):
    k.pipe([(x,y,z),(x+lean,y-.02,z+h)],r*.34,'bone'); k.ball((r,r*.95,r*.55),(x+lean,y-.02,z+h),cap)
    for a in(.4,2.2,4.1): k.ball((r*.2,r*.2,r*.1),(x+lean+cos(a)*r*.5,y-.02+sin(a)*r*.5,z+h+r*.45),'bone')
def face_mycelium(k,v):
    k.box((3,.3,1.1),(0,-.35,.5),'wall'); g=random.Random(v*3+1)
    for dx in REP: k.plate((.96,.2,.70),(dx,-.42,.5),'body',bev=.05)
    k.box((3,.40,.11),(0,-.36,.055),'metal'); k.box((3,.42,.12),(0,-.36,.95),'wall')
    if v in(1,4): [k.ball((.2-.03*i,.16,.05),(-.2+i*.18,-.58,.3+i*.2),'meat') for i in range(3)]; [k.ball((.16-.02*i,.17,.03),(-.2+i*.18,-.60,.34+i*.2),'skin2') for i in range(3)]
    elif v==2: k.box((.7,.06,.5),(0,-.55,.5),'void'); [shroom(k,x,-.62,.26,.12,h) for x,h in((-.22,.2),(.0,.36),(.2,.14))]
    elif v in(3,5): k.box((.7,.06,.36),(0,-.55,.56),'glass'); [k.pipe([(x,-.6,.95),(x+g.uniform(-.2,.2),-.6,.6),(x+g.uniform(-.2,.2),-.6,.2)],.025,'vein') for x in(-.3,-.1,.1,.3)]
    for i in range(6): k.ball((g.uniform(.06,.14),.05,g.uniform(.05,.1)),(g.uniform(-.46,.46),-.55,g.uniform(.1,.95)),'meat')
def face_church(k,v):
    k.box((3,.3,1.1),(0,-.35,.5),'wall')
    for dx in REP:
        for s in(-.48,.48): k.cyl(.07,.86,(dx+s,-.5,.08),'wall',12)
    k.box((3,.42,.12),(0,-.36,.06),'wall'); k.box((3,.42,.10),(0,-.38,.97),'metal')
    if v in(0,4): k.plate((.66,.1,.66),(0,-.46,.5),'body',bev=.04); k.cyl(.2,.05,(0,-.54,.5),'wall',20,rot=UP)
    elif v==1: # a window
        k.box((.56,.06,.6),(0,-.5,.46),'metal'); k.cyl(.28,.06,(0,-.5,.72),'metal',20,rot=UP); k.box((.44,.06,.56),(0,-.54,.46),'glass'); k.cyl(.22,.06,(0,-.54,.72),'glass',20,rot=UP); [k.ball((.07,.03,.1),p,'core') for p in((0,-.58,.7),(-.1,-.58,.44),(.1,-.58,.44))]; k.box((.03,.05,.7),(0,-.6,.5),'metal'); k.box((.44,.05,.03),(0,-.6,.56),'metal')
    elif v==2: # a saint in an alcove
        k.box((.5,.06,.8),(0,-.5,.48),'void'); k.ball((.15,.06,.3),(0,-.56,.36),'bone'); k.ball((.08,.06,.09),(0,-.58,.72),'bone'); k.ring(.15,.02,(0,-.57,.74),'core'); k.obs[-1][0].rotation_euler=UP
    elif v==3: k.box((.4,.05,.74),(0,-.52,.54),'red'); k.box((.07,.03,.4),(0,-.56,.56),'metal'); k.box((.24,.03,.07),(0,-.56,.66),'metal'); k.box((.44,.05,.05),(0,-.54,.92),'metal')
    else: [(k.cyl(.04,.2+.08*(i%2),(-.3+i*.15,-.58,.2),'bone',8),k.ball((.035,.035,.06),(-.3+i*.15,-.58,.46+.08*(i%2)),'core')) for i in range(5)]; k.box((.8,.16,.06),(0,-.54,.18),'metal')
def tileset():
    F=globals()['face_'+CUR]; fb={'cryolab':'science','mycelium':'biodome','church':'church'}[CUR]; w=[]
    for v in range(6): k=Kit(); F(k,v); w.append(raid(parts(k),CUR,32,32,outline=None))
    return grid([row([floor(fb,v) for v in range(6)]),row(w),row([wall_top('science' if CUR=='church' else 'biodome',i&4,i&2,i&1) for i in range(8)])])
# ---------------------------------------------------------------- Cryolab
def block(k,i):
    """Ice round a creature that stands still: drawn see-through over it."""
    g=random.Random(i+5); k.ball((.44,.40,.3),(0,0,.1),'skin'); [cone(k,(cos(a)*.24,sin(a)*.24,.1),(cos(a+.2)*g.uniform(.5,.66),sin(a+.2)*g.uniform(.5,.66),.35),.17,'liquid') for a in[j*.785+i for j in range(8)]]; [k.ball((.12,.1,.06),(g.uniform(-.3,.3),g.uniform(-.3,.3),.42),'meat') for _ in range(3)]
def coldvent(k,on):
    k.plate((2.9,2.9,.12),(0,0,0),'metal',bev=.1); k.cyl(1.24,.08,(0,0,.06),'hazard',32); k.cyl(1.08,.09,(0,0,.07),'void',32)
    for i in range(6): k.box((2.1,.1,.06),(0,-.8+i*.32,.2),'body')
    k.cyl(.3,.1,(0,0,.24),'core' if on else 'glass',20); [k.ball((.3,.2,.05),(cos(a)*1.2,sin(a)*1.2,.16),'meat') for a in(.3,1.9,3.3,5)]
def coldcore(k,taken=0):
    k.cyl(.92,.16,(0,0,0),'metal',8); k.cyl(.78,.14,(0,0,.16),'body',8)
    for a in range(4): a=a*1.571+.785; k.box((.14,.14,1.4),(cos(a)*.72,sin(a)*.72,.9),'wall')
    k.ring(.74,.09,1.6,'metal')
    if taken: [cone(k,(cos(a)*.2,sin(a)*.2,.3),(cos(a)*.5,sin(a)*.5,.5),.1,'liquid') for a in(0,2,4)]; return
    k.ball((.38,.38,.48),(0,0,.92),'core'); [cone(k,(cos(a)*.3,sin(a)*.3,.3),(cos(a)*.56,sin(a)*.56,.8+.3*(i%2)),.12,'liquid') for i,a in enumerate([j*.785 for j in range(8)])]
S_=lambda t,p=0: sin((t+p)*math.tau)
def legs(k,t,n=3,l=.56,role='skin',x0=.2,r=.05):
    for s in(-1,1):
        for i in range(n): x=x0-i*.26; f=.07*S_(t,i*.5+(s>0)*.5); k.pipe([(x,s*.16,.26),(x+.06+f*.5,s*l*.7,.34),(x+f,s*l,.0)],r,role)
def shardback(k,t,look):
    g=random.Random(look+2)
    if look==0: # Glasshog: a low beast under a back of long splinters
        legs(k,t); k.ball((.42,.32,.24),(-.08,0,.3),'skin'); k.ball((.2,.2,.17),(.38,0,.28),'skin2'); [k.ball((.04,.04,.04),(.48,s*.1,.42),'eye') for s in(-1,1)]; [k.pipe([(.5,s*.08,.24),(.62,s*.05,.2)],.03,'bone') for s in(-1,1)]
        for i in range(15): a=i*2.4; r=.09*math.sqrt(i); x,y=-.12+cos(a)*r,sin(a)*r*.8; cone(k,(x,y,.4),(x-.24-.1*g.random(),y*1.9,.95-r*.5),.085,'liquid' if i%3 else 'meat')
    elif look==1: # The patient: somebody crawling with the block they were kept in
        for s in(-1,1): f=.12*s*S_(t); k.pipe([(.14,s*.2,.3),(.36+f,s*.36,.26),(.6+f,s*.22,.04)],.065,'skin2')
        k.ball((.17,.15,.15),(.34,0,.42),'skin2'); [k.ball((.03,.03,.03),(.44,s*.06,.52),'eye') for s in(-1,1)]; k.ball((.26,.22,.18),(.08,0,.32),'skin2')
        k.plate((.72,.66,.5),(-.3,0,.3),'liquid',bev=.1); [cone(k,(-.3+x*.3,y*.3,.5),(-.34+x*.66,y*.6,.9),.13,'meat') for x,y in((-1,-.7),(-1,.7),(.2,-1),(.2,1),(-.3,0),(-1.1,0))]; k.pipe([(-.5,.06,.58),(-.2,-.05,.58),(-.04,.08,.58)],.02,'skin')
    else: # Star: no front, all points
        for i in range(12): a=i*.5236+.1*S_(t); l=.56+.14*(i%2); cone(k,(cos(a)*.2,sin(a)*.2,.3),(cos(a)*l,sin(a)*l,.18 if i%2 else .5),.11,'liquid' if i%2 else 'meat')
        k.ball((.30,.30,.28),(0,0,.36),'skin'); k.ball((.13,.13,.08),(.04,0,.62),'maw'); k.ball((.07,.07,.07),(.06,0,.68),'eye')
# ---------------------------------------------------------------- Mycelium
def mould(k,i):
    g=random.Random(i*7+3)
    for _ in range(16): k.ball((g.uniform(.12,.24),g.uniform(.1,.2),.03),(g.uniform(-.42,.42),g.uniform(-.42,.42),0),'mould',rz=g.uniform(0,3),part=1)
    for _ in range(3): x,y=g.uniform(-.34,.34),g.uniform(-.34,.34); k.ball((.07,.07,.05),(x,y,.08),'mouldvein',part=2)
def puff(k,s):
    """0 resting, 1 swollen, 2 spent"""
    k.ball((.5,.5,.06),(0,0,0),'vein'); r=(.5,.82,.55)[s]
    if s==2: k.ball((r,r,.16),(0,0,.1),'meat'); k.ball((.34,.34,.1),(0,0,.24),'maw'); [cone(k,(cos(a)*.36,sin(a)*.36,.2),(cos(a)*.74,sin(a)*.74,.1),.16,'meat') for a in[i*.9 for i in range(7)]]; return
    k.ball((r,r,r*.8),(0,0,.4),'bone' if s else 'meat'); g=random.Random(1); [k.ball((.06+.04*s,)*2+(.04,),(cos(i*2.4)*r*.17*math.sqrt(i),sin(i*2.4)*r*.17*math.sqrt(i),.4+r*.8*math.sqrt(max(0,1-.029*i*1.05))),'red' if s else 'skin2') for i in range(1,20)]
def mothercap(k,taken=0):
    k.ball((1.0,.7,.12),(0,0,0),'vein')
    if taken: k.cyl(.3,.4,(0,0,0),'bone',16,.24); k.cyl(.2,.04,(0,0,.4),'maw',16); return
    k.cyl(.3,1.0,(0,0,0),'bone',20,.22); k.ball((.84,.7,.42),(0,0,1.1),'skin2'); k.ball((.7,.56,.1),(0,-.12,.9),'core')
    for i in range(9): a=i*2.4; r=.2*math.sqrt(i); k.ball((.09,.08,.06),(cos(a)*r,sin(a)*r*.7,1.48-.14*r*r*3),'bone')
    for x,h in((-.66,.34),(.62,.44),(.3,.22),(-.36,.2)): shroom(k,x,-.44,0,.17,h)
def carrier(k,t,look):
    if look==0: # Parasol: one great cap on many legs
        legs(k,t,4,.7,'bone',.34,.04); k.ball((.56+.02*S_(t),.54,.22),(-.02,0,.5),'red'); k.ball((.3,.3,.14),(-.02,0,.66),'red')
        for i in range(1,13): a=i*2.4; r=.135*math.sqrt(i); k.ball((.065,.065,.05),(-.02+cos(a)*r,sin(a)*r,.76-r*r*.6),'bone')
        k.ball((.13,.12,.1),(.55,0,.36),'skin'); [k.ball((.035,.035,.03),(.62,s*.06,.44),'eye') for s in(-1,1)]
    elif look==1: # The gardener: somebody it grew through, still walking
        for s in(-1,1): f=.1*s*S_(t); k.ball((.14,.08,.08),(f*1.6,s*.16,.06),'skin'); k.pipe([(.06,s*.28,.5),(.3+f,s*.36,.42),(.5+f,s*.24,.34)],.06,'skin')
        k.ball((.24,.34,.22),(-.04,0,.44),'skin'); k.ball((.16,.15,.15),(.2,0,.62),'skin2'); [k.ball((.03,.03,.03),(.32,s*.06,.70),'eye') for s in(-1,1)]
        for x,y,r,h in((-.3,-.2,.2,.3),(-.34,.16,.24,.42),(-.1,.28,.14,.24),(-.12,-.32,.13,.2),(-.5,0,.17,.2)): shroom(k,x,y,.4,r,h,lean=-.06)
    else: # Bellows: a sack that wheezes spores out of its back
        legs(k,t,3,.52,'skin',.24); b=.04*S_(t); k.ball((.44+b,.40+b,.32),(-.16,0,.38),'meat'); k.ball((.2,.2,.17),(.36,0,.32),'skin'); [k.ball((.04,.04,.04),(.48,s*.09,.42),'eye') for s in(-1,1)]
        for x,y in((-.3,.2),(-.3,-.2),(-.05,0),(-.5,0),(.02,.27),(.02,-.27)): k.cyl(.085,.14,(x,y,.62),'skin2',12,.11); k.cyl(.07,.02,(x,y,.76),'maw',12)
# ---------------------------------------------------------------- Church
def pillar(k): k.plate((.96,.9,.18),(0,0,.09),'wall',bev=.05); k.cyl(.36,1.5,(0,0,.18),'wall',20); [k.cyl(.07,1.44,(cos(a)*.34,sin(a)*.34,.2),'wall',8) for a in[-.5,-1.1,-1.57,-2.1,-2.6]]; k.ring(.37,.05,.34,'metal'); k.ring(.37,.05,1.5,'metal'); k.plate((.94,.88,.16),(0,0,1.72),'wall',bev=.05)
def pew(k): k.box((1.84,.3,.1),(0,-.08,.34),'wood'); k.box((1.84,.08,.64),(0,.14,.44),'wood'); [k.box((.1,.5,.7),(x,0,.35),'wood') for x in(-.9,.9)]; k.box((1.7,.03,.05),(0,.08,.7),'metal')
def candles(k): k.cyl(.3,.06,(0,0,0),'metal',16); k.cyl(.05,.7,(0,0,.06),'metal',10); k.box((.7,.12,.06),(0,0,.76),'metal'); [(k.cyl(.05,.2,(x,0,.8),'bone',8),k.ball((.05,.05,.09),(x,0,1.08),'core')) for x in(-.28,0,.28)]
def bell(k):
    k.cyl(1.12,.5,(0,0,0),'metal',32,.86); k.ring(1.1,.1,.06,'metal'); k.cyl(.86,.5,(0,0,.5),'metal',32,.5); k.ball((.5,.5,.3),(0,0,1.0),'metal'); k.box((.9,.2,.24),(0,0,1.3),'wood'); k.ring(.94,.04,.36,'accent'); k.pipe([(.3,-.7,.6),(.1,-.86,.42),(.16,-1.0,.2)],.03,'void')
def reliquary(k,taken=0):
    k.plate((1.7,1.2,.2),(0,0,.1),'wall',bev=.06); k.plate((1.4,.96,.3),(0,0,.34),'red',bev=.04); k.box((1.46,1.0,.06),(0,0,.5),'metal')
    for x in(-.52,.52): k.cyl(.07,.76,(x,-.28,.5),'metal',12); k.cyl(.07,.76,(x,.28,.5),'metal',12); cone(k,(x,-.28,1.3),(x,-.28,1.6),.08,'metal')
    k.box((1.24,.76,.08),(0,0,1.28),'metal'); cone(k,(0,0,1.3),(0,0,1.8),.4,'metal',v=4); k.ball((.08,.08,.1),(0,0,1.84),'core')
    if taken: k.box((.8,.4,.04),(0,0,.55),'void'); return
    k.ball((.26,.22,.26),(0,-.06,.82),'core'); k.ball((.17,.1,.17),(0,-.26,.84),'bone'); [k.ball((.045,.03,.05),(s*.06,-.35,.86),'maw') for s in(-1,1)]
def penitent(k,t,look):
    for s in(-1,1): k.ball((.15,.09,.08),(-.1+.1*s*S_(t),s*.16,.06),'skin')
    if look==0: # The door: a monk behind a chapel door
        k.ball((.28,.34,.3),(-.16,0,.4),'skin2'); k.ball((.2,.2,.2),(-.08,0,.68),'skin2'); k.ball((.1,.12,.1),(.04,0,.70),'maw'); [k.pipe([(-.06,s*.3,.46),(.2,s*.36,.5),(.36,s*.28,.5)],.06,'skin') for s in(-1,1)]
        k.plate((.16,1.24,.9),(.46,0,.5),'wood',bev=.03); [k.box((.2,1.28,.08),(.46,0,z),'metal') for z in(.16,.84,.97)]; k.box((.22,.1,.9),(.47,0,.54),'metal')
    elif look==1: # The face: a golden mask as wide as its shoulders, and not much behind it
        k.ball((.2,.24,.22),(-.3,0,.34),'skin'); [k.pipe([(-.26,s*.16,.4),(-.02,s*.4,.46),(.24,s*.42,.5)],.05,'skin') for s in(-1,1)]; [k.pipe([(-.4,s*.1,.3),(-.62,s*.14,.1)],.05,'skin') for s in(-1,1)]
        k.ball((.24,.62,.5),(.28,0,.5),'metal'); [k.ball((.09,.11,.06),(.40,s*.24,.84),'maw') for s in(-1,1)]; [k.ball((.04,.04,.04),(.42,s*.24,.90),'eye') for s in(-1,1)]; k.ball((.06,.16,.05),(.50,0,.72),'maw'); [cone(k,(.16,y,.8),(-.04,y*1.3,1.0),.09,'metal') for y in(-.5,-.25,0,.25,.5)]
    else: # Wings: it holds six gilded wings shut in front of itself
        k.ball((.36,.26,.24),(-.2,0,.36),'skin'); k.ball((.14,.14,.14),(.06,0,.52),'skin'); k.ring(.24,.035,(-.1,0,.78),'core')
        for s in(-1,1):
            for i in range(5): a=s*(.16+i*.27); k.ball((.3,.085,.05),(.28+cos(a)*.14-i*.05,sin(a)*.52,.5+.05*i),'metal' if i%2 else 'bone',rz=a+s*1.35)
LOOKS_=dict(shardback=('cryolab',shardback),carrier=('mycelium',carrier),penitent=('church',penitent))
def sheet_(n): b,f=LOOKS_[n]; return b,lambda:grid([row([above(f,64,64,i/4,l,size=.9) for i in range(4)]) for l in range(3)])
def big_(n):
    b,f=LOOKS_[n]; a={'shardback':-.5,'carrier':-.6,'penitent':-.95}[n]
    def one(l): k=Kit(); f(k,.1,l); turn(k,a); return raid(parts(k),CUR,176,176,foot=66,size=2.7)
    return b,lambda:row([one(l) for l in range(3)])
J=dict(tiles_cryolab=('cryolab',tileset),tiles_mycelium=('mycelium',tileset),tiles_church=('church',tileset),
 block=('cryolab',lambda:row([above(block,48,48,i) for i in range(2)])),coldvent=('cryolab',lambda:row([above(coldvent,96,96,i) for i in(0,1)])),coldcore=('cryolab',lambda:row([stand(coldcore,96,96,30,i) for i in(0,1)])),
 mould=('mycelium',lambda:row([(lambda k:(mould(k,i),top(parts(k),CUR,32,32,light=(0,0,1)))[1])(Kit()) for i in range(4)])),puff=('mycelium',lambda:row([above(puff,64,64,i) for i in range(3)])),mothercap=('mycelium',lambda:row([stand(mothercap,96,96,26,i) for i in(0,1)])),
 pillar=('church',lambda:stand(pillar,48,80,18)),pew=('church',lambda:stand(pew,64,48,14)),candles=('church',lambda:stand(candles,32,48,12)),bell=('church',lambda:above(bell,96,96,light=(-.5,.5,1))),reliquary=('church',lambda:row([stand(reliquary,96,96,26,i) for i in(0,1)])),
 shroom=('mycelium',lambda:row([stand(lambda k:[shroom(k,x,y,0,r,h,c) for x,y,r,h,c in s],64,64,16) for s in([(0,0,.5,.8,'red'),(-.5,-.2,.22,.3,'red'),(.48,-.24,.18,.24,'red')],[(-.24,.1,.36,.9,'skin2'),(.3,0,.3,.55,'skin2'),(0,-.3,.2,.24,'skin2')])])))
for n in LOOKS_: J[n]=sheet_(n); J[n+'_big']=big_(n)
j,out=sys.argv[sys.argv.index('--')+1:][:2]; CUR,f=J[j]; save(f(),f'{out}/{j}.png',grid=False); print('BUILT',j)
