"""Blood, the bloater's milk, and what a creature comes apart into (GoreSplats, GibView)."""
import random
from kit import *
BLOOD=['4a060d','6e0b14','84101a','99141f','b8323c']; MILK=['4a5a1a','7c8f2c','b0c044','dde878']
KINDS=['pool','spray','gush','mist','streak','arc','burst','smear','drip']
CELL=96
def splat(k,rng,kind):
    """Flattened balls that share one part, so they read as one wet pool. Shots
    travel along +x from x = -1.2; pools and bursts sit in the middle; drips run down -y."""
    U,G,co,si=rng.uniform,rng.gauss,math.cos,math.sin
    b=lambda x,y,r,l=1.:k.ball((r*l,r*U(.8,1.2),r*.36),(x,y,0),'skin',part=1)
    def run(x,y,a,l,r,bend=0.,gap=0.,bead=1.5):
        """A line of drops thinning out, bending, broken by gaps, with a bead at its end."""
        n=max(int(l/(r*.8)),2)
        for i in range(n):
            q=i/n; h=a+bend*q; x+=l/n*co(h); y+=l/n*si(h)
            if rng.random()>=gap: b(x,y,r*(1-.65*q))
        b(x,y,r*.35*bead+.02)
    if kind=='pool':
        for _ in range(3):
            cx,cy=U(-.3,.3),U(-.3,.3)
            for _ in range(6): a=U(0,6.283); e=U(0,.38); b(cx+e*co(a),cy+e*si(a),U(.10,.27))
        for _ in range(4): a=U(0,6.283); run(.45*co(a),.45*si(a),a,U(.2,.5),U(.06,.11),U(-.8,.8))
        for _ in range(12): a=U(0,6.283); e=U(.65,1.3); b(e*co(a),e*si(a),U(.03,.08))
    if kind=='spray':
        for _ in range(8): b(-1.1+U(0,.45),U(-.2,.2),U(.08,.2))
        for _ in range(34): a=G(0,.26); l=.3+2.1*rng.random()**1.3; run(-1.2+l*co(a),l*si(a),a,U(.03,.25),U(.03,.09))
    if kind=='gush':
        for _ in range(12): q=rng.random(); b(-1.05+1.1*q,G(0,.12+.12*q),U(.14,.27)*(1-.3*q))
        for _ in range(6): a=G(0,.45); run(-.4+U(0,.4),U(-.2,.2),a,U(.5,1.25),U(.09,.17),U(-.5,.5),.05,2.2)
        for _ in range(8): a=G(0,.4); l=U(1.2,2.35); b(-1.2+l*co(a),l*si(a),U(.04,.10))
    if kind=='mist':
        for _ in range(95): a=G(0,.42); l=.15+2.2*rng.random()**.8; b(-1.2+l*co(a),l*si(a),U(.018,.05))
        for _ in range(5): b(-1.1+U(0,.3),U(-.12,.12),U(.06,.12))
    if kind=='streak':
        for _ in range(rng.randint(2,3)): run(-1.2,U(-.12,.12),G(0,.10),U(1.6,2.3),U(.07,.12),U(-.25,.25),.22,2.0)
        for _ in range(9): b(-1.1+2.3*rng.random(),G(0,.2),U(.025,.06))
    if kind=='arc':
        R=U(1.1,1.5); a0=U(.75,1.05); f=rng.choice((-1,1))
        for i in range(30): q=i/29; a=f*(-a0+2*a0*q); r=R+G(0,.05); run(-R+.35+r*co(a),r*si(a),a,U(.03,.32)*q,U(.03,.09)*(.5+.7*q))
    if kind=='burst':
        for _ in range(11): a=U(0,6.283); e=U(0,.28); b(e*co(a),e*si(a),U(.09,.2))
        for i in range(17): a=i*6.283/17+G(0,.13); run(.22*co(a),.22*si(a),a,U(.25,1.0),U(.05,.11),U(-.2,.2),.18,1.8)
        for _ in range(26): a=U(0,6.283); e=U(.6,1.38); b(e*co(a),e*si(a),U(.02,.06))
    if kind=='smear':
        for y in (-.24,-.13,-.02,.10,.21): run(-1.15+U(0,.3),y+U(-.03,.03),U(-.05,.05),U(1.3,2.2),U(.07,.13),U(-.18,.18),.12,.6)
        for _ in range(6): b(-1.1+U(0,.35),U(-.25,.25),U(.10,.19))
    if kind=='drip':
        for _ in range(12): b(G(0,.35),1.0+G(0,.13),U(.08,.2))
        for _ in range(8): run(U(-.75,.75),U(.75,1.05),-math.pi/2,U(.3,1.75),U(.04,.075),0,0,2.6)
        for _ in range(12): b(G(0,.6),1.0+G(0,.25),U(.02,.06))
def piece(k,n,rng):
    if n==0: [k.ball((rng.uniform(.10,.15),)*3,(rng.uniform(-.10,.10),rng.uniform(-.08,.08),.1),'skin') for _ in range(4)]
    if n==1: k.pipe([(-.18,-.05,.1),(.0,.05,.1),(.17,.0,.1)],.05,'bone'); k.ball((.07,.07,.06),(-.18,-.05,.1),'bone'); k.ball((.08,.08,.05),(.15,.0,.1),'wall')
    if n==2: k.pipe([(-.20+.05*i,.08*math.sin(i*1.5),.1) for i in range(9)],.045,'skin2')
    if n==3: k.pipe([(-.2,-.08,.1),(.02,.06,.12),(.2,-.04,.1)],.055,'skin'); k.pipe([(.2,-.04,.1),(.27,-.02,.1)],.03,'bone')
    if n==4: k.ball((.18,.11,.10),(0,0,.1),'skin'); [k.pipe([(-.10+.09*i,-.10,.16),(-.10+.09*i,.10,.16)],.018,'bone') for i in range(3)]
    if n==5: k.ball((.14,.12,.10),(0,0,.1),'wall'); k.ball((.05,.05,.05),(.04,.02,.2),'eye')
def splat_sheet():
    """A row for each of KINDS: four in blood, then the same four in the bloater's milk."""
    return np.concatenate([splat_row(kind) for kind in KINDS],0)
def splat_row(kind):
    out=np.zeros((CELL,CELL*8,4),np.float32)
    for i in range(4):
        k=Kit(); splat(k,random.Random(40+i*7+KINDS.index(kind)*101),kind); shot=k.shoot(CELL,CELL,view='top',light=(-.8,.9,.8))
        for row,ramp in enumerate((BLOOD,MILK)):
            r=ramps(); r['skin']=[hx(c) for c in ramp]; x=(row*4+i)*CELL; out[:,x:x+CELL]=pix(shot,r,outline=None,lines=False,gain=.86)
    return out
CREATURES=['swarmer','spitter','drifter','bloater','lasso','howler','brute','nest','seeder']
def piece_sheet():
    """A row for each creature (GibView.ROWS), six pieces each."""
    a=np.concatenate([piece_row(name) for name in CREATURES],0); h,w=a.shape[:2]
    return np.pad(a,((0,-h%32),(0,-w%32),(0,0)))  # sheets sit on the 32px grid
def piece_row(name):
    import creatures as C
    out=np.zeros((24,24*6,4),np.float32); r=C.ramps_of(name,0); r['wall']=[hx(c) for c in (MILK if name=='bloater' else BLOOD)]
    for i in range(6): k=Kit(); piece(k,i,random.Random(5+i)); out[:,i*24:i*24+24]=pix(k.shoot(24,24,view='top',light=(0,0,1),size=1.3 if name in('brute','nest') else 1.0),r,outline='1c0305')
    return out
