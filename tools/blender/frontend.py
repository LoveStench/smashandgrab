"""The front end: the title in the altar room, the mothership outside and cut open, its rooms, the player standing, shop goods.
Everything here is seen from the front: x right, y up, z towards us, 32 px a unit."""
from space import *
from hero import gun
FONT=os.path.join(REPO,'..','tools','fonts','bungee.ttf'); D=24.; F=D*32
def lamp(k,x,y,z,e,r=.3):
    """A warm or cold pool of light; only how bright it is counts, colours come from the ramps."""
    l=bpy.data.lights.new('p','POINT'); l.energy=e; l.shadow_soft_size=r; o=bpy.data.objects.new('p',l); o.location=(x,y,z); k.sc.collection.objects.link(o); return o
def words(k,s,h,loc,role,deep=.05,rot=(0,0,0)):
    c=bpy.data.curves.new('t','FONT'); c.body=s; c.font=bpy.data.fonts.load(os.path.abspath(FONT)); c.size=h*3.05; c.extrude=deep; c.align_x='CENTER'; c.align_y='CENTER'
    o=bpy.data.objects.new('t',c); o.location=loc; o.rotation_euler=rot; k.sc.collection.objects.link(o); k.reg(o,role,None); return o
class Px:
    """Places parts by screen pixel on the plane z=0 (the camera is D units in front of it)."""
    def __init__(s,k,cx=480,cy=270): s.k=k; s.cx=cx; s.cy=cy
    def at(s,x,y): return ((x-s.cx)/32,(s.cy-y)/32)
    def box(s,x,y,w,h,z,d,role,bev=.03,ry=0,rz=0):
        """Top left corner and size in px; its face is at z, d deep."""
        a,b=s.at(x+w/2,y+h/2); return s.k.plate((w/32,h/32,d),(a,b,z-d/2),role,bev=min(bev,w/80,h/80,d/3),rz=rz,ry=ry)
    def ball(s,x,y,r,z,role,sy=1,sz=1): a,b=s.at(x,y); return s.k.ball((r/32,r*sy/32,r*sz/32),(a,b,z),role)
    def rod(s,x,y,r,h,z,role,v=16): a,b=s.at(x,y+h/2); return s.k.cyl(r/32,h/32,(a,b,z),role,v,rot=(math.pi/2,0,0))
    def dial(s,x,y,r,d,z,role,v=20): a,b=s.at(x,y); return s.k.cyl(r/32,d,(a,b,z),role,v,rot=(0,0,.01))
    def pipe(s,p,r,role): return s.k.pipe([(*s.at(x,y),z) for x,y,z in p],r/32,role)
def moved(k,n,M):
    """Everything added after the first n parts, moved by M."""
    bpy.context.view_layer.update()
    for o,_,_ in k.obs[n:]: o.matrix_world=M@o.matrix_world
FRONT=Euler((-math.pi/2,0,0)).to_matrix().to_4x4() # things modelled standing on z, turned to face us
def put(k,n,x,y,z,s=1.,rz=0.,rx=0.,ry=0.,pre=None): moved(k,n,Matrix.Translation((x,y,z))@Euler((rx,ry,rz)).to_matrix().to_4x4()@Matrix.Scale(s,4)@(pre or Matrix()))
def hazard(p,x,y,w,h,z,d,step=12,lean=True):
    """Black and once-yellow blocks along a beam: the paint is long worn."""
    p.box(x,y,w,h,z,d,'hazB',.02); n=int(max(w,h)//step)
    for i in range(0,n,2):
        if w>h: p.box(x+i*step+2,y+1,step,h-2,z+.03,d*.5,'worn',.01,rz=-.0)
        else: p.box(x+1,y+i*step+2,w-2,step,z+.03,d*.5,'worn',.01)
def rivets(p,x0,x1,y,z,step=24,role='metal'):
    for x in range(int(x0),int(x1),step): p.box(x,y,4,4,z+.06,.08,role,.01)
# ---------------------------------------------------------------- light laid over a finished picture, in steps, so it stays pixels
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16
def grid(a): h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]; return x,y,BAYER[y%4,x%4]
def glow(a,x0,y0,r,col,most,sy=1.):
    """A pool of coloured light in five dithered steps."""
    x,y,d=grid(a); q=np.hypot(x-x0,(y-y0)/sy)/r; v=(np.where(q<1,np.floor((1-q)*5+d)/5,0)*most)[...,None]; c=np.array(hx(col))*255
    a[...,:3]=np.clip(a[...,:3]*(1+v*c/110)+c/255*v*.16,0,1)
def dim(a,f):
    """Darker by f(x, y), 0 to 1, in eight dithered steps; blue goes last."""
    x,y,d=grid(a); v=np.clip(np.floor(f(x,y)*8+d)/8,0,1); a[...,0]*=v; a[...,1]*=v; a[...,2]*=np.minimum(1,v*1.12)
def candle(p,x,foot,h,z=.4):
    p.rod(x,foot-h,6,h,z,'bone'); p.ball(x,foot-h-7,4,z,'flame',1.9); p.ball(x+3,foot-h+4,4,z+.15,'bone',2.)
def skull(p,x,y,s): p.ball(x,y,11*s,.5,'bone',.85); p.box(x-6*s,y+5*s,12*s,8*s,.6,.4,'bone',.02); [p.ball(x+q*4*s,y+1,2.6*s,.84,'void') for q in(-1,1)]
def blocks(p,rnd,top,rows):
    for r in range(rows):
        x=-60-(r%2)*50
        while x<1000: w=rnd.choice((78,96,120)); p.box(x,top+r*44,w-2,42,-1.2-rnd.random()*.12,.4,'mould',.05); x+=w
# ---------------------------------------------------------------- the machines on the deck
def m_shop(p,k,x,y,w,h):
    rnd=random.Random(2); p.box(x,y,w,h,0,2.0,'red',.09); p.box(x+6,y+6,w-12,18,.10,.2,'worn',.03); [p.box(x+16+i*14,y+10,7,10,.16,.1,'hazB',.01) for i in range(7)]
    gx,gy,gw,gh=x+10,y+32,86,176; p.box(gx-3,gy-3,gw+6,gh+6,.06,.1,'gun',.02); p.box(gx,gy,gw,gh,.10,.08,'void',.0); p.box(gx+3,gy+2,gw-6,3,.24,.1,'sign',.0)
    for r in range(4):
        sy=gy+42+r*44; p.box(gx,sy,gw,4,.46,.4,'steel',.01); [p.box(gx+8+i*28,sy,14,4,.50,.1,'worn',.0) for i in range(3)]
        for i in range(3):
            c=gx+15+i*28; q=(r*3+i)%6; z=.34
            if q==0: p.ball(c,sy-10,9,z,'armA'); p.box(c-6,sy-13,12,5,z+.26,.1,'visor',.0)
            elif q==1: p.box(c-7,sy-20,14,20,z,.3,'red',.03); p.box(c-7,sy-13,14,5,z+.03,.3,'sign',.0)
            elif q==2: p.rod(c,sy-18,5,18,z,'green'); p.rod(c,sy-22,3,4,z,'steel')
            elif q==3: p.dial(c,sy-10,9,.2,z,'steel'); p.dial(c,sy-10,4,.3,z,'yellow')
            elif q==4: p.ball(c,sy-8,9,z,'meat',.85); p.ball(c+3,sy-12,4,z+.2,'red')
            else: p.box(c-9,sy-14,18,14,z,.3,'wood',.02); p.box(c-9,sy-9,18,3,z+.02,.3,'yellow',.0)
    kx=x+w-31; p.box(kx,y+34,24,22,.10,.2,'gun'); p.box(kx+3,y+38,18,10,.14,.2,'screen',.0)
    for a in range(3):
        for b in range(4): p.box(kx+1+a*8,y+64+b*9,6,7,.14,.2,'plate',.01)
    p.box(kx+8,y+110,8,20,.10,.2,'void',.0); p.box(x+14,y+h-30,82,22,.06,.1,'gun'); p.box(x+17,y+h-27,76,16,.10,.1,'void',.0); p.box(x+6,y+h,20,6,-.2,.6,'gun'); p.box(x+w-26,y+h,20,6,-.2,.6,'gun')
def paper(p,x,y,w,h,rnd,z,tilt):
    p.box(x,y,w,h,z,.03,'sign',.0,rz=tilt)
    for i in range(int(h/7)-2): p.box(x+5,y+10+i*7,w-10-rnd.randint(0,12),2,z+.03,.03,'gun',.0,rz=tilt)
    p.ball(x+w/2,y+4,3.4,z+.08,'red')
def diner(p,x,y,shirt,hair,z=-.7):
    """Somebody at the table, seen from behind."""
    p.box(x-14,y+13,28,38,z,.5,shirt,.12); [p.ball(x+q*13,y+19,6.5,z-.1,shirt,1.1) for q in(-1,1)]; [p.pipe([(x+q*15,y+20,z-.1),(x+q*19,y+36,z-.2),(x+q*12,y+42,z-.5)],4.5,shirt) for q in(-1,1)]
    p.box(x-3.5,y+8,7,7,z,.2,'skin',.02); p.ball(x,y+1,8.5,z,'skin',1.1); p.ball(x,y-2,9.2,z+.06,hair,.9); [p.ball(x+q*9,y+2,2.4,z,'skin') for q in(-1,1)]
def m_quests(p,k,x,y,w,h):
    """The way into the mess hall: a hatch slid open on a warm, full room. The board is inside, so none stands here."""
    ix,iy,iw=x+16,y+24,w-32; foot=y+h
    p.box(ix,iy,iw,h-24,-2.7,.1,'wood',.0); p.box(ix,iy+112,iw,h-136,-2.6,.1,'red',.0) # the room behind
    for r in range(2): # shelves of bottles
        sy=iy+48+r*28; p.box(ix+40,sy,iw-46,4,-2.2,.4,'steel',.01)
        for i in range(8): p.rod(ix+47+i*9,sy-10-(i*5+r*3)%6,3,10+(i*5+r*3)%6,-2.1,('red','yellow','visor','sign','green')[(i*2+r)%5])
    p.box(ix+30,iy+100,iw-30,8,-1.7,1.0,'steel',.03); p.box(ix+34,iy+108,iw-34,40,-1.8,.7,'red',.03) # the soup counter
    p.rod(ix+66,iy+78,15,22,-1.8,'steel'); p.box(ix+49,iy+76,34,5,-1.5,.6,'plate',.02); p.pipe([(ix+72,iy+78,-1.5),(ix+88,iy+58,-1.4)],2,'plate')
    p.pipe([(ix+i*iw/10,iy+13+7*math.sin(i%5/5*math.pi),-1.3) for i in range(11)],1.1,'gun'); [p.ball(ix+6+i*iw/9,iy+18+6*math.sin(i%5/5*math.pi),3.2,-1.2,'flame') for i in range(9)]
    ty=foot-66; p.box(ix+20,ty,iw-16,8,-1.1,1.0,'steel',.03) # a table, bowls, two who got here first
    for i in range(2): X=ix+46+i*42; p.ball(X,ty-4,9,-1.0,'sign',.6); p.ball(X,ty-7,7,-.95,'yellow',.35)
    diner(p,ix+56,ty-14,'armB','wood'); diner(p,ix+98,ty-9,'suit','gun')
    p.box(ix+28,ty+38,iw-28,8,-.4,.6,'wood',.03); [p.box(ix+X,ty+46,7,16,-.5,.4,'gun',.01) for X in(42,98)]
    # the hatch: a heavy frame, its door slid half away, a round window in it
    p.box(ix-2,iy,34,h-24,-.25,.25,'plate',.04); p.dial(ix+15,iy+54,14,.2,-.15,'gun'); p.dial(ix+15,iy+54,10,.3,-.12,'screen'); p.box(ix+22,iy+100,5,30,-.15,.2,'steel',.02); hazard(p,ix-1,foot-34,32,12,-.18,.1,8)
    for X in(x,x+w-16): p.box(X,y+8,16,h-8,.2,1.6,'steel',.06); [p.box(X+6,y+44+i*36,4,4,.26,.08,'gun',.01) for i in range(6)]
    p.box(x-2,y,w+4,26,.3,1.8,'steel',.06); hazard(p,x+16,y+20,w-32,6,.36,.1,10); p.box(x+8,foot-5,w-16,7,.5,1.6,'worn',.02)
    # a fork and a spoon on the lintel, and the lamp that says it is open
    cx=x+w/2; p.box(cx-26,y+2,52,17,.36,.1,'gun',.02); p.box(cx-18,y+9,30,3,.42,.08,'sign',.0); [p.box(cx+11,y+6+i*4,9,2,.42,.08,'sign',.0) for i in range(3)]; p.box(cx+10,y+6,3,10,.42,.08,'sign',.0); p.ball(cx-18,y+10.5,4,.42,'sign',.9)
    p.ball(x+w-9,y+12,4,.4,'flame')
    lamp(k,*p.at(ix+80,iy+40),-1.2,34); lamp(k,*p.at(ix+64,ty-50),-.3,26); lamp(k,*p.at(x+w/2,foot-24),1.0,12)
def m_bench(p,k,x,y,w,h):
    ph=104; p.box(x,y,w,ph,-.6,.2,'gun',.03); p.box(x-3,y-4,w+6,6,-.5,.4,'steel',.02)
    for a in range(9):
        for b in range(7): p.box(x+10+a*14,y+10+b*13,3,3,-.58,.03,'void',.0)
    for n,gx,gy,s in(('shotgun',14,24,1.45),('rifle',22,54,1.35),('smg',84,30,1.4),('pistol',88,62,1.5)): m=len(k.obs); gun(k,n,0); a,b=p.at(x+gx,y+gy); put(k,m,a-.1,b-.46*s,-.42,s,pre=FRONT)
    p.rod(x+20,y+76,2.5,26,-.45,'wood'); p.box(x+12,y+72,17,8,-.35,.25,'steel'); p.pipe([(x+44,y+100,-.45),(x+52,y+80,-.45),(x+60,y+100,-.45)],2,'red')
    ty=y+148; p.box(x-4,ty,w+8,10,.7,2.2,'wood',.03); p.box(x+2,ty+10,16,h-158,.5,.6,'gun'); p.box(x+w-18,ty+10,16,h-158,.5,.6,'gun'); p.box(x+26,ty+12,w-52,30,.45,1.2,'gun'); p.box(x+w/2-9,ty+22,18,5,.52,.2,'yellow')
    p.box(x+28,ty+50,w-56,26,.1,.8,'wall')
    p.box(x+6,ty-14,32,14,.2,.6,'steel'); p.box(x+12,ty-24,8,12,.2,.5,'steel'); p.box(x+26,ty-24,8,12,.2,.5,'steel'); p.rod(x+44,ty-8,2,8,.3,'gun') # the vise
    p.dial(x+66,ty-13,13,.25,.2,'steel'); p.dial(x+66,ty-13,7,.35,.2,'yellow'); p.dial(x+66,ty-13,3,.45,.2,'void'); p.box(x+92,ty-18,30,18,.1,.7,'yellow',.03); p.box(x+92,ty-11,30,3,.13,.7,'hazB',.0)
    p.pipe([(x+w-6,ty,0),(x+w+2,ty-34,.1),(x+w-22,ty-56,.5)],2,'gun'); p.ball(x+w-26,ty-53,8,.5,'gun',.7); p.ball(x+w-28,ty-49,4,.5,'sign')
def m_upgrades(p,k,x,y,w,h):
    p.box(x+18,y,w-36,50,-.1,1.4,'plate',.08); p.box(x+25,y+7,w-50,34,.0,.1,'gun',.02); p.box(x+28,y+10,w-56,28,.04,.1,'visor',.0); p.box(x+36,y+15,16,4,.08,.05,'suit',.0); p.box(x+36,y+23,30,3,.08,.05,'suit',.0); p.box(x+36,y+30,22,3,.08,.05,'suit',.0)
    p.box(x,y+48,w,h-48,0,2.0,'plate',.08); p.box(x+10,y+60,w-20,26,.06,.1,'gun',.02); [p.dial(x+22+i*13,y+73,4,.1,.1,'steel') for i in range(3)]; p.box(x+64,y+66,30,14,.10,.1,'void',.0); [p.box(x+67+i*7,y+70,4,7,.14,.05,'screen',.0) for i in range(4)]
    cols=(('skin2',1),('visor',2),('yellow',3),('yellow',4))
    for r,(c,n) in enumerate(cols):
        sy=y+94+r*40; p.box(x+10,sy,w-20,34,.02,.1,'void',.0); p.box(x+10,sy+30,w-20,5,.25,.3,'gun',.01)
        for i in range(4):
            if i<n: p.box(x+13+i*22,sy+5,19,25,.20,.4,'steel',.03); p.box(x+16+i*22,sy+10,13,12,.24,.1,c,.0)
            else: p.box(x+15+i*22,sy+22,15,6,.06,.1,'suit',.0)
    p.ball(x+w-10,y+52,4,.1,'lampR')
def m_altar(p,k,x,y,w,h):
    k.use('flesh'); p.box(x+8,y,w-16,86,-.7,.15,'thing',.03); p.box(x+13,y+5,w-26,76,-.64,.1,'red',.0) # the hanging, a hand on it
    p.box(x+38,y+36,20,22,-.55,.1,'pus',.04); [p.box(x+37+i*6,y+20+abs(i-1)*3,4,18,-.55,.1,'pus',.03) for i in range(4)]; p.box(x+57,y+38,9,5,-.55,.1,'pus',.03,rz=.5)
    ty=y+162; p.box(x-2,ty,w+4,12,.5,1.8,'thing',.04); p.box(x+8,ty+12,w-16,h-180,.2,1.4,'thing',.05); p.box(x+2,y+h-10,w-4,10,.4,1.7,'thing',.04); p.box(x+w/2-15,ty+20,30,34,.26,.1,'void',.0)
    [k.ball((.32,.32,.18),(*p.at(x+w/2+dx,ty+37+dy),.22),r) for dx,dy,r in((-4,-3,'meat'),(5,2,'red'),(0,7,'meat'))]
    for cx,ch in((8,30),(22,18),(w-26,22),(w-10,38),(w-38,10),(36,9)): p.rod(x+cx,ty-ch,4.5,ch,.1,'sign'); p.ball(x+cx,ty-ch-5,2.8,.1,'flame',2.0); p.ball(x+cx,ty-1,7,.1,'sign',.3); lamp(k,*p.at(x+cx,ty-ch-8),.7,9,.1)
    p.ball(x+w/2-4,ty-13,10,.1,'red',.95); p.ball(x+w/2+5,ty-15,8,.05,'meat'); p.pipe([(x+w/2-2,ty-22,.1),(x+w/2-6,ty-32,.1),(x+w/2-14,ty-34,.1)],2.4,'vein'); k.use('industrial')
def bay_ship(k,x,y,z,s):
    n=len(k.obs); m=dropship_into(k); put(k,n,x,y,z,s,rz=math.pi/2)
def dropship_into(k):
    """The drop ship's parts, added to a scene that is already there."""
    global Ship
    keep=Ship; new=bpy.ops.wm.read_factory_settings
    class Same(keep):
        def __new__(c): return k
        def __init__(s): pass
    import space
    space.Ship=lambda:k
    try: space.dropship(0,0)
    finally: space.Ship=keep
def m_launch(p,k,x,y,w,h):
    top=48; hazard(p,x,y+top-4,w,14,.2,.9); hazard(p,x,y+top+10,13,h-top-10,.2,.9); hazard(p,x+w-13,y+top+10,13,h-top-10,.2,.9)
    ix,iw=x+13,w-26; by=y+h-54; p.box(ix,by,iw,54,.3,1.2,'plate',.04); [p.box(ix+10+i*17,by+8,9,38,.36,.2,'worn',.02) for i in range(9)]; p.box(ix,by-6,iw,8,.5,1.6,'steel',.03)
    for sx in(0,1): # rails and clamps: she sits in the cannon
        rx=ix+34+sx*(iw-76); p.box(rx,y+top+12,8,by-y-top-14,-.9,.5,'gun',.02); [p.box(rx+1,y+top+22+i*24,6,5,-.82,.2,'lampR' if i%2 else 'steel',.0) for i in range(8)]
        ax=ix-2 if not sx else ix+iw-38; p.box(ax,y+214,40,12,.1,.5,'worn',.03); p.box(ax+(28 if not sx else 0),y+206,12,28,.2,.6,'gun',.04)
    a,b=p.at(x+w/2,y+172); bay_ship(k,a,b,-.35,1.55)
    p.pipe([(ix+10,by,-.2),(ix+22,by-40,.1),(x+w/2-24,by-34,.0)],3,'red'); lamp(k,*p.at(x+w/2,y+110),3,60); lamp(k,*p.at(x+w/2,by-10),1.5,40)
SPREAD=((444,46),(458,28),(474,58),(488,20),(566,16),(578,30),(594,52),(607,36))
def deck():
    """The ship cut open, one row of machines; outside it and through the launch bay you see space."""
    k=Ship(); k.use('industrial'); p=Px(k); rnd=random.Random(8); L,R,T,B=46,918,92,400
    ox=739-46 # the launch bay is open to space behind
    p.box(L,T,ox,B-T,-3.6,.2,'gun',.0) # back wall, plates and ribs, kept quiet
    for i in range(8):
        X=L+i*88; p.box(X,T,9,B-T+10,-3.3,.5,'suit',.02); p.box(X+14,T+34,66,4,-3.5,.1,'suit',.0)
        if i%2: p.box(X+18,T+48,58,40,-3.5,.15,'suit',.02); [p.box(X+22,T+54+j*7,50,3,-3.42,.1,'gun',.0) for j in range(4)]
    p.pipe([(L,T+22,-3.0),(L+ox,T+22,-3.0)],5,'suit'); p.pipe([(L,T+34,-3.0),(L+300,T+34,-3.0),(L+330,T+60,-3.0),(L+330,B,-3.0)],3.5,'wall'); p.pipe([(L+ox-20,T+12,-2.6),(L+ox-30,T+40,-2.4),(L+ox-80,T+50,-2.6),(L+ox-160,T+24,-2.6)],2.5,'red')
    p.box(L,B,R-L,10,.9,4.8,'gun',.02) # the floor, with a worn walkway line
    for i in range(int((R-L)/40)): p.box(L+i*40+2,B-.5,36,1,.86,4.4,'suit',.0)
    for i in range(0,44): p.box(L+i*20,B+3,10,3,.95,.1,'worn',.0)
    p.box(ox+L-4,T,12,B-T,.2,3.6,'gun',.04) # wall by the bay
    for s,(X,Y,w,h) in dict(shop=(54,154,132,240),quests=(194,158,152,242),bench=(356,162,128,238),upgrades=(496,138,112,262),altar=(618,162,96,238),launch=(726,100,188,300)).items(): globals()['m_'+s](p,k,X,Y,w,h)
    for X in(120,270,420,552): p.box(X-26,T+6,52,7,.1,.5,'gun',.02); p.box(X-22,T+13,44,3,.05,.4,'sign' if X==270 else 'suit',.0); lamp(k,*p.at(X,T+30),1.6,70 if X==270 else 44) # one strip light still works
    for x,h in SPREAD: candle(p,x,B+2,h,.8) # they are coming out of the altar's corner
    words(k,'BARGAIN BRETHREN',.42,(*p.at(440,419),1.24),'metal',.004)
    lamp(k,*p.at(666,T+40),1.5,18)
    # hull
    def beam(y,h,z,d):
        X=30; 
        while X<932: w=min(rnd.choice((74,96,128)),932-X); p.box(X,y,w-1,h,z,d,rnd.choice(('plate','plate','steel')),.04); rivets(p,X+8,X+w-8,y+h/2-2,z,30,'gun'); X+=w
    beam(72,20,1.2,5.2); beam(410,20,1.2,5.4); p.box(28,72,18,358,1.3,5.2,'steel',.06); p.box(914,72,18,358,1.3,2.0,'steel',.06)
    for i in range(5): p.box(932,96+i*4+0,5+i*5,310-i*8,1.1-i*.05,1.6,'plate' if i%2 else 'steel',.05)
    for (X,Y,w,h,t) in((300,70,44,24,.04),(566,408,52,23,-.05)): p.box(X,Y,w,h,1.32,.1,'wood',.02,rz=t) # patches
    hazard(p,140,411,120,17,1.24,.1,10); hazard(p,640,73,110,17,1.24,.1,10)
    p.box(300,50,300,24,.6,3.4,'steel',.06); [p.box(312+i*28,56,20,9,.66,.1,'visor' if i not in(2,7) else 'suit',.0) for i in range(10)]; p.box(330,38,130,14,.2,2.4,'plate',.06); p.box(480,30,70,22,.0,1.4,'red',.05); p.box(480,38,70,5,.05,1.4,'yellow',.0)
    p.rod(638,20,2,54,0,'steel'); p.box(624,34,28,3,.1,.1,'steel',.0); p.ball(638,18,4,0,'lampR'); a,b=p.at(230,58); k.cyl(.55,.15,(a,b,0),'plate',24,r2=.2,rot=(-.9,.4,0)); p.rod(230,58,3,16,-.1,'steel')
    for o in k.obs: o[0].location.z-=D
    for o in k.sc.objects:
        if o.type=='LIGHT' and o.data.type=='POINT': o.location.z-=D
    a=shot(k,960,540,persp=F,light=(-.45,.75,.85),amb=.10,sun=1.9,ss=3,clean=True)
    dim(a,lambda x,y:np.where((y<60)|(y>440),.7,np.maximum(.62,.95-np.maximum(0,np.abs(x-826)-80)/260)))
    for l in((668,311,230,'ff7a2c',.42),(668,191,100,'ff3a3a',.20),(466,376,100,'ff8a2c',.40),(588,376,110,'ff8a2c',.30),(826,216,190,'8a5cff',.22,1.3),(272,126,120,'cfd8e6',.20),(282,280,130,'ffb050',.42,1.2),(415,226,100,'ffd9a0',.35),(130,266,110,'ff5a4a',.25,1.4)): glow(a,*l)
    return a
# ---------------------------------------------------------------- the mothership from outside
def mothership():
    """An old shop that flies: containers, a dead sign down her side, and the launch cannon in her nose."""
    frames=[]
    for f in range(2):
        k=Ship(); k.use('industrial'); rnd=random.Random(12); X0,X1=-7.6,5.6; x=X0
        while x<X1: # flank plates
            w=min(rnd.choice((1.1,1.5,2.1)),X1-x)
            for y,h in((1.25,.8),(.0,1.6),(-1.3,.9)): k.plate((w-.03,h-.03,3.4),(x+w/2,y,0),'plate' if rnd.random()<.7 else 'steel',bev=.04)
            x+=w
        k.plate((13.0,.35,3.7),(-1,1.72,0),'gun',bev=.05); k.plate((13.0,.35,3.7),(-1,-1.8,0),'gun',bev=.05)
        k.plate((7.9,1.5,.25),(-1.6,.12,1.85),'gun',bev=.05); k.plate((7.7,1.3,.2),(-1.6,.12,1.98),'worn',bev=.04); words(k,'BARGAIN BRETHREN',.56,(-1.6,.12,2.10),'wall')
        for i in range(27): 
            for y in(.86,-.62): k.box((.10,.10,.10),(-5.4+i*.292,y,2.02),'suit')
        for i in range(30):
            if rnd.random()<.72: k.box((.16,.16,.08),(-7.2+i*.42,-1.15,1.72),'screen' if rnd.random()<.8 else 'visor')
        for x,y,z,r in((-6.2,2.15,.6,'red'),(-4.9,2.15,.6,'wall'),(-6.2,2.15,-.7,'yellow'),(-3.6,2.15,.6,'gun'),(-5.6,2.75,.5,'wall')): # containers on the roof
            k.plate((1.2,.6,1.1),(x,y,z),r,bev=.03); [k.box((.05,.5,.05),(x-.5+j*.2,y,z+.57),r) for j in range(6)]
        k.plate((3.6,.75,2.2),(1.1,2.2,0),'steel',bev=.08); [k.box((.30,.20,.08),(-.4+i*.42,2.28,1.12),'visor') for i in range(8)]; k.plate((1.6,.5,1.5),(1.9,2.8,0),'plate',bev=.06); k.cyl(.03,1.5,(2.3,3.7,0),'steel',8,rot=(math.pi/2,0,0)); k.ball((.09,.09,.09),(2.3,4.5,0),'lampR'); k.cyl(.55,.16,(.6,3.05,.2),'plate',24,r2=.15,rot=(-1.0,.3,0))
        for y in(-1.15,.0,1.15): k.cyl(.62,1.1,(-8.0,y,0),'gun',24,r2=.45,rot=ALONG); k.cyl(.42,.05,(-8.56,y,0),'fire',24,rot=ALONG); [k.ball((.34*(1+.15*f)-q*.05,.34-q*.07,.34-q*.07),(-8.7-q*.32,y,0),'fire') for q in range(4)]
        k.plate((1.5,3.3,3.2),(6.2,0,0),'steel',bev=.18) # the cannon
        for i in range(9): k.cyl(1.28,.24,(6.9+i*.24,0,0),'worn' if i%2 else 'hazB',28,rot=ALONG)
        k.cyl(1.42,.35,(9.1,0,0),'steel',28,rot=ALONG); k.cyl(1.1,.06,(9.30,0,0),'void',28,rot=ALONG); k.hoop(1.12,.06,9.3,'fire')
        for x,y,w,h,t in((3.6,.9,1.1,.7,.12),(-6.6,-.2,.9,1.1,-.08),(4.4,-1.0,.8,.6,.2)): k.plate((w,h,.08),(x,y,1.76),'wood',rz=t,bev=.02) # patched
        k.pipe([(3,-1.9,1),(3.2,-2.9,1.1),(4.2,-3.2,.9),(4.4,-2.7,.9)],.04,'gun') # a trolley on a cable
        k.plate((.8,.42,.5),(4.4,-2.95,.9),'steel',bev=.03); [k.box((.04,.44,.52),(4.05+i*.17,-2.95,.9),'gun') for i in range(5)]; [k.ball((.07,.07,.07),(4.1+i*.55,-3.25,1.1),'gun') for i in range(2)]
        k.turn((0,-.34,0),(.16,0,0),(0,0,.05)); frames.append(shot(k,640,288,1.02,amb=.07,sun=3.2,ss=4,phase=f*.8,centre=(.1,.25),clean=True))
    return np.concatenate(frames,0)
NAME=('OVER','HAUL') # the whole name is typed here
LOGO_AT=(464,0); RIFT_O=(530,57,49) # where the logo sits on the title, and its first O: middle and outer radius
def letter(ch,high,x,y):
    """One Bungee capital as a mask on the 960x540 screen: its left edge at x, its foot at y. Returns the mask and its width."""
    c=bpy.data.curves.new('l','FONT'); c.body=ch; c.font=bpy.data.fonts.load(os.path.abspath(FONT)); c.size=10; o=bpy.data.objects.new('l',c); me=o.to_mesh(); me.calc_loop_triangles()
    v=np.array([q.co[:2] for q in me.vertices]); v-=v.min(0); v*=high/v[:,1].max(); m=np.zeros((540,960),bool)
    for t in me.loop_triangles:
        q=v[list(t.vertices)]*(1,-1)+(x,y); a,b=np.floor(q.min(0)).astype(int),np.ceil(q.max(0)).astype(int); Y,X=np.mgrid[a[1]:b[1]+1,a[0]:b[0]+1]; X=X+.5; Y=Y+.5
        d=[(q[(n+1)%3][0]-q[n][0])*(Y-q[n][1])-(q[(n+1)%3][1]-q[n][1])*(X-q[n][0]) for n in range(3)]; m[a[1]:b[1]+1,a[0]:b[0]+1]|=((d[0]>=0)&(d[1]>=0)&(d[2]>=0))|((d[0]<=0)&(d[1]<=0)&(d[2]<=0))
    return m,v[:,0].max()
def poly(m,pts,on):
    """Fills a corner-to-corner shape in the mask with `on`."""
    y,x=np.mgrid[0:m.shape[0],0:m.shape[1]]; q=np.zeros(m.shape,bool); x=x+.5; y=y+.5
    for (x0,y0),(x1,y1) in zip(pts,pts[1:]+pts[:1]):
        if y0!=y1: q^=((y0>y)!=(y1>y))&(x<(x1-x0)*(y-y0)/(y1-y0)+x0)
    m[q]=on
def shift(m,x,y): return np.roll(np.roll(m,y,0),x,1)
def row(m,word,x,foot,high,wide):
    """A word spread over `wide` px. A first O is a true ring, RIFT_O."""
    ring=word[0]=='O'; one=[letter(c,high,0,foot)[1] for c in word]; one[0]=RIFT_O[2]*2 if ring else one[0]; gap=(wide-sum(one))/(len(word)-1)
    for n,c in enumerate(word):
        if n or not ring: m|=letter(c,high,x,foot)[0]
        x+=one[n]+gap
def logo():
    """The name cut from hull plate. The O is the hole you punch in a hull: open, so the game shows the rift behind it."""
    m=np.zeros((540,960),bool); rnd=random.Random(11); high=86; top=14; cx,cy,r=RIFT_O; inside=r*.68; yy,xx=np.mgrid[0:540,0:960]; far=np.hypot(xx+.5-cx,yy+.5-cy)
    row(m,NAME[0],cx-r,top+high,high,394); row(m,NAME[1],cx-r+6,top+12+high*2,high,384)
    for _ in range(30): # shot holes and bitten edges, clear of the O
        x,y,q=590+rnd.random()*290 if rnd.random()<.6 else 484+rnd.random()*390,top+rnd.random()*184,2+rnd.random()*6
        if math.hypot(x-cx,y-cy)>r+8: poly(m,[(x-q,y),(x,y-q*.8),(x+q*1.2,y+q*.3),(x-q*.2,y+q)],False)
    m|=(far<r)&(far>=inside)
    for n in range(13): # plate torn inwards
        a=n/13*math.tau+rnd.random()*.3; l=inside*(.08+rnd.random()*.26); poly(m,[(cx+math.cos(a+d)*w,cy+math.sin(a+d)*w) for d,w in((-.12,inside+2),(0,inside-l),(.12,inside+2))],True)
    out=np.zeros((540,960,4),np.float32); body=np.zeros_like(m); edge=np.zeros_like(m)
    for y in range(-2,10):
        for x in(-2,0,2): body|=shift(m,x,y)
    for y in range(1,7): edge|=shift(m,0,y)
    out[body]=(*hx('09070d'),1); out[edge]=(*hx('342a42'),1)
    _,_,d=grid(out); lines=np.array([.7 if rnd.random()>.82 else 0 for _ in range(540)])[:,None]; t=(yy-top)/(high*2+12)*3.4+lines+d*.68
    steel=np.array([hx(c) for c in('c8ccd6','9a9fae','737888','555868')])[np.clip(np.floor(t),0,3).astype(int)]; out[m]=np.concatenate((steel,np.ones((540,960,1))),2)[m]
    for x in range(960): # rust runs down from halfway
        f=rnd.random()
        if f>.9: y=int(top+high*.95+f*22); out[y:,x,:3][m[y:,x]]=hx('683e2c')
    for where,c in((m&~(shift(m,0,1)&shift(m,0,2)),'eee8f4'),(m&~(shift(m,-1,0)&shift(m,-2,0)),'b78cff'),(m&~shift(m,0,-1),'3c3248')): out[where,:3]=hx(c)
    glow(out,cx,cy,115,'8a4dff',.5); x,y=LOGO_AT; return out[y:y+224,x:x+448]
def title():
    """The altar room from the front. The ritual's ring is cut out: a hulk in the dark is drawn behind.
    Candles are the only light, but for a little violet where the name's O lets the rift in."""
    k=Ship(); k.use('flesh'); p=Px(k); rnd=random.Random(9); p.box(-120,-60,1200,700,-2.0,.1,'void',.0); blocks(p,rnd,-14,14)
    p.dial(224,250,196,.4,-.5,'mould',64); p.dial(224,250,189,.4,-.2,'thing',64)
    for i in range(24): a=i*math.pi/12; p.dial(224+math.cos(a)*183,250+math.sin(a)*183,3.2,.1,.02,'bone' if i%2 else 'red')
    p.box(-20,524,470,40,.3,1.2,'thing',.06); p.box(430,-20,12,560,.0,.9,'thing',.05); p.box(944,-20,30,560,.0,.9,'thing',.05); p.box(430,528,540,30,.1,.9,'thing',.05)
    for x,h in((14,46),(30,28),(46,60),(62,20),(384,24),(400,52),(416,34),(12,22),(372,14)): candle(p,x,524,h)
    for x,y in((26,64),(412,64)): p.box(x-9,y+30,18,5,.2,.5,'thing',.02); p.rod(x,y+8,5,22,.2,'bone'); p.ball(x,y+2,3.6,.2,'flame',1.9)
    skull(p,92,516,1); skull(p,348,518,.8)
    for x,y,e in((36,440,34),(400,440,30),(26,70,14),(412,70,14),(224,250,20)): lamp(k,*p.at(x,y),1.6,e)
    lamp(k,*p.at(690,110),3.,40)
    a=finish(k,(-.3,.6,.9),.9,.05); a[...,3]=1
    glow(a,*RIFT_O[:2],115,'8a4dff',.5)
    for l in((26,64,90,'ff9a3c',.9),(412,64,90,'ff9a3c',.9),(34,470,150,'ff8a2c',.8),(398,478,140,'ff8a2c',.8),(700,120,330,'7a3a2c',.8)): glow(a,*l)
    x,y,_=grid(a); r=np.hypot(x-224,y-250); a[(r>=177)&(r<180),:3]=hx('09050c'); a[r<177]=0
    return a
def title_hulk():
    """The big hulk in the dark: a cold thin light along its top. Made from the cannon's own picture of it."""
    a=load(REPO+'assets/art/entry/hulks/hulk_event_1.png')[1070:1430,40:800].copy(); on=a[...,3]>.15; r,g,b=(a[...,i] for i in range(3))
    lit=((g>.78)&(r<.59))|((r>.9)&(g>.5)&(b<.47)); red=(r>.47)&(g<.27); m=np.where(lit,1,np.where(red,1.,.72))[...,None]; a[...,:3]=np.clip(a[...,:3]*m+np.array(hx('1c2436'))*.16,0,1)
    top=on&~np.roll(on,1,0); top|=np.roll(top,1,0)&on; a[top,:3]=hx('8f9bb5'); a[~on]=0; a[on,3]=1; return a
# ---------------------------------------------------------------- rooms
def thumbs():
    r=[]
    for name in sorted(HULKS):
        letters,seed,rr,sec,split,yaw,roll=HULKS[name]; k=hulk([next(n for n in BIOMES if n[0]==c) for c in letters],seed,rr,sec,split); k.turn((-1.02,0,0),(0,yaw,0),(0,0,roll)); bpy.context.view_layer.update(); c=[o.matrix_world@Vector(v) for o,_,_ in k.obs[:-10] for v in o.bound_box]
        r.append(shot(k,128,64,.52 if 'event' not in name else .34,ss=8,centre=[(min(v[i] for v in c)+max(v[i] for v in c))/2 for i in(0,1)]))
    return np.concatenate(r,1)
# ---------------------------------------------------------------- rooms: the machine, close enough to use
def shop(shut):
    """Inside the vending machine: three shelves, the counter's red frame round them."""
    k=Ship(); k.use('industrial'); p=Px(k); p.box(-120,0,1200,640,-2.4,.1,'gun',.0); [p.box(i*120-56,-20,112,640,-2.3,.06,'suit',.02) for i in range(10)]
    p.box(0,100,700,440,-1.6,.2,'suit',.0); p.box(0,96,700,14,.5,2.2,'red',.05); p.box(0,524,700,60,.5,2.2,'red',.05); p.box(-10,96,24,480,.5,2.2,'red',.05); p.box(684,96,18,480,.5,2.2,'red',.05); p.box(30,108,640,4,.2,.3,'sign',.0)
    for y in(222,342,494): p.box(18,y,666,8,.35,2.0,'steel',.02); p.box(18,y+8,666,18,.42,.12,'gun',.01)
    for i in range(1,6): p.box(18+i*111,112,3,408,-1.3,.2,'gun',.0)
    for i in range(12 if shut else 0): # a keeper who does not trade with you yet
        X,Y=22+i%6*111,118+i//6*122; p.box(X,Y,104,100,.30,.1,'gun',.02); [p.box(X+2,Y+6+j*12,100,8,.36,.1,'steel',.02) for j in range(8)]
    for x in(180,350,520): lamp(k,*p.at(x,130),1.2,60)
    p.box(708,96,250,450,-.6,1.4,'gun',.06); p.box(722,446,222,80,-.4,.3,'steel',.04); p.box(732,456,202,60,-.3,.2,'void',.0); p.box(722,436,222,6,-.4,.2,'worn',.0)
    for o in k.obs: o[0].location.z-=D
    for o in k.sc.objects:
        if o.type=='LIGHT' and o.data.type=='POINT': o.location.z-=D
    return shot(k,960,540,persp=F,light=(-.3,.6,.9),amb=.10,sun=1.6,ss=3,clean=True)
def bay():
    """The launch bay: lockers for the stash, a stand for you, and the cannon with the ship in it, open to space."""
    k=Ship(); k.use('industrial'); p=Px(k); p.box(-120,-20,834,680,-2.4,.1,'gun',.0)
    p.box(-60,-10,334,640,-1.4,.3,'suit',.03); p.box(60,268,150,14,.1,1.8,'steel',.03); p.box(72,258,126,10,-.1,1.4,'gun',.03); hazard(p,60,272,150,8,.14,.1,10) # the stand
    [p.box(x,56,6,204,-1.0,.2,'gun',.02) for x in(66,198)]; p.box(100,54,72,5,-.9,.3,'sign',.0); lamp(k,*p.at(135,76),1.4,34)
    p.box(270,0,440,600,-1.0,.5,'gun',.05); p.box(281,92,424,436,-.8,.1,'void',.0); [p.box(x,0,8,600,-.6,.3,'steel',.02) for x in(268,704)]
    hazard(p,708,206,12,196,.2,.8); hazard(p,940,206,12,196,.2,.8); hazard(p,708,198,244,12,.25,.8); p.box(706,402,248,10,.5,1.4,'steel',.03)
    for sx in(0,1): X=752+sx*148; p.box(X,210,9,192,-.9,.4,'gun',.02); [p.box(X+2,216+i*22,5,5,-.8,.2,'lampR' if i%2 else 'steel',.0) for i in range(9)]; p.box(720+sx*180,330,40,12,.1,.4,'worn',.03)
    a,b=p.at(830,312); bay_ship(k,a,b,-.3,1.55); lamp(k,*p.at(830,250),3,60)
    p.box(702,0,330,204,-1.0,.4,'suit',.04); p.box(702,406,330,200,-1.0,.4,'suit',.04)
    for o in k.obs: o[0].location.z-=D
    for o in k.sc.objects:
        if o.type=='LIGHT' and o.data.type=='POINT': o.location.z-=D
    return shot(k,960,540,persp=F,light=(-.4,.6,.9),amb=.10,sun=1.7,ss=3,clean=True)
def finish(k,light,sun,amb=.10):
    """Pushes the room back to where Px measures from, and renders it."""
    for o in k.obs: o[0].location.z-=D
    for o in k.sc.objects:
        if o.type=='LIGHT' and o.data.type=='POINT': o.location.z-=D
    return shot(k,960,540,persp=F,light=light,amb=amb,sun=sun,ss=3,clean=True)
def quests():
    """The quest board: planks in a steel frame, and what is left of old papers in the gaps between the six new ones."""
    k=Ship(); k.use('industrial'); p=Px(k); rnd=random.Random(5); p.box(-120,0,1200,640,-2.4,.1,'gun',.0)
    y=52
    while y<540: # planks, no two quite level
        h=rnd.choice((44,52,60)); x=-20
        while x<980: w=rnd.choice((220,300,380)); p.box(x,y,w-2,h-2,-.02-rnd.random()*.05,.2,'wood',.02); [p.box(x+q,y+h/2-1,3,3,.02,.05,'gun',.0) for q in(6,w-12)]; x+=w
        y+=h
    p.box(-20,40,1000,14,.5,.9,'steel',.05); p.box(-20,530,1000,40,.5,.9,'steel',.05); p.box(-20,40,30,520,.5,.9,'steel',.05); p.box(950,40,30,520,.5,.9,'steel',.05)
    rivets(p,30,950,47,.5,46,'gun'); [p.box(3,70+i*46,4,4,.56,.08,'gun',.01) for i in range(10)]; [p.box(953,70+i*46,4,4,.56,.08,'gun',.01) for i in range(10)]
    for x,y,w,h,t in((318,150,34,46,.12),(626,96,38,50,-.10),(622,380,40,52,.09),(312,420,36,44,-.14),(130,282,70,26,.03),(500,284,60,24,-.05)): paper(p,x,y,w,h,rnd,.10,t)
    p.pipe([(330,160,.24),(500,292,.22),(640,110,.24)],1.2,'red'); p.pipe([(640,392,.24),(500,292,.22),(322,430,.24)],1.2,'red')
    for i in range(14): X,Y=rnd.choice((rnd.randint(20,940),rnd.randint(20,940))),rnd.choice((58,290,296,524)); p.ball(X,Y,3,.12,rnd.choice(('red','yellow','steel')))
    for x in(180,480,780): lamp(k,*p.at(x,120),2.4,70)
    return finish(k,(-.3,.6,.9),1.5)
def papers():
    """A quest nobody took yet (yellowed) and one you did: pinned, with a corner that curls."""
    r=[]
    for f in range(2):
        k=Ship(); k.use('industrial'); p=Px(k,152,120); role='sign' if f else 'armB'; p.box(12,14,288,216,-.25,.02,'char',.0)
        p.box(8,10,288,216,.0,.02,role,.0)
        a,b=p.at(296,226); k.plate((.55,.55,.02),(a-.03,b+.03,.03),'armB' if f else 'wood',rz=math.pi/4,bev=.0); k.plate((.62,.62,.03),(a+.14,b-.14,.05),'char',rz=math.pi/4,bev=.0)
        if not f: p.box(8,10,288,3,.03,.02,'wood',.0); [p.box(8+i*24+9*(i%2),224,10,3,.03,.02,'wood',.0) for i in range(11)]
        p.ball(152,13,7,.2,'red'); p.ball(152,13,3,.42,'red'); r.append(shot(k,304,240,1.,light=(-.3,.6,.9),amb=.25,sun=2.2,ss=4,clean=True))
    return np.concatenate(r,1)
def bench():
    """The bench: tools on hooks above, a table along the bottom, and the steel cabinet the plans open on."""
    k=Ship(); k.use('industrial'); p=Px(k); rnd=random.Random(3); p.box(-120,0,1200,640,-2.4,.1,'gun',.0)
    p.box(-20,40,652,430,-.5,.2,'suit',.03)
    for a in range(40):
        for b in range(25): p.box(6+a*16,58+b*16,4,4,-.48,.03,'void',.0)
    p.box(-20,40,652,14,.1,.6,'steel',.04)
    p.box(-20,500,660,14,.8,2.4,'wood',.03); [p.box(-10+i*108,500,104,14,.83,.1,'wood',.02) for i in range(7)]; p.box(-20,514,660,60,.6,.6,'gun',.02); [p.box(20+i*156,520,140,30,.66,.1,'suit',.02) for i in range(4)]; [p.box(74+i*156,524,32,4,.72,.2,'yellow',.0) for i in range(4)]
    b=500 # what lies on it
    p.box(30,b-16,60,16,.3,.8,'steel'); p.box(40,b-34,16,20,.3,.6,'steel'); p.box(70,b-34,16,20,.3,.6,'steel'); p.rod(63,b-26,3,14,.5,'gun') # the vise
    p.dial(150,b-19,19,.25,.3,'steel',28); p.dial(150,b-19,10,.35,.3,'yellow'); p.dial(150,b-19,4,.45,.3,'void'); p.box(196,b-26,58,26,.3,.9,'red',.04); p.box(196,b-17,58,4,.34,.9,'gun',.0); p.box(216,b-32,18,8,.2,.3,'steel',.02)
    p.box(286,b-6,54,6,.4,.5,'gun',.01); p.rod(296,b-24,5,18,.4,'green'); p.rod(312,b-20,5,14,.4,'yellow'); p.rod(328,b-26,4,20,.4,'steel')
    p.dial(384,b-13,13,.3,.3,'steel',10); p.dial(384,b-13,5,.4,.3,'void'); p.dial(408,b-9,9,.3,.4,'steel',8); p.dial(408,b-9,3,.4,.4,'void')
    p.box(440,b-22,76,22,.3,.9,'yellow',.04); p.box(440,b-14,76,3,.34,.9,'hazB',.0); p.box(466,b-28,24,7,.2,.3,'hazB',.02)
    p.pipe([(566,b,.2),(590,b-30,.3),(560,b-44,.6)],2.4,'gun'); p.ball(556,b-41,10,.6,'gun',.7); p.ball(553,b-36,5,.65,'sign')
    p.box(630,46,340,520,.0,1.2,'plate',.07); p.box(634,58,306,400,.06,.1,'gun',.03); p.box(638,62,298,392,.10,.08,'void',.0); p.box(634,462,306,64,.06,.1,'gun',.02); p.box(944,80,10,180,.3,.3,'steel',.03); [p.box(938+0,y,18,10,.2,.3,'steel',.02) for y in(74,256)]
    rivets(p,640,936,52,.0,48,'gun'); lamp(k,*p.at(555,b-20),1.6,26); lamp(k,*p.at(200,110),2.2,60); lamp(k,*p.at(470,110),2.2,60)
    return finish(k,(-.3,.6,.9),1.5)
def bench_tiles():
    """The plate a recipe hangs on, and a blueprint's sheet."""
    r=[]
    for f in range(2):
        k=Ship(); k.use('industrial'); p=Px(k,45.5,38)
        if f: p.box(1,1,89,74,0,.05,'ship2',.0); [p.box(6+i*16,5,1,66,.04,.02,'ship',.0) for i in range(6)]; [p.box(5,6+i*16,81,1,.04,.02,'ship',.0) for i in range(5)]
        else: p.box(1,1,89,74,0,.3,'gun',.05); p.box(6,6,79,64,.03,.1,'suit',.0); [p.box(x,y,3,3,.08,.1,'steel',.0) for x in(2.5,85.5) for y in(2.5,70.5)]
        r.append(shot(k,91,76,1.,light=(-.3,.6,.9),amb=.12,sun=1.9,ss=4,clean=True))
    return np.concatenate(r,1)
def upgrades():
    """The console that takes a cartridge for each upgrade, five open shelves of slots, and the monitor beside it."""
    k=Ship(); k.use('industrial'); p=Px(k); rnd=random.Random(6); p.box(-120,0,1200,640,-2.4,.1,'gun',.0); [p.box(i*120-56,-20,112,640,-2.3,.06,'suit',.02) for i in range(10)]
    for q,(x,r) in enumerate(((18,'red'),(34,'suit'),(50,'yellow'))): p.pipe([(x,30,-1.2),(x,200+q*60,-1.2),(90,230+q*60,-.6)],4,r)
    p.box(74,56,532,480,-.05,1.8,'plate',.10); p.box(88,66,504,28,.02,.1,'gun',.02); p.box(96,72,440,16,.06,.08,'void',.0); p.box(552,72,32,16,.08,.1,'gun',.02); p.ball(568,80,6,.16,'lampR')
    for r in range(5):
        y=96+86*r; p.box(90,y-3,500,70,.0,.1,'gun',.02); p.box(96,y,488,62,.04,.06,'void',.0); p.box(92,y+62,496,9,.30,.4,'steel',.03); [p.box(96+i*20,y+73,12,3,.03,.1,'gun',.0) for i in range(24)]
        [p.box(x,y+4,5,5,.10,.1,'steel',.01) for x in(100,575)]
    for y in(120,300,470): p.box(66,y,12,34,-.3,.6,'steel',.03); p.box(602,y,12,34,-.3,.6,'steel',.03)
    p.pipe([(606,150,-.4),(630,160,-.4),(650,190,-.4)],5,'suit'); p.pipe([(606,330,-.4),(632,350,-.4),(650,330,-.4)],4,'red')
    p.box(644,50,304,56,-.05,.8,'gun',.04); p.box(642,102,308,316,.0,1.2,'plate',.09); p.box(651,105,290,310,.06,.1,'gun',.03); p.box(656,110,280,300,.10,.08,'void',.0); p.box(648,420,296,96,-.02,.7,'gun',.04); p.box(656,426,280,82,.04,.1,'suit',.0)
    [p.dial(x,527,4,.1,.0,'steel') for x in(670,922)]; p.box(690,516,212,30,-.6,.6,'suit',.04)
    lamp(k,*p.at(340,120),2.4,60); lamp(k,*p.at(790,60),1.6,40)
    return finish(k,(-.4,.6,.9),1.6)
def carts():
    """A cartridge you own or can buy, one you cannot yet, and one on a shelf that is not open."""
    r=[]
    for body,edge in(('plate','gun'),('gun','suit'),('suit','gun')):
        k=Ship(); k.use('industrial'); p=Px(k,30,29); p.box(0,0,60,60,0,.4,body,.05); [p.box(3+i*7,1,4,8,.05,.1,edge,.0) for i in range(8)]
        p.box(5,11,50,44,.03,.05,edge,.0); p.box(6,12,48,42,.06,.05,'void',.0); r.append(shot(k,60,58,1.,light=(-.3,.6,.9),amb=.12,sun=2.0,ss=4,clean=True))
    return np.concatenate(r,1)
def altar():
    """The vault: rough blocks, the round slab the ritual is done on, candles round its foot."""
    k=Ship(); k.use('flesh'); p=Px(k); rnd=random.Random(9); p.box(-120,0,1200,640,-2.0,.1,'void',.0); blocks(p,rnd,30,13)
    p.dial(224,250,196,.4,-.5,'mould',64); p.dial(224,250,186,.4,-.2,'thing',64); p.dial(224,250,178,.1,.0,'mould',64)
    for i in range(24): a=i*math.pi/12; p.dial(224+math.cos(a)*182,250+math.sin(a)*182,3.2,.1,.02,'bone' if i%2 else 'red')
    p.box(-20,524,470,40,.3,1.2,'thing',.06); p.box(430,40,12,520,.0,.9,'thing',.05); p.box(944,40,30,520,.0,.9,'thing',.05); p.box(430,528,540,30,.1,.9,'thing',.05)
    for x,h in((14,46),(30,28),(46,60),(62,20),(384,24),(400,52),(416,34),(12,22),(372,14)): candle(p,x,524,h)
    for x,y in((26,64),(412,64)): p.box(x-9,y+30,18,5,.2,.5,'thing',.02); p.rod(x,y+8,5,22,.2,'bone'); p.ball(x,y+2,3.6,.2,'flame',1.9)
    skull(p,92,516,1); skull(p,348,518,.8) # they came here to pray too
    for x,y,e in((36,440,34),(400,440,30),(26,70,14),(412,70,14),(224,250,20)): lamp(k,*p.at(x,y),1.6,e)
    lamp(k,*p.at(690,80),3.,26)
    return finish(k,(-.3,.6,.9),.9,.05)
JOBS=dict(quests=quests,papers=papers,bench=bench,bench_tiles=bench_tiles,upgrades=upgrades,carts=carts,altar=altar,deck=deck,mothership=mothership,logo=logo,title=title,title_hulk=title_hulk,hulks_small=thumbs,shop=lambda:shop(0),shop_shut=lambda:shop(1),launch_bay=bay)
def build(job,out):
    a=JOBS[job](); out=os.path.abspath(out); out=os.path.join(out,'..','ui') if os.path.isdir(os.path.join(out,'..','tiles')) else out
    save(a,os.path.normpath(os.path.join(out,job+'.png'))); print('BUILT',job,a.shape[1],'x',a.shape[0])
