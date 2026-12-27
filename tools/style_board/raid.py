from kit import *
A=G+'assets/art/'
def op(p):return Image.open(A+p).convert('RGBA')
def scene(seed=4,n=95):
    rnd=random.Random(seed);im,d=new(960,540,'#000')
    t=op('tiles/industrial/tech_lab_1.png')
    for y in range(17):
        for x in range(30):
            k=rnd.choices((0,1,2),(80,14,6))[0];q=t.crop((k*32,0,k*32+32,32));im.paste(q,(x*32,y*32),q)
    for x in range(30):
        k=rnd.choices((0,1,2),(80,12,8))[0];q=t.crop((k*32,32,k*32+32,64));im.paste(q,(x*32,0),q)
    d=D(im)
    for _ in range(46):
        a=rnd.random()*6.28;r=rnd.randint(70,230);x,y=480+math.cos(a)*r*1.5,290+math.sin(a)*r;s=rnd.randint(4,15)
        d.ellipse((x-s,y-s*.7,x+s,y+s*.7),fill=rnd.choice(('#6e0b14','#84101a','#5c0a11')))
        for _ in range(5):
            xx,yy=x+rnd.randint(-24,24),y+rnd.randint(-18,18);d.rectangle((xx,yy,xx+2,yy+2),fill='#84101a')
    ob=op('tiles/industrial/scifi_objects.png')
    for x,y in((150,190),(770,410)):
        q=ob.crop((96,32,160,96));im.paste(q,(x,y),q)
    def spr(p,x,y,fr,fs,ang):
        q=op(p).crop((fr*fs,0,fr*fs+fs,fs)).rotate(ang,resample=0);im.paste(q,(int(x-fs/2),int(y-fs/2)),q)
    for _ in range(n):
        a=rnd.uniform(0,6.28);r=rnd.uniform(95,300);x,y=480+math.cos(a)*r*1.55,290+math.sin(a)*r
        if not(20<x<900 and 50<y<530):continue
        spr('raid/swarmer.png' if rnd.random()<.86 else 'raid/spitter.png',x,y,rnd.randint(0,2),32,math.degrees(math.atan2(y-290,480-x))*1)
    spr('raid/brute.png',690,190,0,64,215)
    for a in (-22,-14,-6):
        for r in (60,105,150):
            q=op('raid/bullet_rifle.png').rotate(-a,expand=True,resample=0);im.paste(q,(int(480+math.cos(math.radians(a))*r),int(290+math.sin(math.radians(a))*r)),q)
    for x,y in((372,250),(420,390),(600,372),(560,170)):
        q=op('raid/enemy_shot.png');im.paste(q,(x,y),q)
    for i,x,y in(('gyro_core',540,330),('boots_rare',420,320)):
        it=item(i);shape(im,x,y,SH[kind(it)],RAR[it['rarity']],1);icon(im,x+2,y+2,i,1)
    spr('raid/player.png',480,290,0,32,14)
    return im
def bar(im,x,y,w,v,c,lab,val,ticks=()):
    d=D(im);d.rectangle((x-2,y-2,x+w+1,y+13),fill='#000');d.rectangle((x,y,x+w-1,y+11),fill='#1a1c1f');d.rectangle((x,y,x+int(w*v)-1,y+11),fill=c);d.line((x,y+1,x+int(w*v)-1,y+1),fill='#ffffff')
    for t in ticks:d.line((x+int(w*t),y,x+int(w*t),y+11),fill='#000')
    text(im,x+w+8,y+1,val,F('S'),'#fff',out='#000')
def hud(im,rank='B',lvl=.72,event=None):
    d=D(im);W='#ffffff'
    d.rectangle((0,0,196,72),fill='#101214');d.rectangle((806,0,960,54),fill='#101214');bar(im,14,12,132,.68,'#e8453c','HP','68');bar(im,14,32,132,.55,'#7fe0ff','O2','2:14',(.1,.25,.5))
    x=14
    for i,n in(('stim',2),('grenade',4)):
        icon(im,x,52,i,1);text(im,x+20,55,str(n),F('S'),W,out='#000');x+=44
    text(im,926-26,12,'346',F('T',20),VIO,'r',out='#000');text(im,846,17,'BITS',F('S'),W,'r',out='#000')
    text(im,926-26,36,'512',F('T',14),PAPER,'r',out='#000');text(im,846,38,'HAUL',F('S'),W,'r',out='#000')
    # guns
    g=Image.open(G+'assets/art/loot/gun_looks.png').convert('RGBA');import json as _j
    for k,(fr,nm,am) in enumerate(((0,'RIFLE','142'),(2,'SHOTGUN','18'))):
        y=486+k*0;xx=14+k*186;q=g.crop((fr*56,0,fr*56+56,24))
        if k==0:q=q.resize((112,48),0)
        im.paste(q,(xx,y-6 if k==0 else y+12),q)
        text(im,xx+(118 if k==0 else 62),y+(12 if k==0 else 20),am,F('T',20 if k==0 else 12),W if k==0 else GREY,out='#000')
    # threat tube
    X,Y,H=926,60,380;d.rectangle((X-3,Y-3,X+20,Y+H+2),fill='#000');d.rectangle((X,Y,X+17,Y+H-1),fill='#1a1c1f')
    col={'C':'#d8dce6','B':'#8fe388','A':'#ffcc33','S':'#ff8a1e'}[rank];top=Y+int(H*(1-lvl));d.rectangle((X,top,X+17,Y+H-1),fill=col)
    for y in range(top+8,Y+H,22):d.rectangle((X,y,X+17,y+3),fill='#fff')
    for v,r in((.30,'B'),(.60,'A'),(.85,'S')):
        y=Y+int(H*(1-v));d.rectangle((X-3,y,X+20,y+1),fill='#000');text(im,X-8,y-4,r,F('S'),W,'r',out='#000')
    text(im,X+18,Y+H+12,rank,F('T',46),col,'r',out='#000',ow=3);text(im,X-28,Y+H+20,'LOOT',F('S'),W,'r',out='#000');text(im,X-28,Y+H+35,{'C':'x1','B':'x1.5','A':'x2','S':'x3'}[rank],F('T',14),W,'r',out='#000')
    if event:
        burst(d,480,84,124,52,16,YEL,INK,.84,.05);text(im,480,60,'RANK A',F('T',28),INK,'c',slant=.12);
        text(im,480,94,'ALL LOOT x2',F('T',12),INK,'c')
        # toast
        X,Y=690,96;d.polygon([(X,Y),(X+196,Y),(X+196,Y+40),(X,Y+40),(X-10,Y+20)],fill=PAPER);D(im).rectangle((X+4,Y+3,X+37,Y+36),fill='#17191c');shape(im,X+11,Y+10,2,RAR['rare'],1);icon(im,X+13,Y+12,'boots_rare',1);text(im,X+46,Y+9,'THRUSTER BOOTS',F('S'),INK);text(im,X+46,Y+23,'Rare boots',F('S'),'#4a453a')
    return im
if __name__=='__main__':
    hud(scene(),'B',.52).save('raid1.png');hud(scene(),'A',.64,1).save('raid2.png')
