# Bubu en feutrine. Usage : Blender -b -P bubu.py -- dossier hauteur pose1 pose2 ...
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from commun import *
from mathutils.bvhtree import BVHTree
R=math.radians
POSES={ # yeux, bouche, bras gauche/droite (degrés), oreilles (g,d), inclinaison
 'repos':('ouverts','sourire',(18,18),(10,8),0),
 'clin':('fermes','sourire',(18,18),(10,8),0),
 'parle':('ouverts','ouverte',(18,60),(12,4),2),
 'content':('joyeux','ouverte',(70,70),(16,14),0),
 'dodo':('dodo','petite',(8,8),(62,58),7),
 'alarme':('grands','rond',(125,125),(-2,-2),0),
 'boude':('fache','moue',(-8,-8),(48,44),-4),
 'reussi':('joyeux','ouverte',(140,140),(4,2),-3),
 'flotte':('ouverts','sourire',(78,78),(12,8),0),
 'flotte_clin':('fermes','sourire',(78,78),(12,8),0),
 'mange':('joyeux','ouverte',(0,0),(14,10),0),
 'mache':('joyeux','petite',(0,0),(18,14),0),
 'couche':('dodo','sourire',(0,0),(34,8),0),
 'couche_eveil':('ouverts','sourire',(0,0),(34,8),0),
 'curieux':('ouverts','petite',(18,95),(24,-4),9)}
def feutre(nom,c,joues=False):
    m=mat(nom,c,.95,1.0); n=m.node_tree.nodes; l=m.node_tree.links; p=n['Principled BSDF']; p.inputs['Specular'].default_value=.08
    t=n.new('ShaderNodeTexCoord'); z=n.new('ShaderNodeTexNoise'); z.inputs['Scale'].default_value=42; z.inputs['Detail'].default_value=8
    b=n.new('ShaderNodeBump'); b.inputs['Strength'].default_value=.45; b.inputs['Distance'].default_value=.03
    l.new(t.outputs['Object'],z.inputs['Vector']); l.new(z.outputs['Fac'],b.inputs['Height']); l.new(b.outputs[0],p.inputs['Normal'])
    if joues:
        src=None
        for x in (-.5,.5):
            d=n.new('ShaderNodeVectorMath'); d.operation='DISTANCE'; d.inputs[1].default_value=(x,-.80,.16); l.new(t.outputs['Object'],d.inputs[0])
            r=n.new('ShaderNodeMapRange'); r.inputs[1].default_value=.07; r.inputs[2].default_value=.27; r.inputs[3].default_value=.8; r.inputs[4].default_value=0; r.interpolation_type='SMOOTHSTEP'
            l.new(d.outputs['Value'],r.inputs[0]); mx=n.new('ShaderNodeMixRGB'); mx.inputs[2].default_value=hexa('F79C9C'); mx.inputs[1].default_value=hexa(c)
            if src: l.new(src,mx.inputs[1])
            l.new(r.outputs[0],mx.inputs[0]); src=mx.outputs[0]
        l.new(src,p.inputs['Base Color'])
    return m
def poil(o,nb,lg=.026,enfants=9):
    md=o.modifiers.new('p','PARTICLE_SYSTEM'); s=md.particle_system.settings; s.type='HAIR'; s.count=nb; s.hair_length=lg; s.hair_step=3
    s.child_type='INTERPOLATED'; s.rendered_child_count=enfants; s.roughness_2=.02; s.roughness_1=.012; s.roughness_endpoint=.02; s.kink='NO'
    s.root_radius=.45; s.tip_radius=.12; s.radius_scale=.012; s.use_modifier_stack=True; s.brownian_factor=.012; s.material=1
def applique(o):
    bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.select_set(False)
def construit(pose,avec_poil=True,densite=1):
    yeux,bouche,bras,oreilles,inc=POSES[pose]
    pose=pose.replace('_eveil','')
    blanc=feutre('blanc','FFFAF3',True); uni=feutre('uni','FFFAF3'); rose=feutre('rose','F6A9A6'); noir=mat('noir','2A1B22',.18,vernis=1); fil=mat('fil','3A242C',.6)
    corps=boule((0,0,1.12),(1,.86,1.03),blanc,seg=64); applique(corps)
    for v in corps.data.vertices:
        z=v.co.z/1.03; k=1+.10*(-z)-.03*z*z; v.co.x*=k; v.co.y*=k
    poils=[(corps,5200)]
    for sx in(-1,1):
        pied=boule((sx*.42,-.16,.13),(.31,.40,.20),uni,seg=32); applique(pied); poils.append((pied,900))
        # bras : une goutte qui tourne autour de l'épaule
        a=R(bras[0 if sx<0 else 1]); b=boule((0,0,0),(.19,.19,.36),uni,seg=32); applique(b)
        for v in b.data.vertices: v.co.z-=.26
        b.rotation_euler=(R(-14),-sx*a,0); b.location=(sx*.88,-.18,1.12)
        if pose in('mange','mache','couche'): b.rotation_euler=(R(-62),0,R(-sx*38)); b.location=(sx*(.62 if pose!='couche' else .66),-.62,.98 if pose!='couche' else .74) # les bras devant, pour tenir la carotte
        poils.append((b,900))
        # oreille : la droite garde la pointe pliée
        ang=R(oreilles[0 if sx<0 else 1]); plie=sx>0
        for inter in(False,True):
            e=boule((0,0,0),(.155,.05,.50) if inter else (.25,.135,.66),rose if inter else uni,seg=40); applique(e)
            for v in e.data.vertices:
                v.co.z+=.60
                if inter: v.co.y-=.105
                if plie and v.co.z>.78:
                    t=min(1,(v.co.z-.78)/.18); a2=R(118)*t; d=v.co.z-.78; r_=.18/R(118)
                    arc=min(d,.18); reste=max(0,d-.18); y0=v.co.y
                    v.co.z=.78+r_*math.sin(a2)+reste*math.cos(a2)-y0*math.sin(a2)*-1*0+ (y0*-math.sin(a2))*-1*-1*0 + y0*math.sin(a2)
                    v.co.y=y0*math.cos(a2)-(r_*(1-math.cos(a2))+reste*math.sin(a2))
            e.rotation_euler=(R(-4),sx*ang,0); e.location=(sx*.36,.05,1.98); 
            if not inter: poils.append((e,1300))
            else: poils.append((e,500))
    q=boule((0,.80,.50),.2,uni,seg=24); applique(q); poils.append((q,500))
    for x,r_,h in((-.09,-24,.13),(0,-4,.17),(.09,18,.13)): # houppette
        t=boule((x,-.10,2.17),(.055,.055,h),uni,(R(18),R(r_),0),24); applique(t); poils.append((t,220))
    bpy.context.view_layer.update(); bvh=BVHTree.FromObject(corps,bpy.context.evaluated_depsgraph_get())
    def surf(x,z,av=.03):
        h=bvh.ray_cast(Vector((x,-5,z-1.12)),Vector((0,1,0)))[0]; return (x,h.y-av,z)
    def trait(pts,r,m,av=.035): return tube([surf(x,z,av) for x,z in pts],r,m)
    zy=1.47
    for sx in(-1,1):
        x=sx*.33
        arc=lambda s,l=.105,h=.075:[(x+l*math.cos(t),zy+s*h*math.sin(t)-s*h*.5) for t in [math.pi*i/8 for i in range(9)]]
        if yeux in('ouverts','grands','fache'):
            k=1.28 if yeux=='grands' else 1
            p=surf(x,zy,.02); boule(p,(.088*k,.05,.112*k),noir,seg=32); boule((x-.028,p[1]-.047,zy+.045*k),.026*k,mat('b','FFFFFF',.3,emis=.8),seg=16)
            if yeux=='fache': trait([(x-sx*.12,zy+.13),(x,zy+.18),(x+sx*.12,zy+.24)],.024,fil,.05)
        elif yeux=='joyeux': trait(arc(1),.024,fil)
        else: trait(arc(-1),.022,fil)
    n=surf(0,1.35,.025); boule(n,(.062,.045,.045),mat('nez','EF8E8E',.5),seg=24)
    lang=mat('l','F27F86',.6); fond=mat('f','6B2A35',.8)
    if bouche=='sourire': trait([(-.10,1.27),(-.05,1.225),(0,1.262),(.05,1.225),(.10,1.27)],.017,fil)
    elif bouche=='petite': trait([(-.05,1.25),(0,1.225),(.05,1.25)],.017,fil)
    elif bouche=='moue': trait([(-.08,1.215),(0,1.25),(.08,1.215)],.018,fil)
    elif bouche=='rond': boule(surf(0,1.20,.005),(.07,.035,.085),fond,seg=24)
    else:
        boule(surf(0,1.20,.0),(.13,.035,.095),fond,seg=32); p=surf(0,1.155,.028); boule(p,(.075,.02,.045),lang,seg=24)
        p=surf(0,1.268,.03); boite(p,(.075,.02,.055),mat('d','FFFFFF',.4),.015)
    if avec_poil:
        for o,k in poils: poil(o,int(k*densite))
    racine=bpy.data.objects.new('racine',None); bpy.context.collection.objects.link(racine); bpy.context.view_layer.update()
    for o in list(bpy.context.scene.objects):
        if o is not racine and o.type in('MESH','CURVE') and not o.parent: o.parent=racine
    racine.rotation_euler=(0,R(inc),R(-6 if pose!='curieux' else 8)); return racine
if __name__=='__main__':
    a=args(); H=int(a[1])
    for pose in a[2:]:
        s=vide(); construit(pose); rendu(s,int(H*.8),H,24 if H<600 else 40)
        lampe((-3.2,-4.2,5),3,400,c='FFF6EC'); lampe((3.8,-3,2.2),3,130,c='EFE6FF'); lampe((1.5,4,4),2.5,260,c='FFE3CF')
        camera(s,(0,-11,1.75),(0,0,1.56),88); s.render.filepath=os.path.join(a[0],pose+'.webp'); bpy.ops.render.render(write_still=True)
