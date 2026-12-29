"""Fixed things, seen from the south (mock-ups; not in the game yet)."""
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
