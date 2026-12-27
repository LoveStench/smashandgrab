from kit import *
def pod():
    im,d=new(960,540);hull(im)
    # sign
    slab(d,-20,10,356,46,'#000',14);slab(d,-20,6,352,46,YEL,14)
    text(im,16,14,'POD',F('T',38),INK,slant=.18)
    text(im,136,14,'THANK YOU FOR',F('T',14),INK);text(im,136,33,'SHOPPING',F('T',14),INK);d.line((133,38,222,37),fill=INK,width=2)
    tape(im,226,27,'looting',-4,17)
    # counter
    text(im,364,12,'50/48',F('T',34),RED,slant=0,out='#000');text(im,510,14,'2 TOO MANY',F('T',14),'#ff8f8f');text(im,510,34,'Pod 48.  Stash 71 free.',F('S'),GREY)
    text(im,944,12,'1,240',F('T',22),VIO,'r');text(im,944,38,'BITS',F('S'),GREY,'r')
    # grid
    plate(im,10,64,496,304)
    X,Y=18,102
    text(im,20,76,'TAKE HOME',F('T',14),PAPER)
    fx=170
    button(im,fx,70,38,22,'ALL',size=12)
    for k,(sh) in enumerate((0,1,2,3,7,4,5,8)):
        x=fx+46+k*30;D(im).rectangle((x,70,x+25,95),fill='#17191c');shape(im,x+3,73,sh,'#a9a59b',1)
    L=['flight_recorder','rail_lance','bulk','boots_rare','armour_epic','kickback','heart_epic','star_pearl','rpg_blueprint','meat_choir','gauntlets_epic','rifle','arc_gun','shotgun','helmet_rare','nerve_rare','lure_rare','overload','tractor_coil','gyro_core','neural_cluster','gold_filament','volatile_isotope','rust_hand','glass_stare','nailgun','maw','hand_cannon','mine_layer','boots_uncommon','clot_uncommon','wide_bore','bit_sifter','servo_motor','catalyst_ampoule','glandular_sac','glass_twins','meat_jaw','saw_launcher_blueprint','plague_darts_blueprint','helmet_uncommon','sawn_off','tar_gun','long_barrel','boots_common','armour_common','scrap_plating','reagent_vial','tissue_sample','rust_finger']
    L[2]='minigun';cnt={'gyro_core':3,'neural_cluster':2,'servo_motor':8,'catalyst_ampoule':5,'glandular_sac':11,'scrap_plating':24,'reagent_vial':17,'tissue_sample':31,'rust_finger':4,'gold_filament':2,'glass_twins':3}
    for r in range(6):
        for c in range(11):
            n=r*11+c;x,y=X+c*44,Y+r*44
            if n<len(L):cell(im,x,y,L[n],cnt.get(L[n],1),'over' if n>=48 else 'sel' if n in(41,42) else 'ok')
            elif n<55 and False:cell(im,x,y)
            else:D(im).rectangle((x+16,y+18,x+23,y+21),fill='#1d2023')
    D(im).rectangle((X+3*44-2-1,Y-3,X+3*44+42,Y+42),outline=PAPER,width=2)
    ticket(im,16,378,484,92,'boots_rare')
    text(im,18,486,'RIFLE goes back to your loadout.',F('S'),PAPER);text(im,18,506,'CLICK pick   SHIFT+CLICK send across   CTRL+A all',F('S'),GREY)
    # recycler
    plate(im,516,64,434,168);text(im,528,76,'RECYCLER',F('T',14),PAPER)
    text(im,938,78,'8 in',F('S'),GREY,'r')
    R=[('scrap_plating',12),('heavy_grip',1),('quick_feed',1),('thick_nerve',1),('smg',1),('gauntlets_common',1),('glass_eye',6),('adrenal_common',1)]
    for r in range(3):
        for c in range(9):
            n=r*9+c;x,y=537+c*44-10,98+r*44
            if n<len(R):cell(im,x,y,*R[n])
            else:cell(im,x,y)
    receipt(im,528,246,232,232,[('Parts x12','24'),('Mods x3','30'),('Weapons x1','15'),('Gear x2','20'),('Monster parts x6','18'),('Unused supplies','12')],'+119',foot='No refunds. No survivors. Keep this receipt.')
    tape(im,600,500,'TILL STICKS. HIT IT.',2,15)
    button(im,784,250,160,58,'RECYCLE','normal',22)
    button(im,784,322,160,28,'BACK TO POD','quiet',12)
    button(im,784,440,160,72,'LAUNCH','blocked',22,sub='Recycle 2 more')
    return im
if __name__=='__main__':pod().save('pod.png')
