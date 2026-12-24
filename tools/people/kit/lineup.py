"""python3 tools/people/kit/lineup.py [names...]   everyone there is (or those named), side by side at true height:
tools/people/out/lineup.png, whole and heads, in sun and in shade. It reads the finished .glb files."""
import sys, os, glob; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy, lib
from person import OUT, MODELS, PEOPLE
from PIL import Image
where=os.environ.get('CAST_OUT') or MODELS
names=sys.argv[1:] or [n for n in sorted(os.path.basename(p)[:-3] for p in glob.glob(PEOPLE+'/*.py')) if os.path.exists(f'{where}/{n}.glb')]
if not names: raise SystemExit('nobody has been made yet')
lib.reset(); gap=0.95; heads=[]
for i,n in enumerate(names):
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{where}/{n}.glb'); new=[o for o in bpy.data.objects if o not in old]
    for o in new:
        if o.parent is None: o.location.x+=(i-(len(names)-1)/2)*gap
        if o.type=='ARMATURE': o.data.pose_position='REST'; o.animation_data_clear(); b=o.data.bones['head']; heads.append((o,b)); o.hide_render=True
        if o.type=='MESH': o.hide_render='LOD0' not in o.name
bpy.context.view_layer.update(); lib.make_obj('g',[(-30,-30,0),(30,-30,0),(30,30,0),(-30,30,0)],[[0,1,2,3]],lib.clay('gr',(0.18,0.17,0.12),0.9))
tops=[(o.matrix_world@b.head_local).x*1.0 for o,b in heads]; hz=[(o.matrix_world@b.head_local).z for o,b in heads]; rows=[]; W=max(1400,230*len(names)); os.makedirs(OUT,exist_ok=True); bpy.context.scene.render.threads_mode='FIXED'; bpy.context.scene.render.threads=3
for mode in('sun','shade'):
    w=gap*len(names)+0.2; h=int(W*2.1/w); h=min(h,int(W*0.75)); lib.setup_render(W,h,24); lib.lights(mode); lens=36*9.0/max(2.1,w*h/W); lib.camera((0,0,0.92),9.0,0,lens=lens); p=f'{OUT}/_l_{mode}.png'; lib.render(p); rows.append(p)
    s=W//len(names); lib.setup_render(s,int(s*1.15) if s<520 else 600,24); im=Image.new('RGB',(s*len(names),int(s*1.15) if s<520 else 600))
    for i in range(len(names)):
        lib.camera((tops[i],0,hz[i]+0.055),2.2,14,lens=190 if s<520 else 180); p=f'{OUT}/_h.png'; lib.render(p); im.paste(Image.open(p).convert('RGB'),(s*i,0)); os.remove(p)
    p=f'{OUT}/_lh_{mode}.png'; im.save(p); rows.append(p)
ims=[Image.open(p).convert('RGB') for p in rows]; S=Image.new('RGB',(W,sum(i.height for i in ims)),(148,162,180)); y=0
for i in ims: S.paste(i,((W-i.width)//2,y)); y+=i.height
S.save(OUT+'/lineup.png'); [os.remove(p) for p in rows]; print(OUT+'/lineup.png',', '.join(names))
