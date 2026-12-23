"""The light mesh of a face, set out by hand: rings round eyes and mouth, a nose, and enough between them."""
import numpy as np
from clay import *
from head import UPPER, LOWER, MOUTH, BROW, EYE, BALL, skew

EYE_X = [1.62, 2.0, 2.55, 3.1, 3.65, 4.1, 4.5]


def face_sheet(field, chin):
    from mathutils.geometry import delaunay_2d_cdt
    pts, lines = [], []                     # (x, z) seen from the front, for her right side

    def put(line, closed=False):
        i = [add(p) for p in line]
        lines.extend(zip(i[:-1], i[1:]))
        if closed:
            lines.append((i[-1], i[0]))
        return i

    def add(p):
        for i, q in enumerate(pts):
            if abs(q[0] - p[0]) + abs(q[1] - p[1]) < 0.02:
                return i
        pts.append((float(p[0]), float(p[1])))
        return len(pts) - 1

    up, low = np.interp(EYE_X, *UPPER), np.interp(EYE_X, *LOWER)
    ring = [(x, z + 0.02) for x, z in zip(EYE_X, up)] + [(x, z - 0.02) for x, z in zip(EYE_X[-2:0:-1], low[-2:0:-1])]
    eye = put(ring, True)
    put([(1.4, 11.1)] + [(x, z + 0.42) for x, z in zip(EYE_X[1:-1], up[1:-1])] + [(4.85, 11.15)] + [(x, z - 0.42) for x, z in zip(EYE_X[-2:0:-1], low[-2:0:-1])], True)
    put([(1.15, 11.9), (1.9, 12.6), (3.0, 12.95), (4.2, 12.75), (5.1, 12.0)])
    put([(1.25, 10.3), (2.0, 9.75), (3.1, 9.5), (4.3, 9.75), (5.2, 10.5)])
    put([(0.4, 13.0), (1.9, 13.6), (3.2, 13.8), (4.5, 13.4)])
    # Nose.
    put([(0, 13.0), (0, 11.9), (0, 11.0), (0, 10.0), (0, 9.0), (0, 8.2), (0, 7.6), (0, 7.05), (0, 6.75), (0, 6.05), (0, 5.22)])
    put([(0.55, 12.0), (0.55, 11.0), (0.6, 10.0), (0.65, 9.0), (0.62, 8.2), (0.55, 7.6), (0.32, 7.05), (0.3, 6.75)])
    put([(1.05, 10.0), (1.15, 9.0), (1.2, 8.1), (1.0, 7.6), (0.88, 7.05), (0.6, 6.98), (0.32, 7.05)])
    put([(1.2, 8.1), (1.6, 7.75), (1.74, 7.35), (1.55, 6.95), (1.1, 6.78), (0.6, 6.55), (0.3, 6.75)])
    # Mouth.
    lip = put([(0, 4.6), (0.55, 4.67), (1.2, 4.62), (1.9, 4.56), (2.52, 4.52)])
    put([(0, 5.22), (0.5, 5.4), (1.25, 5.2), (1.95, 4.9), (2.52, 4.52), (1.95, 4.2), (1.2, 3.86), (0.55, 3.76), (0, 3.76)])
    put([(0, 4.95), (0.5, 5.03), (1.25, 4.9)])
    put([(0, 4.2), (0.6, 4.2), (1.25, 4.28)])
    put([(0.4, 6.05), (1.0, 5.95), (1.9, 5.5), (2.95, 4.55), (2.3, 3.5), (1.3, 3.1), (0, 3.1)])
    put([(1.95, 7.3), (2.4, 6.5), (3.2, 5.3), (3.35, 4.2), (3.0, 3.1), (1.9, 2.3)])
    put([(0, 2.4), (0, 1.7), (0, 0.9), (0, 0.45)])
    put([(0.9, 2.2), (0.95, 1.4), (0.9, 0.7)])
    n0 = len(pts)
    P = np.array(pts, F)
    lx = np.c_[P[:, 0], np.zeros(len(P)), P[:, 1]].astype(F)
    lx[:, 1] = 9
    lx = lx - skew(lx)
    left = P[:, 0] > 0.001
    rows = [lx]
    lx2 = np.c_[-P[:, 0], np.full(len(P), 9.0), P[:, 1]].astype(F)
    rows.append((lx2 - skew(lx2))[left])
    where = np.full(n0, -1)
    where[left] = n0 + np.arange(left.sum())
    where[~left] = np.nonzero(~left)[0]
    front = np.concatenate(rows)
    # In the eye the ring sits on the rim, not on the ball behind it.
    o = np.c_[front[:, 0], np.full(len(front), 16.0), front[:, 2]].astype(F)
    hit = cast(field, o + chin, np.tile(np.array((0, -1, 0), F), (len(o), 1)), turns=90) - chin
    # Sides and neck, by angle and height.
    side = []
    for z in (-11, -8.6, -6.0, -3.6, -1.6, -0.2, 1.3, 2.9, 4.6, 6.4, 8.2, 10.0, 11.8, 13.6, 15.4, 17.2, 18.8):
        step = 24 if z < -1 else 17
        off = 0.5 * step * (len(side) % 2)
        reach = 102 if z < 0 else 98
        for a in np.arange(-reach, reach + 0.1, step):
            side.append((np.radians(a), z))
    for a in np.arange(-100, 101, 20):
        side.append((np.radians(a), -13.5))
    side = np.array(side, F)
    d = np.stack([np.sin(side[:, 0]), np.cos(side[:, 0]), np.zeros(len(side))], 1).astype(F)
    HUBY = -1.0
    o = d * 26 + np.c_[np.zeros(len(side)), np.full(len(side), HUBY), side[:, 1]].astype(F)
    s_hit = cast(field, o + chin, -d, turns=90) - chin
    chart = lambda p: np.c_[np.arctan2(p[:, 0], p[:, 1] - HUBY) * 9.0, p[:, 2]]
    A, S = chart(hit), chart(s_hit)
    from scipy.spatial import cKDTree
    gap = cKDTree(A).query(S)[0]
    # nothing extra inside the drawn part
    keep = gap > 1.05
    p3 = np.concatenate([hit, s_hit[keep]])
    c2 = np.concatenate([A, S[keep]])
    L = np.array(lines)
    edges = np.concatenate([L, where[L]])
    res = delaunay_2d_cdt([tuple(map(float, q)) for q in c2], [tuple(map(int, e)) for e in edges if e[0] != e[1]], [], 0, 1e-5)
    co, faces, src = res[0], res[2], res[3]
    ids = np.array([s[0] if s else -1 for s in src])
    extra = ids < 0
    V = np.zeros((len(co), 3), F)
    V[~extra] = p3[ids[~extra]]
    if extra.any():
        q = np.array([co[i][:] for i in np.nonzero(extra)[0]], F)
        dd = np.stack([np.sin(q[:, 0] / 9), np.cos(q[:, 0] / 9), np.zeros(len(q))], 1).astype(F)
        V[extra] = cast(field, dd * 26 + np.c_[np.zeros(len(q)), np.full(len(q), HUBY), q[:, 1]].astype(F) + chin, -dd, turns=90) - chin
    C = np.array([c[:] for c in co], F)
    T = np.array([f for f in faces if len(f) == 3])
    print("face: %d points, %d not set by hand crossings" % (len(V), extra.sum()))
    # Open the eyes.
    back = {int(s): i for i, s in enumerate(ids) if s >= 0}
    return finish(V, C, T, eye, lip, where, back, chin)


def inside(poly, q):
    x, y = q[:, 0], q[:, 1]
    out = np.zeros(len(q), bool)
    for (x0, y0), (x1, y1) in zip(poly, np.roll(poly, -1, 0)):
        hit = ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0 + 1e-12) + x0)
        out ^= hit
    return out


def finish(V, C, T, eye, lip, where, back, chin):
    mid = C[T].mean(1)
    extra_v, extra_c, extra_t = [], [], []
    at = len(V)
    for ids in (eye, [where[i] for i in eye]):
        k = [back[int(i)] for i in ids]
        hole = inside(C[k], mid)
        T, mid = T[~hole], mid[~hole]
        c = EYE * np.array((np.sign(V[k][:, 0].mean()), 1, 1), F)          # the rim turns in to the ball
        d = V[k] - c
        flat = V[k] + np.array((0, -1, 0), F) * 0.4
        for _ in range(3):
            e = flat - c
            flat = c + e / np.linalg.norm(e, axis=1, keepdims=True) * (BALL + 0.0)
        cen = C[k].mean(0)
        extra_v.append(flat)
        extra_c.append(cen + (C[k] - cen) * 0.8)
        n = len(k)
        for i in range(n):
            j = (i + 1) % n
            extra_t += [(k[i], k[j], at + j), (k[i], at + j, at + i)]
        at += n
    # Part the lips: triangles below the line get points of their own.
    line = [back[int(where[i])] for i in lip[::-1]] + [back[int(i)] for i in lip[1:]]
    zs = np.interp(mid[:, 0], C[line][:, 0], C[line][:, 1])
    inx = (mid[:, 0] > C[line[0], 0]) & (mid[:, 0] < C[line[-1], 0])
    below = inx & (mid[:, 1] < zs) & (mid[:, 1] > 1)
    twin = {}
    for i in line[1:-1]:
        twin[i] = at + len(twin)
    extra_v.append(V[list(twin)] - np.array((0, 0, 0.03), F))
    extra_c.append(C[list(twin)] - np.array((0, 0.02), F))
    for r in np.nonzero(below)[0]:
        T[r] = [twin.get(int(i), int(i)) for i in T[r]]
    V, C = np.concatenate([V] + extra_v), np.concatenate([C] + extra_c)
    T = np.concatenate([T, np.array(extra_t)])
    # The picture gives the middle of the face the most room.
    u = np.sign(C[:, 0]) * np.abs(C[:, 0] / 16.2) ** 0.82
    w = np.interp(C[:, 1], [-13.5, -2, 0, 18, 19], [0, 0.13, 0.17, 0.985, 1.0])
    uv = np.c_[u * 0.5 + 0.5, 1 - w]
    return V + chin, uv.clip(0, 1), T
