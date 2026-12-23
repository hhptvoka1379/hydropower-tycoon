"""Joan, a widow of about 45 who runs the mill. python3 joan.py <folder> [quick]"""
import sys, os, time
import numpy as np
from clay import *
from figure import *
from wear import *

CHIN = np.array((0, 2.2, 138.0), F)            # where the head's own nought stands
SH, EL, WR = np.array((15.6, -2.0, 128.6), F), np.array((30.6, -3.0, 104.6), F), np.array((42.0, 1.6, 84.6), F)
ARM = curve([SH - (EL - SH) * 0.35 + np.array((0, 0, -1.5)), SH, EL, WR, WR + (WR - EL) * 0.3], 60)
AL = float(np.linalg.norm(np.diff(ARM, axis=0), axis=1).sum())
pi = np.pi


def fold(p):
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    return q


def face(p):
    return head(p - CHIN)


# ---- the body under the clothes ----

def flesh(p):
    q = fold(p)
    f = loft(q, [(84, 17.2, 11.5, -13.5, -1, 2.0, 2.0), (92, 15.2, 11.0, -12.0, -1, 2.0, 2.0), (99, 12.9, 10.2, -9.8, -0.5, 2.05, 2.1), (105, 13.4, 11.0, -10.2, -0.5, 2.1, 2.2),
                 (111, 14.8, 12.6, -11.4, -1, 2.1, 2.2), (117, 16.0, 13.4, -12.2, -1.5, 2.1, 2.2), (122, 16.4, 11.8, -12.5, -2, 2.1, 2.2), (127, 15.6, 8.0, -11.8, -2.5, 2.1, 2.2), (131, 11.5, 4.8, -10.0, -3, 2, 2), (134, 6.0, 3.2, -8.4, -3, 2, 2)])
    f = smin(f, ell(q, (6.6, 9.4, 116.6), (6.2, 5.6, 6.0)), 3.0)
    f = smin(f, bone(q, (4.0, -4.2, 134.5), SH, 4.2, 4.6), 4.0)
    f = smin(f, bone(q, SH, SH + (EL - SH) * 0.5, 5.4, 5.0), 3.0)
    f = smin(f, bone(q, (0, -4.0, 126), (0, 0.6, 142.0), 5.4, 5.0), 2.5)
    return f


def hips(p):
    q = fold(p)
    return loft(q, [(4, 34, 28, -36, -3, 2, 2), (20, 33, 27, -35, -3, 2, 2), (50, 29.5, 22.5, -30, -3, 2, 2), (72, 26, 18.5, -26.5, -3, 2, 2), (84, 23, 15.6, -23.0, -2.6, 2, 2), (91, 19.2, 13.0, -18.5, -2, 2, 2),
                    (96, 14.8, 11.0, -12.6, -1, 2, 2), (99.5, 13.4, 10.6, -10.4, -0.5, 2, 2), (101, 13.2, 10.5, -10.2, -0.5, 2, 2)])


# ---- clothes ----

FOLD, UNDER = Folds(17, 5), Folds(15, 9)


def round_(p, y=-3.0):
    return np.arctan2(p[:, 0], p[:, 1] - y)


def lift(a):
    """The skirt is kilted up a little at her right side, for work."""
    return 5.5 * np.exp(-((a - 1.0) / 0.5) ** 2)


def skirt(p):
    a, t = round_(p), np.clip((99.5 - p[:, 2]) / 78, 0, 1.1)
    deep = np.interp(t, [0, 0.03, 0.15, 0.5, 1], [0.25, 0.7, 1.25, 2.2, 3.1])
    front = 1 - 0.45 * np.exp(-(a / 0.75) ** 2)
    f = hips(p) - deep * front * FOLD.at(a, t)
    tuck = np.hypot((a - 1.0) * 22, (p[:, 2] - (34 + 0)) * 0.5)
    f = f + 1.2 * np.exp(-(tuck / 5) ** 2)
    return f * 0.8


def petticoat(p):
    a, t = round_(p), np.clip((99.5 - p[:, 2]) / 92, 0, 1.1)
    return (hips(p) + 2.9 - 1.9 * UNDER.at(a, t)) * 0.8


def apron_edge(z):
    return np.interp(z, [30, 60, 90, 99], [0.92, 0.95, 0.98, 0.92])


GATHER = Folds(34, 12)


def apron(p):
    a, t = round_(p), np.clip((100.5 - p[:, 2]) / 66, 0, 1.1)
    soft = np.interp(t, [0, 0.1, 1], [0.0, 0.45, 0.62])
    deep = np.interp(t, [0, 0.03, 0.15, 0.5, 1], [0.25, 0.7, 1.25, 2.2, 3.0]) * 0.55
    f = hips(p) - deep * (FOLD.at(a, t) * soft + 0.55 + 0.35 * smooth(0, 0.3, t))
    f = f - 0.5 - 0.3 * GATHER.at(a, t) * smooth(0.6, 0.02, t)
    band = np.abs(p[:, 2] - 99.4) - 1.3
    f = np.where(band < 0, f - 0.35 * smooth(0, -0.25, band), f)
    crease = np.exp(-((a * 25) / 0.5) ** 2) + np.exp(-((p[:, 2] - 66) / 0.4) ** 2)     # it was folded away
    return (f - 0.12 * crease * smooth(0.05, 0.2, t)) * 0.8


def bodice(p):
    f = flesh(p) - 0.75
    a = round_(p, -2.0)
    z = p[:, 2]
    s = np.abs(p[:, 0])
    ahead = p[:, 1] > 0
    gap = 1.5 + (z - 97) * 0.075                                             # laced over the shift
    d = s - gap
    f = f + np.where(ahead, 0.35 * smooth(0.12, -0.12, d), 0)
    f = f - np.where(ahead, 0.14 * np.exp(-((d - 0.5) / 0.35) ** 2), 0)        # bound edge
    if LACE:
        k = (z - 96) / 2.9
        i = k - np.floor(k)
        x = p[:, 0] / gap
        way = np.abs((i * 2 - 1) - x * np.where(np.floor(k) % 2 == 0, 1, -1))
        f = f - np.where(ahead & (d < 0.6), 0.32 * np.exp(-(way * 2.9 / 2 / 0.27) ** 2), 0)
        f = f - 0.10 * np.exp(-((s - (7.2 + (z - 97) * 0.12)) / 0.16) ** 2) * ahead      # seams over the bones
    pull = 0.16 * np.sin(z * 1.25 + 1.6 * np.sin(a * 4)) * np.exp(-((z - 101) / 5.0) ** 2) * np.exp(-((np.abs(a) - 1.35) / 0.6) ** 2)
    pull = pull + 0.2 * np.exp(-((z - (108 + 3 * np.sin(a * 3))) / 0.7) ** 2) * np.exp(-((np.abs(a) - 1.2) / 0.35) ** 2)
    return f - pull


LACE = True


def sleeve(p):
    q = fold(p)
    a, r, l = about(q, ARM)
    s = l / AL
    R = np.interp(s, [0, 0.12, 0.2, 0.32, 0.42, 0.5, 0.545, 0.58, 0.61], [5.0, 6.6, 7.2, 7.1, 6.9, 7.1, 6.8, 5.6, 5.1])
    R = R + 0.5 * np.cos(a) * smooth(0.1, 0.4, s)
    side = np.where(p[:, 0] > 0, 0.0, 2.0)
    long = ridge(a * 7 + 1.4 * np.sin(a * 2 + side) + 5 * s) * np.interp(s, [0.05, 0.2, 0.4, 0.5], [0.45, 0.35, 0.3, 0.05])
    roll = ridge((l + 0.9 * np.sin(a * 2 + side) + 0.7 * np.sin(a * 3 + 1 + side)) * 6.283 / 2.6) * np.interp(s, [0.36, 0.44, 0.5, 0.56, 0.6], [0, 0.35, 0.62, 0.5, 0.1])
    return (r - R - long - roll) * 0.75


def forearm(p):
    q = fold(p)
    mid = EL + (WR - EL) * 0.3
    f = bone(q, EL + (EL - SH) * -0.1, mid, 4.3, 4.35)
    f = smin(f, bone(q, mid, WR, 4.25, 2.55), 1.5)
    f = smin(f, bone(q, EL + (WR - EL) * 0.12 + np.array((1.3, 0.8, 0)), EL + (WR - EL) * 0.5 + np.array((0.4, 0.8, 0)), 3.0, 2.2), 2.0)
    return f


def kerchief(p):
    f = flesh(p) - 1.0
    q = p - np.array((0, -2, 112), F)
    a = np.arctan2(p[:, 0], p[:, 1] + 2)
    h = np.arctan2(q[:, 2], np.hypot(q[:, 0], q[:, 1]))
    # folds run from behind the neck, over the shoulder, down to the front
    run = h * 9 + 1.1 * np.abs(a) + 0.4 * np.sin(a * 2 + 1)
    g = ridge(run * 2.1 + 0.5 * np.sin(a * 3)) * smooth(2.7, 1.2, np.abs(a)) + 0.6 * ridge(run * 1.2 + 1)
    f = f - 0.32 * g * smooth(0.15, 0.4, h)
    over = p[:, 0] + (p[:, 2] - 122) * 0.42 + 0.2                             # right over left
    f = f - np.where(p[:, 1] > 0, 0.45 * smooth(-0.15, 0.15, over), 0) * smooth(133, 129, p[:, 2])
    return f


def hair(p):
    q = p - CHIN
    x = np.abs(q[:, 0])
    f = head(q) - 0.55
    a = np.arctan2(q[:, 2] - 12, q[:, 1] + 1)
    lock = np.sin(x * 5.2 + 2.0 * a + 1.5 * np.sin(q[:, 0] * 1.3)) * 0.10 + np.sin(x * 11 + 3 * a) * 0.05
    f = f - lock + 0.35 * np.exp(-(q[:, 0] / 0.22) ** 2)                      # parted in the middle
    line = q[:, 1] - np.interp(q[:, 2], [3.0, 8.0, 11.0, 13.5, 15.5, 16.8, 17.6], [0.8, 1.6, 2.9, 4.9, 6.6, 8.3, 20.0]) + 0.35 * np.sin(q[:, 0] * 2.1)
    return smax(f, line, 0.5)


def capped(p):
    """Head and hair, for the cap to sit on."""
    q = p - CHIN
    f = smin(head(q), ell(q, (0, -5.6, 14.2), (6.4, 5.8, 6.6)), 3.0)
    return smin(f, ell(q, (0, -0.4, 12.0), (7.6, 6.0, 8.0)), 2.0)


HUB = CHIN + np.array((0, -1.0, 13.0), F)


def polar(p):
    d = p - HUB
    r = np.linalg.norm(d, axis=1)
    return np.arctan2(d[:, 0], d[:, 2]), np.degrees(np.arccos(np.clip(-d[:, 1] / np.maximum(r, 1e-6), -1, 1))), r


def brim(a):
    """How far forward the cap comes, going round from the crown (0) to the nape (pi)."""
    return np.interp(np.abs(a), [0, 0.5, 1.0, 1.45, 1.9, 2.3, 2.7, pi], [139, 137, 130, 121, 112, 100, 80, 68])


def coif(p):
    a, g, r = polar(p)
    f = capped(p) - 0.8
    e = brim(a) - g                                                       # degrees back from the edge
    f = f - 0.22 * smooth(21, 18, e) - 0.25 * np.exp(-((e - 1) / 2.0) ** 2)      # the turned-back band
    f = f + 0.25 * np.exp(-((e - 20.5) / 1.6) ** 2)
    f = f - 0.17 * ridge(a * 15 + 0.8 * np.sin(a * 4)) * smooth(18, 30, e) * smooth(0, 25, g)
    f = f - 0.12 * np.sin(a * 9 + e * 0.3) * smooth(20, 0, e) * 0.6
    return f


# ---- putting her together ----

from limbs import *

HAND, HR = frame(WR, WR - EL, (1.0, -0.15, 0.55))
if HR[:, 2] @ np.array((0, 1, 0)) < 0:            # the thumb is to the front
    HR = np.stack([HR[:, 0], HR[:, 1], -HR[:, 2]], 1)
FOOT = np.array((9.0, -2.5, 0.0), F)
TOE = rot(z=-9)


def palm(p):
    return hand((fold(p) - HAND) @ HR)


def arm_skin(p):
    return smin(forearm(p), palm(p), 1.5)


def shod(p):
    return shoe((fold(p) - FOOT) @ TOE)


def hose(p):
    q = fold(p)
    return bone(q, FOOT + np.array((0, -0.5, 5), F), FOOT + np.array((0.3, 1.0, 30), F), 3.6, 5.2) - 0.1 * np.sin(q[:, 2] * 2.2 + q[:, 0])


def scene(p):
    """Everything at once, for the shade things throw on each other."""
    z = p[:, 2]
    f = np.full(len(p), 30.0, F)

    def add(m, g):
        if m.any():
            f[m] = np.minimum(f[m], g(p[m]))
    add(z > 118, face)
    add(z > 118, coif)
    add(z > 124, hair)
    add((z > 100) & (z < 150), kerchief)
    add((z > 84) & (z < 135), bodice)
    add((z > 95) & (z < 142), sleeve)
    add((z > 60) & (z < 118), arm_skin)
    add((z < 101) & (z > 12), skirt)
    add((z < 101) & (z > 25), lambda q: np.where(q[:, 1] > 0, apron(q), 30))
    add(z < 40, petticoat)
    add(z < 14, shod)
    return f


def build():
    parts = []
    LINEN, WOOL, RUST, RED = np.array((0.80, 0.755, 0.655)), np.array((0.335, 0.375, 0.40)), np.array((0.43, 0.275, 0.19)), np.array((0.53, 0.235, 0.17))

    def cloth(p, base, seed, thread=0.05, wear=0.1):
        k = 1 + wear * noise(p, 7, seed) + wear * 0.7 * noise(p, 2.2, seed + 1) + thread * weave(p) + thread * noise(p, 0.3, seed + 2)
        return np.asarray(base, F) * k[:, None]

    def flour(p, c, much, seed=31):
        k = smooth(0.05, 0.9, 0.6 * noise(p, 3.5, seed) + 0.5 * noise(p, 0.7, seed + 1) + 0.35)
        return mix(c, (0.86, 0.83, 0.76), much * k)

    # Face and neck, brow hair with it.
    from topo import face_sheet
    v, uv, tri = face_sheet(lambda p: np.minimum(face(p), hair(p)), CHIN)

    def face_paint(p, n):
        q = p - CHIN
        c = skin(q)
        c = mix(c, (0.72, 0.50, 0.41), 0.35 * smooth(0, -5, q[:, 2]))
        c = flour(p, c, 0.16 * spot(q, (4.5, 7, 8), (2.5, 3, 2.5)) + 0.12)
        h = hair(p) < face(p) + 0.02
        x = q[:, 0]
        strand = 0.5 + 0.5 * np.sin(np.abs(x) * 26 + 6 * noise(p, 1.4, 12) + q[:, 2] * 2.4 - q[:, 1] * 3)
        g = np.array((0.30, 0.205, 0.14), F) + strand[:, None] * np.array((0.17, 0.13, 0.10), F)
        g = mix(g, (0.62, 0.59, 0.54), smooth(0.35, 0.9, noise(p, 0.5, 14) + 0.5 * np.exp(-((np.abs(x) - 4.5) / 1.5) ** 2)) * 0.7)     # going grey
        c[h] = g[h]
        # down on the skin where the hair starts
        edge = np.exp(-(np.maximum(face(p) * -1 + hair(p), 0) / 0.18) ** 2) * ~h
        c = mix(c, (0.42, 0.29, 0.21), 0.6 * edge)
        d, _ = near(fold(q)[:, [0, 2]], np.array([(4.75, 11.2), (5.6, 11.9)], F))
        for a, b in (((4.8, 11.1), (5.7, 11.6)), ((4.85, 10.9), (5.8, 10.9)), ((4.8, 10.7), (5.6, 10.2))):       # crow's feet
            d, _ = near(fold(q)[:, [0, 2]], np.array([a, b], F))
            c = mix(c, (0.50, 0.32, 0.26), 0.5 * np.exp(-(d / 0.07) ** 2) * (q[:, 1] > 4))
        return c, np.where(h, 0.7, 0.62)

    def face_fine(p):
        q = p - CHIN
        s = fold(q)
        f = np.minimum(face(p), hair(p))
        on = q[:, 1] > 3
        w = 0
        for z, a in ((14.2, 0.05), (15.0, 0.06), (15.9, 0.045)):               # lines across the brow
            w = w + a * np.exp(-((q[:, 2] - z - 0.15 * np.sin(q[:, 0] * 1.1 + z)) / 0.1) ** 2) * smooth(4.2, 2.5, s[:, 0])
        for a, b in (((4.8, 11.1), (5.7, 11.6)), ((4.85, 10.9), (5.8, 10.9)), ((4.8, 10.7), (5.6, 10.2)), ((0.35, 12.4), (0.45, 13.3))):
            d, _ = near(s[:, [0, 2]], np.array([a, b], F))
            w = w + 0.06 * np.exp(-(d / 0.09) ** 2)
        for z in (-2.6, -4.6):                                                     # and round the throat
            w = w + 0.07 * np.exp(-((q[:, 2] - z + 0.05 * q[:, 0] ** 2 * 0.3) / 0.13) ** 2)
        return f + w * on + 0.012 * noise(p, 0.22, 17) * on

    def face_weigh(p):
        q = p - CHIN
        s = fold(q)
        neck = smooth(-7.5, -0.5, q[:, 2] + 0.35 * np.minimum(q[:, 1], 0))
        jaw = smooth(4.72, 4.45, q[:, 2]) * smooth(0.5, 6.5, q[:, 1]) * smooth(-1.5, 0.2, q[:, 2])
        jaw = jaw * smooth(6.4, 3.0, s[:, 0])
        r = np.linalg.norm(s - EYE, axis=1)
        up = np.interp(s[:, 0], *UPPER)
        lid = (s[:, 2] > np.interp(s[:, 0], *UPPER) - 0.06) & (s[:, 2] > 11.0) & (s[:, 0] > 1.7) & (s[:, 0] < 4.45)
        lid = np.where(lid, np.interp(s[:, 2] - up, [0.0, 0.15, 0.4, 0.75], [1, 1, 0.45, 0.0]), 0) * (r < 2.1)
        return share(("chest", 1 - neck), ("head", neck * (1 - jaw) * (1 - lid)), ("jaw", neck * jaw), ("lids", lid))
    parts.append(Part("face", v, uv, tri, lambda p: np.minimum(face(p), hair(p)), face_paint, face_weigh, (512, 512), face_fine, reach=0.5, soft=0.12))

    # Eyes.
    ball = CHIN + EYE
    us, vs = np.linspace(-1, 1, 8), np.linspace(-1, 1, 7)
    U, V = np.meshgrid(us, vs)
    a, b = U.ravel() * 1.0, V.ravel() * 0.72
    e = np.stack([np.sin(a) * np.cos(b), np.cos(a) * np.cos(b), -np.sin(b)], 1) * BALL + ball
    eye = lambda p: np.linalg.norm(fold(p) - ball, axis=1) - BALL
    parts.append(Part("eyes", e, np.c_[(U.ravel() + 1) / 2, (V.ravel() + 1) / 2], quads(e, 8, 7), eye, lambda p, n: (iris(p - CHIN), np.full(len(p), 0.12)),
                      lambda p: share(("eye_r", (p[:, 0] > 0) * 1.0), ("eye_l", (p[:, 0] < 0) * 1.0)), (72, 56), mirror=True, reach=0.1))

    # Cap.
    def from_hub(a, t):
        g = np.radians(brim(a) * t)
        d = np.stack([np.sin(a) * np.sin(g), -np.cos(g), np.cos(a) * np.sin(g)], 1)
        return HUB + d * 25, -d
    us, vs = np.linspace(-pi, pi, 27), np.array([0.02, 0.2, 0.42, 0.62, 0.78, 0.86, 0.95, 1.0])
    v, uv, tri = grid(us, vs, from_hub, coif)
    v2 = v[-len(us):] + (HUB - v[-len(us):]) * 0.085 + np.array((0, -0.5, 0), F)          # the edge turns under
    v, uv = np.r_[v, v2], np.r_[uv * [1, 0.94], np.c_[uv[-len(us):, 0], np.ones(len(us))]]
    tri = quads(v, len(us), len(vs) + 1)

    def coif_paint(p, n):
        c = cloth(p, LINEN * 1.04, 40, 0.035, 0.04)
        a, g, r = polar(p)
        e = brim(a) - g
        c = c * (1 - 0.35 * np.exp(-((e - 19.8) / 0.7) ** 2))[:, None]                    # the hem of the band
        c = c * (1 - 0.18 * np.exp(-((e - 2.2) / 0.35) ** 2) * (np.sin(a * 160) > -0.2))[:, None]
        return flour(p, c, 0.25), np.full(len(p), 0.95)
    parts.append(Part("cap", v, uv, tri, coif, coif_paint, lambda p: share(("head", np.ones(len(p)))), (288, 176), soft=0.3, reach=0.8))

    # Kerchief.
    def neckline(a):
        return np.interp(np.abs(a), [0, 0.35, 0.9, 1.6, 2.4, pi], [54, 63, 72, 76, 77, 76])

    def hem(a):
        return np.interp(np.abs(a), [0, 0.5, 0.9, 1.3, 1.7, 2.2, 2.7, pi], [17, 19, 30, 41, 42, 32, 20, 9])

    def shawl(a, t):
        h = np.radians(neckline(a) + (hem(a) - neckline(a)) * t)
        d = np.stack([np.sin(a) * np.cos(h), np.cos(a) * np.cos(h), np.sin(h)], 1)
        c = np.array((0, -2, 112), F)
        return c + d * 32, -d
    us, vs = np.linspace(-pi, pi, 31), np.linspace(0, 1, 7)
    v, uv, tri = grid(us, vs, shawl, kerchief)
    lip = v[:len(us)] * [0.93, 0.93, 1] + [0, -0.2, -0.9]
    v, uv = np.r_[lip, v], np.r_[np.c_[uv[:len(us), 0], np.zeros(len(us))], uv * [1, 0.93] + [0, 0.07]]
    tri = quads(v, len(us), len(vs) + 1)

    def trunk_weigh(p):
        up = smooth(97, 108, p[:, 2])
        head_ = smooth(131, 139, p[:, 2]) * 0.55
        return share(("hips", 1 - up), ("chest", up * (1 - head_)), ("head", up * head_))
    parts.append(Part("kerchief", v, uv, tri, kerchief, lambda p, n: flour(p, cloth(p, LINEN * (1.0, 0.99, 0.97), 50, 0.04, 0.05), 0.2), trunk_weigh, (320, 152), soft=0.5))

    # Bodice.
    def barrel(top, foot, y=-2.0):
        def f(a, t):
            d = np.stack([np.sin(a), np.cos(a), np.zeros(len(a))], 1)
            z = top(a) + (foot(a) - top(a)) * t
            return np.array((0, y, 0), F) + d * 60 + np.outer(z, (0, 0, 1)), -d
        return f
    top = lambda a: np.interp(np.abs(a), [0, 0.5, 1.1, 1.6, 2.1, pi], [122, 124, 126, 124, 127, 126])
    foot = lambda a: np.interp(np.abs(a), [0, 0.25, 0.7, 1.5, pi], [92.5, 95.5, 98.5, 99, 98])
    us = np.array([-pi, -2.7, -2.25, -1.85, -1.5, -1.2, -0.92, -0.68, -0.46, -0.26, -0.13, 0, 0.13, 0.26, 0.46, 0.68, 0.92, 1.2, 1.5, 1.85, 2.25, 2.7, pi])
    vs = np.array([0, 0.17, 0.34, 0.5, 0.64, 0.78, 0.9, 1.0])
    v, uv, tri = grid(us, vs, barrel(top, foot), bodice)
    v2 = v[-len(us):] * [0.93, 0.93, 1] + [0, -0.1, 0.5]
    v, uv = np.r_[v, v2], np.r_[uv * [1, 0.95], np.c_[uv[-len(us):, 0], np.ones(len(us))]]
    tri = quads(v, len(us), len(vs) + 1)

    def bodice_paint(p, n):
        s, z = np.abs(p[:, 0]), p[:, 2]
        gap = 1.5 + (z - 97) * 0.075
        c = cloth(p, RUST, 60, 0.09, 0.12)
        ahead = p[:, 1] > 0
        c = mix(c, RUST * 0.6, ahead * np.exp(-((s - gap - 0.35) / 0.3) ** 2) * 0.8)
        c = mix(c, RUST * 0.55, ahead * np.exp(-((s - (7.2 + (z - 97) * 0.12)) / 0.13) ** 2) * 0.8)
        c = np.where((ahead & (s < gap))[:, None], cloth(p, LINEN * 0.93, 61, 0.05, 0.05), c)
        k = (z - 96) / 2.9
        i = k - np.floor(k)
        way = np.abs((i * 2 - 1) - p[:, 0] / gap * np.where(np.floor(k) % 2 == 0, 1, -1)) * 2.9 / 2
        c = mix(c, (0.30, 0.19, 0.12), ahead * (s < gap + 0.5) * smooth(0.36, 0.24, way))
        hole = np.hypot(s - gap - 0.42, (i - np.round(i)) * 2.9)
        c = mix(c, (0.10, 0.07, 0.05), ahead * smooth(0.24, 0.14, hole))
        return flour(p, c, 0.32)
    parts.append(Part("bodice", v, uv, tri, bodice, bodice_paint, trunk_weigh, (352, 176), soft=0.5))

    # Sleeves, pushed up over the elbow.
    us, vs = np.linspace(-pi, pi, 12), np.array([0.1, 0.17, 0.25, 0.34, 0.41, 0.46, 0.51, 0.555, 0.6]) * AL
    v, uv, tri = grid(us, vs, lambda a, l: on_axis(ARM, a, l), sleeve)
    end = v[-len(us):]
    mid = end[:-1].mean(0)
    v2 = mid + (end - mid) * 0.8 - (WR - EL) / np.linalg.norm(WR - EL) * 0.8
    v, uv = np.r_[v, v2], np.r_[uv * [1, 0.95], np.c_[uv[-len(us):, 0], np.ones(len(us))]]
    tri = quads(v, len(us), len(vs) + 1)

    def arm_weigh(p):
        r = p[:, 0] > 0
        a, d, l = about(fold(p), ARM)
        at = [np.interp(0, [0, 1], [0, 0])]
        sofar = np.r_[0, np.cumsum(np.linalg.norm(np.diff(ARM, axis=0), axis=1))]
        ls, le, lw = [sofar[np.argmin(np.linalg.norm(ARM - j, axis=1))] for j in (SH, EL, WR)]
        up = smooth(ls - 6.5, ls + 4.0, l)
        el = smooth(le - 3.8, le + 3.8, l)
        q = (fold(p) - HAND) @ HR
        wr = smooth(-1.6, 1.2, q[:, 0])
        s = lambda b: [b + ("_r" if k else "_l") for k in r]
        base = np.c_[1 - up, up * (1 - el), up * el * (1 - wr), up * el * wr]
        R = share(("chest", base[:, 0]), ("arm_r", base[:, 1]), ("fore_r", base[:, 2]), ("palm_r", base[:, 3]))
        L = share(("chest", base[:, 0]), ("arm_l", base[:, 1]), ("fore_l", base[:, 2]), ("palm_l", base[:, 3]))
        return np.where(r[:, None], R[0], L[0]), np.where(r[:, None], R[1], L[1])
    parts.append(Part("sleeves", v, uv, tri, sleeve, lambda p, n: flour(p, cloth(p, LINEN, 70, 0.04, 0.06), 0.25), arm_weigh, (224, 176), mirror=True, soft=0.45))

    # Forearms.
    us, vs = np.linspace(-pi, pi, 9), np.array([0.545, 0.64, 0.75, 0.86, 0.93]) * AL
    v, uv, tri = grid(us, vs, lambda a, l: on_axis(ARM, a, l), arm_skin)
    BASE = (0.78, 0.585, 0.475)

    def arm_paint(p, n):
        q = (fold(p) - HAND) @ HR
        c = hand_paint(q, BASE, 0.3)
        return flour(p, c, 0.5 * smooth(-14, 4, q[:, 0])), np.full(len(p), 0.68)

    def arm_fine(p):
        q = fold(p)
        d, _ = near((q - HAND) @ HR, np.array([(-12, 2, 0.6), (-6, 2, 1.2), (0, 2, 0.4)], F))
        return arm_skin(p) - 0.05 * np.exp(-(d / 0.5) ** 2) + 0.012 * noise(p, 0.3, 18)
    parts.append(Part("forearms", v, uv, tri, arm_skin, arm_paint, arm_weigh, (128, 176), arm_fine, mirror=True, soft=0.3))

    # Hands, thinned from the clay.
    v, uv, tri = hand_sheet(370)

    def hand_weigh(p):
        r = p[:, 0] > 0
        q = (fold(p) - HAND) @ HR
        th = 1 - smooth(-0.2, 0.7, np.abs(chain(q, THUMB[1:], 0.1)) * 1.0) if False else smooth(0.35, -0.05, chain(q, THUMB[1:], 0.1)) * smooth(3.6, 5.6, q[:, 0])
        k = 8.2 - 0.12 * (q[:, 2] - 1.0) ** 2 * 0.5
        fi = smooth(k - 0.9, k + 0.9, q[:, 0]) * (1 - th) * (q[:, 2] < 4.4)
        ti = smooth(k + 3.0, k + 4.4, q[:, 0]) * fi
        wr = smooth(-1.6, 1.2, q[:, 0])
        w = np.c_[1 - wr, wr * (1 - fi) * (1 - th), wr * (fi - ti), wr * ti, wr * th * (1 - fi)]
        out = []
        for s in ("_r", "_l"):
            top = np.argsort(-w, 1)[:, :4]
            ids = np.array([B["fore" + s], B["palm" + s], B["fist" + s], B["tips" + s], B["thumb" + s]])
            ww = np.take_along_axis(w, top, 1)
            out.append((ids[top], ww / ww.sum(1, keepdims=True)))
        return np.where(r[:, None], out[0][0], out[1][0]), np.where(r[:, None], out[0][1], out[1][1]).astype(F)
    parts.append(Part("hands", v, uv, tri, arm_skin, arm_paint, hand_weigh, (176, 208), mirror=True, soft=0.15, reach=0.5))

    # Skirt, petticoat, apron.
    def legs_weigh(p):
        a = np.arctan2(p[:, 0], p[:, 1] + 3)
        low = np.clip((93 - p[:, 2]) / 40, 0, 1)
        low = low * low * (3 - 2 * low)
        r = smooth(-0.6, 0.6, np.sin(a))
        fr = smooth(-0.7, 0.5, np.cos(a))
        return share(("hips", 1 - low), ("front_r", low * r * fr), ("front_l", low * (1 - r) * fr), ("back_r", low * r * (1 - fr)), ("back_l", low * (1 - r) * (1 - fr)))

    def hang(z0, z1, field, nu, zs, size, name, base, seed, up=0.0, muddy=0.5, dusty=0.25):
        # Points go where the folds turn: evenly, then drawn towards the ridges and the valleys.
        us = np.linspace(-pi, pi, nu)
        foot_ = (lambda a: z1 + lift(a)) if up else (lambda a: np.full(len(a), z1))
        v, uv, tri = grid(us, zs, barrel(lambda a: np.full(len(a), z0), foot_, -3.0), field)
        v2 = v[-nu:] * [0.955, 0.955, 1] + [0, -0.1, 1.2]
        v, uv = np.r_[v, v2], np.r_[uv * [1, 0.965], np.c_[uv[-nu:, 0], np.ones(nu)]]
        tri = quads(v, nu, len(zs) + 1)

        def paint(p, n):
            c = cloth(p, base, seed, 0.09, 0.12)
            h = p[:, 2] - foot_(np.arctan2(p[:, 0], p[:, 1] + 3))
            c = c * (1 - 0.22 * np.exp(-((h - 2.2) / 0.18) ** 2))[:, None]                 # stitched hem
            mud = smooth(16, 0, p[:, 2] - 4 + 7 * noise(p, 4, seed + 7)) if name == "petticoat" else smooth(14, 0, h + 6 * noise(p, 4, seed + 7)) * 0.6
            c = mix(c, (0.36, 0.29, 0.21), mud * muddy)
            return flour(p, c, dusty * smooth(-15, 12, p[:, 1]))
        parts.append(Part(name, v, uv, tri, field, paint, legs_weigh, size, soft=0.6, reach=2.0))
    hang(99.2, 19, skirt, 52, np.array([0, 0.05, 0.14, 0.28, 0.46, 0.64, 0.82, 1.0]), (640, 288), "skirt", WOOL, 80, 1.0)
    hang(36, 6, petticoat, 40, np.array([0, 0.5, 1.0]), (512, 88), "petticoat", RED, 90, 0.0, 0.75, 0.05)

    def pinny(u, t):
        z = 100.6 + (34 - 100.6) * t
        a = u * apron_edge(z)
        d = np.stack([np.sin(a), np.cos(a), np.zeros(len(a))], 1)
        return np.array((0, -3, 0), F) + d * 60 + np.outer(z, (0, 0, 1)), -d
    us, vs = np.linspace(-1, 1, 19), np.array([0, 0.035, 0.09, 0.2, 0.36, 0.52, 0.68, 0.84, 1.0])
    v, uv, tri = grid(us, vs, pinny, apron)

    def apron_paint(p, n):
        a = round_(p)
        c = cloth(p, LINEN * (0.97, 0.96, 0.93), 100, 0.045, 0.07)
        z = p[:, 2]
        side = np.abs(np.abs(a) - apron_edge(z))
        c = c * (1 - 0.18 * np.exp(-((side * 25 - 1.0) / 0.12) ** 2) - 0.18 * np.exp(-((z - 36.2) / 0.15) ** 2) - 0.25 * np.exp(-((z - 98.1) / 0.18) ** 2))[:, None]
        c = mix(c, (0.52, 0.44, 0.33), 0.5 * smooth(0.25, 0.95, noise(p, 6, 101) + 0.35 * noise(p, 1.3, 102)) * smooth(95, 60, z))
        wipe = np.exp(-(((np.abs(p[:, 0]) - 11) / 4.5) ** 2 + ((z - 76) / 7) ** 2))                      # where she wipes her hands
        c = mix(c, (0.45, 0.37, 0.27), 0.42 * wipe * smooth(-0.4, 0.6, noise(p, 1.6, 103)))
        return flour(p, c, 0.45, 104)
    parts.append(Part("apron", v, uv, tri, apron, apron_paint, legs_weigh, (240, 304), soft=0.6, reach=2.0))

    # Shoes and the ankle over them.
    def leg_weigh(p):
        r = p[:, 0] > 0
        k = smooth(7.0, 10.0, p[:, 2])
        R, L = share(("shin_r", k), ("foot_r", 1 - k)), share(("shin_l", k), ("foot_l", 1 - k))
        return np.where(r[:, None], R[0], L[0]), np.where(r[:, None], R[1], L[1])

    def last(a, y):
        s = np.array(SHOE)
        mid = np.interp(y, s[:, 0], s[:, 4])
        o = np.stack([-np.sin(a) * 12, y, mid + np.cos(a) * 12], 1)
        c = np.stack([np.zeros(len(a)), y, mid], 1)
        return FOOT + (o @ TOE.T), (c - o) @ TOE.T
    us, vs = np.linspace(-pi, pi, 11), np.array([-6.5, -5.6, -2.5, 1.5, 5.0, 9.0, 13.0, 16.2, 17.7])
    v, uv, tri = grid(us, vs, last, shod)

    def shoe_paint(p, n):
        q = (fold(p) - FOOT) @ TOE
        c = cloth(p, (0.235, 0.165, 0.115), 110, 0.05, 0.2)
        c = mix(c, (0.12, 0.085, 0.06), smooth(1.35, 1.15, q[:, 2]))
        c = mix(c, (0.42, 0.33, 0.23), 0.35 * smooth(0.0, 0.8, noise(p, 1.2, 111)) * smooth(5, 1, q[:, 2]))
        return c, np.full(len(p), 0.7)
    parts.append(Part("shoes", v, uv, tri, shod, shoe_paint, leg_weigh, (128, 144), mirror=True, soft=0.3))
    us, vs = np.linspace(-pi, pi, 8), np.array([5.0, 12.0, 26.0])

    def shank(a, z):
        d = np.stack([np.sin(a), np.cos(a), np.zeros(len(a))], 1)
        c = FOOT + np.array((0, -0.5, 0), F) + np.outer(z, (0, 0, 1)).astype(F)
        return c + d * 12, -d
    v, uv, tri = grid(us, vs, shank, hose)
    parts.append(Part("hose", v, uv, tri, hose, lambda p, n: cloth(p, (0.55, 0.51, 0.44), 115, 0.08, 0.1), leg_weigh, (80, 96), mirror=True, soft=0.3))
    return parts


def hand_sheet(count):
    """The hand's own light mesh: thinned clay, painted from the back and from the palm."""
    import bpy
    f = lambda q: smin(hand(q), forearm(HAND + q @ HR.T), 1.5)
    v, t = mesh(f, (-1.6, -7.5, -4.6), (17.5, 2.6, 8.2), 0.16)
    keep = (v[t][:, :, 0] > -1.4).all(1)
    t = t[keep]
    me = bpy.data.meshes.new("h")
    me.from_pydata(v.tolist(), [], t.tolist())
    me.validate()
    o = bpy.data.objects.new("h", me)
    bpy.context.scene.collection.objects.link(o)
    d = o.modifiers.new("d", "DECIMATE")
    d.ratio = count / len(t)
    r = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    r.calc_loop_triangles()
    V = np.array([a.co[:] for a in r.vertices], F)
    T = np.array([a.vertices[:] for a in r.loop_triangles])
    n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    back = n[:, 1] > 0
    lo, hi = V.min(0), V.max(0)
    out_v, out_uv, out_t, at = [], [], [], 0
    for side, half in ((back, 0), (~back, 1)):
        ids, inv = np.unique(T[side], return_inverse=True)
        p = V[ids]
        u = (p[:, 0] - lo[0]) / (hi[0] - lo[0])
        w = (p[:, 2] - lo[2]) / (hi[2] - lo[2])
        out_v.append(p); out_uv.append(np.c_[u, (w * 0.97 + half * 1.03) / 2]); out_t.append(inv.reshape(-1, 3) + at)
        at += len(ids)
    p = np.concatenate(out_v)
    return HAND + p @ HR.T, np.concatenate(out_uv), np.concatenate(out_t)


def joints():
    j = {"hips": (0, -1, 92), "chest": (0, -1.5, 104), "head": CHIN + [0, -1.2, 1.0], "jaw": CHIN + [0, 1.0, 6.5], "eye_l": CHIN + EYE * [-1, 1, 1], "eye_r": CHIN + EYE,
         "lids": CHIN + EYE * [0, 1, 1]}
    k = HAND + HR @ np.array((8.2, 0.2, 0.0)), HAND + HR @ np.array((12.2, -1.2, 0.0)), HAND + HR @ np.array(THUMB[1][:3])
    for s, f in (("_l", -1), ("_r", 1)):
        m = np.array((f, 1, 1.0))
        for b, p in (("thigh", (8.6, -1, 86)), ("shin", (8.8, 0.2, 46)), ("foot", (9.0, -2.5, 8.5)), ("arm", SH), ("fore", EL), ("palm", WR), ("fist", k[0]), ("tips", k[1]), ("thumb", k[2]),
                     ("front", (8.0, 0, 92)), ("back", (8.0, -4, 92))):
            j[b + s] = np.asarray(p, float) * m
    return [np.asarray(j[b], float) for b in BONES]


if __name__ == "__main__":
    import bpy
    from PIL import Image
    bpy.ops.wm.read_factory_settings(use_empty=True)
    out = sys.argv[1]
    t0 = time.time()
    parts = build()
    for p in parts:
        outward(p)
    print("sheets", round(time.time() - t0), "s, used", pack(parts, 1024))
    colour, normal, rough = bake(parts, 1024, scene)
    near_ = join(parts)
    all_ = [near_, lighter(near_, 1500), lighter(near_, 400)]
    print("triangles", write(os.path.join(out, "joan.glb"), all_, joints()), round(time.time() - t0), "s")
    np.savez(os.path.join(out, "joan.npz"), **{"%s%d" % (k, i): a for i, m in enumerate(all_) for k, a in zip("vntubjw", m)})
    im = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))
    im(colour).save(os.path.join(out, "joan.webp"), quality=88)
    im(normal).save(os.path.join(out, "joan_n.webp"), quality=88)
    im(rough).resize((512, 512)).save(os.path.join(out, "joan_r.webp"), quality=80)
    im(colour).save(os.path.join(out, "joan.png")); im(normal).save(os.path.join(out, "joan_n.png"))
