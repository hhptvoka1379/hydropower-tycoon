"""What people wear and what their clothes hang on, as clay."""
import numpy as np
from clay import *
from head import head, skin, iris, noise, mix, spot, BROW, UPPER, LOWER, MOUTH, EYE, BALL, LID


def tube_axis(pts, n=40):
    """An arm or leg to wind cloth round: points along it, and which way is front."""
    return curve(pts, n) if len(pts) > 2 else np.linspace(pts[0], pts[1], n).astype(F)


def about(p, axis, front=(0, 1, 0)):
    """Round and along a limb: angle (0 in front, quarter turn at the figure's right), distance out, centimetres along."""
    best = np.full(len(p), 1e9, F)
    a, r, l = np.zeros(len(p), F), np.zeros(len(p), F), np.zeros(len(p), F)
    seg = np.diff(axis, axis=0)
    long = np.linalg.norm(seg, axis=1)
    sofar = np.r_[0, np.cumsum(long)]
    front = np.asarray(front, F)
    for i in range(len(seg)):
        d = seg[i] / long[i]
        q = p - axis[i]
        h = q @ d
        t = np.clip(h, 0 if i else -1e9, long[i] if i < len(seg) - 1 else 1e9)
        e = q - np.outer(t, d)
        m = (e * e).sum(1)
        w = m < best
        fr = front - d * (front @ d)
        fr /= np.linalg.norm(fr)
        rt = np.cross(d, fr)
        best[w] = m[w]
        a[w] = np.arctan2(e[w] @ -rt, e[w] @ fr)
        r[w] = np.sqrt(m[w])
        l[w] = sofar[i] + t[w]
    return a, r, l


def on_axis(axis, a, l, front=(0, 1, 0)):
    """The other way about: where to shoot from, and which way, for an angle and a length along."""
    seg = np.diff(axis, axis=0)
    long = np.linalg.norm(seg, axis=1)
    sofar = np.r_[0, np.cumsum(long)]
    i = np.clip(np.searchsorted(sofar, l, side="right") - 1, 0, len(seg) - 1)
    d = np.gradient(axis, axis=0)
    d = np.stack([np.interp(l, sofar, d[:, k]) for k in range(3)], 1)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    c = axis[i] + (seg[i] / long[i][:, None]) * (l - sofar[i])[:, None]
    fr = np.asarray(front, F) - d * (d @ np.asarray(front, F))[:, None]
    fr /= np.linalg.norm(fr, axis=1, keepdims=True)
    rt = -np.cross(d, fr)
    way = fr * np.cos(a)[:, None] + rt * np.sin(a)[:, None]
    return (c + way * 26).astype(F), (-way).astype(F)


def ridge(x):
    """The section of cloth hanging in folds: round outwards, pinched inwards. -1 to 1."""
    s = 0.5 + 0.5 * np.cos(x)
    return 2 * s ** 0.62 - 1


class Folds:
    """Hanging folds of uneven width that wander and die away. at(angle, t) with t 0 at the top, 1 at the hem."""

    def __init__(s, count, seed, wander=0.25):
        g = np.random.default_rng(seed)
        s.n, s.k, s.w = count, g.random((4, 6)) * 6.283, wander

    def at(s, a, t):
        k = s.k
        warp = 0.55 * np.sin(a + k[0, 0]) + 0.5 * np.sin(2 * a + k[0, 1]) + 0.42 * np.sin(3 * a + k[0, 2]) + 0.3 * np.sin(5 * a + k[0, 3])
        lean = s.w * (t - 0.4) * (np.sin(2 * a + k[1, 0]) + np.sin(3 * a + k[1, 1] + 2 * t))
        ph = s.n * a + 1.6 * warp + lean * 2.2 + k[1, 2]
        big = 0.72 + 0.28 * np.sin(2 * a + k[2, 0]) * np.sin(3 * a + k[2, 1]) + 0.22 * np.sin(4 * a + 2.6 * t + k[2, 2])
        fine = 0.5 * ridge(2 * ph + 1.3 * np.sin(3 * a + k[3, 0]))
        keep = smooth(0.55, 0.05, t)          # the small gathers at the waist run together lower down
        return big * (ridge(ph) * (1 - 0.65 * keep) + fine * (0.25 + 0.6 * keep))


def weave(p, size=0.16):
    """Threads, for the paint."""
    return 0.5 * noise(p, size, 21) + 0.5 * noise(p * np.array([1, 1, 0.16], F), size, 22)
