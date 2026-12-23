"""Hands and shoes as clay, each in its own frame."""
import numpy as np
from clay import *
from head import noise, mix, spot


def frame(at, along, up):
    """Columns: along, up, across."""
    a = np.asarray(along, F) / np.linalg.norm(along)
    u = np.asarray(up, F) - a * (np.asarray(up, F) @ a)
    u /= np.linalg.norm(u)
    return np.asarray(at, F), np.stack([a, u, np.cross(a, u)], 1)


# Along to the fingertips, up out of the back of the hand, across towards the thumb.
def fingers():
    out = []
    for base, long, r, spread in (((8.3, 0.35, 2.75), (3.9, 2.4, 1.9), 0.80, 4), ((8.6, 0.55, 0.95), (4.3, 2.8, 2.0), 0.82, 1), ((8.2, 0.4, -0.85), (4.0, 2.6, 1.95), 0.77, -2), ((7.5, 0.0, -2.5), (3.1, 1.9, 1.7), 0.68, -6)):
        p = np.array(base, float)
        pts = [(*p, r * 1.08)]
        bend = 0.0
        for k, (l, b) in enumerate(zip(long, (16, 20, 12))):
            bend += np.radians(b)
            p = p + l * np.array([np.cos(bend), -np.sin(bend), np.sin(np.radians(spread)) * (1 - 0.3 * k)])
            pts.append((*p, r * (0.98, 0.88, 0.74)[k]))
        out.append(pts)
    return out


FINGERS = fingers()
THUMB = [(1.6, -0.5, 1.7, 1.25), (4.9, -1.3, 4.0, 1.12), (7.7, -1.9, 5.3, 0.95), (9.9, -2.4, 5.9, 0.76)]


def hand(q, strong=1.0):
    f = None
    for i, pts in enumerate(FINGERS):
        g = None
        for a, b in zip(pts[:-1], pts[1:]):
            h = bone(q, a[:3], b[:3], a[3] * strong, b[3] * strong * 0.98)
            g = h if g is None else smin(g, h, 0.25)
        for a in pts[1:3]:                                    # knuckles
            g = smin(g, ell(q, (a[0], a[1] + 0.12, a[2]), (0.75, a[3] * 1.02, a[3] * 1.08)), 0.35)
        f = g if f is None else np.minimum(f, g)
    palm = None
    for pts, w in zip(FINGERS, (1.25, 1.2, 1.1, 1.0)):
        a = pts[0]
        h = bone(q, (0.2, 0.05, a[2] * 0.48), (a[0] - 0.2, a[1] - 0.35, a[2]), 1.35, w)
        palm = h if palm is None else smin(palm, h, 1.3)
    palm = smin(palm, ell(q, (3.6, -0.9, 2.2), (3.2, 1.35, 1.7), rot(y=-24)), 1.0)
    palm = smin(palm, ell(q, (3.8, -0.7, -2.2), (3.4, 1.2, 1.2)), 1.0)
    f = smin(f, palm, 0.7)
    t = chain(q, [(*a[:3], a[3] * strong) for a in THUMB], 0.35)
    f = smin(f, t, 0.9)
    f = smin(f, bone(q, (-4.0, 0, 0), (0.6, 0, 0), 2.5, 2.0, ((0, 1, 0), 0.8)), 1.2)
    for pts in FINGERS:                                       # knuckles and the cords to them
        a = pts[0]
        f = f - 0.16 * spot(q, (a[0] - 0.1, a[1] + 0.9, a[2]), (0.8, 0.9, 0.6))
        d, _ = near(q[:, [0, 2]], np.array([(1.5, a[2] * 0.35), (a[0] - 0.6, a[2])], F))
        f = f - 0.09 * np.exp(-(d / 0.22) ** 2) * smooth(0.2, 0.9, q[:, 1])
    return f


def nails():
    out = []
    for pts, w in [(p, 0.5) for p in FINGERS] + [(THUMB, 0.62)]:
        a, b = np.array(pts[-2][:3]), np.array(pts[-1][:3])
        d = (b - a) / np.linalg.norm(b - a)
        up = np.array((0, 1, 0.0)) if len(pts) == 4 and pts is not THUMB else np.array((0.1, 0.75, 0.55))
        up = up - d * (up @ d)
        up /= np.linalg.norm(up)
        out.append((b + d * 0.1 + up * pts[-1][3] * 0.8, d, np.cross(d, up), up, w))
    return out


NAILS = nails()


def hand_paint(q, base, dirt=0.35):
    c = np.tile(np.array(base, F), (len(q), 1))
    c = mix(c, np.array(base) * (0.86, 0.76, 0.72), 0.35 + 0.35 * noise(q, 1.5, 3) + 0.25 * noise(q, 0.5, 4))
    for pts in FINGERS + [THUMB]:
        for a in pts[:3]:
            c = mix(c, np.array(base) * (0.90, 0.64, 0.58), 0.55 * spot(q, (a[0], a[1] + 0.6, a[2]), (0.75, 0.9, 0.75)))
            c = c * (1 - 0.16 * np.exp(-((q[:, 0] - a[0]) / 0.09) ** 2) * spot(q, a[:3], (0.7, 1.3, 0.8)))[:, None]
    for o, d, s, up, w in NAILS:
        e = q - o.astype(F)
        u, v, h = e @ d.astype(F), e @ s.astype(F), e @ up.astype(F)
        inside = np.maximum(np.abs(v) / w, np.abs(u) / (w * 1.15))
        on = (h > -0.45) & (np.abs(u) < 1.2) & (np.abs(v) < 1.0)
        c = mix(c, (0.86, 0.68, 0.60), on * smooth(1.02, 0.86, inside) * 0.8)
        c = mix(c, (0.30, 0.20, 0.15), on * 0.7 * np.exp(-((inside - 1.05) / 0.13) ** 2))
    grime = smooth(0.1, 0.8, noise(q, 0.9, 8) + 0.5 * noise(q, 0.3, 9))
    return mix(c, (0.36, 0.26, 0.19), dirt * grime)


# x across, y to the toe, z up; the ankle is over (0, 0).
SHOE = [(-6.6, 0.8, 3.4, 1.4, 2.4), (-6.0, 2.5, 6.6, 0.4, 3.0), (-4.0, 3.2, 8.6, 0.0, 3.4), (0.0, 3.5, 9.0, 0.0, 3.4), (4.0, 3.7, 7.6, 0.0, 3.0),
        (8.0, 4.2, 5.7, 0.0, 2.4), (12.0, 4.55, 4.5, 0.0, 2.0), (15.0, 4.2, 3.7, 0.0, 1.8), (17.0, 2.9, 3.0, 0.3, 1.7), (17.8, 0.8, 2.1, 1.1, 1.6)]


def shoe(p, long=1.0):
    q = p[:, [0, 2, 1]].copy()
    q[:, 2] /= long
    q[:, 0] += 0.012 * np.maximum(q[:, 2], 0) ** 2 * 0.25
    f = loft(q, [(y, w, top, bot, mid, 2.3, 4.0) for y, w, top, bot, mid in SHOE])
    x, y, z = np.abs(p[:, 0]), p[:, 1] / long, p[:, 2]
    f = f - 0.22 * smooth(1.25, 1.05, z)                                              # sole
    f = np.where(z < 1.7, f + 0.35 * np.exp(-((y + 0.2 - 1.6) / 1.3) ** 2) * (z < 1.6), f)  # the waist before the heel
    strap = np.abs(y - 2.9 - (z - 6) * 0.35) - 1.25                                    # latchets over a tongue
    f = f - 0.25 * smooth(0.15, -0.1, strap) * smooth(2.2, 3.4, z)
    f = f - 0.45 * np.exp(-((np.hypot(p[:, 0], (y - 4.0) * 0.9) / 0.9) ** 2)) * (z > 5)      # the knot
    f = f - 0.12 * ridge_(y * 3.2 + x * 0.5) * np.exp(-((y - 8.2) / 1.8) ** 2) * smooth(2.5, 4, z)  # creased across the toes
    return f


def ridge_(x):
    return np.cos(x)
