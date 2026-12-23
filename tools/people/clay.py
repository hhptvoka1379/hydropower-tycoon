"""Clay: solid shapes as fields (negative inside), melted together with numpy, then turned into a mesh.
Lengths in centimetres. x to the figure's right, y forwards, z up."""
import numpy as np
from skimage import measure

F = np.float32


def smin(a, b, k):
    """Union with a fillet of about k."""
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


def ell(p, c, r, turn=None):
    """An egg: centre, three radii, and a turn (3x3, its columns are the egg's own axes)."""
    q = p - np.asarray(c, F)
    if turn is not None:
        q = q @ np.asarray(turn, F)
    r = np.asarray(r, F)
    a = np.linalg.norm(q / r, axis=1)
    b = np.linalg.norm(q / (r * r), axis=1)
    return a * (a - 1.0) / np.maximum(b, 1e-6)


def rot(x=0.0, y=0.0, z=0.0):
    """Turn in degrees about x, then y, then z."""
    x, y, z = np.radians([x, y, z])
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return (Z @ Y @ X).astype(F)


def bone(p, a, b, ra, rb, flat=None):
    """A tapering rod. flat = (axis, squash) makes it thinner that way."""
    a, b = np.asarray(a, F), np.asarray(b, F)
    d = b - a
    t = np.clip((p - a) @ d / max(float(d @ d), 1e-9), 0, 1)
    q = p - a - t[:, None] * d
    if flat is not None:
        ax = np.asarray(flat[0], F)
        ax = ax / np.linalg.norm(ax)
        q = q + np.outer(q @ ax, ax) * (1.0 / flat[1] - 1.0)
    return np.linalg.norm(q, axis=1) - (ra + (rb - ra) * t)


def chain(p, pts, k=0.3):
    """Rods end to end: each point is (x, y, z, radius)."""
    out = None
    for a, b in zip(pts[:-1], pts[1:]):
        f = bone(p, a[:3], b[:3], a[3], b[3])
        out = f if out is None else smin(out, f, k)
    return out


def spline(xs, ys, x):
    """A smooth curve through points that does not overshoot."""
    from scipy.interpolate import PchipInterpolator
    xs = np.asarray(xs, float)
    return PchipInterpolator(xs, np.asarray(ys, float), axis=0)(np.clip(x, xs[0], xs[-1])).astype(F)


def curve(pts, n=40):
    """More points along a smooth line through a few."""
    from scipy.interpolate import CubicSpline
    pts = np.asarray(pts, float)
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts[:, :2], axis=0), axis=1))]
    return CubicSpline(t, pts)(np.linspace(0, t[-1], n)).astype(F)


def near(q, line):
    """Distance from points q to a line of points in the same number of dimensions, and how far along (0 to 1)."""
    q, line = np.asarray(q, F), np.asarray(line, F)
    best = np.full(len(q), 1e9, F)
    where = np.zeros(len(q), F)
    n = len(line) - 1
    for i in range(n):
        a, d = line[i], line[i + 1] - line[i]
        t = np.clip((q - a) @ d / max(float(d @ d), 1e-9), 0, 1)
        e = q - a - t[:, None] * d
        m = np.einsum("ij,ij->i", e, e)
        w = m < best
        best[w] = m[w]
        where[w] = (i + t[w]) / n
    return np.sqrt(best), where


def loft(p, rows, axis=2):
    """A body given as slices: rows of (height, half width, front, back, centre, squareness front, back)."""
    rows = np.asarray(rows, float)
    z = p[:, axis]
    s = spline(rows[:, 0], rows[:, 1:], z)
    w, yf, yb, yc, nf, nb = s.T
    x, y = np.abs(p[:, 0]), p[:, 1] - yc
    front = y > 0
    b = np.maximum(np.where(front, yf - yc, yc - yb), 0.05)
    n = np.where(front, nf, nb)
    w = np.maximum(w, 0.05)
    r = np.sqrt(x * x + y * y) + 1e-6
    k = ((x / r / w) ** n + (np.abs(y) / r / b) ** n) ** (1.0 / n)
    f = (r - 1.0 / np.maximum(k, 1e-3)) * 0.85
    return np.maximum(f, np.maximum(rows[0, 0] - z, z - rows[-1, 0]))


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mesh(field, lo, hi, step, chunk=400000):
    """The surface of a field as points and triangles. Only looks closely where the surface is."""
    lo, hi = np.asarray(lo, float), np.asarray(hi, float)
    wide = step * 6
    n = np.ceil((hi - lo) / wide).astype(int) + 1
    ax = [lo[i] + np.arange(n[i]) * wide for i in range(3)]
    g = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3).astype(F)
    c = _run(field, g, chunk).reshape(n)
    full = (n - 1) * 6 + 1
    to = [np.minimum((np.arange(full[i]) + 3) // 6, n[i] - 1) for i in range(3)]
    vol = c[np.ix_(*to)]
    vol = np.where(vol > 0, 1.0, -1.0).astype(F) * wide
    hot = np.abs(c) < wide * 2.2
    k = np.argwhere(hot)
    off = np.stack(np.meshgrid(*[np.arange(-3, 3)] * 3, indexing="ij"), -1).reshape(-1, 3)
    ids = (k[:, None] * 6 + off[None]).reshape(-1, 3)
    ids = ids[((ids >= 0) & (ids < full)).all(1)]
    pts = (lo + ids * step).astype(F)
    vol[ids[:, 0], ids[:, 1], ids[:, 2]] = _run(field, pts, chunk)
    v, f, _, _ = measure.marching_cubes(vol, 0.0)
    return (v * step + lo).astype(F), f[:, ::-1].copy()


def _run(field, p, chunk):
    return np.concatenate([field(p[i:i + chunk]) for i in range(0, len(p), chunk)])


def slope(field, p, e=0.02):
    """Which way is out."""
    g = np.stack([field(p + np.eye(3, dtype=F)[i] * e) - field(p - np.eye(3, dtype=F)[i] * e) for i in range(3)], 1)
    return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)


def settle(field, p, turns=12):
    """Bring points onto the surface the shortest way."""
    p = np.asarray(p, F).copy()
    for _ in range(turns):
        p -= slope(field, p) * field(p)[:, None] * 0.8
    return p


def cast(field, origin, way, far=30.0, turns=60, start=None):
    """Shoot from outside inwards: the first surface met along each ray."""
    t = np.zeros(len(origin), F) if start is None else start.copy()
    for _ in range(turns):
        t += np.clip(field(origin + way * t[:, None]), -0.2, 3.0) * 0.7
    return origin + way * t[:, None]
