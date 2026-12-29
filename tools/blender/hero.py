"""The player, facing +x, gun on the line shots leave along. Sheet: a row per kind of gun in hand (GUNS; twin = one in each hand);
in each row standing, four frames of the run, two of the dash. The game reads the rows as PlayerSprite.HELD."""
from kit import *
ALONG=(0,math.pi/2,0)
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
    for sd in(-1,1): 
        k.cyl(.065,.12,(-.31,sd*.11,.52),'gun',12,rot=ALONG)
        if dash: k.ball((.20*dash,.06,.06),(-.40-.14*dash,sd*.11,.5),'flame')
    gy=-.07; gun(k,n,gy if n!='twin' else -.20)
    if n=='twin': gun(k,n,.20)
    H={'pistol':((.36,gy),(.12,.32)),'twin':((.36,-.20),(.36,.20)),'launcher':((.30,-.10),(.44,.06)),'heavy':((.12,gy-.16),(.34,gy+.18)),'smg':((.26,gy-.03),(.40,gy+.10)),'shotgun':((.24,gy-.04),(.54,gy+.08)),'rifle':((.24,gy-.04),(.50,gy+.06))}.get(n,((.28,gy-.03),(.46,gy+.05)))
    for sd,h in zip((-1,1),H):
        sh=(-tw*sd,sd*.27); el=(.17,sd*.33) if n not in('twin','pistol') or sd<0 else (.10,sd*.36); k.pipe([(*sh,.5),(*el,.48)],.075,'suit'); k.pipe([(*el,.49),(*h,.5)],.07,A); k.ball((.12,.095,.10),(*sh,.56),A); k.ball((.06,.06,.06),(*h,.53),B)
    k.ball((.20,.175,.19),(.04,0,.72),B); k.ball((.10,.145,.10),(.145,0,.76),'visor'); k.plate((.20,.05,.05),(-.05,0,.90),A,bev=.015)
def sheet():
    poses=[dict(t=0,run=False)]+[dict(t=i/4,run=True) for i in range(4)]+[dict(t=0,run=False,dash=d) for d in (.75,1.1)]; rows=[]
    for n in GUNS:
        c=[]
        for p in poses:
            k=Kit(); hero(k,n,**p); k.obs=[(o,'red' if r=='gut' else r,q) for o,r,q in k.obs]
            c.append(pix(k.shoot(64,64,view='top',light=(0,0,1)),ramps()))
        rows.append(np.concatenate(c,1))
    return np.concatenate(rows,0)
