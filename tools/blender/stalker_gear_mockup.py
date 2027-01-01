"""Mock-up icons of what the Scorpion's pieces could be crafted into (docs/plans/scorpion-gear.html). Not in the game.

    blender -b --factory-startup --python tools/blender/stalker_gear_mockup.py -- <folder>
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from items import *
def spike(k,x,y,z,dx,dy,l=.3,r=.075): k.pipe([(x,y,z),(x+dx*l*.6,y+dy*l*.6,z+.03),(x+dx*l,y+dy*l,z)],r,'bone'); k.ball((r*.7,)*3,(x+dx*l*1.1,y+dy*l*1.1,z),'bone')
def hood(k):
    k.ball((.60,.62,.60),(0,.08,0),'purple'); k.ball((.47,.25,.30),(0,.02,.44),'visor'); k.plate((.9,.26,.7),(0,-.50,.08),'gun',bev=.08)
    for s in(-1,1): k.pipe([(s*.30,-.30,.50),(s*.34,-.55,.52),(s*.14,-.72,.50)],.085,'bone'); k.pipe([(s*.55,.30,.1),(s*.72,.0,.15),(s*.50,-.35,.3)],.07,'gut'); spike(k,s*.38,.52,.1,s*.5,.9)
    for i in range(4): k.ball((.13-.012*i,.11,.11),(0,.34+.11*i,.46-.17*i),'bone')
def carapace(k):
    k.plate((.95,1.0,.5),(0,-.02,-.05),'gun',bev=.14)
    for i in range(4): k.ball((.60-.05*i,.19,.34),(0,.42-.27*i,.16),'purple'); k.pipe([(-.46+.04*i,.36-.27*i,.34),(0,.28-.27*i,.50),(.46-.04*i,.36-.27*i,.34)],.045,'bone')
    for s in(-1,1): k.ball((.34,.30,.34),(s*.66,.42,.05),'steel'); spike(k,s*.80,.55,.1,s*.8,.6); spike(k,s*.86,.36,.1,s,-.05,.24)
    k.ball((.15,.17,.12),(0,.12,.52),'visor')
def grips(k):
    for s in(-1,1):
        x=s*.42; k.ball((.27,.36,.24),(x,.34,0),'purple'); [k.ball((.28,.09,.25),(x,.56-.19*i,.05),'gut' if i%2 else 'purple') for i in range(3)]; k.ball((.24,.24,.22),(x,-.10,.04),'steel')
        for i in range(3): k.pipe([(x-.15+.15*i,-.24,.06),(x-.17+.17*i,-.48,.14),(x-.12+.12*i,-.70,.08)],.06,'bone')
        k.ball((.13,.13,.1),(x,.34,.24),'green'); k.ball((.06,.06,.05),(x-.03,.38,.33),'lampG')
def legs(k):
    for s in(-1,1):
        x=s*.36; k.ball((.24,.42,.26),(x,.20,0),'purple'); k.ball((.27,.10,.28),(x,.50,0),'bone'); k.ball((.26,.20,.44),(x,-.36,.14),'gun'); k.plate((.46,.10,.86),(x,-.54,.14),'char',bev=.03)
        for i in range(3): k.pipe([(x+s*.16,.30-.24*i,.1),(x+s*.40,.38-.26*i,.14),(x+s*.48,.06-.26*i,.1)],.05,'gut'); k.ball((.05,.07,.05),(x+s*.48,.02-.26*i,.1),'bone')
        [k.pipe([(x-.12+.12*i,-.42,.5),(x-.13+.13*i,-.52,.66)],.05,'bone') for i in range(3)]
def club_plate(k):
    k.ball((.56,.50,.40),(0,-.02,0),'steel'); k.plate((.5,.34,.2),(.12,.05,.34),'plate',bev=.05,rz=.4); k.pipe([(-.35,.25,.28),(-.05,-.05,.42),(.3,-.32,.28)],.05,'red')
    for a in(20,75,130,190,250,310): r=math.radians(a); spike(k,.46*math.cos(r),.42*math.sin(r)-.02,.05,math.cos(r),math.sin(r),.28,.085)
def venom(k):
    for x,y,r in((-.22,.05,.40),(.26,.16,.32),(.06,-.34,.30)): k.ball((r,r,r*.9),(x,y,0),'green'); k.ball((r*.34,r*.34,r*.25),(x-.06,y+.10,r*.8),'lampG')
    k.pipe([(.30,.42,0),(.40,.62,.05),(.60,.66,.05)],.10,'gut'); k.ball((.13,.10,.12),(.64,.66,.05),'purple'); k.pipe([(-.5,-.2,.2),(-.1,-.2,.42),(.35,-.15,.3)],.035,'purple')
def core(k):
    k.ball((.34,.40,.34),(0,.04,0),'visor'); k.ball((.13,.15,.1),(-.10,.18,.30),'glint'); k.cyl(.40,.13,(0,-.34,0),'steel',22,rot=U); k.cyl(.36,.12,(0,.44,0),'steel',22,rot=U)
    for s in(-1,1): k.pipe([(s*.30,.46,.1),(s*.56,.25,.15),(s*.48,-.15,.2),(s*.66,-.5,.1)],.055,'red'); k.pipe([(s*.15,-.38,.1),(s*.28,-.62,.1),(s*.10,-.80,.05)],.055,'gut')
    k.pipe([(0,.5,0),(.06,.70,0),(.24,.78,0)],.07,'gut')
MODELS2=dict(hood=hood,carapace=carapace,grips=grips,legs=legs,club_plate=club_plate,venom=venom,core=core)
if __name__=='__main__':
    out=sys.argv[sys.argv.index('--')+1]
    for n,f in MODELS2.items():
        k=Ship(); k.use('industrial'); f(k); k.turn((0,.30,0),(.24,0,0)); a,b,c,d=bounds(k); S=64
        save(shot(k,S,S,(S-2.2)/max(b-a,d-c)/32,amb=.13,ss=4,outline='0c0c0e',centre=((a+b)/2,(c+d)/2),samples=12,lines=True),os.path.join(out,n+'.png'),grid=False); print('BUILT',n)
    k=Ship(); k.use('industrial'); tail_blade(k); k.turn((0,.25,0),(.25,0,0),(0,0,.62)); a,b,c,d=bounds(k); S=64
    save(shot(k,S,S,(S-2.2)/max(b-a,d-c)/32,amb=.13,ss=4,outline='0c0c0e',centre=((a+b)/2,(c+d)/2),samples=12,lines=True),os.path.join(out,'blade.png'),grid=False)
