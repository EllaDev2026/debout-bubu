# L'icône : la tête de Bubu sur un fond lavande et pêche.
import bpy,numpy as np,sys
app=sys.argv[-1]
i=bpy.data.images.load(app+'/assets/bubu/repos.webp'); i.colorspace_settings.name='Raw'; w,h=i.size; b=np.array(i.pixels[:]).reshape(h,w,4)
N=512; y,x=np.mgrid[0:N,0:N]/N; t=(x+y)[...,None]/2
fond=np.array([0xB9,0x81,0xC8])/255*t+np.array([0xFA,0xC3,0x8E])/255*(1-t)
k=.86; cx,cy=w/2,h*.56; gx=((x-.5)*N/k+cx).astype(int); gy=((y-.5)*N/k+cy).astype(int); ok=(gx>=0)&(gx<w)&(gy>=0)&(gy<h)
p=b[np.clip(gy,0,h-1),np.clip(gx,0,w-1)]*ok[...,None]; a=p[...,3:]; rgb=p[...,:3]*a+fond*(1-a)
def sauve(f,n):
    o=bpy.data.images.new('o',N,N); o.colorspace_settings.name='Raw'; o.pixels=np.dstack([rgb,np.ones((N,N))]).ravel(); o.scale(n,n); o.filepath_raw=f; o.file_format='PNG'; o.save()
for d,n in(('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)): sauve(f'{app}/android/app/src/main/res/mipmap-{d}/ic_launcher.png',n)
for n in(192,512): sauve(f'{app}/web/icons/Icon-{n}.png',n); sauve(f'{app}/web/icons/Icon-maskable-{n}.png',n)
sauve(app+'/web/favicon.png',48)
