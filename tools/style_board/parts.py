from kit import *
def buttons():
    im,d=new(920,150);hull(im)
    for i,(s,t) in enumerate((('normal','Ready'),('hover','Mouse on it'),('press','Pressed'),('quiet','Second action'),('blocked','Blocked'),('danger','Destroys something'))):
        x=16+i*150;button(im,x,34,136,50,{'quiet':'CLEAR','blocked':'LAUNCH','danger':'DELETE'}.get(s,'RECYCLE'),s,16,sub='2 too many' if s=='blocked' else None);text(im,x+68,110,t,F('S'),GREY,'c')
    return im
def cells():
    im,d=new(920,96);hull(im)
    for i,(s,t,it,n) in enumerate((('ok','Normal','servo_motor',8),('sel','Picked','rifle',1),('over','Pod full','boots_rare',1),('blocked','Stash full','maw',1),('ok','Empty',None,1),('ok','Blueprint','rpg_blueprint',1),('ok','Quest item','flight_recorder',1),('ok','Monster part','meat_choir',1),('ok','Mod','kickback',1))):
        x=40+i*100;cell(im,x,14,it,n,s);text(im,x+20,68,t,F('S'),PAPER,'c')
    return im
def tickets():
    im,d=new(920,240);hull(im)
    ticket(im,16,16,436,92,'boots_rare');ticket(im,16,126,436,92,'meat_mother')
    burst(d,560,66,72,50,15);text(im,560,46,'60',F('T',40),INK,'c')
    burst(d,560,176,72,46,15);text(im,560,160,'RANK S',F('T',22),INK,'c',slant=.12);text(im,560,186,'LOOT x3',F('S'),INK,'c')
    slab(d,660,22,230,34,YEL,10);text(im,682,31,'STASH',F('T',22),INK,slant=.18)
    tape(im,668,78,'OUT OF ORDER SINCE ALWAYS',-2,14);tape(im,690,124,'do NOT feed it',3,18);tape(im,668,176,'Lee fixed this. Ask Lee.',-1,14)
    return im
DEP=[('AISLE 1','HARDWARE','Lee. knock first.','#7fa3b5','tread'),('AISLE 2','HOME & GARDEN','GUNS',"#b9804f",'peg'),('AISLE 3','MEAT COUNTER','the Doctor is IN','#e2a59b','tile'),('AISLE 4','TROLLEY RETURN','launch bay. mind the trolley','#97a562','chev')]
def signs():
    im,d=new(920,300);hull(im)
    for i,(a,t,n,c,tx) in enumerate(DEP):
        x=16+(i%2)*450;y=14+(i//2)*144;w,h=436,126;plate(im,x,y,w,h,riv=False);k=Image.new('RGB',(w-2,h-2),PLATE);e=D(k)
        if tx=='tread':
            for yy in range(0,h,12):
                for xx in range(0,w,24):
                    o=12 if (yy//12)%2 else 0;e.line((xx+o,yy+6,xx+o+6,yy),fill='#33393e',width=2)
        if tx=='peg':
            for yy in range(6,h,12):
                for xx in range(6,w,12):e.rectangle((xx,yy,xx+2,yy+2),fill='#171a1d')
        if tx=='tile':
            for yy in range(0,h,20):e.line((0,yy,w,yy),fill='#33393e')
            for xx in range(0,w,20):e.line((xx,0,xx,h),fill='#33393e')
        if tx=='chev':
            for xx in range(-h,w,36):e.polygon([(xx,h),(xx+12,h),(xx+12+h,0),(xx+h,0)],fill='#2c3135')
        im.paste(k,(x+1,y+1));d=D(im);d.line((x+60,y,x+60,y+14),fill='#6b747a',width=2);d.line((x+330,y,x+330,y+14),fill='#6b747a',width=2)
        slab(d,x+14,y+18,390,50,'#000',10);slab(d,x+14,y+14,390,50,c,10);slab(d,x+14,y+14,84,50,YEL,10)
        text(im,x+34,y+25,a.split()[0],F('S'),INK);text(im,x+40,y+38,a.split()[1],F('T',20),INK);text(im,x+118,y+29,t,F('T',24),INK)
        tape(im,x+118,y+72,n,-2 if i%2 else 2,20)
    return im
def altar():
    im,d=new(920,220,'#0b0909')
    rnd=random.Random(3)
    for _ in range(900):
        x,y=rnd.randint(0,919),rnd.randint(0,219);d.point((x,y),fill=rnd.choice(('#171212','#1d1616','#120e0e')))
    cx,cy,R=190,110,92;d.ellipse((cx-R-8,cy-R-8,cx+R+8,cy+R+8),fill='#1a1614');d.ellipse((cx-R,cy-R,cx+R,cy+R),fill='#221c1a')
    p=[(cx+math.cos(-1.57+i*6.283/5)*R*.86,cy+math.sin(-1.57+i*6.283/5)*R*.86) for i in range(5)]
    for i in range(5):d.line((*p[i],*p[(i+2)%5]),fill='#7a0f18',width=3)
    for i,(x,y) in enumerate(p):
        d.ellipse((x-20,y-20,x+20,y+20),fill='#0b0909',outline='#6e5f52',width=2)
        if i<3:icon(im,int(x-16),int(y-16),('rust_saint','glass_prophet','meat_choir')[i],2)
    f=F('H',22);J=ImageFont.truetype('ttf/jacquard-24-400.ttf',48)
    text(im,360,48,'Lay down what you miss, dear.',J,'#b9a58f');text(im,362,104,'Two places are empty. The altar is patient.',F('M'),'#8f7d6d');text(im,362,146,'No yellow. No prices. No jokes.',F('S'),'#6f6257')
    return im
if __name__=='__main__':
    for n in('buttons','cells','tickets','signs','altar'):globals()[n]().save(n+'.png')
    s=Image.new('RGB',(920,850));y=0
    for n in('buttons','cells','tickets','signs'):
        i=Image.open(n+'.png');s.paste(i,(0,y));y+=i.height+10
    s.save('sheet.png')
