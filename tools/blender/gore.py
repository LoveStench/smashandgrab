"""Blood and pieces, for docs/plans/blender-gore-test.html (not in the game yet)."""
import random
from kit import *
BLOOD=['4a060d','6e0b14','84101a','99141f','b8323c']; MELT=['4a5a1a','7c8f2c','b0c044','dde878']
def splat(k,rng,kind):
    """Flattened balls that share one part, so they read as one wet pool."""
    b=lambda x,y,r:k.ball((r,r*rng.uniform(.75,1.2),r*.55),(x,y,0),'skin',part=1)
    if kind=='pool':
        for _ in range(11): a=rng.random()*6.283; d=rng.random()*.42; b(d*math.cos(a),d*math.sin(a),rng.uniform(.09,.22))
        for _ in range(9): a=rng.random()*6.283; d=rng.uniform(.5,.9); b(d*math.cos(a),d*math.sin(a),rng.uniform(.03,.08))
    if kind=='spray':
        for _ in range(7): b(-.95+rng.random()*.4,rng.uniform(-.18,.18),rng.uniform(.08,.17))
        for _ in range(26):   # drops and short tails, thinning out along the shot
            a=rng.gauss(0,.24); l=.25+1.85*rng.random()**1.3; r=rng.uniform(.035,.105)*(1.15-.35*l); x,y=-1.0+l*math.cos(a),l*math.sin(a)
            for i in range(rng.randint(1,5)): q=r*(1-.17*i); k.ball((q*1.3,q,q*.55),(x-i*r*1.2*math.cos(a),y-i*r*1.2*math.sin(a),0),'skin',part=1)
def piece(k,n,rng):
    if n==0: [k.ball((rng.uniform(.10,.15),)*3,(rng.uniform(-.10,.10),rng.uniform(-.08,.08),.1),'skin') for _ in range(4)]
    if n==1: k.pipe([(-.18,-.05,.1),(.0,.05,.1),(.17,.0,.1)],.05,'bone'); k.ball((.07,.07,.06),(-.18,-.05,.1),'bone'); k.ball((.08,.08,.05),(.15,.0,.1),'wall')
    if n==2: k.pipe([(-.20+.05*i,.08*math.sin(i*1.5),.1) for i in range(9)],.045,'skin2')
    if n==3: k.pipe([(-.2,-.08,.1),(.02,.06,.12),(.2,-.04,.1)],.055,'skin'); k.pipe([(.2,-.04,.1),(.27,-.02,.1)],.03,'bone')
    if n==4: k.ball((.18,.11,.10),(0,0,.1),'skin'); [k.pipe([(-.10+.09*i,-.10,.16),(-.10+.09*i,.10,.16)],.018,'bone') for i in range(3)]
    if n==5: k.ball((.14,.12,.10),(0,0,.1),'wall'); k.ball((.05,.05,.05),(.04,.02,.2),'eye')
def blood_sheet(ramp):
    """Four pools, then four sprays (64 px cells, sprays 64 wide by 64, pointing +x)."""
    out=np.zeros((64,64*8,4),np.float32); r=ramps(); r['skin']=[hx(c) for c in ramp]
    for i in range(8): k=Kit(); splat(k,random.Random(11+i),'pool' if i<4 else 'spray'); out[:,i*64:i*64+64]=pix(k.shoot(64,64,view='top',light=(-.8,.9,.8),size=.9 if i<4 else .8),r,outline=None,lines=False)
    return out
def piece_sheet(name):
    import creatures as C
    out=np.zeros((24,24*6,4),np.float32); r=C.ramps_of(name,0); r['wall']=[hx(c) for c in BLOOD]
    for i in range(6): k=Kit(); piece(k,i,random.Random(5+i)); out[:,i*24:i*24+24]=pix(k.shoot(24,24,view='top',light=(0,0,1),size=1.0 if name!='brute' else 1.3),r,outline='1c0305')
    return out
