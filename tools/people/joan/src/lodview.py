import os as _os
_ROOT=_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy,lib,review,rig
from mathutils import Vector
from PIL import Image
OUT=_ROOT+'/renders/'
paths=[]
for lv in (0,1,2):
    bpy.ops.wm.open_mainfile(filepath=_ROOT+'/out/joan.blend')
    sc=bpy.context.scene
    for o in list(sc.objects):
        if o.type in('CAMERA','LIGHT'): bpy.data.objects.remove(o)
        elif o.type=='MESH': o.hide_render = not o.name.endswith(f'LOD{lv}')
        elif o.type=='ARMATURE':
            o.data.pose_position='REST'
    lib.setup_render(); lib.lights('sun')
    ob=[o for o in sc.objects if o.name==f'Joan_LOD{lv}'][0]; ob.hide_set(False); ob.hide_viewport=False
    cam=bpy.data.cameras.new('c'); cam.lens=85; c=bpy.data.objects.new('c',cam); sc.collection.objects.link(c); sc.camera=c
    c.location=(1.9,-4.6,1.0); c.rotation_euler=(Vector((0,0,0.82))-c.location).to_track_quat('-Z','Y').to_euler()
    sc.render.resolution_x=500; sc.render.resolution_y=900; sc.render.filepath=OUT+f'_lod{lv}.png'
    bpy.ops.render.render(write_still=True); paths.append(sc.render.filepath)
im=Image.new('RGB',(1500,900))
for i,p in enumerate(paths): im.paste(Image.open(p),(500*i,0)); os.remove(p)
im.save(OUT+'lods.png')
