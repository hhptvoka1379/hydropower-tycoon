"""Skirts: a gathered rectangle of wool hung from the waist and left to fall in Blender, kept as radius by angle and height.
python3 cloth.py out.npy waist_z hem_z width pleats seed [waist_x waist_y roll]"""
import sys, bpy, numpy as np
from clay import *

out = sys.argv[1]
top, hem, width, pleats, seed = [float(a) for a in sys.argv[2:7]]
wx, wy, roll = [float(a) for a in (sys.argv[7:10] if len(sys.argv) > 9 else (13.0, 10.5, 2.6))]
rng = np.random.default_rng(int(seed))
NU, NV = int(width / 1.15), int((top - hem) / 1.5)


def hips(p):
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    f = loft(q, [(40, 15, 12, -13, 0, 2, 2), (62, 17.5, 12, -14.5, 0, 2, 2), (80, 18.5, 11.5, -14, -1, 2, 2), (90, 16.6, 11.2, -12.5, -1, 2, 2), (top - 1, wx, wy, -wy, 0, 2, 2), (top + 8, wx, wy, -wy, 0, 2, 2)])
    a = np.arctan2(q[:, 0] / (wx + 1.5), -q[:, 1] / (wy + 1.5))           # the padded roll, thickest behind
    r = np.hypot(q[:, 0] / (wx + 1.5), q[:, 1] / (wy + 1.5))
    fat = roll * np.clip(1.0 - (np.abs(a) / 2.7) ** 3, 0.0, 1)
    ring = np.hypot((r - 1) * (wx + wy) / 2, q[:, 2] - (top - 4.0)) - fat
    return smin(f, ring, 2.0)


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
v, f = mesh(hips, (-26, -24, 38), (26, 20, top + 6), 1.0)
me = bpy.data.meshes.new("hips"); me.from_pydata((v / 100).tolist(), [], f.tolist())
body = bpy.data.objects.new("hips", me); sc.collection.objects.link(body)
bpy.context.view_layer.objects.active = body
body.modifiers.new("c", "COLLISION")
body.collision.thickness_outer = 0.006
body.collision.cloth_friction = 12

s = np.arange(NU) / NU
wob = 2 * np.pi * pleats * s + 0.7 * np.sin(2 * np.pi * (3 * s + rng.random())) + 0.5 * np.sin(2 * np.pi * (7 * s + rng.random()))
size = 1 + 0.35 * np.sin(2 * np.pi * (5 * s + rng.random())) * np.sin(2 * np.pi * (2 * s + rng.random()))
pts = []
for j in range(NV + 1):
    t = j / NV
    rx, ry = np.interp(t, [0, 0.07, 0.2, 1], [wx + 0.6, wx + 4.5, wx + 8, width / 6.28 * 0.92]), np.interp(t, [0, 0.07, 0.2, 1], [wy + 0.6, wy + 4.5, wy + 8, width / 6.28 * 0.92])
    lo, hi = 0.0, 8.0
    for _ in range(24):                      # as deep in the pleats as the width of the cloth asks for
        a = (lo + hi) / 2
        r = 1 + a * size * np.sin(wob) / ((rx + ry) / 2)
        x, y = rx * r * np.sin(2 * np.pi * s), ry * r * np.cos(2 * np.pi * s)
        long = np.hypot(np.diff(np.r_[x, x[0]]), np.diff(np.r_[y, y[0]])).sum()
        lo, hi = (a, hi) if long < width else (lo, a)
    pts.append(np.c_[x, y - np.interp(t, [0, 1], [0, 1.5]), np.full(NU, top - t * (top - hem))])
P = np.concatenate(pts) / 100
q = [(j * NU + i, j * NU + (i + 1) % NU, (j + 1) * NU + (i + 1) % NU, (j + 1) * NU + i) for j in range(NV) for i in range(NU)]
me = bpy.data.meshes.new("skirt"); me.from_pydata(P.tolist(), [], q)
sk = bpy.data.objects.new("skirt", me); sc.collection.objects.link(sk)
g = sk.vertex_groups.new(name="pin"); g.add(list(range(NU)), 1.0, "REPLACE")
c = sk.modifiers.new("cloth", "CLOTH"); k = c.settings
k.quality = 6; k.mass = 0.45; k.tension_stiffness = 25; k.compression_stiffness = 25; k.shear_stiffness = 12; k.bending_stiffness = 3.0
k.tension_damping = 10; k.bending_damping = 2; k.air_damping = 3
k.vertex_group_mass = "pin"
c.collision_settings.distance_min = 0.004; c.collision_settings.collision_quality = 2
N = 90
sc.frame_end = N; c.point_cache.frame_end = N
for i in range(1, N + 1):
    sc.frame_set(i)
ev = sk.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
co = np.empty(len(ev.vertices) * 3, F); ev.vertices.foreach_get("co", co); co = co.reshape(-1, 3) * 100
tri = np.array([(a, b, c_) for a, b, c_, d in q] + [(a, c_, d) for a, b, c_, d in q])
np.savez(out, v=co, f=tri, nu=NU, nv=NV)
print("cloth", co.min(0), co.max(0))
