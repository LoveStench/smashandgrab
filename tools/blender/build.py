"""One job per run: blender -b --factory-startup -P build.py -- <job> <out folder>. See build.ps1."""
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
job,out=sys.argv[-2:]; name=job
import world
if job in world.JOBS: world.build(job,out); sys.exit()
import space
if job in space.JOBS: space.build(job,out); sys.exit()
import frontend, items, crew
for m in(frontend,items,crew):
    if job in m.JOBS: m.build(job,out); sys.exit()
if job=='player': import hero; a=hero.sheet()
elif job=='gore_splats': import gore; a=gore.splat_sheet()
elif job=='gore_pieces': import gore; a=gore.piece_sheet()
elif job=='prizes': import props; a=props.prize_sheet()
elif job=='heart': import props; a=props.heart_sheet()
else: import creatures; a=creatures.sheet(job)
save(a,os.path.join(os.path.abspath(out),name+'.png')); print('BUILT',name,a.shape[1],'x',a.shape[0])
