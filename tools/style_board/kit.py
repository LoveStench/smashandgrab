import json,math,os,random,re
from PIL import Image,ImageDraw,ImageFont
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','')
G=ROOT+'godot/'
INK='#14120f';HULL='#1b1e21';PLATE='#262a2e';SEAM='#3d4449';DEEP='#101214'
YEL='#ffd60a';YELD='#c79a00';PAPER='#f1e8d2';PAPD='#cfc4a8';GREY='#a9a59b';RED='#e01e2b';TAPE='#cdbd92';TEAL='#35d6a9';VIO='#c9a7ff'
RAR={'common':'#c9c9c4','uncommon':'#5ee05e','rare':'#5a6bff','epic':'#a66bff','prismatic':'#ff9be0','quest':TEAL}
_f={}
def F(k,s=None):
    p={'T':('bungee',s or 20),'S':('jersey-10',56/3),'M':('jersey-15',27),'H':('permanent-marker',s or 16)}[k]
    if p not in _f:_f[p]=ImageFont.truetype(f'ttf/{p[0]}-400.ttf',p[1])
    return _f[p]
def new(w,h,c=HULL):
    im=Image.new('RGB',(w,h),c);return im,D(im)
def D(im):
    d=ImageDraw.Draw(im);d.fontmode='1';return d
def tw(t,f):return int(F_len(t,f))
def F_len(t,f):return f.getlength(t)
def cap(f):  # top offset and height of caps
    b=f.getbbox('H');return b[1],b[3]-b[1]
def text(im,x,y,t,f,c,align='l',slant=0,out=None,ow=2):
    """y = top of capitals"""
    top,h=cap(f);w=tw(t,f)
    if align=='r':x-=w
    if align=='c':x-=w//2
    m=Image.new('1',(w+40,h+60),0);dd=ImageDraw.Draw(m);dd.fontmode='1';dd.text((10,20-top),t,font=f,fill=1)
    if slant:
        s=Image.new('1',m.size,0)
        for r in range(m.height): s.paste(m.crop((0,r,m.width,r+1)),(int(round((20+h-r)*slant)),r))
        m=s
    if out:
        for ox in range(-ow,ow+1):
            for oy in range(-ow,ow+1):
                if ox or oy: im.paste(out,(int(x-10+ox),int(y-20+oy)),m)
    im.paste(c,(int(x-10),int(y-20)),m);return w
def para(im,x,y,w,t,f,c,lh):
    line=''
    for word in t.split():
        n=(line+' '+word).strip()
        if tw(n,f)>w and line: text(im,x,y,line,f,c);y+=lh;line=word
        else: line=n
    text(im,x,y,line,f,c);return y+lh
def slab(d,x,y,w,h,c,k=10):  # slanted block
    d.polygon([(x+k,y),(x+w+k,y),(x+w,y+h),(x,y+h)],fill=c)
def burst(d,cx,cy,rx,ry,n=14,c=YEL,e=INK,inner=.78,rot=0.1):
    def pts(s):
        return [(cx+math.cos(rot+i*math.pi/n)*(rx+s)*(1 if i%2==0 else inner),cy+math.sin(rot+i*math.pi/n)*(ry+s)*(1 if i%2==0 else inner)) for i in range(2*n)]
    if e:d.polygon(pts(4),fill=e)
    d.polygon(pts(0),fill=c)
def rivet(d,x,y):
    d.rectangle((x,y,x+3,y+3),fill=SEAM);d.point((x,y),fill='#6b747a');d.rectangle((x+1,y+3,x+3,y+3),fill=DEEP)
def plate(im,x,y,w,h,fill=PLATE,riv=True):
    d=D(im);d.rectangle((x,y,x+w-1,y+h-1),fill=fill);d.line((x,y,x+w-1,y),fill=SEAM);d.line((x,y+h-1,x+w-1,y+h-1),fill=DEEP);d.line((x,y,x,y+h-1),fill='#33393e');d.line((x+w-1,y,x+w-1,y+h-1),fill=DEEP)
    if riv:
        for a,b in((x+4,y+4),(x+w-8,y+4),(x+4,y+h-8),(x+w-8,y+h-8)):rivet(d,a,b)
def tape(im,x,y,t,ang=-3,s=16,c=TAPE,pad=8):
    f=F('H',s);w=tw(t,f)+pad*2;h=s+10
    k=Image.new('RGBA',(w+8,h),(0,0,0,0));d=ImageDraw.Draw(k);d.fontmode='1'
    rnd=random.Random(t)
    d.rectangle((4,0,w+3,h),fill=c)
    for yy in range(0,h,3):
        a=rnd.randint(0,4);d.rectangle((a,yy,5,yy+2),fill=c);d.rectangle((w+2,yy,w+3+rnd.randint(0,4),yy+2),fill=c)
    d.line((5,2,w+2,2),fill='#dccfa8')
    b=f.getbbox('H');d.text((4+pad,(h-(b[3]-b[1]))//2-b[1]),t,font=f,fill=INK)
    k=k.rotate(ang,expand=True,resample=0);im.paste(k,(x,y),k)
icons=Image.open(G+'assets/art/loot/loot_icons.png').convert('RGBA');frames=Image.open(G+'assets/art/loot/loot_frame.png').convert('RGBA')
src=open(G+'scripts/loot/loot_icons.gd').read();NAMES=re.findall(r'^\t"(\w+)"',src,re.M)
SH={'component':0,'weapon':1,'gear':2,'implant':3,'blueprint':4,'quest_story':5,'supply':6,'mod':7,'monster_part':8}
def item(i):return json.load(open(G+f'data/items/{i}.json'))
def shape(im,x,y,sh,col,s=2):
    f=frames.crop((sh*20,0,sh*20+20,20)).resize((20*s,20*s),0);c=Image.new('RGBA',f.size,col);r,g,b,a=f.split()
    from PIL import ImageChops
    t=ImageChops.multiply(f.convert('RGB'),c.convert('RGB'));im.paste(t,(x,y),a)
def icon(im,x,y,i,s=2,dim=False):
    d=item(i);ic=d['icon']
    if d['kind']=='blueprint':ic=item(d['unlocks'])['icon']
    n=NAMES.index(ic);k=icons.crop((n*16,0,n*16+16,16)).resize((16*s,16*s),0);im.paste(k,(x,y),k)
def kind(d):return 'implant' if d.get('gear_slot')=='implant' else d['kind']
def cell(im,x,y,i=None,n=1,state='ok'):
    d=D(im);fill={'ok':'#17191c','blocked':'#3a0d12','over':'#17191c'}.get(state,'#17191c')
    d.rectangle((x,y,x+39,y+39),fill=fill if i else '#15171a')
    if state=='blocked':
        for k in range(0,80,8):d.line((x+max(0,k-39),y+min(k,39),x+min(k,39),y+max(0,k-39)),fill='#8a1720')
    if not i: d.rectangle((x,y,x+39,y+39),outline='#2b3035')
    if i:
        it=item(i);tier='quest' if it['kind']=='quest_story' else it['rarity'];shape(im,x,y,SH[kind(it)],RAR[tier]);icon(im,x+4,y+4,i)
        if n>1:text(im,x+39,y+28,str(n),F('S'),'#ffffff','r',out='#000000')
    if state=='over':
        for a in range(0,40,6):
            for q in((x+a,y,x+a+3,y+1),(x+a,y+38,x+a+3,y+39),(x,y+a,x+1,y+a+3),(x+38,y+a,x+39,y+a+3)):d.rectangle(q,fill=RED)
        burst(d,x+34,y+5,8,8,7,RED,None);text(im,x+35,y,'!',F('S'),'#fff','c')
    if state=='new':
        d.polygon([(x-3,y-2),(x+22,y-2),(x+19,y+10),(x-3,y+10)],fill=YEL);
    if state=='sel':
        d.rectangle((x-2,y-2,x+41,y+41),outline=YEL,width=3);d.rectangle((x-3,y-3,x+42,y+42),outline=INK);d.polygon([(x+24,y-2),(x+41,y-2),(x+41,y+15)],fill=YEL);d.line((x+33,y+3,x+35,y+6),fill=INK,width=2);d.line((x+35,y+6,x+39,y),fill=INK,width=2)
def button(im,x,y,w,h,t,state='normal',size=16,sub=None):
    d=D(im);o=4
    face,ink={'normal':(YEL,INK),'hover':('#fff07a',INK),'press':(YEL,INK),'quiet':(PLATE,PAPER),'quiethover':('#3a4045',PAPER),'blocked':('#2f3336','#8f8b82'),'danger':(INK,'#ffffff')}[state]
    if state=='press':y+=o
    else:d.rectangle((x,y+o,x+w-1,y+h+o-1),fill='#000000' if state!='normal' and state!='hover' else YELD)
    d.rectangle((x,y,x+w-1,y+h-1),fill=face)
    if state in('quiet','quiethover','blocked'):d.rectangle((x,y,x+w-1,y+h-1),outline=SEAM if state!='quiethover' else PAPER,width=2)
    if state=='danger':
        d.rectangle((x,y,x+w-1,y+h-1),outline=YEL,width=2)
        for k in range(x,x+w,16):
            d.polygon([(min(k+8,x+w-1),y),(min(k+16,x+w-1),y),(min(k+8,x+w-1),y+6),(k,y+6)],fill=YEL)
    f=F('T',size);ch=cap(f)[1];ty=y+(h-ch)//2-(9 if sub else 0)+(2 if state=='danger' else 0)
    text(im,x+w//2,ty,t,f,ink,'c')
    if sub:text(im,x+w//2,ty+ch+8,sub,F('S'),ink if state!='blocked' else '#ff8f8f','c')
def hull(im):
    d=D(im);w,h=im.size
    for x in range(0,w,160):d.line((x,0,x,h),fill='#15171a');d.line((x+1,0,x+1,h),fill='#22262a')
    for y in range(180,h,180):d.line((0,y,w,y),fill='#15171a');d.line((0,y+1,w,y+1),fill='#22262a')
def receipt(im,x,y,w,h,rows,total,head='BARGAIN BRETHREN',foot=None):
    d=D(im);d.rectangle((x+4,y+4,x+w+3,y+h),fill='#0c0d0f');d.rectangle((x,y,x+w-1,y+h),fill=PAPER)
    for k in range(x,x+w,8):d.polygon([(k,y+h),(k+8,y+h),(k+4,y+h+5)],fill=PAPER)
    text(im,x+w//2,y+10,head,F('T',13),INK,'c');yy=y+30
    d.line((x+10,yy,x+w-11,yy),fill=INK);yy+=8
    for a,b in rows:
        text(im,x+12,yy,a,F('S'),INK);text(im,x+w-12,yy,b,F('S'),INK,'r');yy+=17
    d.line((x+10,yy,x+w-11,yy),fill=INK);yy+=9
    text(im,x+12,yy+5,'TOTAL',F('T',14),INK);text(im,x+w-12,yy,total,F('T',24),INK,'r');yy+=30
    if foot:para(im,x+12,yy,w-24,foot,F('S'),'#5d574a',15)
def ticket(im,x,y,w,h,i,price=True):
    it=item(i);d=D(im);d.rectangle((x+4,y+4,x+w+3,y+h+3),fill='#0c0d0f');d.rectangle((x,y,x+w-1,y+h-1),fill=PAPER);d.polygon([(x,y),(x+10,y),(x,y+10)],fill=HULL);d.polygon([(x+w-1,y),(x+w-11,y),(x+w-1,y+10)],fill=HULL)
    tier='quest' if it['kind']=='quest_story' else it['rarity']
    d.rectangle((x+14,y+14,x+77,y+77),fill='#17191c');shape(im,x+16,y+16,SH[kind(it)],RAR[tier],3);icon(im,x+22,y+22,i,3)
    text(im,x+94,y+14,it['name'].upper(),F('T',18),INK)
    word={'gear':it.get('gear_slot','gear')}.get(it['kind'],{'component':'crafting part','monster_part':'monster part','quest_story':'story item','mod':'weapon mod'}.get(it['kind'],it['kind']))
    lab=it['rarity'].upper();lw=tw(lab,F('S'))+12;d.rectangle((x+94,y+36,x+94+lw,y+51),fill=INK);text(im,x+100,y+39,lab,F('S'),RAR[it['rarity']] if it['rarity']!='rare' else '#8d9aff');text(im,x+102+lw,y+39,word.upper(),F('S'),INK)
    para(im,x+94,y+60,w-94-(110 if price else 12),it['flavour'],F('S'),'#4a453a',15)
    if price:
        burst(d,x+w-52,y+h//2-2,50,40,13);text(im,x+w-52,y+h//2-20,str(it['recycle_bits']),F('T',28),INK,'c');text(im,x+w-52,y+h//2+10,'BITS',F('S'),INK,'c')
