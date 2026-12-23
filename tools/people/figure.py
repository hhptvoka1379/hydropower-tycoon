"""The bench a person is built on: light sheets of points laid on the clay, one painted picture for all of them, and the file.
A part is a light mesh with a place on the picture; the clay it lies on gives the fine shape and the paint."""
import json, struct
import numpy as np
from clay import *

BONES = ["hips", "chest", "head", "jaw", "eye_l", "eye_r", "lids", "thigh_l", "thigh_r", "shin_l", "shin_r", "foot_l", "foot_r",
         "arm_l", "arm_r", "fore_l", "fore_r", "palm_l", "palm_r", "fist_l", "fist_r", "tips_l", "tips_r", "thumb_l", "thumb_r",
         "front_l", "front_r", "back_l", "back_r"]
B = {b: i for i, b in enumerate(BONES)}


class Part:
    def __init__(s, name, v, uv, tri, field, paint, weigh, size, fine=None, mirror=False, rough=0.9, reach=1.2, soft=0.35):
        s.name, s.v, s.uv, s.tri = name, np.asarray(v, F), np.asarray(uv, F), np.asarray(tri, int)
        s.field, s.paint, s.weigh, s.size, s.fine, s.mirror, s.rough, s.reach, s.soft = field, paint, weigh, size, fine or field, mirror, rough, reach, soft
        s.n = slope(field, s.v, soft)
        s.box = (0, 0, 1, 1)
        s.normals = None


def rays(origin, way, field, far=30.0):
    return cast(field, np.asarray(origin, F), np.asarray(way, F), far)


def grid(us, vs, place, field, close=False, spare=None):
    """A sheet: place(u, v) gives where to shoot from and which way. Quads are cut along their shorter diagonal."""
    U, V = np.meshgrid(us, vs, indexing="xy")
    o, d = place(U.ravel().astype(F), V.ravel().astype(F))
    d = d / np.linalg.norm(d, axis=1, keepdims=True)
    p = rays(o, d, field)
    nu, nv = len(us), len(vs)
    uv = np.c_[(U.ravel() - us[0]) / (us[-1] - us[0]), (V.ravel() - vs[0]) / (vs[-1] - vs[0])]
    return p, uv, quads(p, nu, nv)


def quads(p, nu, nv):
    j, i = np.meshgrid(np.arange(nv - 1), np.arange(nu - 1), indexing="ij")
    a = (j * nu + i).ravel()
    b, c, d = a + 1, a + nu + 1, a + nu
    one = np.linalg.norm(p[a] - p[c], axis=1) <= np.linalg.norm(p[b] - p[d], axis=1)
    t1 = np.where(one[:, None], np.c_[a, b, c], np.c_[a, b, d])
    t2 = np.where(one[:, None], np.c_[a, c, d], np.c_[b, c, d])
    t = np.r_[t1, t2]
    area = np.linalg.norm(np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), axis=1)
    return t[area > 1e-4]


def outward(part):
    """Every triangle faces the way the clay does."""
    p, t = part.v, part.tri
    n = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    bad = (n * part.n[t].sum(1)).sum(1) < 0
    t[bad] = t[bad][:, ::-1]


def tangents(v, n, uv, tri):
    """The picture's own sideways direction at each point, as the game will use it."""
    e1, e2 = v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]
    d1, d2 = uv[tri[:, 1]] - uv[tri[:, 0]], uv[tri[:, 2]] - uv[tri[:, 0]]
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    s = np.sign(det)
    k = s / np.maximum(np.abs(det), 1e-12)
    T = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) * k[:, None]
    U = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) * k[:, None]
    T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9)
    U /= np.maximum(np.linalg.norm(U, axis=1, keepdims=True), 1e-9)
    tt, uu = np.zeros_like(v), np.zeros_like(v)
    for i in range(3):
        np.add.at(tt, tri[:, i], T)
        np.add.at(uu, tri[:, i], U)
    t = tt - n * (tt * n).sum(1, keepdims=True)
    size = np.linalg.norm(t, axis=1, keepdims=True)
    side = np.cross(n, np.array([0.3, 0.5, 0.8], F))
    t = np.where(size > 1e-6, t / np.maximum(size, 1e-9), side / np.linalg.norm(side, axis=1, keepdims=True))
    w = np.where((np.cross(n, t) * uu).sum(1) < 0, 1.0, -1.0)       # up the picture, as glTF has it
    return np.c_[t, w].astype(F)


def pack(parts, size):
    """Widest first, each in the highest corner it fits. The sizes are chosen so that everything does."""
    done = []
    for p in sorted(parts, key=lambda p: (-p.size[0] * p.size[1])):
        w, h = p.size
        spots = [(0, 0)] + [(x + a, y2) for x, _, a, _ in done for y2 in [0] + [q[1] + q[3] for q in done]] + [(0, y + b) for _, y, _, b in done] + [(x, y + b) for x, y, _, b in done]
        free = [(y, x) for x, y in set(spots) if x + w <= size and y + h <= size and all(x >= a + c or a >= x + w or y >= b + d or b >= y + h for a, b, c, d in done)]
        assert free, "%s does not fit on the picture" % p.name
        y, x = min(free)
        p.box = (x, y, w, h)
        done.append(p.box)
    return "%d%%" % (100 * sum(a * b for _, _, a, b in done) / size ** 2)


def raster(part, size, pad=3):
    """Which triangle each dot of the picture falls in, and where."""
    x0, y0, w, h = part.box
    pic = part.uv * (np.array([w, h]) - 2 * pad) + np.array([x0 + pad, y0 + pad])
    part.pic = (pic / size).astype(F)
    who = np.full((h, w), -1)
    bar = np.zeros((h, w, 3), F)
    q = pic - [x0, y0]
    for i, t in enumerate(part.tri):
        a, b, c = q[t]
        lo = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1, 0)
        hi = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1, [w, h])
        if (hi <= lo).any():
            continue
        gx, gy = np.meshgrid(np.arange(lo[0], hi[0]) + 0.5, np.arange(lo[1], hi[1]) + 0.5)
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        k0 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / den
        k1 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / den
        k2 = 1 - k0 - k1
        far = np.minimum(np.minimum(k0, k1), k2)
        old = who[lo[1]:hi[1], lo[0]:hi[0]]
        inside = (far >= -1e-4) & (old < 0)
        old[inside] = i
        bar[lo[1]:hi[1], lo[0]:hi[0]][inside] = np.stack([k0, k1, k2], -1)[inside]
    return who, bar


def bake(parts, size, scene=None):
    """Paint, fine shape and shade for every dot."""
    from scipy.ndimage import distance_transform_edt
    colour = np.zeros((size, size, 3), F)
    normal = np.tile(np.array([0.5, 0.5, 1.0], F), (size, size, 1))
    rough = np.ones((size, size), F)
    for part in parts:
        who, bar = raster(part, size)
        T = tangents(part.v, part.n, part.pic, part.tri)
        part.tan = T
        yy, xx = np.nonzero(who >= 0)
        t = part.tri[who[yy, xx]]
        k = bar[yy, xx]
        mixed = lambda a: (a[t] * k[..., None]).sum(1)
        p, n, tan = mixed(part.v), mixed(part.n), mixed(T[:, :3])
        w = T[t[:, 0], 3]
        n1 = n / np.linalg.norm(n, axis=1, keepdims=True)
        far = np.zeros(len(p), F)
        for _ in range(14):
            far -= part.fine(p + n1 * far[:, None]) * 0.75
            far = np.clip(far, -part.reach, part.reach)
        hit = p + n1 * far[:, None]
        nn = slope(part.fine, hit, 0.03)
        nn = np.where((nn * n1).sum(1, keepdims=True) < 0.1, n1, nn)
        tan = tan - n1 * (tan * n1).sum(1, keepdims=True)
        tan /= np.maximum(np.linalg.norm(tan, axis=1, keepdims=True), 1e-9)
        bit = np.cross(n1, tan) * w[:, None]
        local = np.stack([(nn * tan).sum(1), (nn * bit).sum(1), (nn * n1).sum(1)], 1)
        local /= np.linalg.norm(local, axis=1, keepdims=True)
        got = part.paint(hit, nn)
        c, r = got if isinstance(got, tuple) else (got, part.rough)
        shade = np.ones(len(p), F)
        for d, a in ((0.25, 0.35), (0.7, 0.5), (1.8, 0.5), (4.5, 0.55), (9.0, 0.4)):
            f = (scene or part.field)(hit + nn * d) / 0.85
            shade *= 1 - a * np.clip((d - f) / d, 0, 1)
        c = c * (0.3 + 0.7 * shade)[:, None] ** np.array([0.8, 1.0, 1.05], F)
        x0, y0, w_, h_ = part.box
        ci, ni, ri = np.zeros((h_, w_, 3), F), np.zeros((h_, w_, 3), F), np.zeros((h_, w_), F)
        ci[yy, xx], ni[yy, xx], ri[yy, xx] = c, local * 0.5 + 0.5, r
        idx = distance_transform_edt(who < 0, return_distances=False, return_indices=True)
        colour[y0:y0 + h_, x0:x0 + w_] = ci[idx[0], idx[1]]
        normal[y0:y0 + h_, x0:x0 + w_] = ni[idx[0], idx[1]]
        rough[y0:y0 + h_, x0:x0 + w_] = ri[idx[0], idx[1]]
        print("  %-10s %5d triangles, moved up to %.2f cm" % (part.name, len(part.tri) * (2 if part.mirror else 1), np.abs(far).max()), flush=True)
    return colour, normal, rough


def join(parts):
    """All parts as one mesh. A mirrored part is laid down twice and shares its paint."""
    v, n, t, uv, tri, bo, we = [], [], [], [], [], [], []
    at = 0
    for p in parts:
        for side in ((1, -1) if p.mirror else (1,)):
            f = np.array([side, 1, 1], F)
            b, w = p.weigh(p.v * f)
            v.append(p.v * f)
            n.append(p.n * f)
            t.append(np.c_[p.tan[:, :3] * f, p.tan[:, 3] * side])
            uv.append(p.pic)
            tri.append((p.tri if side == 1 else p.tri[:, ::-1]) + at)
            bo.append(b)
            we.append(w)
            at += len(p.v)
    return [np.concatenate(a) for a in (v, n, t, uv, tri, bo, we)]


def share(*pairs):
    """Weights from (bone name, amount) pairs: the four strongest, summing to one."""
    a = np.stack([np.broadcast_to(w, np.shape(pairs[0][1])) for _, w in pairs], 1).astype(F)
    ids = np.array([B[b] for b, _ in pairs])
    if a.shape[1] < 4:
        a = np.c_[a, np.zeros((len(a), 4 - a.shape[1]), F)]
        ids = np.r_[ids, np.zeros(4 - len(ids), int)]
    top = np.argsort(-a, axis=1)[:, :4]
    w = np.take_along_axis(a, top, 1).clip(0)
    w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    b = ids[top]
    b[w <= 0] = 0
    return b, w


def lighter(m, count):
    """Fewer triangles, keeping paint and bones: Blender's own thinning."""
    import bpy
    v, n, t, uv, tri, bo, we = m
    key = np.round(v * 200).astype(int)
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    back = back.ravel()
    face = back[tri]
    ok = (face[:, 0] != face[:, 1]) & (face[:, 1] != face[:, 2]) & (face[:, 0] != face[:, 2])
    face, src = face[ok], tri[ok]
    me = bpy.data.meshes.new("m")
    me.from_pydata(v[first].tolist(), [], face.tolist())
    l = me.uv_layers.new(name="uv")
    loops = np.empty(len(me.loops), int)
    me.loops.foreach_get("vertex_index", loops)
    l.data.foreach_set("uv", uv[src.ravel()].astype(F).ravel())
    o = bpy.data.objects.new("m", me)
    bpy.context.scene.collection.objects.link(o)
    for i in range(len(BONES)):
        g = o.vertex_groups.new(name=str(i))
        for k in range(4):
            for j in np.nonzero((bo[first][:, k] == i) & (we[first][:, k] > 0))[0]:
                g.add([int(j)], float(we[first][j, k]), "ADD")
    d = o.modifiers.new("d", "DECIMATE")
    d.ratio = count / len(face)
    d.use_collapse_triangulate = True
    r = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V = np.empty(len(r.vertices) * 3, F); r.vertices.foreach_get("co", V); V = V.reshape(-1, 3)
    r.calc_loop_triangles()
    tv = np.array([a.vertices[:] for a in r.loop_triangles]); tl = np.array([a.loops[:] for a in r.loop_triangles])
    U = np.empty(len(r.loops) * 2, F); r.uv_layers[0].data.foreach_get("uv", U); U = U.reshape(-1, 2)
    W = np.zeros((len(V), len(BONES)), F)
    for x in r.vertices:
        for g in x.groups:
            W[x.index, g.group] = g.weight
    keys = np.c_[tv.ravel(), np.round(U[tl.ravel()] * 4096).astype(int)]
    _, one, inv = np.unique(keys, axis=0, return_index=True, return_inverse=True)
    pv, pu = tv.ravel()[one], U[tl.ravel()[one]]
    T = inv.reshape(-1, 3)
    from scipy.spatial import cKDTree
    near_ = cKDTree(v).query(V[pv])[1]
    N = n[near_]
    top = np.argsort(-W[pv], axis=1)[:, :4]
    w = np.take_along_axis(W[pv], top, 1)
    w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    P = V[pv]
    return [P, N, tangents(P, N, pu, T), pu, T, top, w]


def game(a):
    """From the bench (cm, y forwards, z up) to the game (m, y up, looking down -z)."""
    return np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)


def write(path, meshes, joints):
    """A small .glb: one skeleton, one mesh for each distance."""
    buf, views, accs = b"", [], []

    def put(a, kind, comp, target, lim=False):
        nonlocal buf
        raw = a.tobytes()
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(raw), **({"target": target} if target else {})})
        acc = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
        if lim:
            acc["min"], acc["max"] = a.min(0).tolist(), a.max(0).tolist()
        if comp == 5123 and kind == "VEC4" and a.dtype == np.uint16 and not np.issubdtype(a.dtype, np.floating) and target == 34962 and lim is None:
            acc["normalized"] = True
        accs.append(acc)
        buf += raw + b"\0" * (-len(raw) % 4)
        return len(accs) - 1

    nb = len(BONES)
    nodes = [{"name": b, "translation": (np.array([j[0], j[2], -j[1]]) / 100).tolist()} for b, j in zip(BONES, joints)]
    gm, count = [], []
    for i, (v, n, t, uv, tri, bo, we) in enumerate(meshes):
        a = {"POSITION": put((game(v) / 100).astype(F), "VEC3", 5126, 34962, True), "NORMAL": put(game(n).astype(F), "VEC3", 5126, 34962),
             "TANGENT": put(np.c_[game(t[:, :3]), t[:, 3]].astype(F), "VEC4", 5126, 34962), "TEXCOORD_0": put(uv.astype(F), "VEC2", 5126, 34962),
             "JOINTS_0": put(bo.astype(np.uint8), "VEC4", 5121, 34962), "WEIGHTS_0": put(we.astype(F), "VEC4", 5126, 34962)}
        gm.append({"name": "far%d" % i, "primitives": [{"attributes": a, "indices": put(tri.astype(np.uint16).ravel(), "SCALAR", 5123, 34963), "material": 0}]})
        nodes.append({"name": "far%d" % i, "mesh": i, "skin": 0})
        count.append(len(tri))
    bind = np.tile(np.eye(4, dtype=F), (nb, 1, 1))
    for i in range(nb):
        bind[i, 3, :3] = -np.array(nodes[i]["translation"])
    ib = put(bind.reshape(nb, 16), "MAT4", 5126, None)
    nodes.append({"name": "bones", "children": list(range(nb))})
    top = len(nodes) - 1
    g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [top] + list(range(nb, top))}], "nodes": nodes, "meshes": gm,
         "skins": [{"joints": list(range(nb)), "inverseBindMatrices": ib, "skeleton": top}], "materials": [{"name": "person"}],
         "buffers": [{"byteLength": len(buf)}], "bufferViews": views, "accessors": accs}
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(buf)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(buf), 0x004E4942) + buf)
    return count
