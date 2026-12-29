# Bubu couché : sur son nuage (accueil, la nuit) et dans son lit (chambre). Usage : -- dossier nuage|lit largeur [brouillon]
# Deux images par scène : le décor (avec l'ombre de Bubu) et Bubu seul, pour pouvoir changer sa couleur et le faire respirer.
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from commun import *
import bubu, random
from mathutils import Matrix
from mathutils.bvhtree import BVHTree
R=math.radians
M=lambda c,**k: mat(c,c,k.pop('rug',.6),**k)
EVEIL=False  # True : Bubu est couché mais il ne dort pas
def couche(pose_monde,poil):
    avant=set(bpy.context.scene.objects); r=bubu.construit('couche_eveil' if EVEIL else 'couche',poil); 
    feutre=M('F58A35',rug=.9); vert=M('5FA95F',rug=.9); noir=M('4A2A1C')
    # le doudou carotte
    p=[]
    c=boule((0,0,0),(.27,.23,.50),feutre); 
    for v in c.data.vertices: k=1+.32*v.co.z; v.co.x*=k; v.co.y*=k
    p.append(c)
    for sx in(-1,1): p.append(boule((sx*.09,-.235,.17),(.024,.015,.03),noir,seg=16))
    p.append(tube([(-.05,-.262,.08),(0,-.268,.05),(.05,-.262,.08)],.011,noir))
    for a in(-32,0,32): p.append(boule((.26*math.sin(R(a)),0,.58+.12*math.cos(R(a))),(.075,.06,.20),vert,(0,R(a),0),24))
    e=bpy.data.objects.new('carotte',None); bpy.context.collection.objects.link(e); bpy.context.view_layer.update()
    for o in list(bpy.context.scene.objects):
        if o in avant or o is e or o is r or o.parent: continue
        o.parent=e
    e.parent=r; e.location=(.0,-1.08,.60); e.rotation_euler=(R(14),R(38),0); e.scale=(.74,)*3
    r.rotation_euler=(0,0,0); r.matrix_world=pose_monde; bpy.context.view_layer.update()
    return [o for o in bpy.context.scene.objects if o not in avant]
def couches(s,moi,dossier,nom,fond_transparent):
    autres=[o for o in s.objects if o not in moi and o.type in('MESH','CURVE')]
    if not EVEIL:
     for o in moi: o.visible_camera=False
    s.render.film_transparent=fond_transparent; s.render.image_settings.color_mode='RGBA' if fond_transparent else 'RGB'
    if not EVEIL: s.render.filepath=os.path.join(dossier,nom+'_decor.webp'); bpy.ops.render.render(write_still=True)
    for o in moi: o.visible_camera=True
    for o in autres: o.is_holdout=True
    s.render.film_transparent=True; s.render.image_settings.color_mode='RGBA'
    s.render.filepath=os.path.join(dossier,nom+('_eveil' if EVEIL else '_bubu')+'.webp'); bpy.ops.render.render(write_still=True)
def pose(x,y,z,tilt,avance=-16,tour=0): return Matrix.Translation((x,y,z))@Matrix.Rotation(R(tour),4,'Z')@Matrix.Rotation(R(avance),4,'X')@Matrix.Rotation(R(tilt),4,'Y')@Matrix.Translation((0,0,-1.12))
def nuage(s,L,br):
    moi=couche(pose(.12,-.1,.84,-63),not br); m=M('F4F8FF',rug=.75)
    for x,y,z,r in((-1.75,.1,-.35,.62),(-1.0,-.35,-.52,.72),(-.15,-.5,-.62,.80),(.75,-.4,-.55,.76),(1.55,-.05,-.38,.66),(2.1,.15,-.5,.42),(-2.2,.15,-.55,.42),(-.6,.6,-.1,.75),(.5,.6,-.1,.75),(1.25,.5,0,.6),(-1.4,.6,.1,.6),(-.55,-.85,-.85,.5),(.45,-.85,-.85,.52),(1.2,-.6,-.9,.42),(-1.35,-.55,-.9,.42)): boule((x,y,z),(r,r*.95,r*.88),m)
    rendu(s,L,int(L*.8),16 if br else 48,force=.55,monde='C9DAFF')
    lampe((-3.5,-4.5,5),3,420,(0,0,.4),'FFF6EC'); lampe((4,-3,2),3,170,(0,0,.4),'9DB8FF'); lampe((1,4,4),2.5,300,(0,0,.4),'BFD0FF')
    camera(s,(0,-11,2.0),(-.05,0,.52),76); return moi
def ourson(x,y,z,k,c,lapin=False):
    m=M(c,rug=.95,brillance=1); cl=M('FFF0E0',rug=.95); n=M('3A242C')
    boule((x,y,z+.42*k),(.36*k,.30*k,.42*k),m); boule((x,y-.05*k,z+1.02*k),(.34*k,.30*k,.31*k),m); boule((x,y-.30*k,z+.95*k),(.14*k,.1*k,.11*k),cl)
    boule((x,y-.39*k,z+.99*k),(.04*k,.03*k,.03*k),n)
    for s in(-1,1):
        if lapin: boule((x+s*.16*k,y,z+1.55*k),(.10*k,.07*k,.36*k),m,(0,R(s*10),0)); boule((x+s*.16*k,y-.06*k,z+1.55*k),(.05*k,.03*k,.25*k),M('F6A9B6'),(0,R(s*10),0))
        else: boule((x+s*.27*k,y,z+1.27*k),(.12*k,.08*k,.12*k),m)
        boule((x+s*.12*k,y-.30*k,z+1.08*k),.035*k,n); boule((x+s*.36*k,y-.1*k,z+.5*k),(.12*k,.13*k,.26*k),m,(0,R(-s*28),0)); boule((x+s*.24*k,y-.28*k,z+.13*k),(.15*k,.24*k,.15*k),m); boule((x+s*.24*k,y-.51*k,z+.13*k),(.08*k,.03*k,.08*k),cl)
def fourrure(o,c,nb,lg):
    bubu.poil(o,nb,lg,12); st=o.modifiers[-1].particle_system.settings; st.roughness_2=.08; st.roughness_1=.05; st.brownian_factor=.04; st.radius_scale=.02
def lit(s,L,br):
    moi=couche(pose(0,-.1,.86,-62,-20),not br)
    boite((0,3.6,3),(12,.2,9),M('9C7FC4',rug=.95),.01)                                       # mur lavande
    bois=M('D9A774',rug=.5)
    for i in range(5): boite((-3.0+i*.62,2.5,2.6),(.2,.16,4.2),bois,.07)
    boite((-1.8,2.5,4.6),(3.2,.24,.28),bois,.1)
    ri=M('FFE6D8',rug=.9,emis=.18)
    for i in range(9): cyl((2.0+i*.21,3.0,3.2),.13,5.5,ri,bis=.02)
    p=[(-3.2+6.4*i/32,2.05,4.0-.42*math.sin(math.pi*(i%16)/16)) for i in range(33)]; tube(p,.014,M('FFF3E6')); amp=M('FFE3A0',emis=6)
    for q in p[1::3]: boule((q[0],q[1],q[2]-.09),.085,amp,seg=16)
    rose=mat('rosepoil','F7B4C2',.95,1.0); drap=M('FBE4EA',rug=.95)
    boite((0,.6,-.9),(9,6,1.2),drap,.4)
    a=boule((-.55,.85,.62),(2.5,1.0,1.35),rose,(R(-14),R(-8),0),64); b=boule((0,-.35,-.62),(3.6,2.1,.72),rose,seg=64)
    if not br:
        for o,n in((a,11000),(b,14000)): bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.select_set(False); fourrure(o,None,n,.14)
    ourson(1.42,1.75,.25,1.05,'D9A878'); ourson(2.12,1.6,.2,.95,'C9A8E0',True)
    # la couverture au crochet, posée sur ses pieds
    # Un drap invisible (bulle lisse autour de ses pieds + matelas) reçoit les mailles, vues depuis la caméra : le tissu reste régulier.
    bulle=boule((.34,-.2,.80),(1.17,1.14,1.12),seg=64); bpy.context.view_layer.update()
    arbres=[BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],[tuple(f.vertices) for f in o.data.polygons]) for o in(bulle,b)]
    bpy.data.objects.remove(bulle); cs=[M(c,rug=.95) for c in('F6B9C9','C9B3E6','BFE0E6','FFF3E6','F9CFA6','B9CDEB')]; base=[boule((50,50,50),(.066,.066,.052),m,seg=12).data for m in cs]
    oeil=Vector((.05,-10.5,3.7)); haut={}
    for i in range(34):
        for j in range(44):
            d=(Vector((.60+i*.082+.10*math.sin(j*.16),0,-.75+j*.066))-oeil).normalized(); h=[k for k in(t.ray_cast(oeil,d) for t in arbres) if k[0]]
            if h: haut[i,j]=min(h,key=lambda k:k[3])[0]
    for (i,j),v in haut.items():
        w=[haut[q] for q in((i+u,j+k) for u in range(-2,3) for k in range(-2,3)) if q in haut]; v=sum(w,Vector())/len(w)
        ci=(i//5+2*(j//5))%6; ci=(ci+3)%6 if (i%5==2 and j%5==2) else ci
        o=bpy.data.objects.new('m',base[ci]); o.scale=(.075,.075,.066); o.location=v+(oeil-v).normalized()*.10+Vector((0,0,.22*max(0,min(1,(.75-v.z)/.45)))); bpy.context.collection.objects.link(o)
    rendu(s,L,int(L*1.25),16 if br else 26,False,'8F7BC8',.42)
    lampe((-3.5,-5,5.5),3.5,430,(0,0,.8),'FFE9DC'); lampe((4,-4,3),3,190,(0,0,.8),'FFD0C0'); lampe((2.5,1.5,5),2,140,(0,1,1),'FFE0B0')
    camera(s,(0,-10.5,3.7),(.05,.2,1.55),70); return moi
if __name__=='__main__':
    a=args(); EVEIL='eveil' in a; a=[x for x in a if x!='eveil']; s=vide(); s.render.threads_mode='FIXED'; s.render.threads=3; br=len(a)>3; moi=globals()[a[1]](s,int(a[2]),br)
    couches(s,moi,a[0],a[1],a[1]=='nuage')
