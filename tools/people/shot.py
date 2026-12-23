"""Quick look at a mesh (npz with v, f, maybe c) in clay: python3 shot.py in.npz out.png [views] [size] [box z0 z1]"""
import sys, bpy, numpy as np, math
from mathutils import Vector
src, out = sys.argv[1:3]
views = [float(a) for a in (sys.argv[3] if len(sys.argv) > 3 else "0,35,90").split(",")]
size = int(sys.argv[4]) if len(sys.argv) > 4 else 480
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
d = np.load(src)
box = [float(a) for a in sys.argv[5].split(",")] if len(sys.argv) > 5 else None
lo, hi = d["v"].min(0), d["v"].max(0)
if box: lo[2], hi[2] = box
mid, tall = (lo + hi) / 2, hi[2] - lo[2]
m = bpy.data.materials.new("m"); m.use_nodes = True
b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.55, 0.42, 0.35, 1); b.inputs["Roughness"].default_value = 0.55
if "c" in d:
    a = m.node_tree.nodes.new("ShaderNodeVertexColor"); a.layer_name = "c"
    m.node_tree.links.new(a.outputs[0], b.inputs["Base Color"])
sun = bpy.data.lights.new("s", "SUN"); sun.energy = 3.2; sun.angle = 0.15
so = bpy.data.objects.new("s", sun); so.rotation_euler = (math.radians(48), 0, math.radians(180 - 38)); sc.collection.objects.link(so)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.65, 0.8, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.55
wide = max((hi - lo)[:2].max(), tall * 0.8) * 1.04
for i, a in enumerate(views):
    me = bpy.data.meshes.new("v"); t = math.radians(a)
    v = d["v"] - mid
    R = np.array([[math.cos(t), -math.sin(t), 0], [math.sin(t), math.cos(t), 0], [0, 0, 1]])
    v = v @ R.T
    me.from_pydata(v + np.array([-i * wide, 0, 0]), [], d["f"].tolist())
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    if "c" in d:
        c = me.color_attributes.new("c", "FLOAT_COLOR", "POINT")
        c.data.foreach_set("color", np.c_[d["c"], np.ones(len(v))].astype(np.float32).ravel())
    me.materials.append(m)
    sc.collection.objects.link(bpy.data.objects.new("v", me))
cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = wide * len(views)
cam.clip_end = 9999
co = bpy.data.objects.new("c", cam); co.location = (-(len(views) - 1) * wide / 2, 300, 0); co.rotation_euler = (math.pi / 2, 0, math.pi); sc.collection.objects.link(co)
sc.camera = co
sc.render.engine = "CYCLES"; sc.cycles.samples = 12; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 2
sc.render.resolution_x = int(size * len(views) * min(1, wide / tall)) if wide < tall else size * len(views)
sc.render.resolution_y = int(sc.render.resolution_x * tall * 1.04 / (wide * len(views)))
sc.view_settings.view_transform = "Standard"
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
