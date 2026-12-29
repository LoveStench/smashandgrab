"""The player, facing +x, gun on the line shots leave along. Sheet: standing, four of the run, two of the dash."""
from kit import *
def hero(k,t,run=True,dash=0):
    s=math.sin(t*math.tau) if run else 0; A,B='armA','armB'
    for sd in(-1,1):
        f=.30*s*sd-(.24 if dash else 0); k.pipe([(-.02,sd*.12,.35),(f*.7,sd*.14,.12)],.085,'suit'); k.plate((.25,.15,.15),(f+.05,sd*.14,.12),A,bev=.05)
    tw=.05*s
    k.ball((.19,.28,.20),(-.01,0,.48),A); k.plate((.17,.34,.24),(-.21,0,.54),'gun',bev=.05); k.plate((.08,.10,.05),(-.21,0,.68),'trim',bev=.015)
    for sd in(-1,1):
        k.cyl(.065,.12,(-.31,sd*.11,.52),'gun',12,rot=(0,math.pi/2,0))
        if dash: k.ball((.20*dash,.06,.06),(-.40-.14*dash,sd*.11,.5),'flame')
    gx,gy=.36,-.07
    k.plate((.42,.09,.12),(gx,gy,.46),'gun',bev=.02); k.cyl(.032,.16,(gx+.26,gy,.46),'gun',8,rot=(0,math.pi/2,0)); k.plate((.10,.05,.05),(gx,gy,.545),'trim',bev=.01)
    # rounded upper arms tucked in, forearms forward on the gun
    for sd,h in((-1,(.28,gy-.03)),(1,(.46,gy+.05))):
        sh=(.0-tw*sd,sd*.27); el=(.17,sd*.33); k.pipe([(*sh,.5),(*el,.48)],.075,'suit'); k.pipe([(*el,.49),(*h,.5)],.07,A); k.ball((.12,.095,.10),(*sh,.56),A); k.ball((.06,.06,.06),(*h,.53),B)
    k.ball((.20,.175,.19),(.04,0,.72),B); k.ball((.10,.145,.10),(.145,0,.76),'visor'); k.plate((.20,.05,.05),(-.05,0,.90),A,bev=.015)
def sheet():
    poses=[dict(t=0,run=False)]+[dict(t=i/4) for i in range(4)]+[dict(t=0,run=False,dash=d) for d in (.75,1.1)]; out=np.zeros((64,64*len(poses),4),np.float32)
    for i,p in enumerate(poses): k=Kit(); hero(k,**p); out[:,i*64:i*64+64]=pix(k.shoot(64,64,view='top',light=(0,0,1)),ramps())
    return out
