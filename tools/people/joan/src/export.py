import os as _os
_ROOT=_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rig, bpy
from PIL import Image
OUT=_ROOT+'/out'
arm,rest,P,obs=rig.assemble()
rig.animate(arm,rest,P,obs)
# small textures for the file
for n,q in (('albedo',88),('normal',90),('orm',80)):
    Image.open(f'{OUT}/joan_{n}.png').save(f'{OUT}/joan_{n}.jpg',quality=q,optimize=True,subsampling=0 if n=='normal' else 2)
mat=obs[0].data.materials[0]
for nd in mat.node_tree.nodes:
    if nd.type=='TEX_IMAGE':
        key=[k for k in ('albedo','normal','orm') if k in nd.image.filepath][0]
        img=bpy.data.images.load(f'{OUT}/joan_{key}.jpg'); img.name='joan_'+key
        if key!='albedo': img.colorspace_settings.name='Non-Color'
        nd.image=img
bpy.context.scene.render.fps=rig.FPS
bpy.ops.export_scene.gltf(filepath=OUT+'/joan.glb',export_format='GLB',export_image_format='AUTO',
    export_animation_mode='NLA_TRACKS',export_morph=True,export_morph_normal=False,export_skins=True,
    export_yup=True,export_apply=False,export_tangents=False,export_force_sampling=True,export_optimize_animation_size=False)
import fixfaces; fixfaces.fix(OUT+'/joan.glb',rig,P)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/joan.blend',compress=True)
print('GLB bytes',os.path.getsize(OUT+'/joan.glb'))
