# La flaque de verre de l'accueil, le jour. Deux images : derrière et devant Bubu. Usage : -- dossier largeur
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from commun import *
R=math.radians
def verre(nom,c,bord,centre=.12,emis=.55):
    # presque invisible au centre, lumineux sur les bords
    m=mat(nom,c,.12,vernis=1); n=m.node_tree.nodes; l=m.node_tree.links; p=n['Principled BSDF']; p.inputs['Emission'].default_value=hexa(c); p.inputs['Emission Strength'].default_value=emis
    f=n.new('ShaderNodeLayerWeight'); f.inputs[0].default_value=.35; r=n.new('ShaderNodeMapRange'); r.inputs[3].default_value=centre; r.inputs[4].default_value=bord
    l.new(f.outputs['Facing'],r.inputs[0]); l.new(r.outputs[0],p.inputs['Alpha']); return m
def moitie(o,devant):
    import bmesh
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,0),plane_no=(0,1,0),clear_outer=devant,clear_inner=not devant); bm.to_mesh(o.data); bm.free(); return o
def coupe(o):
    import bmesh
    bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.transform_apply(location=True,rotation=False,scale=True); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,.03),plane_no=(0,0,1),clear_inner=True); bm.to_mesh(o.data); bm.free()
def eau():
    o=cyl((0,0,-.10),2.05,.26,None,bis=.12); m=mat('eau','FFD0B0',.18,vernis=1); n=m.node_tree.nodes; l=m.node_tree.links; p=n['Principled BSDF']
    t=n.new('ShaderNodeTexCoord'); d=n.new('ShaderNodeVectorMath'); d.operation='LENGTH'; l.new(t.outputs['Object'],d.inputs[0]); r=n.new('ShaderNodeValToRGB'); r.color_ramp.interpolation='EASE'
    for k,(x,c) in enumerate(((.0,'FFE9BE'),(.35,'FFCB7A'),(.62,'FA9A82'),(.85,'E98FB6'),(1,'EDB4CF'))):
        e=r.color_ramp.elements[k] if k<2 else r.color_ramp.elements.new(x); e.position=x; e.color=hexa(c)
    mu=n.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=1/2.1; l.new(d.outputs['Value'],mu.inputs[0]); l.new(mu.outputs[0],r.inputs[0]); l.new(r.outputs[0],p.inputs['Base Color']); l.new(r.outputs[0],p.inputs['Emission']); p.inputs['Emission Strength'].default_value=.12
    w=n.new('ShaderNodeTexWave'); w.wave_type='RINGS'; w.rings_direction='Z'; w.inputs['Scale'].default_value=1.1; w.inputs['Distortion'].default_value=1.2; b=n.new('ShaderNodeBump'); b.inputs['Strength'].default_value=.25; b.inputs['Distance'].default_value=.08; l.new(t.outputs['Object'],w.inputs[0]); l.new(w.outputs['Fac'],b.inputs['Height']); l.new(b.outputs[0],p.inputs['Normal'])
    o.data.materials.append(m)
a=args(); L=int(a[1])
for devant in(False,True):
    s=vide(); s.render.threads_mode='FIXED'; s.render.threads=3; an=verre('anneau','FF9C86',.92,.34,.10)
    moitie(tore((0,0,.12),2.36,.27,an),devant); moitie(tore((0,0,.30),2.40,.045,mat('filet','FFFFFF',.2,emis=1)),devant)
    if not devant: eau(); d_=boule((0,0,.15),(2.02,2.02,2.45),verre('dome','FFC4B4',.75,.10,.18),seg=96); coupe(d_)
    rendu(s,L,int(L*.8),64,monde='FFF1E8',force=.55); s.cycles.transparent_max_bounces=8
    lampe((-3.5,-4.5,6),3,190,(0,0,.4),'FFFFFF'); lampe((4,-3,3),3,90,(0,0,.4),'E7D2FF')
    camera(s,(0,-13,3.6),(0,0,1.0),80); s.render.filepath=os.path.join(a[0],'flaque_'+('devant' if devant else 'arriere')+'.webp'); bpy.ops.render.render(write_still=True)
