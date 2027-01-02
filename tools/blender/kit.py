"""Model -> role-ramp pixel sprite. 1 unit = 32 px. Two renders: which role/part, and how lit."""
import bpy, math, json, os, tempfile
import numpy as np
from mathutils import Vector
from pixels import *
SS=8; TMP=tempfile.mkdtemp(prefix='sg_blender_')
REPO=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','godot','')
BIO=json.load(open(REPO+'data/tile_recolour.json'))['biomes']
ROLES=['none','body','metal','wall','core','hazA','hazB','void','skin','plate','eye','accent','claw','armA','armB','suit','visor','gun','trim','flame','skin2','bone','maw','mag','steel','liquid','thing','glint',
  'floor','seam','inset','roof','glass','meat','vein','pus','wood','lampR','lampG','bit','ship','ship2','char','fire','screen','red','green','yellow','sign','paint','mould','mouldvein','tier0','tier1','tier2','tier3','gut','purple','face','hair','worn']
def _flat(low,flat,hi): return [low]*4+[flat]*3+[hi]
# Floors stay dark and nearly flat, so creatures read on them: one tone for the plate, one for its lit edge.
WORLD=dict(
  industrial=dict(floor=_flat('16171a','24262a','2d3035'),seam=['121316'],inset=_flat('121316','1d1f23','292c31'),roof=['08080a']*4+['0f1012']*3+['16171a'],glass=['0c0d10','14161a','20242a','3a4048'],meat=['1e0e14','2a1218','3e1a26','4c2833','5e3440','6c3e48','7e4a52'],screen=['ffae2a']),
  science=dict(floor=_flat('434a53','535b65','5e6771'),seam=['3c434c'],inset=_flat('3c434c','4a525b','59626c'),roof=['0a0c10']*4+['151920']*3+['20262e'],glass=['0a1614','122824','1c4038','4a8a7c'],meat=['1e0e14','2a1218','3e1a26','4c2833','5e3440','6c3e48','7e4a52'],screen=['6ff0c4']),
  flesh=dict(floor=_flat('121416','1c2023','272c30'),seam=['0f1113'],inset=_flat('0f1113','181b1e','22262a'),roof=['070506']*4+['120b0e']*3+['1c1216'],glass=['0c0608','180c10','28141a','4a2830'],meat=['1e0e14','2a1218','3e1a26','4c2833','5e3440','6c3e48','7e4a52'],screen=['f08070']),
  biodome=dict(floor=_flat('141a14','1f281e','28332a'),seam=['0f140f'],inset=_flat('0f140f','182018','212b22'),roof=['060906']*4+['0c110c']*3+['131a13'],glass=['0e2420','16382e','245240','5c9478'],meat=['0e2412','16381a','225224','34702c','4c9036','72b044','a4d05c'],screen=['c8ff6a']))
# Roles that mean something else in one biome: in the Biodome what is flesh elsewhere is leaf, and blood is petal.
OVER=dict(biodome={k:v.split() for k,v in dict(vein='2a1c10 463018',liquid='123a3c 1c5a58 2e8078 62b8a0',green='16381a 2a5e24 46862e 74b040 a8d85c',red='7a2c40 b04a5c dc7c84 f4b4ac',wood='2c1e12 463018 64482a 826440',
  pus='a07820 d0a838 f0d468 fff4b8',purple='5a2a58 8a4684 b870a8 e0a8cc',skin='1c2a10 34481a 567028 82983c b4c05c',skin2='3c2412 64401e 926432 c0925a',bone='8a7c50 c4b684 f0e6bc',maw='140a08 2c1210 4a1c18',mould='1a2a18 1e3019 24391c 2c4420',mouldvein='3a5626 4c6c2e').items()})
def hx(c): return tuple(int(c[i:i+2],16)/255 for i in (0,2,4))
def ramps(biome='industrial'):
    b=BIO[biome]; r={k:b[k] for k in ('body','metal','wall','void','accent')}
    core={'industrial':['8a3208','ff8a1f','ffc24a','fff0b0'],'science':['1a4a40','3aa890','6ff0c4','d8fff4'],'flesh':['4a1420','8a2a34','f08070','ffd0b0'],'biodome':['3a6a10','8ac82a','c8ff6a','f4ffd0']}[biome]
    r.update(core=core,hazA=['8a6a08','c79a0a','ffd60a'],hazB=['14130f','1c1f23'],
      skin=['2a120e','4a2218','6b3626','87492f','a8653f'],plate=['30353d','4a515c','6c7580','949ea8','c0c8d0'],eye=['ffd23f'],armA=['2c4054','44617b','6488a4','8fb2c9','c4dde9'],armB=['5c5346','857a68','b0a48c','d6cbb2','f1e8d2'],suit=['14171c','20252d','303842'],visor=['1f7f9c','7fe0ff','d8f8ff'],gun=['15171b','2a2e35','454b55','6b737f'],skin2=['2a120e','4a2218','6b3626'],bone=['6a5a48','a8957a','e0d0b0'],maw=['0c0405','1a0a0a','3a1016'],mag=['c21fb8','ff3df2'],steel=['30353d','4a515c','6c7580','949ea8','c0c8d0'],trim=['a8641a','ffae2a'],flame=['ff8a1e','ffcc33','fff6c8'],claw=['6a5a48','a8957a','e0d0b0'],
      liquid=['1f4a48','357a74','5aa89e','7fd4c8'],thing=['1a1020','2c1d2e','4a3350','7a5a7c'],glint=['d8fff6'],
      **WORLD[biome],vein=['3e1a26','5a2432'],pus=['8a5a18','c79a2a','e8c040','fff0a0'],wood=['3a2412','5a3a1e','7d5a32','94703f'],lampR=['ff4a3a'],lampG=['8fe388'],bit=['4a2a80','7a4ac8','a66bff','d8c0ff'],
      ship=['3a4a66','5a6f94','7f97bd','a4b8d8','cfdcf0'],ship2=['22304a','34466a','4a608c','6078a4'],char=['0a0a0c','16161a','24242a'],fire=['a83208','ff6a14','ffae2a','ffe27a','fff6c8'],red=['5a1014','8a1a1e','b8282a','d84a40'],green=['2a4a1e','4a7a30','74a848','a8d878'],yellow=['7a5a08','b88c10','ffd60a','ffe860'],mould=['180c10','1e0f15','26141b','2e1821'],mouldvein=['34202a','3c2630'],sign=['f1e8d2'],tier0=['5c5c56','8c8c84','c8c8c0','e8e8e0'],tier1=['1f5a24','349a3a','5be05b','b0f8a8'],tier2=['24307a','3a4ac8','5a6cff','a0b0ff'],tier3=['4a2a80','7a4ac8','a66bff','dcc4ff'],gut=['5a2438','8a3a50','b85a6c','e08a8a','f8c0b4'],purple=['2c1838','4a2a5a','7a4a8c','a878b4'],face=['7a4a34','b07858','d9a77f','f0c8a0'],hair=['1e1410','3a281e','5a4030'],worn=['3a352c','4c4639','615947','756b56'],paint=['5c4c1c'])
    r.update(OVER.get(biome,{})); return {k:[hx(c) for c in v] for k,v in r.items()}
class Kit:
    def __init__(s):
        bpy.ops.wm.read_factory_settings(use_empty=True); s.sc=bpy.context.scene; s.obs=[]; sc=s.sc
        sc.render.engine='CYCLES'; sc.cycles.use_denoising=False; sc.cycles.pixel_filter_type='BOX'; sc.cycles.filter_width=.01
        sc.render.film_transparent=True; sc.view_settings.view_transform='Raw'; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
        sc.render.dither_intensity=0
        w=bpy.data.worlds.new('w'); sc.world=w; w.color=(.3,.3,.3); s.world=w
        s.cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.cam.data.type='ORTHO'; sc.collection.objects.link(s.cam); sc.camera=s.cam
        l=bpy.data.lights.new('sun','SUN'); l.angle=.05; s.sun=bpy.data.objects.new('sun',l); sc.collection.objects.link(s.sun)
    def add(s,role,part=None,smooth=False):
        o=bpy.context.object; s.reg(o,role,part)
        if smooth: 
            for p in o.data.polygons: p.use_smooth=True
        return o
    def reg(s,o,role,part): s.obs.append((o,role,part if part is not None else len(s.obs)+1))
    def box(s,size,loc,role,rz=0,ry=0,part=None):
        bpy.ops.mesh.primitive_cube_add(size=1,location=loc,rotation=(0,ry,rz)); bpy.context.object.scale=size; return s.add(role,part)
    def cyl(s,r,h,loc,role,v=24,r2=None,rot=(0,0,0),part=None):
        """loc = bottom centre when upright"""
        l=Vector(loc)+(Vector((0,0,h/2)) if rot==(0,0,0) else Vector())
        rr=(rot[0],rot[1],math.pi/v) if rot==(0,0,0) else rot
        bpy.ops.mesh.primitive_cone_add(vertices=v,radius1=r,radius2=r if r2 is None else r2,depth=h,location=l,rotation=rr); return s.add(role,part)
    def plate(s,size,loc,role,rz=0,bev=.05,ry=0):
        o=s.box(size,loc,role,rz,ry); bpy.context.view_layer.objects.active=o; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        m=o.modifiers.new('b','BEVEL'); m.width=bev; m.segments=1; m.limit_method='NONE'; return o
    def ball(s,size,loc,role,rz=0,part=None):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,radius=1,location=loc,rotation=(0,0,rz)); bpy.context.object.scale=size; return s.add(role,part,True)
    def ring(s,R,r,z,role): bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=32,minor_segments=8,location=z if isinstance(z,tuple) else (0,0,z)); return s.add(role)
    def pipe(s,pts,r,role,part=None):
        cu=bpy.data.curves.new('p','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; sp=cu.splines.new('POLY'); sp.points.add(len(pts)-1)
        for p,c in zip(sp.points,pts): p.co=(*c,1)
        o=bpy.data.objects.new('p',cu); s.sc.collection.objects.link(o); s.reg(o,role,part); return o
    def _nodes(s):
        m=bpy.data.materials.new('m'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); out=t.nodes.new('ShaderNodeOutputMaterial'); return m,t,out
    def idmat(s,role,part):
        m,t,out=s._nodes(); e=t.nodes.new('ShaderNodeEmission'); t.links.new(e.outputs[0],out.inputs['Surface'])
        r=ROLES.index(role) if role!='hazard' else ROLES.index('hazA')
        e.inputs['Color'].default_value=(r*4/255,part/255,0,1)
        if role=='hazard':
            g=t.nodes.new('ShaderNodeNewGeometry'); x=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(g.outputs['Position'],x.inputs[0])
            def M(op,a,b):
                n=t.nodes.new('ShaderNodeMath'); n.operation=op
                for i,v in enumerate((a,b)):
                    if isinstance(v,(int,float)): n.inputs[i].default_value=v
                    else: t.links.new(v,n.inputs[i])
                return n.outputs[0]
            f=M('FRACT',M('MULTIPLY',M('ADD',M('ADD',x.outputs[0],x.outputs[2]),20),2.67),0); k=M('MULTIPLY',M('GREATER_THAN',f,.5),4/255)
            c=t.nodes.new('ShaderNodeCombineXYZ'); t.links.new(M('ADD',k,r*4/255),c.inputs[0]); c.inputs[1].default_value=part/255; t.links.new(c.outputs[0],e.inputs['Color'])
        return m
    def shmat(s,role,phase):
        m,t,out=s._nodes()
        if role in('core','eye','flame','fire'):
            e=t.nodes.new('ShaderNodeEmission'); lw=t.nodes.new('ShaderNodeLayerWeight'); lw.inputs['Blend'].default_value=.5
            n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=3.2; mp=t.nodes.new('ShaderNodeMapping'); g=t.nodes.new('ShaderNodeNewGeometry')
            t.links.new(g.outputs['Position'],mp.inputs[0]); mp.inputs['Location'].default_value=(0,0,phase); t.links.new(mp.outputs[0],n.inputs['Vector'])
            a=t.nodes.new('ShaderNodeMath'); a.operation='MULTIPLY_ADD'; t.links.new(lw.outputs['Facing'],a.inputs[0]); a.inputs[1].default_value=-1.25
            b=t.nodes.new('ShaderNodeMath'); b.operation='MULTIPLY_ADD'; t.links.new(n.outputs[0],b.inputs[0]); b.inputs[1].default_value=2.6; b.inputs[2].default_value=-.22
            t.links.new(b.outputs[0],a.inputs[2]); p=t.nodes.new('ShaderNodeMath'); p.operation='POWER'; p.use_clamp=True; t.links.new(a.outputs[0],p.inputs[0]); p.inputs[1].default_value=2
            t.links.new(p.outputs[0],e.inputs['Color']); t.links.new(e.outputs[0],out.inputs['Surface'])
        else:
            d=t.nodes.new('ShaderNodeBsdfDiffuse'); d.inputs[0].default_value=(.8,.8,.8,1); t.links.new(d.outputs[0],out.inputs['Surface'])
        return m
    def _render(s,fn,W,H,samples):
        s.sc.render.resolution_x=W; s.sc.render.resolution_y=H; s.sc.cycles.samples=samples; s.sc.render.filepath=TMP+'/_'+str(os.getpid())+fn+'.png'
        bpy.ops.render.render(write_still=True); a=load(s.sc.render.filepath); os.remove(s.sc.render.filepath); return a
    def _mats(s,f):
        for o,role,part in s.obs: o.data.materials.clear(); o.data.materials.append(f(role,part))
    def shoot(s,w,h,view='raid',light=(-.55,-.55,1.0),phase=0.,spill=None,yoff=0.,size=1.,xoff=0.):
        """raid: 45 degree ortho stretched by sqrt2, so floors stay square and fronts keep full height. top: straight down."""
        W=w*SS; k=math.sqrt(2) if view=='raid' else 1; H=round(h*SS/k)
        c=s.cam; c.data.ortho_scale=max(w/32,H/SS/32)/size
        if view=='raid': c.rotation_euler=(math.pi/4,0,0); d=Vector((0,-1,1)).normalized(); c.location=Vector((0,0,yoff))+d*20
        else: c.rotation_euler=(0,0,0); c.location=(xoff,0,20)
        L=Vector(light).normalized(); s.sun.rotation_euler=L.to_track_quat('Z','Y').to_euler()
        s.sun.data.energy=0; s.world.color=(0,0,0); s._mats(s.idmat); ids=s._render('id',W,H,1)
        s.sun.data.energy=2.6; s.world.color=(.22,)*3; s._mats(lambda r,p:s.shmat(r,phase)); sh=s._render('sh',W,H,24)
        sp=np.zeros(sh.shape[:2])
        if spill:
            s.sun.data.energy=0; s.world.color=(0,)*3; l=bpy.data.lights.new('g','POINT'); l.energy=spill[1]; l.shadow_soft_size=.1; o=bpy.data.objects.new('g',l); o.location=spill[0]; s.sc.collection.objects.link(o)
            hid=[x for x,r,_ in s.obs if r=='core']
            for x in hid: x.visible_shadow=False
            sp=s._render('sp',W,H,24)[...,0]; bpy.data.objects.remove(o)
        ys=np.minimum((np.arange(h*SS)/k).astype(int),H-1)
        bpy.context.view_layer.update(); top={p:max((o.matrix_world@Vector(c)).z for c in o.bound_box) for o,_,p in s.obs}
        return dict(top=top if view=='top' else None,role=np.round(ids[ys][...,0]*255/4).astype(int),part=np.round(ids[ys][...,1]*255).astype(int),a=ids[ys][...,3]>.5,sh=sh[ys][...,0],sp=sp[ys],w=w,h=h)
def pix(b,R,outline='0c0c0e',lines=True,spill=False,gain=1.):
    w,h=b['w'],b['h']; out=np.zeros((h,w,4),np.float32); part=np.zeros((h,w),int); rolem=np.zeros((h,w),int); idx=np.zeros((h,w),int); spm=np.zeros((h,w))
    for y in range(h):
        for x in range(w):
            q=(slice(y*SS,y*SS+SS),slice(x*SS,x*SS+SS)); a=b['a'][q]
            if a.mean()<.5: continue
            key=(b['part'][q]*100+b['role'][q])[a]; v,n=np.unique(key,return_counts=True)
            if ((v%100)==10).any() and n[(v%100)==10][0]>12: kk=v[(v%100)==10][0]
            else: kk=v[n.argmax()]
            m=a&((b['part'][q]*100+b['role'][q])==kk); ro=ROLES[kk%100]; r=R[ro]; l=math.sqrt(max(b['sh'][q][m].mean(),0))*gain
            if ro in('core','flame','fire'): l=l
            else: l=(l-(.42 if ro=='plate' else .30))/(.56 if ro=='plate' else .62)
            idx[y,x]=min(max(int(l*len(r)),0),len(r)-1); part[y,x]=kk//100; rolem[y,x]=kk%100; spm[y,x]=b['sp'][q][m].mean()
    solid=part>0
    warm=[hx(c) for c in ('2e1d12','6a4126','a06a40','ffae2a')]
    for y in range(h):
        for x in range(w):
            if not solid[y,x]: 
                if outline and any(0<=y+j<h and 0<=x+i<w and solid[y+j,x+i] for j,i in((0,1),(0,-1),(1,0),(-1,0))): out[y,x]=(*hx(outline),1)
                continue
            ro=ROLES[rolem[y,x]]; r=R[ro]; i=idx[y,x]
            # where one part ends above/left of another, drop a tone so shapes separate
            if b['top'] and ro not in('eye','flame','visor'):
                T=b['top']; me=T[part[y,x]]
                if any(0<=y+j<h and 0<=x+q<w and solid[y+j,x+q] and part[y+j,x+q]!=part[y,x] and T[part[y+j,x+q]]>me+.02 for j,q in((0,1),(0,-1),(1,0),(-1,0))): i=max(i-1,0)
            elif lines and ro not in('core','eye') and y>0 and solid[y-1,x] and part[y-1,x]!=part[y,x] and ROLES[rolem[y-1,x]]!='core': i=max(i-1,0)
            c=r[i]
            if spill and ro in('body','metal','plate') and spm[y,x]>.42: c=warm[min(int((math.sqrt(spm[y,x])-.55)*5),3)]
            out[y,x]=(*c,1)
    return out
