"""MOCK-UP for docs/plans/stalker-looks.html, not in the game. The stalker, six directions, each in its three hunts.
blender -b --factory-startup -P stalker_mockup.py -- <out> <quick|full> <name:hunt> ...
Reads the same on all six: grey plate smashes, pale bone cuts, sick green shoots, cyan is the merc wired in as the engine."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True
from shoal_mockup import *
import creatures
RAMP=dict(skin='1c0812 401426 6a2440 963c54 c06a7c',skin2='2a0a10 5a1620 8e2a30 c04a48 e88474',gut='3a0c14 74202a b04444 e08a78 f8c8b0',wall='222a10 46541c 74862e a8b84c d8e488',pus='7ab020 b8f040 e4ff90 fbffe0',
 bone='7a6850 b8a486 e6d8ba fff8e4',maw='0c0405 1a0a0a 3a1016',hair='08080c 14141c 2a2a38',body='2c4054 4f7896 86b2cc c8e6f4',eye='ffd23f')
W=160; XO=dict(tripod=.34,train=-.03)
def polar(x,y,a,r): return (x+r*cos(a),y+r*sin(a))
def blade(k,x,y,z,a,L,w,bend=0.,back=True,part=None):
    """a long curved bone edge with a ridge, still bound in meat at the root"""
    n=14; V=[]; spine=[]; px,py=x,y
    for i in range(n+1):
        u=i/n; h=a+bend*u; q=w*min(1,.45+u*2.4)*(1-u)**.55; V+=[(px-sin(h)*q,py+cos(h)*q,z),(px+sin(h)*q*.15,py-cos(h)*q*.15,z+.13*(1-u*.6)),(px+sin(h)*q*.7,py-cos(h)*q*.7,z)]; spine.append((px+sin(h)*q*.5,py-cos(h)*q*.5,z+.05)); px+=cos(h)*L/n; py+=sin(h)*L/n
    F=[f for i in range(n) for f in ((i*3,i*3+1,i*3+4,i*3+3),(i*3+1,i*3+2,i*3+5,i*3+4))]
    m=bpy.data.meshes.new('b'); m.from_pydata(V,[],F); o=bpy.data.objects.new('b',m); k.sc.collection.objects.link(o); k.reg(o,'bone',part)
    if back: worm(k,spine[:8],[w*.55-.045*w*i for i in range(8)],'skin2',part=(part or 120)+1)
def graft(k,x,y,z,a,s=1.,seed=0):
    """one of the swarm, half sunk in and still clawing"""
    p=100+seed%40; at=lambda f,l,h=0:(x+s*(cos(a)*f-sin(a)*l),y+s*(sin(a)*f+cos(a)*l),z+s*h)
    k.ball((.17*s,.13*s,.11*s),at(0,0),'skin',rz=a,part=p); k.ball((.10*s,.09*s,.09*s),at(.17,0,.03),'gut',rz=a,part=p+1)
    for q in(-1,1): k.ball((.032*s,)*3,at(.21,q*.045,.11),'eye',part=196); k.pipe([at(.05,q*.10),at(.20,q*.24,.05),at(.38,q*.17,-.02)],.032*s,'skin',p); k.pipe([at(.38,q*.17,-.02),at(.46,q*.12,-.04)],.02*s,'bone',199)
def spit(k,x,y,z,a,s=1.):
    """a spitter's gland with the barrel left on"""
    k.ball((.20*s,.18*s,.16*s),(x,y,z),'wall',rz=a,part=160); q=polar(x,y,a,.40*s); k.pipe([(x,y,z+.04),(*q,z+.06)],.085*s,'wall',161); k.ball((.095*s,)*3,(*q,z+.08),'maw',part=162); k.ball((.06*s,)*3,(*polar(x,y,a,.42*s),z+.13),'pus',part=163)
    for b,r in((2.2,.08),(3.5,.065),(4.6,.05)): k.ball((r*s,)*3,(*polar(x,y,a+b,.11*s),z+.13*s),'pus',part=163)
def plates(k,pts,part=60):
    """pts: x, y, z, length, width, turn"""
    for i,(x,y,z,l,w,rz) in enumerate(pts):
        k.plate((l,w,.14),(x,y,z),'plate',rz=rz,bev=.045); k.obs[-1]=(k.obs[-1][0],'plate',part+i%20)
        for q in(-1,1): k.ball((.028,.028,.028),(*polar(x,y,rz+pi/2,q*w*.34),z+.07),'maw',part=195)
def mass(k,c,r,seed,n=16,heads=4,skip=None):
    """a slab of pressed-together bodies"""
    k.ball(r,c,'skin',part=10+seed%9); d=dome(c,r); g=random.Random(seed)
    for i in range(n):
        a=g.uniform(0,math.tau); q=math.sqrt(g.random())*.86; x,y=c[0]+r[0]*q*cos(a),c[1]+r[1]*q*sin(a); s=g.uniform(.10,.20)*min(1.,r[1]/.5)
        if skip and math.hypot(x-skip[0],y-skip[1])<skip[2]: continue
        k.ball((s*1.3,s,s*.6),(x,y,d(x,y)-s*.2),g.choice(('skin','skin2','skin','gut')),rz=g.uniform(0,3),part=20+i)
    for i in range(heads):
        a=(i+.5*g.random())/heads*math.tau+.4; x,y=c[0]+r[0]*.80*cos(a),c[1]+r[1]*.80*sin(a)
        if skip and math.hypot(x-skip[0],y-skip[1])<skip[2]: continue
        graft(k,x,y,d(x,y)*.9+.04,a,.8,i*2+seed)
def merc(k,x,y,z,show,a=0.,t=0):
    """the engine: a merc on their back in the meat, wired in. show 1 a light between ribs, 2 chest up, 3 all of them"""
    G=(1,1.1,1.3)[show-1]; at=lambda f,l,h=0:(x+G*(cos(a)*f-sin(a)*l),y+G*(sin(a)*f+cos(a)*l),z+h)
    k.ball((.32+.05*show,.26+.03*show,.07),(x,y,z-.02),'maw',rz=a,part=200)
    if show>=2:
        k.ball((.21*G,.16*G,.12),at(-.05,0,.06),'body',rz=a,part=201); k.pipe([at(-.14,0,.13),at(.06,0,.14)],.025,'trim',202)
        for q in(-1,1):
            k.pipe([at(.04,q*.13,.06),at(.10,q*.27,.08),at(-.04,q*.38,.02)],.062,'body',203+q)
            if show>2: k.pipe([at(-.18,q*.07,.05),at(-.34,q*.13,.07),at(-.46,q*.12,-.02)],.07,'body',206+q)
    k.ball((.13*G,.13*G,.12),at(.20,0,.10),'body' if show>1 else 'suit',rz=a,part=208); k.ball((.085*G,.10*G,.07),at(.235,0,.19),'visor',part=209)
    for i in range(3+show*2):                                                                # the wiring
        b=i/(3+show*2)*math.tau+.4; r=.46+.04*show; k.pipe([at(.05*cos(b),.05*sin(b),.10),at(.24*cos(b),.22*sin(b),.19+.02*S1(t,i*.3)),at(r*cos(b),r*.86*sin(b),.02)],.021,'hair' if i!=1 and i!=5 else 'visor',210+i)
    for i in range(3 if show==1 else 0): f=-.12+.13*i; k.pipe([at(f,-.28,0),at(f+.03,-.12,.19),at(f+.03,.12,.19),at(f,.28,0)],.034,'bone',225+i)
    if show==2:
        for q in(-1,1):
            for i in range(3): f=-.16+.14*i; k.pipe([at(f,q*.30,.02),at(f+.02,q*.40,.20),at(f+.04,q*.30,.30)],.03,'bone',225+i)
def leg3(k,x,y,a,L,z,r,f=0.,foot='bone',role='skin'):
    m=polar(x,y,a+f,L*.52); e=polar(x,y,a+f*1.3,L); k.pipe([(x,y,z),(*m,z*1.15)],r,role); k.ball((r*1.15,)*3,(*m,z*1.15),role); k.pipe([(*m,z*1.15),(*e,.05)],r*.72,role)
    for j in(-.45,0,.45): q=polar(*e,a+j,r*1.9); k.pipe([(*e,.06),(*q,.02)],r*.32,foot,part=199)
def stump(k,pts,r0,r1,seed=0):
    """what is left where a piece was blown off: torn meat, a snapped bone, loose strings"""
    A,B=Vector(pts[0]),Vector(pts[1]); E=A.lerp(B,.55); d=(B-A).normalized(); a=math.atan2(d.y,d.x); worm(k,[tuple(A),tuple(E)],[r0*1.05,r0*.85],'skin2',part=140+seed)
    k.ball((r0*.55,r0*.95,r0*.8),tuple(E+d*r0*.35),'gut',rz=a,part=150); tooth(k,tuple(E),tuple(E+d*(r0+.26)),r0*.38)
    for i in range(6): q=a+(i-2.5)*.36; l=r0*(1.5+.6*(i%3)); k.pipe([tuple(E+Vector((0,0,.05))),(E.x+cos(q)*l,E.y+sin(q)*l,E.z-.05)],.032,'gut' if i%2 else 'skin2',152+i)
def tooth(k,a,b,r=.05,role='bone'):
    v=Vector(b)-Vector(a); o=k.cyl(r,v.length,(Vector(a)+Vector(b))/2,role,7,0,rot=(.001,0,0),part=190); o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
# ---------------------------------------------------------------- 1 Ram: a wall with legs
def ram(k,t,s):
    f=.16*S1(t); m=(1,.86,.62)[s-1]
    for q in(-1,1): leg3(k,.35*m,q*.46*m,q*1.05,.86*m+.1*(s==3),.42*m,.15*m,q*f); leg3(k,-.80*m,q*.36*m,q*2.1,.80*m+.16*(s==3),.38*m,.13*m,-q*f)
    w=.16*S1(t,.2); T=[(-1.0*m,0,.44),(-1.35*m,.14*m+w*.4,.48),(-1.62*m,.42*m+w,.50)]; worm(k,T,[.24*m,.16*m,.11*m],'skin'); blade(k,T[-1][0],T[-1][1],.52,1.9 if s<3 else 2.2,1.15*m,.25*m,-1.25,part=122)
    mass(k,(-.45*m,0,.44),(.78*m,.50*m,.44*m),3,16,4,(-.42*m,0,.34)); mass(k,(.32*m,0,.54),(.52*m,.72*m,.46*m),8,10,0)
    if s<3: [spit(k,-.05*m,q*.50*m,.86*m,q*.18,.95*m) for q in(-1,1)]
    if s==1:
        plates(k,[(.86,y,.72-.25*abs(y),.40,.34,y*-.75) for y in(-.66,-.33,0,.33,.66)]+[(1.14,y,.55-.2*abs(y),.34,.36,y*-.8) for y in(-.50,-.17,.17,.50)]+[(.56,y,.95-.2*abs(y),.30,.38,y*-.4) for y in(-.42,0,.42)])
        for y in(-.62,-.22,.22,.62): tooth(k,(1.2,y*.95,.45),(1.62-.2*abs(y),y*1.1,.42),.09)
    elif s==2:
        plates(k,[(.74,y,.66-.25*abs(y),.36,.32,y*-.75) for y in(.24,.54)]); stump(k,[(.50,-.34,.52),(.86,-.42,.48),(1.12,-.18,.44),(1.24,.06,.42)],.24,.19,2)
        for y in(-.44,-.14,.2): tooth(k,(1.1,y,.45),(1.58,y*1.25,.42),.085)
    else:
        for q in(-1,1): blade(k,.52,q*.20,.50,q*.42,.72,.14,-q*.75,False,part=126+q)
        k.ball((.24,.22,.2),(.52,0,.52),'skin2',part=9)
    merc(k,-.42*m if s<3 else -.14,0,.44+.42*m,s,0,t)
# ---------------------------------------------------------------- 2 Scorpion: low, sideways, the blade comes over the top
def scorpion(k,t,s):
    m=(1,.84,.60)[s-1]; f=.15*S1(t)
    for q in(-1,1):
        for i,(x,a) in enumerate(((.30,.95),(-.05,1.5),(-.42,2.05),(-.74,2.5))): leg3(k,x*m,q*.48*m,q*a,(1.0-.06*i)*m+.14*(s==3),.36*m,.085*m,f*(1 if (i+(q>0))%2 else -1))
    mass(k,(-.18*m,0,.40),(.86*m,.66*m,.36*m),5,18,5,(.10*m,0,.38)); plates(k,[(-.50*m,y*m,.70*m,.34*m,.36*m,-y*.5) for y in((-.36,.36) if s<3 else ())]+[(.44*m,y*m,.62*m,.30*m,.32*m,-y*.7) for y in((-.34,0,.34) if s==1 else (.34,) if s==2 else ())])
    if s==1:
        limb(k,[(.34,-.52,.42),(.72,-.98-f*.4,.50),(1.02,-.86-f*.4,.50)],.19,.20,'skin'); k.ball((.44,.38,.34),(1.24,-.74-f*.4,.46),'skin2',part=50); plates(k,[(1.20+.24*cos(a),-.74-f*.4+.24*sin(a),.72,.30,.30,a) for a in(-1.2,0,1.2,2.4,3.6)],70); [tooth(k,(1.24+.34*cos(a),-.74-f*.4+.3*sin(a),.5),(1.24+.62*cos(a),-.74-f*.4+.56*sin(a),.46),.08) for a in(-1.,-.3,.4,1.1)]
    elif s==2: stump(k,[(.28,-.44,.42),(.66,-.84,.46),(1.02,-.72,.46),(1.26,-.44,.44)],.17,.13,3)
    if s<3:
        limb(k,[(.34*m,.52*m,.42),(.66*m,.84*m,.46)],.15*m,.14*m,'skin'); [spit(k,(.72+dx)*m,(.84+dy)*m,.52,-.16,.95*m) for dx,dy in((0,.14),(.10,-.16),(-.24,.0))]
    sw=.13*S1(t,.1); z=.55+.55*m; T=[(-.84*m,0,.50),(-1.30*m,.20*m,.74),(-1.34*m,.58*m,1.0),(-.90*m,.72*m+sw*.4,z+.12),(-.36*m,.50*m+sw,z+.22)]
    P=[Vector(T[0])]+[Vector(T[i]).lerp(Vector(T[i+1]),u/3) for i in range(4) for u in(1,2,3)]
    for i,p in enumerate(P): k.ball(((.21-.008*i)*m,)*3,p,'skin' if i%2 else 'skin2',part=80+i%2); i%2 or k.ball((.07*m,.07*m,.06*m),(p.x,p.y,p.z+.17*m),'bone',part=198)
    blade(k,T[-1][0],T[-1][1],z+.26,-.40,1.55*m,.27*m,.18,part=122)
    if s>1: blade(k,T[-2][0]+.2*m,T[-2][1]+.10*m,z+.1,.30,1.25*m,.19*m,.20,part=126)
    merc(k,(.10 if s<3 else .02)*m,-.10*m,.40+.36*m,s,0,t)
# ---------------------------------------------------------------- 3 Wheel: it does not turn to face you, it just rolls
def wheel(k,t,s):
    n,m=((6,1),(5,.84),(4,.62))[s-1]; R=t*math.tau/n
    for i in range(n):
        a=R+i/n*math.tau; x,y=polar(0,0,a,.80*m); gone=s==2 and i==1
        worm(k,[(*polar(0,0,a-.25,.5*m),.42),(x,y,.40)],[.24*m,.19*m],'skin2',part=90+i)
        if gone: stump(k,[(x,y,.42),(*polar(0,0,a+.12,1.15*m),.40),(*polar(0,0,a+.35,1.45*m),.36)],.17,.12,4)
        else: blade(k,x,y,.40,a+.35,(1.05 if i%2 or s>1 else .85)*m,.23*m,.95,part=120+i*2)
    mass(k,(0,0,.46),(.86*m,.86*m,.46*m),7,10,0,(0,0,.44))
    for i in range(n):
        a=R+(i+.5)/n*math.tau; x,y=polar(0,0,a,.66*m)
        if s<3 and i%2==0: spit(k,x*.95,y*.95,.72*m,a,.90*m)
        elif s<3 or i%2: plates(k,[(x,y,.72*m,.42*m,.50*m,a)],70+i)
        graft(k,*polar(0,0,R+i/n*math.tau-.12,.58*m),.84*m,a,.75,i*2)
    merc(k,-.04,0,.46+.42*m,s,R,t)
# ---------------------------------------------------------------- 4 Reaper: all reach
def reaper(k,t,s):
    m=(1,.88,.66)[s-1]; f=.15*S1(t)
    for q in(-1,1):
        for i,(x,a,L) in enumerate(((.18,.80,1.25),(-.16,1.62,1.35),(-.46,2.35,1.35))): leg3(k,x*m,q*.20*m,q*a,L*m,.72*m,.075*m,f*(1 if (i+(q>0))%2 else -1))
    worm(k,[(-.42*m,0,.66),(-.85*m,.03,.60),(-1.25*m,.05*S1(t),.52)],[.24*m,.34*m,.20*m],'skin'); s<3 and [spit(k,x*m,y*m,.90*m,a,.85*m) for x,y,a in((-.82,.26,.22),(-.82,-.26,-.22),(-1.18,0,0))]
    mass(k,(0,0,.74),(.56*m,.40*m,.34*m),4,12,3,(-.02,0,.34))
    for q in(-1,1):
        g=.10*q*S1(t,.25); sh=(.28*m,q*.28*m,.80); el=(.52*m+g,q*.92*m,.92); wr=(1.06*m+g,q*.84*m,.84)
        if s==2 and q<0: stump(k,[sh,(.56,-.74,.86),(1.02,-.66,.8),(1.50,-.42,.74)],.14,.13,6); continue
        limb(k,[sh,el,wr],.11*m,.10*m,'skin'); s==1 and plates(k,[(.40+g,q*.62,.98,.42,.26,q*1.2),(.80+g,q*.90,1.02,.46,.24,-q*.15)],70+(q>0)*4); blade(k,*wr,-q*.18,1.35*m,.24*m,-q*1.15,part=124+q*2)
    k.ball((.20*m,.17*m,.15*m),(.56*m,0,.74),'skin2',part=8); [k.pipe([(.66*m,q*.08*m,.74),(.88*m,q*.13*m,.70),(.98*m,q*.03*m,.66)],.035*m,'bone',199) for q in(-1,1)]; s==1 and plates(k,[(.36,0,1.02,.26,.44,0)],66)
    merc(k,-.06*m,0,.74+.30*m,s,0,t)
# ---------------------------------------------------------------- 5 Train: lose a carriage, it gets quicker
def train(k,t,s):
    n,m=((6,1),(5,.90),(3,.84))[s-1]; x0=(1.28,1.0,.45)[s-1]; C=[(x0-.50*m*i,.30*m*sin(i*1.05+t*math.tau)*min(1,i*.45),.42) for i in range(n)]
    for i,(x,y,z) in enumerate(C):
        r=(.46-.022*i)*m; h=.2*S1(t,i*.25)
        for q in(-1,1): leg3(k,x,y+q*r*.7,q*(1.45+.06*i),.74*m,.34,.07*m,q*h)
        k.ball((.33*m,r,.34*m),(x,y,z),'skin' if i%2 else 'skin2',part=10+i)
        if i==1: continue
        if i and i%2==0 and s<3: [spit(k,x,y+q*.20*m,z+.32*m,q*.5,.72*m) for q in(-1,1)]
        elif i: plates(k,[(x,y+q*.18*m,z+.32*m,.30*m,.32*m,q*.12) for q in(-1,1)],70+i*2); graft(k,x-.05,y+r*.8*(1 if i%4==1 else -1),z+.18,1.5 if i%4==1 else -1.5,.8,i*2)
    x,y,z=C[0]; k.ball((.40*m,.44*m,.36*m),(x+.08,y,z+.06),'skin',part=9)
    if s==1: plates(k,[(x+.10,y+q*.24,z+.42,.50,.38,-q*.25) for q in(-1,1)]+[(x+.44,y+q*.20,z+.26,.30,.34,-q*.5) for q in(-1,1)])
    elif s==2: plates(k,[(x+.10,y+.22,z+.40,.44,.34,-.25)]); graft(k,x+.10,y-.20,z+.34,-.5,1.,3); graft(k,x+.30,y-.05,z+.30,.1,1.,7)
    o=.10*S1(t*2)
    for q in(-1,1): blade(k,x+.30*m,y+q*.34*m,z+.02,q*(.62+o),(.98 if s<3 else .95)*m,.20*m,-q*1.25,part=124+q*2)
    k.ball((.14*m,.20*m,.1),(x+.42*m,y,z+.06),'maw',part=193)
    e=C[-1]; 
    if s==1: k.ball((.34,.34,.30),(e[0]-.46,e[1],.44),'skin2',part=50); plates(k,[(e[0]-.46+.20*cos(a),e[1]+.20*sin(a),.68,.28,.28,a) for a in(1.,2.2,3.4,4.6,5.8)],60); [tooth(k,(e[0]-.46+.25*cos(a),e[1]+.25*sin(a),.46),(e[0]-.46+.56*cos(a),e[1]+.56*sin(a),.42),.075) for a in(1.6,2.4,3.14,3.9,4.7)]
    elif s==2: stump(k,[e,(e[0]-.34,e[1]+.08,.42),(e[0]-.70,e[1]+.24,.40)],.22,.12,5)
    merc(k,C[1][0],C[1][1],C[1][2]+.28*m,s,0,t)
# ---------------------------------------------------------------- 6 Tripod: three arms, no legs, each arm is a weapon
def tripod(k,t,s):
    m=(1,.86,.64)[s-1]; f=.10*S1(t)
    def arm(a,L,r,lift): h=polar(0,0,a,.50*m); e=polar(0,0,a+.34,.50*m+L*.50); w=polar(0,0,a+.05,.50*m+L); limb(k,[(*h,.52),(*e,.74+lift),(*w,.40+lift)],r,r*.95,'skin'); return w
    if s==2: stump(k,[(.34,-.34,.52),(.72,-.88,.64),(1.14,-.86,.48),(1.36,-.60,.42)],.20,.15,8)
    else:
        w=arm(-.72+f,.86*m,.20*m,.05)                                                        # the fist
        if s==1: k.ball((.46,.44,.36),(w[0]+.08,w[1],.44),'skin2',part=50); plates(k,[(w[0]+.08+.27*cos(a),w[1]+.27*sin(a),.74,.34,.34,a) for a in(-1.9,-.9,.1,1.1,2.2,3.3)]+[(w[0]+.08,w[1],.82,.30,.30,.4)],70); [k.ball((.11,.10,.10),(w[0]+.08+.48*cos(a),w[1]+.46*sin(a),.48),'bone',part=198) for a in(-1.3,-.7,-.1,.5)]
        else: blade(k,*w,.42,-.50+f,.75,.15,.6,part=130)
    w=arm(.62-f,.80*m,.19*m,.08); blade(k,w[0],w[1],.52,.42-f,1.65*m,.36*m,-.72,part=124)     # the cleaver
    w=arm(pi-.1+f*.8,.74*m,.21*m,.0)                                                         # the gun it also stands on
    k.ball((.26*m,.28*m,.24*m),(*w,.36),'wall',part=52)
    if s<3: [spit(k,w[0]+.05*m,w[1]+y*m,.56*m,b,.86*m) for y,b in((-.26,-.25),(.0,0.),(.26,.25))]
    for j in(-.7,0,.7): q=polar(*w,pi+j,.48*m); k.pipe([(*w,.25),(*q,.03)],.06*m,'bone',199)
    mass(k,(0,0,.56),(.72*m,.66*m,.48*m),6,16,5,(0,0,.38)); s==1 and plates(k,[(.52*cos(a),.48*sin(a),.94,.32,.40,a) for a in(0.,-1.35,1.45,2.35,-2.4)]); s==2 and plates(k,[(.44*cos(a),.40*sin(a),.84,.28,.36,a) for a in(1.45,2.35)])
    merc(k,-.02,0,.56+.46*m,s,0,t)
def made(u,s,t):
    k=Kit(); globals()[u](k,t,s); k.obs=[(o,r,min(p,250)) for o,r,p in k.obs]; bpy.context.view_layer.update(); return k
def one(out,u,s,quick):
    R=ramps(); R.update({a:[hx(c) for c in b.split()] for a,b in RAMP.items()}); T=[0] if quick else [i/6 for i in range(6)]; sh=np.zeros((W,W*len(T),4),np.float32)
    for i,t in enumerate(T): sh[:,i*W:i*W+W]=pix(made(u,s,t).shoot(W,W,view='top',light=(-.25,.35,1),size=1.,xoff=XO.get(u,0)),R)
    save(sh,f'{out}/{u}_{s}.png',grid=False)
    if quick: return
    k=made(u,s,.1); n=Vector((0,1,1)).normalized(); Q=Matrix.Identity(4)
    for i in range(3):
        for j in range(3): Q[i][j]-=(1-1/math.sqrt(2))*n[i]*n[j]
    M=Q@Matrix.Rotation(math.radians(-62),4,'Z')@Matrix.Translation((-XO.get(u,0),0,0))
    for o,_,_ in k.obs: o.data.transform(M@o.matrix_world); o.matrix_world=Matrix.Identity(4)
    save(pix(k.shoot(W*2,W*2,view='raid',size=2.05,yoff=.18),R),f'{out}/{u}_big{s}.png',grid=False)
def main_s():
    a=sys.argv[sys.argv.index('--')+1:]
    for j in a[2:]: u,s=j.split(':'); one(a[0],u,int(s),a[1]=='quick'); print('BUILT',j)
if __name__=='__main__': main_s()
