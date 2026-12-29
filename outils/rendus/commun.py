# Outils communs aux rendus 3D de Debout Bubu (Blender 3.6)
import bpy, math, sys
from mathutils import Vector
def hexa(h, a=1):
    f=lambda c:(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4)
    return tuple(f(int(h[i:i+2],16)/255) for i in (0,2,4))+(a,)
def vide():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.world=bpy.data.worlds.new('w'); s.world.use_nodes=True
    return s
def rendu(s,l,h,ech,transparent=True,monde='FFF4EA',force=.62):
    s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=ech
    s.cycles.use_adaptive_sampling=True; s.cycles.adaptive_threshold=.04
    s.cycles.use_denoising=True; s.cycles.max_bounces=5
    s.render.resolution_x=l; s.render.resolution_y=h; s.render.film_transparent=transparent
    s.view_settings.view_transform='Standard'; s.view_settings.look='None'
    b=s.world.node_tree.nodes['Background']; b.inputs[0].default_value=hexa(monde); b.inputs[1].default_value=force
    s.render.image_settings.file_format='WEBP'; s.render.image_settings.quality=90; s.render.image_settings.color_mode='RGBA' if transparent else 'RGB'
def mat(n,c,rug=.6,brillance=.0,emis=0,vernis=0,alpha=1):
    m=bpy.data.materials.new(n); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=hexa(c); p.inputs['Roughness'].default_value=rug
    p.inputs['Sheen'].default_value=brillance; p.inputs['Clearcoat'].default_value=vernis
    p.inputs['Subsurface'].default_value=0; p.inputs['Alpha'].default_value=alpha
    if emis: p.inputs['Emission'].default_value=hexa(c); p.inputs['Emission Strength'].default_value=emis
    return m
def lisse(o,m=None):
    for p in o.data.polygons: p.use_smooth=True
    if m: o.data.materials.clear(); o.data.materials.append(m)
    return o
def boule(pos,ech,m=None,rot=(0,0,0),seg=48):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=seg//2,location=pos,rotation=rot)
    o=bpy.context.object; o.scale=ech if hasattr(ech,'__len__') else (ech,)*3; return lisse(o,m)
def boite(pos,dim,m=None,bis=.08,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos,rotation=rot); o=bpy.context.object; o.scale=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    b=o.modifiers.new('b','BEVEL'); b.width=min(bis,min(dim)*.49); b.segments=6
    return lisse(o,m)
def cyl(pos,r,h,m=None,rot=(0,0,0),bis=.04,r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=64,radius1=r,radius2=r if r2 is None else r2,depth=h,location=pos,rotation=rot); o=bpy.context.object
    b=o.modifiers.new('b','BEVEL'); b.width=min(bis,h*.45,r*.9); b.segments=5; b.limit_method='ANGLE'; b.angle_limit=.6
    return lisse(o,m)
def tore(pos,R,r,m=None,rot=(0,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=80,minor_segments=20,location=pos,rotation=rot)
    return lisse(bpy.context.object,m)
def tube(pts,r,m=None,ferme=False):
    c=bpy.data.curves.new('t','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=6; c.use_fill_caps=True
    sp=c.splines.new('NURBS'); sp.points.add(len(pts)-1); sp.use_endpoint_u=not ferme; sp.use_cyclic_u=ferme; sp.order_u=3; sp.resolution_u=12
    for p,q in zip(sp.points,pts): p.co=(*q,1)
    o=bpy.data.objects.new('t',c); bpy.context.collection.objects.link(o)
    if m: c.materials.append(m)
    if not ferme:
        for q in (pts[0],pts[-1]): boule(q,r,m,seg=16)
    return o
def lampe(pos,taille,watts,cible=(0,0,1),c='FFFFFF'):
    d=bpy.data.lights.new('l','AREA'); d.energy=watts; d.size=taille; d.color=hexa(c)[:3]
    o=bpy.data.objects.new('l',d); o.location=pos; o.rotation_euler=(Vector(cible)-Vector(pos)).to_track_quat('-Z','Y').to_euler(); bpy.context.collection.objects.link(o); return o
def camera(s,pos,cible,mm=70):
    d=bpy.data.cameras.new('c'); d.lens=mm; o=bpy.data.objects.new('c',d); o.location=pos
    o.rotation_euler=(Vector(cible)-Vector(pos)).to_track_quat('-Z','Y').to_euler(); bpy.context.collection.objects.link(o); s.camera=o; return o
def args(): return sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
