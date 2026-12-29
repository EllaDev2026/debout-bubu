import bpy,sys,numpy as np
a=sys.argv[sys.argv.index('--')+1:]; out,cols,fond,fs=a[0],int(a[1]),a[2],a[3:]
f=[int(fond[i:i+2],16)/255 for i in(0,2,4)]; t=[]
for p in fs:
    i=bpy.data.images.load(p); w,h=i.size; i.colorspace_settings.name='Raw'; x=np.array(i.pixels[:]).reshape(h,w,4); al=x[...,3:]; x[...,:3]=x[...,:3]*al+np.array(f)*(1-al) if al.min()<1 else x[...,:3]; x[...,3]=1; t.append(x)
H=max(x.shape[0] for x in t); W=max(x.shape[1] for x in t); n=-(-len(t)//cols); g=np.ones((n*H,cols*W,4))
for k,x in enumerate(t): r=n-1-k//cols; c=k%cols; g[r*H:r*H+x.shape[0],c*W:c*W+x.shape[1]]=x
o=bpy.data.images.new('o',cols*W,n*H); o.colorspace_settings.name='Raw'; o.pixels=g.ravel(); o.filepath_raw=out; o.file_format='PNG'; o.save()
