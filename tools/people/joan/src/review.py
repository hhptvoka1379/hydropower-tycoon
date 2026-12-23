"""clay / textured review renders"""
import os as _os
_ROOT=_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import sys, os, math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from lib import *
import build, numpy as np
KCOL=dict(skin=(0.55,0.38,0.29),ear=(0.55,0.36,0.28),arm=(0.55,0.36,0.27),hand=(0.55,0.36,0.27),shift=(0.65,0.6,0.5),
 sleeve=(0.68,0.63,0.52),bodice=(0.23,0.075,0.035),skirt=(0.09,0.13,0.18),petti=(0.22,0.06,0.04),apron=(0.50,0.43,0.30),
 band=(0.40,0.34,0.23),kerchief=(0.60,0.54,0.40),lace=(0.06,0.03,0.02),coif=(0.72,0.68,0.57),hair=(0.10,0.055,0.03),lock=(0.11,0.06,0.033),
 shoe=(0.05,0.028,0.018),strap=(0.06,0.033,0.022),stock=(0.11,0.09,0.06),eye=(0.4,0.4,0.37),lash=(0.05,0.03,0.02),dark=(0.04,0.01,0.01))
def clay_scene():
    reset(); parts=build.build_all()
    import bpy
    mats={}
    for k,c in KCOL.items(): mats[k]=clay(k,c,0.75 if k not in('eye',) else 0.1)
    mats['iris']=clay('iris',(0.07,0.11,0.08),0.1)
    obs=[]; tris=0
    for p in parts:
        ob=build.make_mesh(p.name,mats[p.kind],[p],keys=False); obs.append(ob)
        if p.kind=='eye':
            ob.data.materials.append(mats['iris'])
            for i,poly in enumerate(ob.data.polygons):
                if i<24: poly.material_index=1
        tris+=build.tri_count(ob)
    print('TRIS',tris)
    return obs
def tex_material():
    import bpy
    m=bpy.data.materials.new('joan'); m.use_nodes=True
    nt=m.node_tree; b=nt.nodes['Principled BSDF']
    def img(path,data):
        n=nt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(path)
        if data: n.image.colorspace_settings.name='Non-Color'
        return n
    a=img(_ROOT+'/out/joan_albedo.png',False); nt.links.new(a.outputs[0],b.inputs['Base Color'])
    o=img(_ROOT+'/out/joan_orm.png',True); sep=nt.nodes.new('ShaderNodeSeparateColor')
    nt.links.new(o.outputs[0],sep.inputs[0]); nt.links.new(sep.outputs[1],b.inputs['Roughness'])
    nm=img(_ROOT+'/out/joan_normal.png',True); nn=nt.nodes.new('ShaderNodeNormalMap')
    nt.links.new(nm.outputs[0],nn.inputs[1]); nt.links.new(nn.outputs[0],b.inputs['Normal'])
    b.inputs['Specular IOR Level'].default_value=0.35
    m.use_backface_culling=False
    return m
def tex_scene():
    reset(); parts=build.build_all()
    ob=build.make_mesh('Joan',tex_material(),parts)
    print('TRIS',build.tri_count(ob))
    return ob

def ground():
    import bpy
    build_g=make_obj('g',[(-3,-3,0),(3,-3,0),(3,3,0),(-3,3,0)],[[0,1,2,3]],clay('gr',(0.18,0.17,0.12),0.9))
def four(tag,mode,res=(440,880),dist=5.0,tz=0.82,lens=92,yaws=(0,-45,-90,150),samples=16):
    setup_render(*res,samples); lights(mode); ps=[]
    for i,y in enumerate(yaws):
        camera((0,0,tz),dist,y,lens=lens); p=f'/tmp/_{tag}_{i}.png'; render(p); ps.append(p)
    sheet(ps,f'{_ROOT}/renders/{tag}.png',len(yaws))
def silhouette(tag):
    import bpy
    m=bpy.data.materials.new('blk'); m.use_nodes=True
    nt=m.node_tree; e=nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(0,0,0,1)
    nt.links.new(e.outputs[0],nt.nodes['Material Output'].inputs[0])
    bpy.context.view_layer.material_override=m
    four(tag,'shade',samples=4)
    bpy.context.view_layer.material_override=None
if __name__=='__main__':
    a=sys.argv[1] if len(sys.argv)>1 else 'clay'
    mode=sys.argv[2] if len(sys.argv)>2 else 'sun'
    if a.startswith('t'): tex_scene()
    else: clay_scene()
    ground()
    if a=='sil': silhouette('sil_'+os.environ.get('V','0'))
    elif a=='clay': four(f'clay_{mode}_'+os.environ.get('V','0'),mode)
    elif a=='tfull': four(f'tfull_{mode}_'+os.environ.get('V','0'),mode)
    elif a=='tbust': four(f'tbust_{mode}_'+os.environ.get('V','0'),mode,res=(560,700),dist=2.0,tz=1.33,lens=120)
    elif a=='tface': four(f'tface_{mode}_'+os.environ.get('V','0'),mode,res=(600,720),dist=1.5,tz=1.47,lens=170,yaws=(0,-30,30),samples=24)
    elif a=='bust': four(f'bust_{mode}_'+os.environ.get('V','0'),mode,res=(560,700),dist=2.0,tz=1.33,lens=120)
