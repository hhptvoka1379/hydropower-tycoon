"""Pictures of a finished person with the paint on, away from the game: python3 show.py <folder> <name> out.png [level] [plain]"""
import sys, math, bpy, numpy as np
folder, who, out = sys.argv[1:4]
level = sys.argv[4] if len(sys.argv) > 4 else "0"
plain = "plain" in sys.argv
sets = {"all": [(0, 80, 175, 0), (40, 80, 175, 0), (100, 80, 175, 0), (180, 80, 175, 0)], "face": [(0, 148, 36, 0), (35, 148, 36, 0), (88, 148, 36, 0)], "mid": [(0, 112, 62, 0), (-35, 112, 62, 0), (150, 112, 62, 0)],
        "hand": [(60, 78, 34, 38), (95, 78, 34, 38), (-10, 78, 34, 38)], "foot": [(20, 14, 34, 0), (90, 14, 34, 0)]}
which = [a for a in sys.argv if a in sets] or ["all"]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
d = np.load(f"{folder}/{who}.npz")
v, uv, t = d["v" + level], d["u" + level], d["b" + level]
me = bpy.data.meshes.new("p"); me.from_pydata(v.tolist(), [], t.tolist())
l = me.uv_layers.new(name="uv"); loops = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", loops)
q = uv[loops].copy(); q[:, 1] = 1 - q[:, 1]
l.data.foreach_set("uv", q.astype(np.float32).ravel())
me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
me.normals_split_custom_set_from_vertices(d["n" + level].tolist())
o = bpy.data.objects.new("p", me); sc.collection.objects.link(o)
m = bpy.data.materials.new("m"); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.8
tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = bpy.data.images.load(f"{folder}/{who}.png")
nor = nt.nodes.new("ShaderNodeTexImage"); nor.image = bpy.data.images.load(f"{folder}/{who}_n.png"); nor.image.colorspace_settings.name = "Non-Color"
nm = nt.nodes.new("ShaderNodeNormalMap")
if not plain: nt.links.new(tex.outputs[0], b.inputs["Base Color"])
if "flat" not in sys.argv: nt.links.new(nor.outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
me.materials.append(m)
if "wire" in sys.argv:
    w = bpy.data.materials.new("w"); w.use_nodes = True; w.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0, 0, 0, 1)
    o2 = o.copy(); o2.data = me.copy(); o2.data.materials.clear(); o2.data.materials.append(w); sc.collection.objects.link(o2)
    k = o2.modifiers.new("w", "WIREFRAME"); k.thickness = 0.12
sun = bpy.data.lights.new("s", "SUN"); sun.energy = 3.4; sun.angle = 0.05
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.62, 0.8, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
so = bpy.data.objects.new("s", sun); sc.collection.objects.link(so)
cam = bpy.data.cameras.new("c"); cam.clip_end = 9999; co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3
sc.view_settings.view_transform = "Standard"
from PIL import Image
views = sets[which[0]]
H = 760
ims = []
for a, z, tall, x in views:
    r = math.radians(a); far = tall * 2.6
    sc.render.resolution_y = H; sc.render.resolution_x = int(H * (0.62 if which[0] == "all" else 0.9))
    cam.angle = 2 * math.atan(0.5 / 2.6)
    if sc.render.resolution_x < H: cam.sensor_fit = "VERTICAL"
    co.location = (x + math.sin(r) * far, math.cos(r) * far, z + tall * 0.05); co.rotation_euler = (math.pi / 2 - 0.02, 0, math.pi - r)
    so.rotation_euler = (math.radians(50), 0, math.pi - r - math.radians(40))
    sc.render.filepath = out + "_.png"
    bpy.ops.render.render(write_still=True)
    ims.append(Image.open(out + "_.png").convert("RGB"))
big = Image.new("RGB", (sum(i.width for i in ims), H)); x = 0
for i in ims: big.paste(i, (x, 0)); x += i.width
big.save(out)
