import bpy, bmesh, math, numpy as np
from mathutils import Vector, Matrix
from scipy.interpolate import PchipInterpolator, CubicSpline

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def make_obj(name, verts, faces, mat=None, smooth=True, uvs=None):
    me=bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float,v)) for v in verts], [], [list(map(int,f)) for f in faces])
    me.update()
    if smooth:
        for p in me.polygons: p.use_smooth=True
    if uvs is not None:
        lay=me.uv_layers.new(name="UVMap")
        i=0
        for p,f in zip(me.polygons,faces):
            for k,li in enumerate(p.loop_indices):
                lay.data[li].uv=tuple(uvs[i][k])
            i+=1
    ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob)
    if mat: me.materials.append(mat)
    return ob

def clay(name, col=(0.6,0.47,0.4), rough=0.6):
    m=bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value=(*col,1); b.inputs["Roughness"].default_value=rough
    return m

def setup_render(w=600,h=750,samples=24):
    sc=bpy.context.scene
    sc.render.engine='CYCLES'; sc.cycles.samples=samples; sc.cycles.use_denoising=True
    sc.render.resolution_x=w; sc.render.resolution_y=h
    sc.render.threads_mode='AUTO'
    sc.view_settings.view_transform='Standard'
    sc.cycles.max_bounces=4

def lights(mode='sun'):
    sc=bpy.context.scene
    for o in list(sc.collection.objects):
        if o.type=='LIGHT': bpy.data.objects.remove(o)
    wd=sc.world or bpy.data.worlds.new("w"); sc.world=wd; wd.use_nodes=True
    bg=wd.node_tree.nodes["Background"]
    def sun(dirv,strength,color,angle=0.05):
        l=bpy.data.lights.new("s",'SUN'); l.energy=strength; l.color=color; l.angle=angle
        o=bpy.data.objects.new("s",l); sc.collection.objects.link(o)
        o.rotation_euler=Vector(dirv).normalized().to_track_quat('Z','Y').to_euler()
    if mode=='sun':
        bg.inputs[0].default_value=(0.55,0.65,0.8,1); bg.inputs[1].default_value=0.55
        sun((-0.55,-0.6,0.6),2.6,(1.0,0.93,0.82),0.15)
    elif mode=='shade':
        bg.inputs[0].default_value=(0.62,0.68,0.78,1); bg.inputs[1].default_value=0.95
        sun((0.2,-0.3,0.9),0.5,(0.9,0.93,1.0),1.2)
    elif mode=='dim':
        bg.inputs[0].default_value=(0.35,0.42,0.55,1); bg.inputs[1].default_value=0.4
        sun((0.9,-0.35,0.18),0.9,(1.0,0.72,0.5),0.3)

def camera(target, dist, yaw_deg, lens=85, height_off=0.0):
    sc=bpy.context.scene
    cam=sc.camera
    if cam is None:
        c=bpy.data.cameras.new("c"); cam=bpy.data.objects.new("c",c); sc.collection.objects.link(cam); sc.camera=cam
    cam.data.lens=lens; cam.data.sensor_fit='VERTICAL'; cam.data.sensor_height=36
    y=math.radians(yaw_deg)
    t=Vector(target)
    pos=t+Vector((math.sin(y)*dist, -math.cos(y)*dist, height_off))
    cam.location=pos
    cam.rotation_euler=(pos-t).to_track_quat('Z','Y').to_euler()

def render(path):
    bpy.context.scene.render.filepath=path
    bpy.ops.render.render(write_still=True)

def sheet(paths, out, cols=4, labels=None):
    from PIL import Image, ImageDraw
    ims=[Image.open(p).convert('RGB') for p in paths]
    w,h=ims[0].size
    rows=(len(ims)+cols-1)//cols
    S=Image.new('RGB',(w*cols,h*rows),(30,30,30))
    for i,im in enumerate(ims):
        S.paste(im,((i%cols)*w,(i//cols)*h))
    S.save(out)

def smoothstep(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def gauss(d): return np.exp(-d*d)
