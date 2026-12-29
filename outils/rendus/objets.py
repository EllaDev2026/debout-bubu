# Objets 3D doux : ciel et logos des événements. Usage : -- dossier taille nom1 nom2 ...
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from commun import *
R=math.radians
M=lambda c,**k: mat(c,c,k.pop('rug',.42),vernis=k.pop('vernis',.25),**k)
CREME,CIEL,PECHE,LAV='FFF3E6','87B5CC','FAB36A','B981C8'
def nuage(x=0,z=0,k=1,y=0):
    m=M('FFFFFF',rug=.6)
    for a,b,r,d in((-.72,-.12,.42,0),(-.2,.16,.58,.05),(.42,.08,.48,-.05),(.85,-.16,.36,0),(.1,-.2,.42,-.18),(-.4,-.22,.36,-.14),(.5,-.24,.34,-.14)): boule((x+a*k,y+d*k,z+b*k),(r*k,r*k*.85,r*k),m)
def etoile(x=0,z=0,k=1,y=0,rot=0,c='FFD27A'):
    n=[]; 
    for i in range(10): a=math.pi*i/5+math.pi/2+R(rot); r=(1 if i%2==0 else .56)*k; n.append((r*math.cos(a),0,r*math.sin(a)))
    me=bpy.data.meshes.new('e'); v=n+[(0,-.34*k,0),(0,.34*k,0)]; f=[(i,(i+1)%10,10) for i in range(10)]+[((i+1)%10,i,11) for i in range(10)]
    me.from_pydata(v,[],f); o=bpy.data.objects.new('e',me); bpy.context.collection.objects.link(o); o.location=(x,y,z)
    s=o.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=4; return lisse(o,M(c))
def soleil():
    boule((0,0,0),.82,M('FFB648',rug=.5))
    for i in range(10): a=math.pi*i/5; t=[(r*math.cos(a),0,r*math.sin(a)) for r in(1.16,1.27,1.4)]; tube(t,.1,M('FFA22E'))
def soleil_nuage():
    soleil(); nuage(.25,-.62,.95,-.95)
def lune():
    # croissant : boule moins une boule
    a=boule((0,0,0),1.15,M('FFD98A',rug=.5),seg=96); b=boule((.55,0,.30),(.98,4,.98),None,seg=96)
    m=a.modifiers.new('x','BOOLEAN'); m.operation='DIFFERENCE'; m.object=b; m.solver='EXACT'; b.hide_render=True
    r=a.modifiers.new('r','REMESH'); r.mode='VOXEL'; r.voxel_size=.035; r.use_smooth_shade=True
    s=a.modifiers.new('s','SMOOTH'); s.iterations=26; s.factor=.6
def ballon():
    boule((0,0,0),1.05,M(PECHE)); 
    for r in((90,0,0),(90,0,60),(90,0,-60),(0,0,0)): tore((0,0,0),1.05,.035,M('FFF3E6'),tuple(R(x) for x in r))
def voyage():
    c=M('E58FB0'); boite((0,0,-.05),(1.5,.7,1.7),c,.24)
    for x in(-.5,-.25,0,.25,.5): boite((x,-.35,-.05),(.09,.08,1.36),M('F3A9C5'),.03)
    tube([(-.32,0,.75),(-.32,0,1.25),(.32,0,1.25),(.32,0,.75)],.06,M('5B4A63'))
    for x in(-.5,.5): cyl((x,0,-1.03),.13,.2,M('5B4A63'),(0,R(90),0))
    etoile(.38,.38,.2,-.42,10)
def cours():
    for z,c,x,w in((-.72,CIEL,.05,1.9),(-.24,PECHE,-.08,1.75),(.24,LAV,.06,1.6)):
        boite((x,0,z),(w,1.2,.42),M(c),.1); boite((x+.05,-.06,z),(w-.02,1.18,.28),M('FFFAF0'),.03)
    boule((0,0,.82),(.38,.36,.36),M('EF6F6C')); tube([(0,0,1.1),(.03,0,1.25),(.09,0,1.34)],.04,M('7A5636')); f=boule((.22,0,1.3),(.18,.06,.09),M('7DBF7F'),(0,R(-25),0))
def devoir():
    boite((-.1,0,0),(1.55,.22,1.95),M(CIEL),.1,(0,R(-6),0)); boite((-.07,-.1,0),(1.36,.1,1.76),M('FFFAF0'),.05,(0,R(-6),0))
    for i in range(4): boite((-.12+.03*i*0,-.17,.5-.3*i),(.95 if i<3 else .55,.03,.07),M('C9B6D6'),.012,(0,R(-6),0))
    a=R(-32); d=lambda k:(.62+k*math.sin(-a)*1,-.42,-.1+k*math.cos(a))
    cyl(d(.15),.14,1.3,M(PECHE),(0,-a,0),.02); cyl(d(.86),.145,.16,M('F28DA0'),(0,-a,0),.05); cyl(d(-.62),.0,.28,M('F7DDB8'),(0,-a,0),.01,r2=.14)
def examen():
    m=M('6B5AA0'); cyl((0,0,-.32),.62,.6,m,bis=.1); boite((0,-.02,.12),(1.6,1.6,.16),m,.06,(R(16),0,R(45)))
    boule((0,-.04,.24),.1,M(PECHE)); tube([(0,-.05,.25),(.5,-.5,.2),(.86,-.62,-.02),(.88,-.64,-.45)],.035,M(PECHE)); cyl((.88,-.64,-.6),.13,.34,M(PECHE),bis=.05,r2=.06)
def reunion():
    boite((-.28,.1,.3),(1.6,.5,1.1),M(LAV),.24); cyl((-.7,.1,-.36),.02,.4,M(LAV),(0,R(-18),0),.01,r2=.2)
    boite((.38,-.35,-.35),(1.35,.45,.9),M(PECHE),.22); cyl((.75,-.35,-.9),.02,.36,M(PECHE),(0,R(18),0),.01,r2=.18)
    for x in(-.36,0,.36): boule((.38+x,-.6,-.35),.1,M('FFFFFF'))
def sante():
    boite((0,0,0),(1.9,.7,1.45),M('FFFAF3'),.24); tube([(-.36,0,.68),(-.36,0,1.05),(.36,0,1.05),(.36,0,.68)],.08,M('EF7C7C'))
    boite((0,-.36,-.02),(.78,.12,.26),M('EF7C7C'),.05); boite((0,-.36,-.02),(.26,.121,.78),M('EF7C7C'),.05)
def anniversaire():
    boite((0,0,-.25),(1.5,1.3,1.2),M(PECHE),.12); boite((0,0,.42),(1.66,1.44,.34),M('F8C48C'),.1)
    boite((0,-.02,-.12),(.28,1.46,1.42),M('E76E8B'),.03)
    for s in(-1,1): tube([(0,-.1,.62),(s*.32,-.1,1.02),(s*.72,-.1,.95),(s*.6,-.1,.62),(0,-.1,.62)],.1,M('E76E8B'))
    boule((0,-.16,.68),.17,M('E76E8B'))
def travail():
    boite((0,0,-.12),(1.95,.6,1.35),M('B98058'),.2); tube([(-.36,0,.5),(-.36,0,.9),(.36,0,.9),(.36,0,.5)],.075,M('7A5636'))
    boite((0,-.02,.02),(1.97,.62,.1),M('7A5636'),.03); boite((0,-.34,-.02),(.34,.1,.3),M('FFD27A'),.05)
def repas():
    m=M(CIEL); cyl((-.1,0,-.1),.62,1.25,m,bis=.16,r2=.72); tore((.66,0,-.05),.33,.1,m,(R(90),0,0)); cyl((-.1,0,.5),.62,.06,M('8A5A3C'),bis=.02)
    for x in(-.3,.1): tube([(x,-.1,.85),(x+.12,-.1,1.02),(x-.06,-.1,1.2),(x+.05,-.1,1.38)],.05,M('FFFFFF',rug=.7))
    boule((-.12,-.68,-.12),(.17,.06,.16),M('F28DA0'))
def fete():
    for x,z,c in((-.62,.35,LAV),(.6,.3,CIEL),(0,.62,PECHE)): boule((x,-.1 if x==0 else 0,z),(.52,.5,.62),M(c,vernis=.8,rug=.25)); tube([(x,0,z-.62),(x*.6,0,-.55),(0,0,-1.25)],.018,M('FFFFFF'))
def autre():
    boite((0,0,-.05),(1.75,.45,1.65),M('FFFAF3'),.18); boite((0,-.03,.56),(1.77,.48,.46),M('EF7C7C'),.14)
    for x in(-.42,.42): cyl((x,-.05,.86),.08,.42,M('6B5A70'),bis=.06)
    etoile(0,-.22,.42,-.34)
def carotte():
    a=R(28); m=M('FF9640'); o=cyl((0,0,-.15),.03,2.0,m,(0,a,0),.02,r2=.44); boule((.98*math.sin(a),0,-.15+.98*math.cos(a)),(.44,.44,.2),m,(0,a,0))
    for r in(-26,0,26): b=a+R(r); k=.62; tube([(.5,0,.8),(.5+k*.6*math.sin(b),0,.8+k*.6*math.cos(b)),(.5+k*math.sin(b),0,.8+k*math.cos(b))],.09,M('6FBF73'))
def reveil():
    boule((0,.1,0),(1,.45,1),M('EF7C7C')); cyl((0,-.3,0),.76,.12,M('FFFAF0'),(R(90),0,0),.04)
    tube([(0,-.4,0),(0,-.4,.46)],.05,M('5B4A63')); tube([(0,-.4,0),(.3,-.4,-.14)],.05,M('5B4A63'))
    for s in(-1,1): boule((s*.66,.1,.92),(.36,.3,.26),M(PECHE),(0,R(s*36),0)); tube([(s*.5,.1,-.85),(s*.66,.1,-1.12)],.09,M('5B4A63'))
def table():
    b=M('D9A06B'); cyl((0,0,-.55),1.25,.16,b,bis=.07); cyl((0,0,-.95),.2,.7,b); cyl((0,0,-1.28),.55,.1,b)
    cyl((-.1,-.1,-.43),.62,.07,M('FFFAF3'),bis=.03,r2=.72); m=M('FF9640')
    for i,(x,a) in enumerate(((-.38,80),(-.08,95),(.2,84))): d=R(a); cyl((x,-.15-.1*(i%2),-.28),.02,.62,m,(R(90),0,R(a-90)),.01,r2=.13); tube([(x,-.45-.1*(i%2),-.28),(x+.03,-.62-.1*(i%2),-.2)],.045,M('6FBF73'))
    cyl((.82,.05,-.25),.15,.42,M('FFFFFF',rug=.2),bis=.03,r2=.19); cyl((-.85,.15,-.33),.17,.26,M('B981C8'),bis=.05,r2=.2)
if __name__=='__main__':
    a=args()
    for nom in a[2:]:
        s=vide(); {'etoile':etoile,'nuage':nuage}.get(nom,globals()[nom])(); T=int(a[1]); rendu(s,T,T,32,force=.7)
        lampe((-3,-5,5),3,430,(0,0,0),'FFF6EC'); lampe((4,-3,1),3,130,(0,0,0),'EFE0FF'); lampe((1,4,4),2,250,(0,0,0),'FFE3CF')
        camera(s,(-1.6 if nom not in('soleil','lune','etoile','nuage','soleil_nuage','reveil') else 0,-10,1.5),(0,0,.08),165 if nom=='etoile' else 104); s.render.filepath=os.path.join(a[0],nom+'.webp'); bpy.ops.render.render(write_still=True)
