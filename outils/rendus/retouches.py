# Petites retouches des rendus. Usage : -- dossier_rendus dossier_assets
import bpy,sys,numpy as np
f,a=sys.argv[sys.argv.index('--')+1:]
def lit(p):
    i=bpy.data.images.load(p); i.colorspace_settings.name='Raw'; w,h=i.size; return np.array(i.pixels[:]).reshape(h,w,4)
def ecrit(x,p):
    h,w=x.shape[:2]; i=bpy.data.images.new('o',w,h,alpha=True); i.colorspace_settings.name='Raw'; i.pixels=np.clip(x,0,1).ravel(); s=bpy.context.scene
    s.view_settings.view_transform='Raw'; s.render.image_settings.file_format='WEBP'; s.render.image_settings.quality=90; s.render.image_settings.color_mode='RGBA'; i.save_render(p,scene=s)
# Clin d'œil dans l'eau : le visage aux yeux fermés de « clin », posé sur « flotte ».
b,c=lit(f+'/flotte.webp'),lit(a+'/bubu/clin.webp'); h,w=b.shape[:2]; y,x=np.mgrid[0:h,0:w]; x=x/w; y=1-y/h
m=np.zeros((h,w))
for cx in(.40,.585): m=np.maximum(m,np.clip(1.6-np.hypot((x-cx)/.062,(y-.515)/.055)*1.1,0,1))
ecrit(b*(1-m[...,None])+c*m[...,None],f+'/flotte_clin.webp')
# Bubu endormi un peu plus clair, et la bulle du jour plus légère.
n=lit(f+'/nuage_bubu.webp'); n[...,:3]=n[...,:3]**.80*1.02; ecrit(n,f+'/nuage_bubu.webp')
for q in('bubu','decor'): z=lit(f+f'/lit_{q}.webp'); z[...,:3]=z[...,:3]**.86; ecrit(z,f+f'/lit_{q}.webp')
for q in('arriere','devant'): z=lit(f+f'/flaque_{q}.webp'); z[...,:3]=z[...,:3]*.70+np.array([1,.93,.89])*.30; ecrit(z,f+f'/flaque_{q}.webp')
# Bubu couché, éveillé : l'image du dodo, avec seulement les yeux ouverts pris dans « lit_eveil ».
import os
if os.path.exists(f+'/lit_eveil.webp'):
    b,c=lit(a+'/scenes/lit_bubu.webp'),lit(f+'/lit_eveil.webp'); h,w=b.shape[:2]; y,x=np.mgrid[0:h,0:w]; x=x/w*600; y=(1-y/h)*750; m=np.zeros((h,w))
    for cx,cy in((268,398),(225,485)): m=np.maximum(m,np.clip((34-np.hypot(x-cx,y-cy))/8,0,1))
    ecrit(b*(1-m[...,None])+c*m[...,None],a+'/scenes/lit_eveil.webp')
