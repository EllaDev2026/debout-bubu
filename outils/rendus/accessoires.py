# Ce que Bubu peut porter. Même caméra que bubu.py : l'image se pose exactement sur lui. Usage : -- dossier hauteur nom...
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from commun import *
import bubu
R=math.radians; M=lambda c,**k: mat(c,c,k.pop('rug',.5),vernis=k.pop('vernis',.2),**k)
def noeud():
    m=M('B981C8',rug=.8)
    for s in(-1,1): boule((s*.25,-1.06,.94),(.25,.10,.17),m,(0,R(s*-14),0)); boule((s*.36,-1.04,.94),(.14,.09,.21),m)
    boule((0,-1.12,.94),(.09,.09,.10),M('9A5DAB',rug=.8))
def lunettes():
    m=M('EF7C9B',vernis=1); v=mat('v','5A3A66',.1,vernis=1,alpha=.38)
    for s in(-1,1): tore((s*.33,-.98,1.47),.235,.035,m,(R(86),0,0)); boule((s*.33,-.96,1.47),(.22,.015,.22),v); tube([(s*.57,-.96,1.49),(s*.90,-.62,1.52)],.03,m)
    tube([(-.10,-1.0,1.50),(0,-1.02,1.54),(.10,-1.0,1.50)],.03,m)
def echarpe():
    m=M('EF7C7C',rug=.95); c=M('FFF3E6',rug=.95); o=tore((0,0,.98),1.04,.17,m); o.scale=(1.0,.92,1.05)
    for i in range(4): boite((.42,-1.10-.0*i,.80-.15*i),(.27,.12,.16),(m,c)[i%2],.05,(R(-8),0,R(4)))
    boule((.42,-1.05,.98),(.18,.14,.16),m)
def fete():
    cyl((0,-.08,2.50),.34,.78,M('87B5CC'),bis=.03,r2=.02); boule((0,-.08,2.92),.10,M('FAB36A',rug=.9)); tore((0,-.08,2.13),.33,.05,M('FFF3E6',rug=.9))
    for x,z in((-.14,2.32),(.10,2.40),(-.02,2.58),(.17,2.24)): boule((x,-.08-.34*(1-(z-2.11)/.78)*.93,z),.045,M('FAB36A'))
def couronne():
    m=mat('or','FFC54D',.28,vernis=1); cyl((0,-.08,2.22),.36,.17,m,bis=.04,r2=.39)
    for i in range(7): a=2*math.pi*i/7-math.pi/2; x,y=.38*math.cos(a),-.08+.38*math.sin(a); cyl((x,y,2.40),.11,.27,m,bis=.02,r2=.02); boule((x,y,2.56),.05,M(('EF7C9B','87B5CC','B981C8')[i%3],vernis=1))
    boule((0,-.47,2.22),.06,M('EF7C9B',vernis=1))
if __name__=='__main__':
    a=args(); H=int(a[1])
    for nom in a[2:]:
        s=vide(); r=bubu.construit('repos',False); moi=set(s.objects); globals()[nom]()
        for o in moi:
            if o.type in('MESH','CURVE'): o.is_holdout=True
        for o in s.objects:
            if o not in moi and not o.parent and o.type in('MESH','CURVE'): o.parent=r; o.matrix_parent_inverse.identity()
        rendu(s,int(H*.8),H,40); s.render.threads_mode='FIXED'; s.render.threads=3
        lampe((-3.2,-4.2,5),3,400,c='FFF6EC'); lampe((3.8,-3,2.2),3,130,c='EFE6FF'); lampe((1.5,4,4),2.5,260,c='FFE3CF')
        camera(s,(0,-11,1.75),(0,0,1.56),88); s.render.filepath=os.path.join(a[0],nom+'.webp'); bpy.ops.render.render(write_still=True)
