import bpy, numpy as np
def load(p):
    i=bpy.data.images.load(p,check_existing=False); i.colorspace_settings.name='Non-Color'; w,h=i.size; a=np.empty(w*h*4,np.float32); i.pixels.foreach_get(a); bpy.data.images.remove(i); return a.reshape(h,w,4)[::-1].copy()
def pad(a):
    """Clear pixels right and below until both sides are a multiple of 32 (every sheet sits on the grid)."""
    h,w=a.shape[:2]; return np.pad(a,((0,-h%32),(0,-w%32),(0,0)))
def save(a,p,grid=True):
    if grid: a=pad(a)
    h,w=a.shape[:2]; i=bpy.data.images.new('o',w,h,alpha=True); i.colorspace_settings.name='Non-Color'; i.pixels.foreach_set(a[::-1].astype(np.float32).ravel()); i.filepath_raw=p; i.file_format='PNG'; i.save(); bpy.data.images.remove(i)
def up(a,k): return a.repeat(k,0).repeat(k,1)
def paste(bg,a,x,y):
    x0,y0=max(x,0),max(y,0); x1,y1=min(x+a.shape[1],bg.shape[1]),min(y+a.shape[0],bg.shape[0])
    if x1<=x0 or y1<=y0: return
    s=a[y0-y:y1-y,x0-x:x1-x]; d=bg[y0:y1,x0:x1]; al=s[...,3:]; d[...,:3]=s[...,:3]*al+d[...,:3]*(1-al); d[...,3]=1
def canvas(w,h,c): a=np.ones((h,w,4),np.float32); a[...,:3]=c; return a
