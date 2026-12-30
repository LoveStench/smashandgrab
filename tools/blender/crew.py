"""The crew and the mess hall they sit in. One model a person: small at a table in the room, close up when you talk.
Jobs: mess, mess_empty (none of the five is there: the game puts each one in from `mess`), portraits (a frame each, in the order of CREW)."""
from frontend import *
import space, bmesh
CREW=('gideon','umbra','lee','mabel','doctor'); PW,PH=224,256
# People need colours the ship does not: these take the names of ramps nothing in here uses.
PEOPLE=dict(pus=['07070a','111116','1d1c25','302e3c','4a4759'],bone=['43362a','75634b','a8947a','d2c2a2','f0e6cc'],green=['1b2c20','2c4833','42664a','5f8a66'],paint=['6e2410','9c3c18','c65a22','e8874a'],mouldvein=['452619','6e4230','96604a','b98064','d6a284'],mould=['566052','84907c','aebaa2','cdd6c0','e4ead8'],
    meat=['5c3f48','94707a','c49c9c','e2c4bc','f4e2d8'],vein=['16181c','23262b','33383f','4a515a'],ship=['8c8a80','b4b0a4','d6d2c4','efece0'],ship2=['1c2a36','2c4152','43607a','6385a0','8fb0c6'],
    face=['6c3c2a','a06a4c','cc9670','e8b892','f8d6b4'],wood=['2e1c10','4c2f1a','6e4826','916438','b08450'],gut=['5a1a20','8a2c30','b8484a'],mag=['7a5410','b98a1c','e6bc3c','fff0a0'],purple=['1e0d28','37194a','55296c','7a4296','a066b8'],
    tier2=['241608','3c2614','58391e'],hair=['0c0e12','1a1d23','30353e','525a66'])
_ramps=space.ramps
def dressed():
    """The ramps with the crew's colours in them, for as long as a job here runs."""
    space.ramps=lambda b='industrial':{**_ramps(b),**{k:[hx(c) for c in v] for k,v in PEOPLE.items()}}
def U(k): return lambda s,l,r,bev=.05,rz=0: k.plate(s,l,r,rz=rz,bev=bev)
UP=(-math.pi/2,0,0)
def eyes(k,skin,iris,y=2.27,x=.145,z=.335,lid=.35,brow='hair',tilt=0.,bags=False,sides=(-1,1)):
    """White, iris, pupil, a glint, a lid over the top (lid 0 wide awake, 1 shut) and a brow."""
    for s in sides:
        k.ball((.082,.050,.045),(s*x,y,z),'sign'); k.ball((.036,.040,.03),(s*x+.008,y-.004,z+.036),iris); k.ball((.018,.022,.02),(s*x+.008,y-.004,z+.056),'char'); k.ball((.009,.009,.01),(s*x-.012,y+.014,z+.074),'sign')
        k.ball((.094,.05,.056),(s*x,y+.075-.07*lid,z+.022),skin); k.ball((.090,.026,.045),(s*x,y-.062,z+.004),skin)
        if bags: k.pipe([(s*(x-.07),y-.085,z+.035),(s*x,y-.108,z+.045),(s*(x+.075),y-.08,z+.015)],.010,'gut')
        if brow: k.pipe([(s*(x-.085),y+.105-tilt*.05,z+.055),(s*x,y+.135,z+.055),(s*(x+.095),y+.10+tilt*.05,z+.01)],.024,brow)
def skull(k,skin,w=.36,h=.46,jaw=.28,ears=True,nose=.07):
    k.head=len(k.obs); k.ball((w,h*.80,.38),(0,2.34,0),skin); k.ball((jaw,.27,.32),(0,2.03,.05),skin); k.ball((w*.93,.30,.34),(0,2.17,.02),skin)
    k.pipe([(0,2.30,.35),(0,2.17,.40)],.042,skin); k.ball((nose,nose*.8,.075),(0,2.145,.405),skin); [k.ball((nose*.55,.034,.04),(s*nose*.8,2.13,.385),skin) for s in(-1,1)]
    k.cyl(.17,.42,(0,1.72,-.02),skin,16,rot=UP)
    if ears: [k.ball((.055,.11,.08),(s*(w+.015),2.24,-.02),skin) for s in(-1,1)]
def arms(k,sleeve,hand,w=.80,cuff=None):
    """Upper arms down, elbows on the table, hands together in front."""
    for s in(-1,1):
        k.pipe([(s*.16,1.60,-.05),(s*(w-.14),1.36,-.02)],.19,sleeve); k.ball((.235,.235,.25),(s*w,1.25,0),sleeve); k.pipe([(s*w,1.25,0),(s*(w+.17),.62,.10)],.215,sleeve); k.ball((.205,.205,.205),(s*(w+.17),.60,.12),sleeve); k.pipe([(s*(w+.17),.58,.14),(s*.40,.44,.85)],.165,sleeve)
        if cuff: k.pipe([(s*.50,.46,.76),(s*.38,.44,.86)],.185,cuff)
        k.ball((.155,.12,.15),(s*.27,.43,.96),hand); [k.pipe([(s*(.24-i*.055),.47-i*.025,1.02),(s*(.10-i*.03),.44-i*.03,1.10)],.036,hand) for i in range(3)]
def torso(k,role,w=1.30,deep=.62): b=U(k); b((w,1.05,deep),(0,.98,0),role,.20); b((w*.80,.7,deep*.9),(0,.30,0),role,.12)
def gideon(k):
    """The bay boss: broad, bald, a headset, a cigar, and eyes that have seen what you do to his ships."""
    b=U(k); S='mouldvein'; torso(k,'vein',1.46,.70); k.cyl(.23,.42,(0,1.70,-.02),S,16,rot=UP); arms(k,'vein',S,.86,'vein')
    for s in(-1,1): # the vest, two bands of tape
        b((.50,1.36,.16),(s*.42,.80,.34),'yellow',.05,rz=s*.05); b((.51,.13,.05),(s*.42,.98,.44),'ship',.01); b((.51,.13,.05),(s*.42,.52,.44),'ship',.01); b((.15,.86,.05),(s*.56,1.10,.435),'ship',.01); k.ball((.30,.17,.33),(s*.74,1.50,.0),'yellow')
    b((.03,1.3,.05),(0,.8,.40),'steel',.01); b((.22,.14,.05),(-.40,1.24,.47),'ship',.01); b((.14,.03,.03),(-.40,1.26,.50),'char',.0); b((.10,.03,.03),(-.42,1.21,.50),'char',.0)
    skull(k,S,.375,.47,.315,nose=.088); eyes(k,S,'wood',lid=.62,brow='steel',tilt=.5,bags=True)
    k.ball((.335,.20,.30),(0,1.955,.10),'steel'); [k.ball((.10,.24,.20),(s*.27,2.07,.10),'steel') for s in(-1,1)]; [k.ball((.115,.042,.05),(s*.09,2.075,.385),'plate') for s in(-1,1)]; k.pipe([(-.10,2.015,.385),(.02,2.005,.405),(.12,2.02,.38)],.016,'char')
    k.pipe([(.08,2.012,.40),(.27,1.965,.60)],.036,'wood'); k.ball((.040,.040,.040),(.285,1.962,.62),'flame') # the cigar
    [k.pipe([(-.18,2.475+i*.05,.32-i*.03),(0,2.49+i*.05,.355-i*.035),(.18,2.475+i*.05,.32-i*.03)],.010,'wood') for i in range(2)]
    k.pipe([(.40*math.cos(a),2.27+.47*math.sin(a),-.03) for a in[i*math.pi/10 for i in range(11)]],.035,'gun') # headset
    for s in(-1,1): k.cyl(.125,.10,(s*.415,2.25,0),'gun',18,rot=ALONG); k.cyl(.085,.13,(s*.425,2.25,0),'red',18,rot=ALONG)
    k.pipe([(-.44,2.20,.04),(-.40,2.00,.26),(-.25,1.95,.42)],.018,'gun'); k.ball((.05,.035,.04),(-.22,1.945,.44),'char'); k.pipe([(.30,2.52,.17),(.35,2.42,.14)],.012,'gut') # a scar
def umbra(k):
    """She keeps the altar: a black robe, a cow's skull for a mask, and under it a mouth that never stops smiling."""
    S='meat'; R='pus'; b=U(k); torso(k,R,1.40,.66); arms(k,R,S,.84,R)
    k.ball((.94,.46,.50),(0,1.40,-.10),R); [k.pipe([(s*(.14+i*.17),1.55-i*.04,.36-i*.04),(s*(.20+i*.22),.95,.46-i*.05),(s*(.18+i*.24),.1,.42-i*.05)],.07,R) for i in range(3) for s in(-1,1)]
    k.ball((.56,.66,.50),(0,2.26,-.26),R); k.ball((.38,.52,.12),(0,2.18,.12),'char')
    k.pipe([(.46*math.cos(a),2.20+.60*math.sin(a),.12+.10*math.sin(a)) for a in[-1.15+i*(math.pi+2.3)/18 for i in range(19)]],.11,R)
    k.ball((.215,.23,.26),(0,1.93,.16),S); k.ball((.10,.07,.08),(0,1.79,.33),S) # all you see of her
    k.pipe([(-.120,1.925,.375),(-.06,1.893,.41),(0,1.885,.42),(.06,1.893,.41),(.120,1.925,.375)],.030,'gut'); k.pipe([(-.095,1.915,.405),(0,1.888,.445),(.095,1.915,.405)],.008,'char'); [k.pipe([(s*.150,1.965,.34),(s*.168,1.92,.33),(s*.15,1.87,.33)],.008,'gut') for s in(-1,1)]
    k.ball((.335,.24,.22),(0,2.56,.24),'bone'); k.ball((.29,.24,.22),(0,2.40,.29),'bone'); b((.30,.46,.24),(0,2.22,.42),'bone',.10); b((.235,.16,.22),(0,2.045,.47),'bone',.06) # brow, face, snout
    for s in(-1,1):
        k.ball((.105,.10,.10),(s*.215,2.425,.425),'char'); k.pipe([(s*.31,2.44,.40),(s*.27,2.535,.46),(s*.15,2.53,.52),(s*.105,2.42,.52)],.035,'bone'); k.pipe([(s*.31,2.42,.40),(s*.24,2.315,.47),(s*.14,2.34,.52)],.028,'bone') # sockets, their rims
        k.pipe([(s*.032,2.215,.555),(s*.062,2.12,.575),(s*.045,2.07,.57)],.026,'char') # the nose holes
        k.pipe([(s*.28,2.60,.22),(s*.52,2.66,.20),(s*.72,2.78,.20),(s*.80,2.98,.22)],.078,'steel'); k.pipe([(s*.80,2.96,.22),(s*.79,3.06,.24),(s*.73,3.16,.27)],.045,'gun'); k.cyl(.10,.09,(s*.34,2.61,.215),'bone',14,rot=ALONG); k.ball((.12,.05,.06),(s*.40,2.46,.18),'bone')
        k.pipe([(s*.11,1.985,.555),(s*.11,1.955,.545)],.016,'sign'); k.pipe([(s*.04,1.985,.575),(s*.04,1.950,.565)],.016,'sign')
    k.pipe([(.02,2.74,.34),(-.03,2.62,.45),(.03,2.53,.50),(.0,2.46,.52)],.009,'char') # cracked, once
    [k.ball((.045,)*3,(.42*math.sin(a),1.54-.40*math.cos(a)+.10,.47),'bone') for a in[-1.2+i*.3 for i in range(9)]] # beads and the hand of the altar
    b((.15,.17,.06),(0,1.06,.50),'mag',.04); [b((.030,.15,.05),(-.055+i*.037,1.20-abs(i-1.4)*.015,.50),'mag',.012) for i in range(4)]; b((.10,.035,.05),(.10,1.08,.50),'mag',.01,rz=.6); k.ball((.035,.035,.03),(0,1.06,.545),'red')
def lee(k):
    """The old engineer: goggles up, white beard, a suit patched more often than the ship."""
    S='face'; b=U(k); torso(k,'ship2',1.34,.66); arms(k,'ship2','tier2',.82,'steel')
    k.cyl(.36,.17,(0,1.55,.02),'steel',24,rot=UP); k.cyl(.40,.06,(0,1.48,.02),'gun',24,rot=UP); [k.ball((.03,)*3,(.37*math.sin(a),1.555,.02+.37*math.cos(a)),'gun') for a in(-1.1,-.55,0,.55,1.1)]
    b((.62,.42,.14),(0,.88,.34),'gun',.05); [k.cyl(.075,.06,(x,.93,.42),'plate',16,rot=(0,0,.01)) for x in(-.18,.02)]; b((.14,.10,.05),(.20,.93,.42),'lampR',.01); k.pipe([(-.25,.70,.40),(-.55,.50,.42),(-.62,1.0,.36),(-.40,1.50,.26)],.045,'gun')
    b((.26,.20,.04),(.52,1.22,.32),'wood',.01,rz=.2); [b((.02,.06,.02),(.42+i*.065,1.33+i*.012,.345),'sign',.0,rz=.2) for i in range(4)]; b((.22,.24,.04),(-.50,.62,.33),'red',.01,rz=-.15)
    skull(k,S,.36,.46,.28,nose=.098); eyes(k,S,'visor',lid=.42,brow='ship',tilt=-.6,bags=True)
    for s in(-1,1): k.ball((.13,.28,.22),(s*.265,2.02,.08),'ship'); k.pipe([(s*.02,2.075,.42),(s*.13,2.045,.42),(s*.25,1.98,.34)],.052,'ship') # beard and moustache
    k.ball((.30,.25,.27),(0,1.86,.13),'ship'); k.ball((.20,.20,.20),(0,1.70,.20),'ship'); [k.pipe([(x,1.95,.38-abs(x)*.3),(x*.8,1.72,.40-abs(x)*.3),(x*.4,1.56,.33)],.045,'ship') for x in(-.19,-.07,.07,.19)]; k.pipe([(-.075,2.005,.425),(.02,1.995,.43),(.085,2.015,.42)],.016,'gut')
    k.ball((.405,.36,.42),(0,2.50,-.05),'tier2'); [k.ball((.09,.20,.16),(s*.375,2.24,-.05),'tier2') for s in(-1,1)]; k.pipe([(0,2.86,.0),(0,2.78,.25),(0,2.60,.375)],.016,'wood'); k.pipe([(.40*math.sin(a),2.44,-.02+.42*math.cos(a)) for a in[-1.6+i*.32 for i in range(11)]],.032,'wood')
    k.pipe([(.41*math.sin(a),2.555,-.02+.41*math.cos(a)) for a in[-1.6+i*.32 for i in range(11)]],.040,'gun')
    for s in(-1,1): k.cyl(.155,.13,(s*.175,2.57,.38),'trim',22,rot=(-.25,0,.01)); k.cyl(.118,.15,(s*.175,2.572,.385),'visor',22,rot=(-.25,0,.01)); k.pipe([(s*.175-.06,2.60,.475),(s*.175+.0,2.63,.47)],.014,'sign')
    k.pipe([(-.03,2.57,.43),(.03,2.57,.43)],.025,'gun')
def mabel(k):
    """The gunsmith: a loupe over one eye, brass at the collar, and nothing you say will impress her."""
    S='face'; b=U(k); torso(k,'green',1.16,.56); arms(k,'green',S,.71,None)
    [k.ball((.20,.09,.20),(s*.86,.62,.12),'green') for s in(-1,1)]; b((.80,.95,.10),(0,.72,.30),'wood',.05); [k.pipe([(s*.32,1.16,.33),(s*.36,1.42,.24),(s*.28,1.60,.0)],.052,'wood') for s in(-1,1)]; [k.ball((.045,)*3,(s*.32,1.14,.37),'mag') for s in(-1,1)]
    b((.34,.24,.05),(-.16,.74,.37),'tier2',.02); [k.cyl(.028,.30,(-.27+i*.09,.86,.40),r,10,rot=UP) for i,r in enumerate(('steel','mag','red'))]
    k.pipe([(.27*math.sin(a),1.56-.05*math.cos(a),.05+.25*math.cos(a)) for a in[-2+i*.4 for i in range(11)]],.055,'mag'); k.ball((.05,.05,.04),(0,1.50,.34),'red')
    k.ball((.42,.42,.36),(0,2.36,-.14),'paint'); skull(k,S,.335,.45,.245,nose=.060); eyes(k,S,'green',lid=.50,brow='paint',tilt=.55,sides=(-1,))
    [k.ball((.014,.012,.01),(x,y,z),'gut') for x,y,z in((-.20,2.15,.335),(-.15,2.12,.365),(-.11,2.16,.375),(-.23,2.11,.30),(.20,2.14,.335),(.14,2.12,.365),(.22,2.09,.31))]
    k.pipe([(-.095,2.005,.375),(-.01,2.018,.395),(.10,1.995,.37)],.022,'gut'); k.pipe([(-.06,1.965,.375),(.05,1.962,.375)],.012,S)
    k.pipe([(-.10,2.0,.38),(-.30,1.955,.50)],.010,'wood') # a match
    k.cyl(.135,.12,(.15,2.27,.37),'mag',20,rot=(0,0,.01)); k.cyl(.105,.20,(.15,2.27,.42),'gun',20,r2=.09,rot=(0,0,.01)); k.cyl(.075,.02,(.15,2.27,.53),'visor',18,rot=(0,0,.01)); k.ball((.018,.018,.01),(.125,2.30,.545),'sign'); k.pipe([(.27,2.30,.34),(.38,2.36,.10),(.36,2.38,-.1)],.020,'wood')
    k.pipe([(-.17,2.42,.33),(.02,2.52,.33),(.22,2.50,.27),(.35,2.32,.12)],.075,'paint'); k.pipe([(-.10,2.44,.35),(-.27,2.40,.26),(-.355,2.18,.12),(-.34,1.98,.10)],.060,'paint'); k.pipe([(.33,2.36,.10),(.37,2.12,.08),(.33,1.94,.10)],.048,'paint')
    k.ball((.365,.28,.37),(0,2.58,-.04),'paint'); k.pipe([(.36*math.sin(a),2.545+.02*math.cos(a),-.03+.375*math.cos(a)) for a in[-1.7+i*.34 for i in range(11)]],.075,'red'); [k.ball((.020,.020,.014),(.425*math.sin(a),2.555,-.03+.44*math.cos(a)),'sign') for a in(-.9,-.55,-.2,.15,.5,.85)]
    k.ball((.25,.20,.22),(.10,2.86,-.10),'paint'); k.ball((.16,.15,.16),(.28,2.93,-.08),'paint'); k.ball((.13,.13,.14),(-.08,2.93,-.05),'paint'); k.pipe([(-.10,2.74,.10),(.10,2.76,.13),(.26,2.75,.06)],.035,'red'); k.pipe([(.02,2.95,.12),(.34,2.78,.14)],.018,'steel') # a bun with a file through it
def doctor(k):
    """The bioengineer: thin, pale, round lenses, one stain, and far too pleased to see you."""
    S='mould'; b=U(k); torso(k,'ship',1.10,.54); arms(k,'ship','liquid',.70,'liquid')
    b((.20,.60,.06),(0,1.24,.29),'vein',.02); b((.11,.62,.05),(0,1.10,.335),'gut',.02); b((.15,.11,.06),(0,1.44,.34),'gut',.03)
    for s in(-1,1): b((.20,.72,.07),(s*.21,1.16,.31),'ship',.03,rz=s*.20); b((.16,.18,.07),(s*.32,1.36,.33),'ship',.02,rz=-s*.5)
    b((.24,.24,.04),(.36,.78,.30),'ship',.02); [k.cyl(.022,.26,(.30+i*.07,.90,.34),r,10,rot=UP) for i,r in enumerate(('steel','visor'))]; k.ball((.085,.065,.02),(-.36,.74,.275),'gut'); k.ball((.03,.045,.02),(-.30,.62,.275),'gut') # the stain
    skull(k,S,.315,.49,.215,nose=.055); [k.ball((.09,.05,.05),(s*.20,2.13,.27),S) for s in(-1,1)]
    k.ball((.335,.29,.36),(0,2.56,-.07),'hair'); k.pipe([(-.22,2.55,.24),(-.05,2.64,.29),(.18,2.62,.25),(.31,2.46,.05)],.070,'hair'); k.pipe([(-.23,2.58,.22),(-.02,2.70,.24),(.22,2.66,.16)],.020,'steel'); [k.ball((.045,.12,.10),(s*.315,2.34,.02),'hair') for s in(-1,1)]
    for s in(-1,1): k.cyl(.135,.05,(s*.150,2.26,.385),'mag',26,rot=(0,0,.01)); k.cyl(.108,.07,(s*.150,2.26,.39),'visor',26,rot=(0,0,.01)); k.ball((.022,.022,.01),(s*.150,2.255,.43),'char'); k.pipe([(s*.150-.055,2.28,.432),(s*.150-.01,2.325,.432)],.013,'sign'); k.pipe([(s*.28,2.27,.36),(s*.33,2.27,.05)],.014,'mag'); k.pipe([(s*.06,2.42,.34),(s*.15,2.465,.33),(s*.25,2.42,.28)],.018,'hair')
    k.pipe([(-.04,2.27,.41),(.04,2.27,.41)],.014,'mag')
    k.pipe([(-.165,2.055,.325),(-.08,1.985,.36),(0,1.970,.37),(.08,1.985,.36),(.165,2.055,.325)],.036,'char'); [b((.026,.036,.03),(-.105+i*.035,2.012-.034*math.cos((i-3)*.42)+.012,.395-abs(i-3)*.008),'sign',.004) for i in range(7)] # all those teeth
    [k.pipe([(s*.17,2.10,.32),(s*.205,2.055,.29),(s*.19,1.99,.27)],.009,'gut') for s in(-1,1)]
def person_of(k,who):
    """Builds one, the head a little too big for the body, so a face still reads at a table."""
    k.head=None; globals()[who](k)
    if k.head: moved(k,k.head,Matrix.Translation((0,1.62,0))@Matrix.Scale(1.17,4)@Matrix.Translation((0,-1.72,0)))
def portrait(who):
    """Head and shoulders. The background stays clear: the game puts them on what it likes."""
    k=Ship(); k.use('industrial'); person_of(k,who); k.turn((0,{'gideon':.16,'umbra':0,'lee':.20,'mabel':-.22,'doctor':-.10}[who],0),(.04,0,0))
    u=who=='umbra'
    if u: lamp(k,0,1.0,3.0,70,.3)
    a=shot(k,PW+2,PH+2,3.45,amb=.08 if u else .12,sun=1.5 if u else 2.6,ss=5,light=(-.5,.1,.9) if u else (-.6,.6,.8),outline='0c0c0e',centre=(0,2.06 if u else 1.97),clean=True)
    return a[1:-1,1:-1] # the outline wraps round the edge of a picture
def portraits(): dressed(); return np.concatenate([portrait(w) for w in CREW],1)
# ---------------------------------------------------------------- the room
# x right, y up from the floor, z towards us; the camera looks down on it. A person sits with the floor SIT under their own zero.
SIT,FAR,TILT,LENS=1.75,50.,.53,1150
TOP=2.0 # how high a table is
class Crowd(Ship):
    """The same shapes, made without bpy.ops: that gets slower with every object, and a full room has thousands. Materials are shared."""
    def __init__(s): super().__init__(); s.base={}
    def mesh(s,key,make):
        if key not in s.base: b=bmesh.new(); make(b); m=bpy.data.meshes.new('b'); b.to_mesh(m); b.free(); s.base[key]=m
        return s.base[key].copy()
    def drop(s,m,loc,rot,scale,role,part): o=bpy.data.objects.new('o',m); o.matrix_world=Matrix.LocRotScale(Vector(loc),Euler(rot),Vector(scale)); s.sc.collection.objects.link(o); s.reg(o,role,part); return o
    def box(s,size,loc,role,rz=0,ry=0,part=None): return s.drop(s.mesh('box',lambda b:bmesh.ops.create_cube(b,size=1)),loc,(0,ry,rz),size,role,part)
    def plate(s,size,loc,role,rz=0,bev=.05,ry=0):
        m=s.mesh('box',lambda b:bmesh.ops.create_cube(b,size=1)); m.transform(Matrix.Diagonal((*size,1))); o=s.drop(m,loc,(0,ry,rz),(1,1,1),role,None)
        if bev: d=o.modifiers.new('b','BEVEL'); d.width=bev; d.segments=1; d.limit_method='NONE'
        return o
    def cyl(s,r,h,loc,role,v=24,r2=None,rot=(0,0,0),part=None):
        r2=r if r2 is None else r2; l=Vector(loc)+(Vector((0,0,h/2)) if rot==(0,0,0) else Vector()); rr=(rot[0],rot[1],math.pi/v) if rot==(0,0,0) else rot
        return s.drop(s.mesh((r,h,v,r2),lambda b:bmesh.ops.create_cone(b,cap_ends=True,segments=v,radius1=r,radius2=r2,depth=h)),l,rr,(1,1,1),role,part)
    def ball(s,size,loc,role,rz=0,part=None):
        def make(b):
            bmesh.ops.create_uvsphere(b,u_segments=20,v_segments=12,radius=1)
            for f in b.faces: f.smooth=True
        return s.drop(s.mesh('ball',make),loc,(0,0,rz),size,role,part)
    def _mats(s,f):
        c={}
        for o,role,part in s.obs:
            key=(role,part) if f==s.idmat else role
            if key not in c: c[key]=f(role,part)
            o.data.materials.clear(); o.data.materials.append(c[key])
def look(k):
    """The room as the camera sees it: tilted, pushed back. Returns the matrix."""
    M=Matrix.Translation((0,-3.75,-FAR))@Euler((TILT,0,0)).to_matrix().to_4x4(); moved(k,0,M)
    for o in k.sc.objects:
        if o.type=='LIGHT' and o.data.type=='POINT': o.matrix_world=M@o.matrix_world
    return M
def limbs(k,role,boot,stand=False):
    for s in(-1,1):
        if stand: k.pipe([(s*.26,.1,0),(s*.30,-1.2,.05),(s*.30,-2.3,0)],.23,role); k.ball((.22,.18,.36),(s*.31,-2.42,.12),boot)
        else: k.pipe([(s*.28,-.10,.0),(s*.36,-.10,.95),(s*.36,-1.45,.90)],.23,role); k.ball((.22,.17,.36),(s*.37,-1.58,1.02),boot)
def place(k,build,x,z,yaw,head=0.,legs='vein',boot='char',stand=False,lean=.06):
    """Builds a person, turns the head on the neck, and sits them (or stands them) at x, z facing yaw (0 = towards us)."""
    n=len(k.obs); k.head=None; build(k); h=k.head
    if h: moved(k,h,Matrix.Translation((0,1.64,.05))@Euler((.05,head,0)).to_matrix().to_4x4()@Matrix.Scale(1.2,4)@Matrix.Translation((0,-1.72,0)))
    limbs(k,legs,boot,stand); put(k,n,x,SIT if not stand else 2.6,z,1.,ry=yaw); k.who.append((build.__name__,n,len(k.obs)))
SHIRTS=('gun','armB','wood','steel','suit','thing','ship2','skin2','red')
def seat(k,build,*a):
    """One of the five, unless the room is drawn without them."""
    if not k.empty: place(k,build,*a)
def stranger(seed,pose=None,hood=False):
    """Somebody else on the crew: plain colours and a plain face, so the five stand out."""
    def one(k):
        r=random.Random(seed); b=U(k); C='thing' if hood else r.choice(SHIRTS); S=r.choice(('face','mouldvein','skin','face')); w=r.uniform(.70,.84); torso(k,C,w*1.65,.6)
        if r.random()<.45 and not hood: b((w*1.2,.9,.1),(0,.85,.30),r.choice(('gun','wood','armB')),.05)
        P=pose or r.choice(('eat','rest','talk','drink','rest','eat'))
        for s in(-1,1):
            q=P if s==(1 if seed%2 else -1) else 'rest'; m='steel' if r.random()<.12 else C; k.pipe([(s*.16,1.58,-.05),(s*(w-.14),1.34,0)],.18,C); k.ball((.235,.235,.25),(s*w,1.25,0),C)
            el,ha={'rest':((s*(w+.14),.60,.12),(s*.32,.46,.92)),'eat':((s*(w+.16),.62,.35),(s*.22,1.25,.78)),'drink':((s*(w+.10),.95,.55),(s*.14,1.72,.62)),'talk':((s*(w+.25),.72,.35),(s*(w+.15),1.45,.80)),'tray':((s*(w+.1),.55,.1),(s*.45,.60,.85)),'down':((s*(w+.12),.55,0),(s*(w+.08),-.15,.15))}[q]
            k.pipe([(s*w,1.25,0),el],.20,m); k.ball((.2,)*3,el,m); k.pipe([el,ha],.155,m); k.ball((.15,.15,.15),ha,S if m==C else 'steel')
            if q=='eat': k.pipe([ha,(ha[0]*.5,1.62,.62)],.03,'plate')
            if q=='drink': k.cyl(.13,.28,(ha[0],1.66,.72),r.choice(('sign','plate','red')),12,rot=UP)
        if P=='tray': b((1.25,.06,.8),(0,.66,1.05),'red',.02); k.ball((.26,.14,.22),(-.2,.75,1.05),'sign'); k.cyl(.12,.3,(.32,.83,1.0),'plate',12,rot=UP)
        k.head=len(k.obs); k.cyl(.17,.42,(0,1.72,-.02),S,12,rot=UP)
        if hood: k.ball((.52,.60,.46),(0,2.26,-.12),'thing'); k.ball((.30,.38,.12),(0,2.22,.27),'char'); return
        k.ball((.35,.42,.37),(0,2.30,0),S); k.ball((.26,.25,.30),(0,2.05,.06),S); k.ball((.065,.06,.08),(0,2.15,.38),S); [k.ball((.055,.11,.08),(s*.36,2.22,-.02),S) for s in(-1,1)]; [k.ball((.05,.045,.03),(s*.14,2.27,.345),'char') for s in(-1,1)]
        H=r.choice(('hair','wood','steel','hair','tier2')); q=r.randrange(8)
        if q<3: k.ball((.385,.32,.40),(0,2.47,-.06),H); k.ball((.37,.36,.22),(0,2.25,-.22),H)
        elif q==3: k.ball((.40,.34,.41),(0,2.48,-.04),'steel'); b((.84,.07,.5),(0,2.42,.2),'steel',.02) # a hard hat
        elif q==4: k.ball((.39,.34,.40),(0,2.48,-.04),r.choice(('wood','suit','armB'))); k.pipe([(.40*math.sin(a),2.40,-.03+.40*math.cos(a)) for a in[i*.52 for i in range(13)]],.05,'gun') # a wool hat
        elif q==5: b((.10,.30,.70),(0,2.76,-.05),r.choice(('red','trim','visor')),.05) # shaved, with a crest
        elif q==6: k.ball((.38,.30,.40),(0,2.48,-.08),H); k.ball((.17,.17,.17),(0,2.62,-.42),H); k.ball((.13,.34,.13),(0,2.25,-.50),H)
        else: b((.36,.40,.32),(.20,2.35,.08),'steel',.07); k.ball((.06,.06,.06),(.16,2.27,.38),'lampR'); k.ball((.37,.26,.38),(-.03,2.50,-.08),H)
        if q in(3,4,5) or r.random()<.25: k.ball((.27,.20,.26),(0,1.98,.13),H)
    one.__name__='crowd'; return one
def stool(k,x,z): k.cyl(.52,.16,(x,1.22,z),'gun',18,rot=UP); k.cyl(.10,1.15,(x,.6,z),'steel',8,rot=UP); k.cyl(.36,.08,(x,.05,z),'gun',14,rot=UP)
def longtable(k,x,z,w,d=2.5):
    b=U(k); b((w,.16,d),(x,TOP-.08,z),'steel',.04); [b((.22,TOP-.1,d*.7),(x+s*(w/2-.7),TOP/2-.05,z),'gun',.03) for s in(-1,1)]
    for s in(-1,1): b((w-.3,.14,.95),(x,1.24,z+s*(d/2+.75)),'wood',.03); [b((.16,1.2,.7),(x+q*(w/2-.9),.6,z+s*(d/2+.75)),'gun',.02) for q in(-1,1)]
def roundtable(k,x,z,r=1.7): k.cyl(r,.16,(x,TOP-.08,z),'steel',36,rot=UP); k.cyl(r+.04,.06,(x,TOP-.10,z),'gun',36,rot=UP); k.cyl(.20,TOP-.1,(x,TOP/2,z),'gun',12,rot=UP); k.cyl(.95,.10,(x,.06,z),'gun',24,rot=UP)
def stand_up(k,x,z,r,h,role,y=TOP,r2=None): return k.cyl(r,h,(x,y+h/2,z),role,14,r2=r2,rot=UP)
def meal(k,x,z,r):
    """A tray, a bowl, a mug; not everybody was tidy."""
    b=U(k); q=r.random()
    if q<.75: b((1.05,.06,.72),(x,TOP+.03,z),r.choice(('red','red','armB','wood')),.02,); k.ball((.25,.13,.25),(x-.18,TOP+.10,z),'sign'); k.ball((.19,.07,.19),(x-.18,TOP+.20,z),r.choice(('trim','wood','red')))
    stand_up(k,x+(.30 if q<.75 else 0),z-.1,.12,.30,r.choice(('sign','plate','visor','red')))
    if q>.6: stand_up(k,x+.62,z+.15,.09,.40,r.choice(('red','mag'))); stand_up(k,x+.62,z+.15,.04,.12,'sign',TOP+.4)
def shell(k,rnd):
    """Floor, walls, the soup counter, the board, and everything that has been hung, stacked or dropped."""
    b=U(k); Z=-14.; b((60,.3,44),(0,-.16,4),'suit',.0); b((90,40,.3),(0,6,Z-.5),'char',.0); [b((.3,30,60),(s*21.8,6,10),'char',.0) for s in(-1,1)]
    for i in range(19):
        for j in range(16):
            if (i+j)%2 and rnd.random()<.96: b((2.3,.06,2.1),(-21.6+i*2.4,.0,-12.8+j*2.2),'floor',.01)
    [b((1.1,.05,.30),(-20+i*1.7,.045,-10.2),'hazA',.0) for i in range(12)] # stand here for soup
    for i in range(16): b((2.9,6.2,.3),(-22.5+i*3,6.5,Z),'suit',.05); b((2.9,3.1,.36),(-22.5+i*3,1.6,Z),'gun',.05); [k.ball((.07,.07,.06),(-23.7+i*3+q*2.4,y,Z+.2),'steel') for q in(0,1) for y in(3.8,9.2)]
    b((47,.22,.5),(0,3.3,Z+.15),'yellow',.02); [b((.7,.23,.05),(-23+i*1.5,3.3,Z+.42),'hazB',.0) for i in range(31)]
    for s in(-1,1):
        for i in range(9): b((.3,9.2,3.3),(s*21.3,4.6,Z+1.8+i*3.4),'suit',.05)
        b((.5,.22,31),(s*21.1,3.3,1),'yellow',.02)
    k.pipe([(-23,8.7,Z+.6),(23,8.7,Z+.6)],.20,'steel'); k.pipe([(-23,8.1,Z+.6),(-5,8.1,Z+.6),(-5,.2,Z+.6)],.13,'wall'); k.pipe([(23,8.2,Z+.55),(19.5,8.2,Z+.55),(19.5,6,Z+.55)],.10,'red')
    # the board: planks in steel, papers by the crew nobody reads
    b((11.4,5.1,.4),(-13.2,6.0,Z+.4),'steel',.06); [b((10.8,.90,.3),(-13.2,4.05+i*.95,Z+.56),'wood',.03) for i in range(5)]
    for i in range(9): X=-17.6+(i%5)*2.15+rnd.uniform(-.2,.2); Y=7.2-(i//5)*2.2+rnd.uniform(-.2,.2); a=rnd.uniform(-.1,.1); b((1.35,1.7,.05),(X,Y,Z+.78),'sign' if i%3 else 'armB',.0,rz=a); [b((rnd.uniform(.6,1.0),.09,.03),(X,Y+.35-q*.27,Z+.82),'gun',.0,rz=a) for q in range(4)]; k.ball((.12,.12,.09),(X,Y+.72,Z+.85),'red')
    
    # the counter
    b((15,.3,2.2),(8.6,2.75,-10.6),'plate',.05); b((14.6,2.6,1.7),(8.6,1.35,-10.6),'red',.06); b((14.6,.25,.1),(8.6,2.35,-9.70),'yellow',.0); [b((.5,.26,.05),(1.8+i*1.0,2.35,-9.63),'hazB',.0) for i in range(14)]; [b((2.5,1.35,.1),(2.8+i*2.9,1.2,-9.70),'red',.05) for i in range(5)]
    b((14,3.6,.3),(8.6,6.0,Z+.4),'gun',.05)
    for y in(4.7,6.4):
        b((14,.12,1.0),(8.6,y,Z+.9),'steel',.02)
        for i in range(30):
            if 9.3<2+i*.46<12.7 and y>5: continue
            h=rnd.uniform(.5,1.1); stand_up(k,2+i*.46,Z+.9+rnd.uniform(-.1,.15),rnd.uniform(.12,.2),h,rnd.choice(('red','mag','steel','wood','visor','sign','trim','armB')),y+.06)
    b((3.4,1.9,.2),(11,7.7,Z+1.2),'char',.05); words(k,'SOUP',.62,(11,8.05,Z+1.34),'sign',.02); words(k,'AGAIN',.40,(11,7.25,Z+1.34),'red',.02)
    for x in(6.4,9.0): stand_up(k,x,-10.8,.85,1.2,'steel',2.9); stand_up(k,x,-10.8,.74,.05,'trim',4.08); k.pipe([(x+.2,4.1,-10.8),(x+.75,5.0,-10.7)],.07,'plate')
    [stand_up(k,12.4+(i%3)*.5,-10.7+(i//3)*.45,.2,.5+.15*(i%2),'sign',2.9) for i in range(6)]; b((1.3,.9,1.0),(14.6,3.35,-10.7),'gun',.05); b((.9,.35,.05),(14.6,3.5,-10.18),'screen',.0); [b((1.0,.07,.7),(3.2,2.96+i*.09,-10.6),'red',.01) for i in range(6)]
    for i in range(3): X=17.6+i*.05; b((1.6,1.5,1.6),(18.2+(i%2)*.2,.75+i*1.5,-12.0),('wood','armB','wood')[i],.05); b((1.62,.18,1.62),(18.2+(i%2)*.2,.75+i*1.5,-12.0),'gun',.01)
    # flags made of old hazard tape, a string of bulbs
    P=[(-22+i*1.0,9.9-.9*math.sin((i%11)/11*math.pi),Z+1.6) for i in range(45)]; k.pipe(P,.035,'char'); [k.ball((.13,.16,.13),(x,y-.2,z),'flame' if i%2 else 'core') for i,(x,y,z) in enumerate(P)]
    for x,y,w,h,r in((-3.0,6.6,1.9,2.5,'red'),(-.4,6.2,1.7,2.2,'ship2')): b((w,h,.06),(x,y,Z+.25),r,.0,rz=.03); b((w*.7,.2,.05),(x,y-.7,Z+.3),'sign',.0,rz=.03); k.ball((.42,.42,.05),(x,y+.35,Z+.3),'yellow')
    # a drinks machine by the left wall, crates, a mop, a trolley that got away
    b((1.7,4.6,2.6),(-20.0,2.3,-9.2),'red',.10); b((.1,2.3,1.9),(-19.12,3.0,-9.2),'visor',.02); [b((.12,.1,1.9),(-19.08,2.2+i*.7,-9.2),'steel',.0) for i in range(3)]; [k.cyl(.17,.42,(-19.05,2.50+.7*(i%3),-9.8+.42*(i//3)),('yellow','sign','red')[(i//3+i)%3],10,rot=UP) for i in range(12)]; b((.12,.5,1.6),(-19.12,1.0,-9.2),'char',.0)
    for x,z,s,r in((19.4,2.4,1.7,'wood'),(19.2,4.3,1.4,'armB'),(-19.7,.6,1.6,'wood')): b((s,s,s),(x,s/2,z),r,.05); b((s+.03,.16,s+.03),(x,s/2,z),'gun',.01)
    b((1.2,1.0,1.2),(19.4,2.2,2.4),'steel',.05); k.pipe([(-4.2,.4,-12.6),(-3.6,5.2,-13.4)],.06,'wood'); stand_up(k,-4.2,-12.2,.5,.9,'yellow',0); k.ball((.45,.25,.45),(-4.2,.95,-12.2),'steel')
def set_table(k,rnd):
    """Who sits where. The five are spread out; each has something that is theirs on the table."""
    b=U(k); E=lambda seed,x,z,yaw,head=0.,**q: place(k,stranger(seed,**q),x,z,yaw,head,random.Random(seed).choice(('vein','gun','wood','suit')))
    # Lee, telling the same story again, at the long table under the board
    X,Zt=-11.4,-4.6; longtable(k,X,Zt,10.4); seat(k,lee,X-.6,Zt-2.15,.12,.42,'ship2')
    for i,(dx,s,h) in enumerate(((-3.4,-1,.7),(2.0,-1,-.75),(4.1,-1,-.6),(-2.6,1,-.5),(.6,1,.25),(3.0,1,.6))): E(20+i,X+dx,Zt+s*2.15,0. if s<0 else math.pi,h,pose=('eat','talk','drink','rest','eat','rest')[i])
    [meal(k,X+dx,Zt+s*.70,rnd) for dx,s in((-3.4,-1),(-1.2,-1),(2.0,-1),(4.1,-1),(-2.6,1),(.6,1),(3.0,1))]; k.cyl(.40,.22,(X+.3,TOP+.2,Zt-.55),'plate',10,rot=(.4,0,0)); k.cyl(.16,.24,(X+.3,TOP+.2,Zt-.54),'void',10,rot=(.4,0,0))
    # Gideon, cards with two of his own
    X,Zt=2.2,-3.6; roundtable(k,X,Zt,1.9)
    for a,f in((0.,None),(2.0,31),(-2.05,34),(math.pi,None)):
        x,z=X-math.sin(a)*2.75,Zt-math.cos(a)*2.75; stool(k,x,z)
        if a==0: seat(k,gideon,x,z,.0,-.10)
        elif f: E(f,x,z,a,(-.3 if a>0 else .3),pose=('rest','drink')[f%2])
    for i in range(9): a=rnd.uniform(0,6.28); q=rnd.uniform(.2,1.2); k.plate((.26,.02,.36),(X+math.cos(a)*q,TOP+.03,Zt+math.sin(a)*q),'sign' if i%3 else 'red',bev=.0)
    stand_up(k,X+1.2,Zt-.7,.16,.75,'wood'); stand_up(k,X+1.2,Zt-.7,.07,.3,'wood',TOP+.75); [stand_up(k,X+dx,Zt+dz,.12,.24,'visor') for dx,dz in((.6,-1.1),(-1.4,.3),(1.4,.4))]; [stand_up(k,X-.7+i*.28,Zt-.9,.12,.06+.06*i,'mag') for i in range(3)]
    # Mother Umbra, in the corner nobody else wants, with two who listen
    X,Zt=14.6,-3.8; b((8.2,3.0,.6),(X+.4,1.5,Zt-3.3),'purple',.12); b((8.2,1.25,1.5),(X+.4,.62,Zt-2.4),'purple',.10); b((.6,3.0,4.2),(X+4.6,1.5,Zt-1.4),'purple',.12); roundtable(k,X,Zt,1.8)
    seat(k,umbra,X+.1,Zt-2.35,-.05,0,'purple')
    E(41,X-2.6,Zt-.6,1.25,hood=True,pose='rest'); stool(k,X-2.6,Zt-.6); E(43,X+2.7,Zt-.5,-1.3,hood=True,pose='rest')
    for x,z,h in((-1.2,-.4,.7),(-.9,.5,.4),(1.1,-.6,.9),(1.25,.3,.5),(0,.9,.35)): stand_up(k,X+x,Zt+z,.13,h,'ship'); k.ball((.09,.17,.09),(X+x,TOP+h+.16,Zt+z),'flame'); 
    if not k.empty: k.ball((.30,.24,.26),(X+.1,TOP+.22,Zt-.1),'red'); lamp(k,X,TOP+1.3,Zt+.6,45,.3)
    # Mabel, a gun in pieces where her dinner should be
    X,Zt=-13.6,5.2; roundtable(k,X,Zt,2.0); [stool(k,X+x,Zt+z) for x,z in((-1.0,-2.75),(2.8,-.6),(-2.4,1.7))]; seat(k,mabel,X-1.0,Zt-2.75,.30,.10,'vein','tier2'); E(52,X+2.8,Zt-.6,-1.35,-.1,pose='talk'); E(55,X-2.4,Zt+1.7,2.3,0.,pose='rest')
    n=len(k.obs); gun(k,'rifle',0); put(k,n,X-.9,TOP+.0,Zt+.1,2.3,rx=0.,ry=.35,pre=Euler((-math.pi/2,0,0)).to_matrix().to_4x4()@Matrix.Translation((0,0,-.36)))
    [stand_up(k,X+x,Zt+z,.06,.22,'mag') for x,z in((1.0,.6),(1.25,.45),(1.15,.85),(.8,.95))]; b((.7,.35,.45),(X+1.0,TOP+.18,Zt-.8),'red',.04); k.cyl(.10,1.0,(X-.4,TOP+.12,Zt+1.2),'steel',12,rot=ALONG)
    # a loud table in the middle
    X,Zt=.4,5.4; longtable(k,X,Zt,11.2)
    for i,(dx,s,h) in enumerate(((-4.2,-1,.6),(-2.0,-1,-.6),(.6,-1,.5),(2.6,-1,-.5),(4.5,-1,-.8),(-3.6,1,.5),(-1.2,1,-.6),(1.6,1,.3),(3.8,1,-.2))): E(60+i,X+dx,Zt+s*2.15,0. if s<0 else math.pi,h,pose=('talk','drink','eat','rest','talk','eat','rest','drink','eat')[i])
    [meal(k,X+dx,Zt+s*.7,rnd) for dx,s in((-4.2,-1),(-2.0,-1),(.6,-1),(2.6,-1),(4.5,-1),(-3.6,1),(-1.2,1),(1.6,1),(3.8,1))]
    # the Doctor, whom nobody sits with
    X,Zt=13.6,5.8; roundtable(k,X,Zt,1.7); [stool(k,X+x,Zt+z) for x,z in((0,-2.55),(2.5,.6),(-2.4,1.0))]; seat(k,doctor,X,Zt-2.55,-.12,.0,'vein')
    stand_up(k,X+.85,Zt-.4,.34,.95,'visor'); stand_up(k,X+.85,Zt-.4,.38,.14,'steel',TOP+.95); k.ball((.2,.22,.2),(X+.85,TOP+.45,Zt-.10),'gut'); b((1.1,.06,.75),(X-.4,TOP+.03,Zt-.3),'steel',.02); k.ball((.24,.10,.2),(X-.55,TOP+.10,Zt-.3),'red'); [k.pipe([(X-.15+i*.16,TOP+.09,Zt-.55),(X-.15+i*.16,TOP+.09,Zt+.0)],.03,'plate') for i in range(2)]
    # on their feet: the cook, the queue, one at the board, one passing with a tray
    place(k,stranger(70,'talk'),8.0,-12.3,.0,.2,'gun',stand=True); place(k,stranger(73,'down'),3.4,-12.2,.1,-.3,'gun',stand=True)
    for s,x,z,y,q in((74,5.4,-8.0,2.9,'tray'),(77,8.4,-7.8,3.3,'tray'),(79,11.0,-7.9,2.7,'down'),(80,-15.4,-10.8,3.0,'down'),(83,-10.6,-11.0,3.5,'down'),(86,7.6,1.2,-1.0,'tray'),(87,-6.2,.9,1.2,'tray')): place(k,stranger(s,q),x,z,y,0.,random.Random(s).choice(('vein','gun','wood')),stand=True)
    for s,x,z,y,q in((102,3.6,11.2,-2.2,'tray'),(105,17.6,-.2,-1.9,'talk'),(108,15.9,.7,1.0,'down'),(111,-17.8,9.6,1.2,'drink'),(114,-16.6,11.0,-1.6,'talk')): place(k,stranger(s,q),x,z,y,0.,random.Random(s).choice(('vein','gun','wood')),stand=True)
    k.cyl(.75,.32,(-1.6,.2,11.4),'plate',22,rot=UP); k.ball((.16,.12,.16),(-1.6,.40,11.4),'lampR'); b((1.0,.05,.7),(-3.4,.06,10.6),'red',.02,rz=.0); k.ball((.5,.03,.35),(-3.0,.05,11.2),'trim') # the cleaner is on its way
    # backs of the front row
    for X,w,S in((-8.4,8.4,((-2.6,90),(-.2,91),(2.2,94))),(8.4,9.0,((-3.0,95),(-.6,96),(1.8,98)))): longtable(k,X,14.6,w); [E(s,X+dx,14.6-2.15,0.,(-.4,.5,.2)[i],pose=('drink','talk','eat')[i]) for i,(dx,s) in enumerate(S)]; [meal(k,X+dx,13.9,rnd) for dx,_ in S]
def mess(empty=0,quick=False):
    """The canteen when it is full. Also writes who is where: <job>_who.png, one flat colour a person, for picking and the outline."""
    dressed(); k=Crowd(); k.use('industrial'); k.empty=empty; k.who=[]; rnd=random.Random(14); shell(k,rnd); set_table(k,rnd)
    for x,y,z,e in((-13,7,-9,150),(-11,7.5,-2,190),(2.2,7.5,-2,190),(9,7,-8,170),(14.5,6.5,-1,60),(-13.6,7.5,8,190),(0,7.5,8.5,200),(13.6,7.5,8,190)): lamp(k,x,y,z,e*1.9,.5)
    M=look(k); L=M.to_3x3()@Vector((-.45,1.,.55)); who=k.who
    a=shot(k,960,540,persp=LENS,light=L,amb=.13,sun=.75,ss=2 if quick else 3,samples=8 if quick else 16,clean=True)
    lit={i:CREW.index(n)+1 for n,s,e in who if n in CREW for i in range(s,e)}; k.world.color=(0,)*3; k.sun.data.energy=0; mats=[]
    for v in range(6):
        m,t,out=k._nodes(); e=t.nodes.new('ShaderNodeEmission'); e.inputs['Color'].default_value=(v*40/255,)*3+(1,); t.links.new(e.outputs[0],out.inputs['Surface']); mats.append(m)
    for i,(o,_,_) in enumerate(k.obs): o.data.materials.clear(); o.data.materials.append(mats[lit.get(i,0)])
    k.sc.cycles.use_denoising=False; w=k._render('who',960,540,1); print('PARTS',len(k.obs)); return a,w
JOBS=dict(mess=lambda:mess(0),mess_empty=lambda:mess(1),portraits=portraits,**{'portrait_'+w:(lambda w=w:(dressed(),portrait(w))[1]) for w in CREW})
def build(job,out):
    try: a=JOBS[job]()
    finally: space.ramps=_ramps
    out=os.path.abspath(out); out=os.path.join(out,'..','ui') if os.path.isdir(os.path.join(out,'..','tiles')) else out
    if isinstance(a,tuple): a,w=a; save(w,os.path.normpath(os.path.join(out,job+'_who.png')))
    save(a,os.path.normpath(os.path.join(out,job+'.png'))); print('BUILT',job,a.shape[1],'x',a.shape[0])
