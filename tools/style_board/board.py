import base64,io
from PIL import Image
from fontTools import subset
from kit import *
def b64(n):
    i=Image.open(n+'.png');i=i.resize((i.width*2,i.height*2),0).quantize(256,dither=0);b=io.BytesIO();i.save(b,'PNG',optimize=True);return 'data:image/png;base64,'+base64.b64encode(b.getvalue()).decode()
def font(n):
    o=subset.Options();o.flavor='woff2';f=subset.load_font(f'ttf/{n}-400.ttf',o);s=subset.Subsetter(o);s.populate(unicodes=range(32,127));s.subset(f);b=io.BytesIO();f.flavor='woff2';f.save(b);return base64.b64encode(b.getvalue()).decode()
im,d=new(920,236);hull(im)
text(im,16,16,'LAUNCH 1,240',F('T',40),PAPER);text(im,560,22,'Bungee 40, 28, 20, 14',F('S'),GREY);text(im,560,40,'Titles, prices, buttons. Capitals only.',F('S'),GREY)
text(im,16,78,'Cluster mortar  +18 damage',F('M'),PAPER);text(im,560,78,'Jersey 15, letters 15 px high',F('S'),GREY);text(im,560,96,'Panel titles, important text.',F('S'),GREY)
text(im,16,124,'One shell goes up. Seven come down. 34/60 slots. 0123456789',F('S'),PAPER);text(im,560,120,'Jersey 10, letters 10 px high',F('S'),GREY);text(im,560,138,'All other text. Nothing is smaller.',F('S'),GREY)
tape(im,14,172,'do not trust this scale',-1,22);text(im,560,180,'Permanent Marker, on tape only',F('S'),GREY);text(im,560,198,'Jokes and notes. Never needed to play.',F('S'),GREY)
im.save('type.png')
P=[('ffd60a','Brand yellow','The company, main buttons, prices, big events'),('14120f','Ink','Text on yellow and paper'),('f1e8d2','Paper','Shelf tickets, receipts, main text on dark'),('1b1e21','Hull','Background of each screen'),('262a2e','Plate','Panels'),('a9a59b','Grey','Second text'),('cdbd92','Tape','Crew handwriting only'),('e01e2b','Danger red','Over the limit, horde, low oxygen'),('35d6a9','Quest teal','Quests and quest items (a change)'),('c9a7ff','Bits','Your bits on the ship')]
sw=''.join(f'<li><span style="background:#{h}"></span><b>{n}</b><code>{h}</code><p>{u}</p></li>' for h,n,u in P)
def fig(n,alt,cap):return f'<figure><img src="{b64(n)}" alt="{alt}"><figcaption>{cap}</figcaption></figure>'
html=f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Style board 1: Bargain Brethren</title>
<style>
@font-face{{font-family:B;src:url(data:font/woff2;base64,{font('bungee')})}}
*{{box-sizing:border-box}}body{{margin:0;background:#1b1e21;color:#f1e8d2;font:17px/1.55 system-ui,"Segoe UI",sans-serif}}
header{{background:#ffd60a;color:#14120f;padding:36px max(5vw,20px) 44px;clip-path:polygon(0 0,100% 0,100% calc(100% - 26px),0 100%)}}
h1,h2{{font-family:B,Impact,sans-serif;font-weight:400;line-height:1.05;margin:0;text-wrap:balance}}h1{{font-size:clamp(34px,6vw,68px)}}h2{{font-size:clamp(24px,3vw,34px)}}
header p{{font-size:20px;max-width:60ch;margin:14px 0 0}}main,header>div{{max-width:1160px;margin:0 auto}}main{{padding:20px 20px 80px}}
section{{margin-top:56px}}p{{max-width:68ch;margin:10px 0}}figure{{margin:20px 0 0}}img{{display:block;width:100%;height:auto}}figcaption{{color:#a9a59b;font-size:15px;margin-top:8px;max-width:75ch}}
.sw{{list-style:none;padding:0;margin:20px 0 0;display:grid;grid-template-columns:repeat(auto-fill,minmax(200px,1fr));gap:22px 18px}}.sw span{{display:block;height:64px;border:1px solid #3d4449}}.sw b{{display:inline-block;margin:8px 8px 0 0}}.sw code{{color:#a9a59b}}.sw p{{margin:2px 0 0;font-size:15px}}
table{{border-collapse:collapse;width:100%;margin-top:16px}}th,td{{text-align:left;vertical-align:top;padding:10px 14px 10px 0;border-bottom:1px solid #3d4449}}th{{color:#a9a59b;font-weight:600}}
ol.q{{padding:26px 26px 26px 52px;margin:20px 0 0;background:#f1e8d2;color:#14120f}}.q li{{margin:0 0 12px;max-width:66ch}}.q li:last-child{{margin:0}}
@media(max-width:600px){{td,th{{display:block;border:0;padding:2px 0}}tr{{display:block;padding:12px 0;border-bottom:1px solid #3d4449}}thead{{display:none}}}}
</style></head><body>
<header><div><h1>Style board 1: Bargain Brethren</h1><p>A cheap company sold these machines as discount shop equipment. The company is gone. The crew has kept the machines alive for decades with tape and bad handwriting.</p></div></header>
<main>
<section><h2>Pod screen</h2><p>This example shows a difficult moment: you carry two items too many. Bright yellow marks the one thing to do next.</p>{fig('pod','Pod screen in the new style, with 50 of 48 slots used','All examples are drawn at 960x540 with the real icons from the game. The numbers are examples.')}
<p><b>What changed:</b> the item details are on a shelf ticket. A receipt adds up what you recycle. The recycler shows 9x3 slots and scrolls, but it shows 8x7 slots today. This makes space for the receipt.</p></section>
<section><h2>Raid HUD</h2><p>Most of the time, the HUD is plain. The company only shouts when something good happens.</p>{fig('raid1','Raid with the plain HUD','Normal fight. This is a drawing made from the game art, not a picture of the running game.')}{fig('raid2','Raid with a rank up callout','Rank up. The price burst hits the screen, stays for less than 1 second and goes. Enemy fire must always draw on top of it.')}</section>
<section><h2>Colours</h2><p>Yellow belongs to the company. Red is only for danger. Green, blue and violet are only for rarity.</p><ul class="sw">{sw}</ul></section>
<section><h2>Letters</h2>{fig('type','Four kinds of letters','These are free fonts (Open Font License and Apache License). They are not in the game yet.')}</section>
<section><h2>Buttons</h2><p>One bright yellow action button on each screen. A blocked button always tells you why.</p>{fig('buttons','Six button states','The button moves down 4 pixels when you press it, like a real shop till.')}</section>
<section><h2>Item slots</h2><p>The shape tells you the type, and the colour tells you the rarity. This is your current rule, and it does not change.</p>{fig('cells','Nine item slot states','Each state also has a mark or a pattern, so colour is never the only sign.')}</section>
<section><h2>Tickets, bursts and tape</h2>{fig('tickets','Shelf tickets, price bursts, a title sign and tape notes','Paper gives facts. Yellow bursts give prices and rewards. Tape gives jokes.')}</section>
<section><h2>Departments</h2><p>Each character has a company sign with a hand-written correction, one accent colour and one background texture.</p>{fig('signs','Four department signs','Lee and the Spacers, Mabel, the Doctor, and Bay Boss Gideon.')}</section>
<section><h2>The altar</h2><p>The company never touched this room. It has different letters, no yellow, no prices and slow movement.</p>{fig('altar','The altar in stone and blood','Mother Umbra has no department number.')}</section>
<section><h2>Movement</h2><table><thead><tr><th>Event</th><th>What moves</th><th>Time</th></tr></thead><tbody>
<tr><td>Change tab</td><td>The title sign slaps on from the left. The lists change at once.</td><td>0.12 s</td></tr>
<tr><td>Point at an item</td><td>The ticket changes at once. The price burst jumps by 2 pixels.</td><td>0.08 s</td></tr>
<tr><td>Recycle</td><td>The receipt prints line by line, and the total hits like a stamp.</td><td>0.6 s</td></tr>
<tr><td>Rank up, lucky drop</td><td>The price burst slams on, shakes once and goes.</td><td>0.9 s</td></tr>
<tr><td>Altar</td><td>Slow light only. Nothing slams.</td><td>1 s or more</td></tr></tbody></table></section>
<section><h2>Please check these</h2><ol class="q">
<li><b>Quests change from gold to teal.</b> Gold is too near to the company yellow.</li>
<li><b>Main buttons change from teal to yellow.</b> Then teal has only one meaning.</li>
<li><b>The recycler becomes smaller</b> to make space for the receipt.</li>
<li><b>The department names are my idea:</b> Hardware, Home &amp; Garden, Meat Counter and Trolley Return.</li>
<li><b>Is there too much yellow, too little, or the correct quantity?</b></li>
<li><b>Is the pod screen dirty enough?</b> It is quite clean now, so that you can read it quickly.</li></ol></section>
</main></body></html>'''
open(ROOT+'docs/plans/style-board-1.html','w').write(html);print(len(html))
