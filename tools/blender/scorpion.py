"""The Scorpion (the stalker), in pieces the game can swing, aim and blow off: docs/art-bible.md art_raid_scorpion.
blender -b --factory-startup -P scorpion.py -- <out> <hunt>:<column> ...     one frame each
blender -b --factory-startup -P scorpion.py -- pack <out> <scorpion.png>     20 columns by 3 hunts, 224 px each
Columns: 0-5 body walking, 6 club, 7 gland, 8 club stump, 9 gland stump, 10 tail, 11 tail reared, 12 tail driven in,
13 club hauled back, 14 club at full stretch, 15 glands swollen, 16 tail cocked to one side, 17 body braced to ram, 18 body staggered: legs buckled flat, 19 tail fallen limp"""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True
from stalker_mockup import *
SIDE=224; COLS=20; M=(1,.86,.70)
SPLAY=((.30,1.35,.22),(1.05,1.72,.34),(2.2,1.5,.10),(2.75,1.9,.30))                     # each leg goes its own way: angle on one side, on the other, extra length
def body(k,t,s,braced=False,down=False):
    m=M[s-1]; f=.17*S1(t)
    for q in(-1,1):
        for i,(x,a) in enumerate(((.30,.95),(-.05,1.5),(-.42,2.05),(-.74,2.5))):
            if down: leg3(k,x*m,q*.48*m,q*SPLAY[i][q>0],(1.02+SPLAY[i][2])*m,.16*m,.085*m,0.); continue
            leg3(k,x*m,q*.48*m,q*(min(a+.62,2.85) if braced else a),(1.0-.06*i+.22*braced)*m+.10*(s==3),.36*m,.085*m,f*(1 if (i+(q>0))%2 else -1))
    mass(k,(-.18*m,0,.40),(.86*m,.66*m,.36*m),5,18,5,(.10*m,0,.38)); plates(k,[(-.50*m,y*m,.70*m,.34*m,.36*m,-y*.5) for y in((-.36,.36) if s<3 else ())]+[(.44*m,y*m,.62*m,.30*m,.32*m,-y*.7) for y in((-.34,0,.34) if s==1 else (0,) if s==2 else ())])
    merc(k,(.10 if s<3 else .02)*m,0,.40+.36*m,s,0,t)
def head(k,c,m,g=1.):
    x,y,z=c; n=m*g; k.ball((.44*n,.38*n,.34*n),c,'skin2',part=50); plates(k,[(x+(-.04+.24*cos(a))*n,y+.24*sin(a)*n,z+.26*n,.30*n,.30*n,a) for a in(-1.2,0,1.2,2.4,3.6)],70)
    [tooth(k,(x+.34*cos(a)*n,y+.3*sin(a)*n,z+.04),(x+.64*cos(a)*n,y+.58*sin(a)*n,z),.08*n) for a in(-1.6,-.9,-.2,.5,1.2)]
def club(k,s,pose='rest'):
    m=M[s-1]; A,c,g=dict(rest=([(.34,-.52,.42),(.72,-.98,.50),(1.02,-.86,.50)],(1.24,-.74,.46),1.),
     back=([(.20,-.46,.50),(.02,-1.20,.86),(-.48,-1.66,1.20)],(-.78,-1.80,1.30),1.18), thrown=([(.20,-.06,.52),(1.10,-.22,.60),(1.95,-.02,.52)],(2.34,0,.50),1.05))[pose]
    limb(k,[tuple(v*m for v in p) for p in A],.19*m,.20*m,'skin'); head(k,tuple(v*m for v in c),m,g)
def gland(k,s,g=1.):
    m=M[s-1]; limb(k,[(.34*m,.52*m,.42),(.66*m,.84*m,.46)],.16*m,.15*m,'skin'); [spit(k,(.74+dx)*m,(.84+dy)*m,.52,-.06,1.05*m*g) for dx,dy in((0,.16),(.12,-.16),(-.22,.0))]
def stub(k,s,side): m=M[s-1]; stump(k,[(.28*m,side*.46*m,.42),(.64*m,side*.88*m,.46)],.18*m,.13*m,3)
TAILS=dict(idle=([(-.84,0,.50),(-1.30,.20,.74),(-1.34,.58,1.0),(-.90,.72,1.22),(-.36,.50,1.32)],-.40,1.55,.18),
 reared=([(-.80,0,.50),(-1.35,.06,.80),(-1.78,.05,1.15),(-1.95,0,1.55),(-1.62,-.02,1.85)],0.,1.30,.0),
 driven=([(-.84,0,.50),(-.70,.20,.95),(-.15,.24,1.30),(.55,.12,1.15),(1.10,0,.70)],0.,1.95,.0),
 limp=([(-.84,0,.40),(-1.22,.30,.34),(-1.30,.86,.28),(-.92,1.30,.24),(-.40,1.46,.20)],.55,1.50,.30),
 cocked=([(-.80,0,.50),(-1.22,-.40,.70),(-1.12,-1.00,.85),(-.66,-1.42,.95),(-.16,-1.56,1.0)],-1.05,1.60,.25))
def tail(k,s,pose):
    m=M[s-1]; T,a,L,bend=TAILS[pose]; T=[tuple(c*m for c in p) for p in T]; P=[Vector(T[0])]+[Vector(T[i]).lerp(Vector(T[i+1]),u/3) for i in range(4) for u in(1,2,3)]
    for i,p in enumerate(P): k.ball(((.21-.008*i)*m,)*3,p,'skin' if i%2 else 'skin2',part=80+i%2); i%2 or k.ball((.07*m,.07*m,.06*m),(p.x,p.y,p.z+.17*m),'bone',part=198)
    x,y,z=T[-1]; blade(k,x,y,z+.05,a,L*m,.27*m,bend,part=122)
    if s>1: [blade(k,x-.12*m,y+q*.10*m,z,a+q*.34,L*.74*m,.17*m,-q*.34,part=126+q) for q in((1,) if s==2 else (1,-1))]
def draw(s,c):
    k=Kit()
    if c<6: body(k,c/6,s)
    elif c==6: club(k,s)
    elif c==7: gland(k,s)
    elif c<10: stub(k,s,-1 if c==8 else 1)
    elif c in(13,14): club(k,s,('back','thrown')[c-13])
    elif c==15: gland(k,s,1.62)
    elif c==16: tail(k,s,'cocked')
    elif c==17: body(k,.25,s,True)
    elif c==18: body(k,.25,s,down=True)
    elif c==19: tail(k,s,'limp')
    else: tail(k,s,('idle','reared','driven')[c-10])
    k.obs=[(o,r,min(p,250)) for o,r,p in k.obs]; bpy.context.view_layer.update(); return k
def wanted(s,c): return not (s==1 and c in(8,9)) and not (s==3 and c in(6,7,13,14,15)) and not (s==1 and c==16)
def go():
    a=sys.argv[sys.argv.index('--')+1:]; R=ramps(); R.update({n:[hx(c) for c in b.split()] for n,b in RAMP.items()})
    if a[0]=='pack':
        o=np.zeros((SIDE*3,SIDE*COLS,4),np.float32)
        for s in(1,2,3):
            for c in range(COLS):
                if wanted(s,c): o[(s-1)*SIDE:s*SIDE,c*SIDE:(c+1)*SIDE]=load(f'{a[1]}/sc_{s}_{c}.png')
        return save(o,a[2],grid=False)
    for j in a[1:]:
        s,c=map(int,j.split(':')); save(pix(draw(s,c).shoot(SIDE,SIDE,view='top',light=(-.25,.35,1)),R),f'{a[0]}/sc_{s}_{c}.png',grid=False); print('BUILT',j)
go()
