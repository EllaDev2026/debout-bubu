# La maison de Bubu. Usage : -- dossier largeur hauteur salon_jour salon_nuit chambre_jour ...
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from commun import *
import random
R=math.radians
M=lambda c,**k: mat(c,c,k.pop('rug',.6),**k)
def plante(x,y,k=1):
    cyl((x,y,.32*k),.30*k,.62*k,M('FFF3E6'),bis=.06,r2=.40*k); cyl((x,y,.17*k),.31*k,.26*k,M('F2A07B'),bis=.05,r2=.345*k)
    for i,(a,b,l) in enumerate(((0,8,1.0),(70,34,.85),(150,38,.8),(215,30,.95),(290,36,.85),(330,16,1.15))):
        f=boule((0,0,0),(.21*k,.05*k,.42*k),M('7DBF7F' if i%2 else '69AE74'),seg=24); d=Vector((math.sin(R(b))*math.cos(R(a)),math.sin(R(b))*math.sin(R(a)),math.cos(R(b))))
        f.location=Vector((x,y,.62*k))+d*l*k*.8; f.rotation_euler=(0,R(b)*(1 if math.cos(R(a))>0 else -1),R(8*i)); tube([(x,y,.6*k),tuple(Vector((x,y,.62*k))+d*l*k*.6)],.025*k,M('69AE74'))
def fenetre(x,z,l,h,nuit,y=2.9):
    boite((x,y+.12,z),(l,.02,h),M('2B2A5E' if nuit else 'A9D8EE',emis=.55 if nuit else .75),.005)
    if nuit:
        boule((x+l*.24,y+.04,z+h*.24),(.17,.03,.17),M('FFE3A0',emis=1.1),seg=24); random.seed(4)
        for _ in range(16): boule((x+random.uniform(-.45,.45)*l,y+.06,z+random.uniform(-.1,.45)*h),.018,M('FFF6D8',emis=2),seg=8)
    else: 
        boule((x+l*.24,y+.04,z+h*.2),(.2,.03,.2),M('FFC861',emis=.9),seg=24)
        for a,b,r in((-.3,.2,.14),(-.2,.24,.18),(-.08,.2,.13)): boule((x+a*l,y+.04,z+b*h),(r,.03,r*.8),M('FFFFFF',emis=.7),seg=20)
    v=M('3E5A66' if nuit else '8CC79A',emis=.25); boite((x,y+.08,z-h*.42),(l*.98,.03,h*.16),v,.01)
    for a,r in((-.27,.21),(.06,.25),(.3,.18)): boule((x+a*l,y+.08,z-h*.35),(r*l,.02,h*.13),v,seg=24)
    c=M('FFFAF3')
    for s in(-1,1): boite((x+s*l/2,y,z),(.13,.2,h+.13),c,.04); boite((x,y,z+s*h/2),(l+.13,.2,.13),c,.04)
    boite((x,y,z),(.07,.12,h),c,.02); boite((x,y,z),(l,.12,.07),c,.02); boite((x,y-.1,z-h/2-.05),(l+.4,.34,.1),c,.04)
def rideaux(x,z,l,h,c):
    tube([(x-l*.78,2.68,z+h*.62),(x+l*.78,2.68,z+h*.62)],.035,M('B98058'))
    for s in(-1,1):
        for i in range(5): cyl((x+s*(l*.52+.09*i),2.68,z-.12),.075,h*1.45,M(c),bis=.02)
def guirlande(z,nuit,x0=-3,x1=3):
    p=[(x0+(x1-x0)*i/24,2.55,z-.32*math.sin(math.pi*i/12)**2-.05) for i in range(25)]; tube(p,.012,M('7A5636'))
    for q in p[1::2]: boule((q[0],q[1],q[2]-.08),.055,M('FFDf9a'.upper(),emis=5 if nuit else 1.3),seg=12)
def tapis(cs,y=-.35,r=1.75):
    for i,c in enumerate(cs): cyl((0,y,.03+.006*i),r*(1-i/len(cs)*.86),.05,M(c,rug=.95),bis=.02)
def lampadaire(x,y,nuit):
    for a in(0,120,240): tube([(x,y,1.55),(x+.32*math.cos(R(a)),y+.32*math.sin(R(a)),.03)],.035,M('C98F5E'))
    cyl((x,y,1.85),.46,.6,M('FFE6B8',emis=2.2 if nuit else .5),bis=.02,r2=.3)
    d=bpy.data.lights.new('p','POINT'); d.energy=110 if nuit else 18; d.color=hexa('FFC27A')[:3]; d.shadow_soft_size=.35; o=bpy.data.objects.new('p',d); o.location=(x,y-.6,1.75); bpy.context.collection.objects.link(o)
def cadre(x,z,l,h,f,c):
    boite((x,2.88,z),(l,.1,h),M(c),.05); boite((x,2.82,z),(l-.16,.03,h-.16),M(f),.02)
def piece(mur,plinthe,sol,sol2):
    boite((0,3.1,2.6),(9,.2,7),M(mur,rug=.9),.01); boite((0,2.96,.14),(9,.1,.28),M(plinthe),.03)
    for i in range(11): boite((0,3-.62*i-.31,-.06),(9,.60,.12),M(sol if i%2 else sol2,rug=.45),.012)
def salon(n):
    piece('F4C3A2','FFF3E6','E3A878','DD9F6E'); fenetre(-1.45,2.75,1.7,1.7,n); guirlande(4.25,n)
    c=M('F6E8D8',rug=.9); x=1.25
    boite((x,2.1,.42),(2.6,1.1,.55),c,.2); boite((x,2.5,.95),(2.6,.45,1.15),c,.21)
    for s in(-1,1): boite((x+s*1.32,2.05,.62),(.42,1.15,.85),c,.2); boite((x+s*.62,1.95,.76),(1.2,.9,.26),c,.12)
    boite((x-.7,1.95,1.12),(.62,.24,.6),M('F2917F',rug=.9),.11,(R(-14),0,R(8))); etoile_c(x+.62,1.85,1.12)
    plante(-2.45,2.1,1.05); lampadaire(-1.05,2.2,n); cadre(1.35,3.05,1.1,.95,'87B5CC','FFFAF3'); boule((1.35,2.8,2.98),(.26,.02,.17),M('FAB36A')); boule((1.68,2.8,2.98),(.09,.02,.15),M('FAB36A'))
    tapis(['EF8E7D','FAC27E','FBE3A2','A9D6B0','9CCBE0','C9A2DA'])
def etoile_c(x,y,z):
    for i in range(6): a=R(60*i); boule((x+.17*math.cos(a),y,z+.17*math.sin(a)),(.13,.09,.13),M('FFFAF3',rug=.9),seg=20)
    boule((x,y-.06,z),(.11,.08,.11),M('FAB36A',rug=.9),seg=20)
def chambre(n):
    piece('CDB3E0','FFF3E6','E6B68C','DFAC80'); fenetre(1.35,2.8,1.6,1.6,n); rideaux(1.35,2.8,1.6,1.6,'F3E3F4'); guirlande(4.3,n)
    b=M('C98F5E'); x=-1.35
    boite((x,2.72,1.05),(2.5,.2,1.9),b,.18); boite((x,1.6,.35),(2.4,2.2,.42),b,.1); boite((x,1.6,.68),(2.3,2.1,.42),M('FFFAF3',rug=.9),.17)
    boite((x,1.2,.78),(2.42,1.45,.46),M('87B5CC',rug=.95),.2); boite((x,1.95,.92),(2.42,.35,.3),M('FFF3E6',rug=.95),.13)
    for s,c in((-1,'FFF3E6'),(1,'FAB36A')): boite((x+s*.56,2.35,1.08),(.95,.34,.58),M(c,rug=.9),.16,(R(-18),0,0))
    boite((1.0,2.35,.42),(.85,.7,.85),M('FFF3E6'),.1); boite((1.0,1.99,.45),(.62,.04,.3),M('F6D9BE'),.02); boule((1.0,1.95,.45),.05,M('C98F5E'))
    cyl((1.0,2.35,.95),.06,.22,M('C98F5E')); cyl((1.0,2.35,1.2),.3,.4,M('FFE6B8',emis=2.4 if n else .5),bis=.02,r2=.19)
    d=bpy.data.lights.new('p','POINT'); d.energy=70 if n else 10; d.color=hexa('FFC27A')[:3]; d.shadow_soft_size=.3; o=bpy.data.objects.new('p',d); o.location=(1.0,1.7,1.35); bpy.context.collection.objects.link(o)
    plante(2.55,2.1,.95); cadre(-1.35,3.1,1.0,.85,'FFE3B8','FFFAF3'); boule((-1.35,2.8,3.05),(.2,.02,.2),M('FAB36A'))
    tapis(['B981C8','D0A8DC','E9D3EF','FFF7F0'])
def jardin(n):
    boite((0,9,3),(24,.1,14),M('2C2B60' if n else '9FD3EA',emis=.6 if n else .75),.01)
    random.seed(2)
    if n:
        boule((1.5,8.6,5.4),(.6,.1,.6),M('FFE3A0',emis=1.2))
        for _ in range(45): boule((random.uniform(-5,5),8.7,random.uniform(3,7)),.03,M('FFF6D8',emis=2),seg=8)
    else:
        boule((1.6,8.6,5.4),(.6,.1,.6),M('FFC861',emis=1))
        for cx,cz in((-1.9,5.3),(.2,6.1)):
            for a,b,r in((-.5,0,.32),(0,.14,.46),(.5,0,.34)): boule((cx+a,8.4,cz+b),(r,.15,r*.8),M('FFFFFF',emis=.6),seg=24)
    boule((-3,7,-.4),(4,2,2.7),M('7FBF8A',rug=.95)); boule((3.2,6.5,-.6),(4,2,2.5),M('93CB95',rug=.95)); boite((0,2,-.1),(16,12,.2),M('A5D49B',rug=.95),.01)
    for i in range(13):
        boite((-3.3+i*.55,2.9,.55),(.34,.12,1.1),M('FFF9F1'),.06); 
    for z in(.38,.82): boite((0,2.98,z),(8,.07,.13),M('FFF3E6'),.03)
    cyl((-2.2,3.6,1.2),.24,2.6,M('A8774C'),bis=.05,r2=.18)
    for a,b,r in((0,.5,.95),(-.7,0,.75),(.7,.05,.75),(0,-.1,.8)): boule((-2.2+a,3.6,2.9+b),(r,r*.8,r*.9),M('6FB57A',rug=.95))
    for a,b in((-.5,.3),(.35,.6),(.6,-.1),(-.1,-.2)): boule((-2.2+a,2.85,2.9+b),.13,M('F28D6E'))
    for i in range(16):
        x=random.choice((-1,1))*random.uniform(1.75,2.9); y=random.uniform(-.6,2.5); c=random.choice(('FAB36A','B981C8','F6A5B8','FFFAF3')); h=random.uniform(.25,.5); tube([(x,y,0),(x,y,h)],.022,M('5FA76B'))
        for k in range(5): boule((x+.09*math.cos(R(72*k)),y-.02,h+.09*math.sin(R(72*k))),(.07,.04,.07),M(c),seg=12)
        boule((x,y-.06,h),.05,M('FFD27A'),seg=12)
    for i in range(4): 
        x=1.35+.42*i; boule((x,1.9,.02),(.26,.26,.12),M('9A6A47',rug=1),seg=20); boule((x,1.9,.13),(.11,.11,.08),M('FF9640'),seg=16)
        for r in(-20,0,20): tube([(x,1.9,.17),(x+.3*math.sin(R(r)),1.9,.17+.32)],.035,M('6FBF73'))
    tapis(['FFF7F0','87B5CC','FFF7F0','87B5CC','FFF7F0'])
def ciel_fond(n,jour='9FD3EA'):
    boite((0,9,3),(24,.1,14),M('1E2560' if n else jour,emis=.6 if n else .75),.01); random.seed(5)
    if n:
        boule((1.5,8.6,5.4),(.6,.1,.6),M('FFE3A0',emis=1.2))
        for _ in range(45): boule((random.uniform(-5,5),8.7,random.uniform(2.6,7)),.03,M('FFF6D8',emis=2),seg=8)
    else:
        boule((1.6,8.6,5.4),(.6,.1,.6),M('FFC861',emis=1))
        for cx,cz in((-1.9,5.0),(.1,6.1)):
            for a,b,r in((-.5,0,.32),(0,.14,.46),(.5,0,.34)): boule((cx+a,8.4,cz+b),(r,.15,r*.8),M('FFFFFF',emis=.6),seg=24)
def plage(n):
    ciel_fond(n); boite((0,6,-.05),(24,5.5,.2),M('3F6FA8' if n else '5FBBD0',rug=.15),.01); boite((0,-3.6,-.12),(24,14.4,.26),M('F3D9A8',rug=.95),.12)
    for i in range(3): tube([(-6+12*k/16,3.5+.55*i+.10*math.sin(k*1.7+i),.06) for k in range(17)],.05,M('FFFFFF',emis=.2))
    tube([(-2.3,2.2,0),(-2.2,2.2,1.2),(-1.95,2.2,2.4),(-1.55,2.2,3.3)],.13,M('B9855A'))
    for a in range(0,360,52):
        f=[(-1.55+1.15*t*math.cos(R(a)),2.2+.9*t*math.sin(R(a)),3.35+.55*math.sin(t*2.6)-.75*t*t) for t in(0,.25,.5,.75,1)]
        for u,w in zip(f,f[1:]): c=(Vector(u)+Vector(w))/2; o=boule(c,(.24,.10,.05),M('62B06E'),seg=16); o.rotation_euler=(Vector(w)-Vector(u)).to_track_quat('X','Z').to_euler()
    for a in(0,120,240): boule((-1.55+.17*math.cos(R(a)),2.05+.12*math.sin(R(a)),3.2),.13,M('8A5A3C'))
    cyl((1.75,2.0,1.25),.04,2.6,M('FFF9F1')); 
    for i in range(12): 
        a=30*i; v=[(0,0,.62)]+[(1.15*math.cos(R(a+k)),1.15*math.sin(R(a+k)),0) for k in(0,10,20,30)]; me=bpy.data.meshes.new('p'); me.from_pydata([(x+1.75,y+2,z+2.25) for x,y,z in v],[],[(0,1,2),(0,2,3),(0,3,4)]); o=bpy.data.objects.new('p',me); bpy.context.collection.objects.link(o); me.materials.append(M('EF7C7C' if i%2 else 'FFFAF3'))
    boite((1.75,1.5,.06),(1.1,1.7,.06),M('87B5CC',rug=.95),.03); boule((-1.35,1.1,.34),.34,M('FAB36A')); tore((-1.35,1.1,.34),.34,.03,M('FFFAF3'),(R(60),0,0))
    etoile_c(2.4,.2,.12); tapis(['FFF7F0','FAB36A','FFF7F0','87B5CC','FFF7F0'])
def neige(n):
    ciel_fond(n,'86BFE3'); b=M('DCE8F6',rug=.9)
    boule((-3,7.4,-.5),(4.2,1.6,3.4),b); boule((3.2,7,-.6),(4,1.6,2.9),b); boite((0,-2,-.12),(18,20,.24),b,.01)
    for x,y,k in((-2.35,2.9,1.25),(2.45,3.1,1.05),(-1.35,4.6,.85)):
        cyl((x,y,.25*k),.13*k,.6*k,M('9A6A47'))
        for i in range(3): cyl((x,y,(.85+.55*i)*k),(.85-.2*i)*k,.85*k,M('5FA98A',rug=.9),bis=.06,r2=.06); cyl((x,y,(1.05+.55*i)*k),(.52-.13*i)*k,.45*k,b,bis=.05,r2=.03)
    boule((1.75,1.7,.45),.5,b); boule((1.75,1.7,1.15),.36,b); boule((1.75,1.7,1.68),.26,b); cyl((1.75,1.35,1.68),.05,.3,M('FF9640'),(R(90),0,0),.01,r2=.005)
    for s in(-1,1): boule((1.75+s*.09,1.46,1.77),.03,M('3A242C')); tube([(1.75+s*.3,1.7,1.2),(1.75+s*.72,1.6,1.5)],.03,M('7A5636'))
    tore((1.75,1.7,1.43),.24,.07,M('EF7C7C')); cyl((1.75,1.7,1.93),.3,.05,M('6B5AA0')); cyl((1.75,1.7,2.08),.19,.3,M('6B5AA0'))
    random.seed(8)
    for _ in range(60): boule((random.uniform(-3,3),random.uniform(-.5,5),random.uniform(1,6)),.035,M('FFFFFF',emis=.7),seg=8)
    tapis(['B981C8','D0A8DC','E9D3EF','FFF7F0'])
if __name__=='__main__':
    a=args()
    for nom in a[3:]:
        lieu,t=nom.split('_'); n=t=='nuit'; s=vide(); s.render.threads_mode='FIXED'; s.render.threads=3; globals()[lieu](n)
        rendu(s,int(a[1]),int(a[2]),36,False,'5B5AA8' if n else 'FFF1E2',.30 if n else .62)
        if n: lampe((-3,-5,5.5),4,95,(0,1,1),'9FA6F0'); lampe((3,-4,4),3,60,(0,1,1),'FFC9A0')
        else: lampe((-3.5,-5,5.5),3.5,430,(0,1,1),'FFF1DC'); lampe((4,-4,3),3,110,(0,1,1),'FFE1D2')
        camera(s,(0,-9.6,2.9),(0,0,1.98),50); s.render.filepath=os.path.join(a[0],nom+'.webp'); bpy.ops.render.render(write_still=True)
