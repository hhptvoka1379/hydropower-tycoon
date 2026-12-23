"""The head and neck as clay. Nought is under the chin, between the ears; the chin is at z 0, the crown at 22."""
import numpy as np
from clay import *

JOAN = {}


def flat(*pts):
    return curve(pts)


def skew(p):
    """Nobody is the same on both sides: a nose a little out of true, one corner of the mouth higher, one brow up."""
    d = np.zeros_like(p)
    front = smooth(2, 6, p[:, 1])
    g = lambda x, z, rx, rz: front * np.exp(-((p[:, 0] - x) / rx) ** 2 - ((p[:, 2] - z) / rz) ** 2)
    d[:, 0] = 0.13 * g(0, 7.9, 1.5, 1.6) - 0.08 * g(0, 2, 3, 2)
    d[:, 2] = -0.17 * g(2.5, 4.6, 1.3, 1.2) - 0.16 * g(-3.2, 13.0, 2.0, 1.0) + 0.05 * g(3.1, 11.7, 1.6, 0.5)
    return d


def head(p, who=JOAN, eyes=True):
    q = p + skew(p)
    q[:, 0] = np.abs(q[:, 0])
    x, y, z = q.T
    xz = q[:, [0, 2]]
    ahead = smooth(3.0, 6.0, y)

    def stroke(f, line, wide, deep, fade=(0.15, 0.15)):
        """Press (deep below 0) or raise a line drawn on the face from the front. Width and depth may change along it."""
        m = ahead > 0
        d, t = near(xz[m], line)
        k = np.linspace(0, 1, len(wide)) if np.ndim(wide) else None
        w = np.interp(t, k, wide) if k is not None else wide
        a = np.interp(t, np.linspace(0, 1, len(deep)), deep) if np.ndim(deep) else deep * smooth(0, fade[0], t) * smooth(0, fade[1], 1 - t)
        out = f.copy()
        out[m] -= a * np.exp(-(d / w) ** 2) * ahead[m]
        return out

    # The big masses: brainpan, face, neck.
    f = ell(q, (0, -0.7, 13.9), (7.2, 9.3, 8.1))
    #       z     width front  back  middle nf   nb
    rows = [(0.0, 0.7, 8.0, 5.5, 7.0, 2.0, 2.0),
            (0.6, 1.9, 9.1, 4.5, 6.4, 2.0, 2.0),
            (1.6, 3.1, 9.4, 2.5, 5.0, 1.95, 2.0),
            (2.8, 4.25, 9.25, 0.0, 3.0, 1.95, 2.0),
            (4.4, 5.25, 9.7, -1.5, 1.6, 1.95, 2.0),
            (6.5, 6.1, 9.7, -2.0, 1.2, 2.0, 2.0),
            (8.5, 6.5, 9.4, -2.0, 1.0, 2.1, 2.0),
            (10.0, 6.65, 9.2, -2.0, 0.8, 2.2, 2.0),
            (11.3, 6.6, 9.2, -2.0, 0.6, 2.3, 2.0),
            (12.8, 6.55, 9.5, -2.0, 0.6, 2.4, 2.0),
            (14.5, 6.6, 9.5, -2.0, 0.4, 2.35, 2.0),
            (16.5, 6.4, 8.7, -2.0, 0.0, 2.2, 2.0),
            (18.6, 5.2, 6.6, -2.0, -0.4, 2.0, 2.0),
            (20.4, 2.0, 2.0, -2.0, -0.6, 2.0, 2.0)]
    f = smin(f, loft(q, rows), 1.8)
    f = smin(f, bone(q, (0, -4.4, -12.0), (0, -1.5, 4.0), 5.3, 4.7), 1.8)
    f = smin(f, ell(q, (0, 4.2, 1.7), (3.2, 4.2, 1.5), rot(x=10)), 1.8)               # under the chin
    f = smin(f, ell(q, (3.5, 4.0, 3.0), (1.0, 2.4, 1.0), rot(z=-40, x=-20)), 2.0)     # jaw, with some weight on it

    # Bone and flesh.
    f = smin(f, ell(q, (4.3, 5.9, 8.9), (1.9, 2.1, 1.3), rot(z=-38, y=16)), 2.8)      # cheekbone
    f = smin(f, ell(q, (2.9, 7.75, 12.85), (2.2, 1.0, 0.8), rot(z=-16, y=-4)), 2.3)     # brow
    f = smin(f, ell(q, (3.0, 7.35, 7.0), (2.0, 1.8, 2.3)), 2.4)                        # cheek
    f = smin(f, ell(q, (3.6, 5.5, 4.9), (1.4, 2.0, 1.7)), 2.4)                         # beside the mouth
    f = smin(f, ell(q, (0, 8.6, 1.7), (1.0, 1.0, 0.8)), 1.3)                        # chin
    f = smin(f, ell(q, (0, 8.45, 4.9), (2.4, 1.7, 1.5)), 1.4)                          # over the teeth

    # Eye socket, then the ball with its lids.
    f = smax(f, -ell(q, (3.05, 9.55, 11.1), (1.8, 1.3, 1.1), rot(z=-16)), 1.2)
    f = smax(f, -ell(q, (1.8, 9.7, 11.3), (0.7, 0.8, 0.85)), 1.0)
    from_eye = np.linalg.norm(q - EYE, axis=1)
    f = smin(f, np.maximum(from_eye - LID, 6.5 - y), 0.55)

    # Nose.
    n = chain(q, [(0, 8.75, 11.5, 0.6), (0, 9.95, 9.7, 0.66), (0, 10.85, 8.05, 0.62)], 0.6)
    n = smin(n, ell(q, (0, 11.0, 7.65), (0.8, 0.72, 0.66)), 0.6)
    n = smin(n, bone(q, (0.35, 8.4, 10.6), (0.7, 9.65, 7.9), 0.6, 0.72), 1.2)
    n = smin(n, ell(q, (1.15, 9.95, 7.3), (0.5, 0.85, 0.56), rot(z=20)), 0.45)
    n = smin(n, bone(q, (0, 10.95, 7.25), (0, 10.0, 6.8), 0.36, 0.38), 0.4)
    f = smin(f, n, 0.8)
    f = smax(f, -ell(q, (0.58, 10.45, 6.75), (0.28, 0.58, 0.38), rot(z=14)), 0.15)
    f = stroke(f, flat((1.5, 7.9), (1.78, 7.4), (1.55, 6.85)), 0.16, -0.1)             # behind the wing

    # Mouth. The lips meet a little above z 4.6.
    up = chain(q, [(0, 10.08, 5.0, 0.3), (0.5, 10.08, 5.12, 0.31), (1.3, 9.72, 4.95, 0.27), (2.4, 8.8, 4.62, 0.1)], 0.2)
    low = chain(q, [(0, 9.92, 4.12, 0.42), (0.7, 9.86, 4.13, 0.42), (1.6, 9.4, 4.3, 0.3), (2.4, 8.75, 4.55, 0.1)], 0.2)
    f = smin(f, up, 0.4)
    f = smin(f, low, 0.45)
    f = stroke(f, MOUTH, [0.1, 0.1, 0.1, 0.14], [-0.28, -0.26, -0.24, -0.16])
    f = stroke(f, flat((0, 5.45), (0, 6.4)), 0.28, [-0.06, -0.1, -0.03])               # the groove under the nose
    f = stroke(f, flat((0.44, 5.5), (0.38, 6.4)), 0.17, [0.05, 0.05, 0.0])
    f = stroke(f, flat((0, 3.2), (0.9, 3.25), (1.7, 3.6)), 0.42, [-0.16, -0.14, 0.0])  # under the lower lip
    f = stroke(f, flat((1.75, 7.6), (2.45, 6.6), (3.0, 5.3), (3.05, 4.3)), 0.3, [-0.02, -0.13, -0.12, 0.0])   # smile fold
    f = stroke(f, flat((2.5, 4.55), (2.85, 3.9), (2.9, 3.0)), 0.28, [-0.1, -0.1, 0.0])  # drawn-down corner

    # Eyes: cut the opening, then the fold above it.
    o = np.maximum(z - spline(*UPPER, x), spline(*LOWER, x) - z)
    o = np.maximum(o, np.maximum(UPPER[0][0] - x, x - UPPER[0][-1]))
    f = smax(f, -np.maximum(np.maximum(o, BALL - from_eye), 7.0 - y), 0.07)
    fold = np.c_[UPPER[0], np.array(UPPER[1]) + 0.36]
    f = stroke(f, curve(fold), 0.12, -0.13)
    bag = np.c_[LOWER[0], np.array(LOWER[1]) - 0.5]
    f = stroke(f, curve(bag), 0.2, -0.07)
    return f


EYE = np.array((3.1, 7.2, 11.05), F)
BALL, LID = 1.36, 1.55
MOUTH = flat((0, 4.6), (0.5, 4.67), (1.4, 4.6), (2.55, 4.52))
UPPER = ([1.62, 1.9, 2.4, 3.0, 3.6, 4.1, 4.5], [10.92, 11.28, 11.65, 11.78, 11.66, 11.4, 11.06])
LOWER = ([1.62, 1.9, 2.4, 3.0, 3.6, 4.1, 4.5], [10.92, 10.75, 10.54, 10.43, 10.48, 10.68, 11.05])



def noise(p, size, seed=0):
    """Smooth random numbers, about -1 to 1."""
    rng = np.random.default_rng(seed)
    g = rng.random((32, 32, 32)).astype(F)
    q = p / size + 100.0
    i = np.floor(q).astype(int)
    t = q - i
    t = t * t * (3 - 2 * t)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = np.abs(1 - dx - t[:, 0]) * np.abs(1 - dy - t[:, 1]) * np.abs(1 - dz - t[:, 2])
                out = out + w * g[(i[:, 0] + dx) % 32, (i[:, 1] + dy) % 32, (i[:, 2] + dz) % 32]
    return out * 2 - 1


def mix(c, d, t):
    return c + (np.asarray(d, F) - c) * np.clip(t, 0, 1)[:, None]


def spot(p, c, r):
    return np.exp(-(((p - np.asarray(c, F)) / np.asarray(r, F)) ** 2).sum(1))


def skin(p):
    """The paint on the face, in sRGB."""
    q = p + skew(p)
    q[:, 0] = np.abs(q[:, 0])
    x, y, z = q.T
    xz = q[:, [0, 2]]
    front = smooth(4.0, 6.5, y)
    c = np.tile(np.array((0.80, 0.61, 0.50), F), (len(p), 1))
    c = mix(c, (0.70, 0.50, 0.40), 0.35 + 0.35 * noise(p, 1.7, 1) + 0.25 * noise(p, 0.55, 2))
    c = mix(c, (0.84, 0.67, 0.55), spot(q, (0, 9.5, 14.5), (4, 3, 2.2)) * 0.5)
    c = mix(c, (0.76, 0.41, 0.34), 0.6 * spot(q, (4.0, 7.6, 8.4), (1.9, 2.5, 1.5)) + 0.6 * spot(q, (0, 11.6, 7.8), (1.0, 1.0, 0.9)) + 0.25 * spot(q, (0, 9.5, 1.8), (1.4, 1.5, 0.9)))
    c = mix(c, (0.55, 0.36, 0.32), front * 0.45 * spot(q, (2.9, 8.5, 10.1), (1.5, 2, 0.5)))         # tired under the eyes
    c = mix(c, (0.62, 0.42, 0.36), front * 0.4 * spot(q, (2.9, 8.5, 12.1), (1.7, 2, 0.45)))
    freckle = smooth(0.52, 0.75, noise(p, 0.32, 5)) * (spot(q, (2.8, 9, 9), (2.6, 3, 1.6)) + 0.5 * spot(q, (0, 9.5, 14), (4, 3, 2)))
    c = mix(c, (0.56, 0.36, 0.25), 0.55 * freckle)
    # Lips.
    top = spline([0, 0.5, 1.3, 2.0, 2.5], [5.2, 5.38, 5.18, 4.88, 4.55], x)
    foot = spline([0, 0.7, 1.6, 2.2, 2.5], [3.78, 3.8, 4.02, 4.3, 4.5], x)
    lips = front * smooth(0.12, -0.05, np.maximum(z - top, foot - z)) * smooth(2.6, 2.3, x)
    c = mix(c, (0.62, 0.33, 0.29), 0.85 * lips)
    d, _ = near(xz, MOUTH)
    c = mix(c, (0.26, 0.12, 0.10), front * 0.9 * np.exp(-(d / 0.09) ** 2))
    c = mix(c, (0.42, 0.24, 0.19), front * 0.9 * spot(q, (0.58, 10.6, 6.75), (0.34, 1.2, 0.22)))      # nostril
    # Lids: a dark line of lashes on the upper rim, pink on the lower one.
    d, t = near(xz, curve(np.c_[UPPER]))
    c = mix(c, (0.13, 0.08, 0.06), front * np.exp(-(np.maximum(d - 0.03, 0) / 0.09) ** 2) * (z > 10.95))
    d, t = near(xz, curve(np.c_[LOWER]))
    c = mix(c, (0.50, 0.28, 0.24), front * 0.8 * np.exp(-(d / 0.09) ** 2) * (z < 11.1))
    # Brows, drawn hair by hair.
    d, t = near(xz, BROW)
    wide = np.interp(t, [0, 0.12, 0.6, 1], [0.2, 0.34, 0.28, 0.08])
    side = z - np.interp(x, BROW[:, 0], BROW[:, 1])
    hair = 0.62 + 0.55 * np.sin((x * 1.0 + side * 1.6) * 34 + 3 * noise(p, 0.4, 7))
    c = mix(c, (0.30, 0.20, 0.13), front * smooth(1.0, 0.45, d / wide) * np.clip(hair, 0.15, 1.0) * 0.9)
    return c


def iris(p):
    """The paint on an eyeball."""
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    d = q - EYE
    r = np.hypot(d[:, 0] + 0.05, d[:, 2])
    c = np.tile(np.array((0.80, 0.76, 0.70), F), (len(p), 1))
    c = mix(c, (0.66, 0.45, 0.40), smooth(0.7, 1.35, np.abs(d[:, 0])) * 0.7)
    a = np.arctan2(d[:, 2], d[:, 0])
    c = mix(c, (0.13, 0.15, 0.14), smooth(0.72, 0.64, r))
    c = mix(c, np.array((0.36, 0.42, 0.38), F) + 0.08 * np.sin(a * 23)[:, None] * (1 + np.sin(a * 7))[:, None], smooth(0.62, 0.5, r))
    c = mix(c, (0.02, 0.02, 0.02), smooth(0.3, 0.25, r))
    c = mix(c, (0.95, 0.95, 0.95), smooth(0.13, 0.08, np.hypot(d[:, 0] - 0.22 * np.sign(p[:, 0]), d[:, 2] - 0.28)))
    c = c * (1 - 0.45 * smooth(0.25, 0.75, d[:, 2]))[:, None]             # shade of the lid
    return c


BROW = flat((1.2, 12.55), (1.9, 12.95), (3.0, 13.2), (4.1, 13.0), (4.9, 12.5))

if __name__ == "__main__":
    import sys, time
    t = time.time()
    v, f = mesh(head, (-9, -11, -9), (9, 13, 23), 0.1)
    print(len(v), len(f), time.time() - t)
    c = skin(v)
    q = v.copy(); q[:, 0] = np.abs(q[:, 0])
    ball = np.linalg.norm(q - EYE, axis=1) < BALL + 0.02
    c[ball] = iris(v[ball])
    np.savez(sys.argv[1], v=v, f=f, c=c.clip(0, 1) ** 2.2)
