"""Turns every Blender model into plain Roblox parts (blocks, wedges, ellipsoids, cylinders).
  python parts.py [sword|staff|armor|pet|egg|gem|monster ...]  -> ../src/shared/Models/<Kind>.luau
Each primitive of a model is compared with many part combinations; the best overlap wins.
So the game looks right without importing a single mesh."""
import sys, os, json
import numpy as np
from lib import *
from catalog import GEMS
from gems import build_gem
from weapons import build_sword, build_staff
from armor import build_armor, limb
from pets import PETS, build_pet, build_egg
from monsters import MONSTERS, build_monster

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
C = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]], float)      # Blender -> Roblox, a pure rotation
rng = np.random.default_rng(7)
N = 420


def planes(vs):
    bm = bmesh.new()
    for v in vs: bm.verts.new(v)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bm.faces.ensure_lookup_table(); c = sum((v.co for v in bm.verts), Vector()) / max(len(bm.verts), 1); P = []; vol = 0
    for f in bm.faces:
        a, b, d = (v.co for v in f.verts[:3]); n = (b - a).cross(d - a)
        if n.length < 1e-10: continue
        vol += abs(n.dot(a - c)) / 6; n.normalize(); k = n.dot(a)
        if n.dot(c) > k: n, k = -n, -k
        P.append((*n, k))
    bm.free()
    return np.array(P), vol


def shapes():
    """(name, test(u), number of parts, builder(half sizes) -> [(kind, centre, size, rotation)])"""
    I = np.eye(3); out = []
    for s in (1, .9, .8): out.append((1, lambda u, s=s: (np.abs(u) < s).all(1), lambda h, s=s: [('B', np.zeros(3), 2 * h * s, I)]))
    for s in (1, .94): out.append((1, lambda u, s=s: (u ** 2).sum(1) < s * s, lambda h, s=s: [('E', np.zeros(3), 2 * h * s, I)]))
    for a in range(3):                      # cylinder along a
        o = [i for i in range(3) if i != a]
        def cyl(h, a=a, o=o):
            r = I[:, [a, o[0], o[1]]].copy()
            if np.linalg.det(r) < 0: r[:, 2] *= -1
            d = h[o[0]] + h[o[1]]; return [('C', np.zeros(3), np.array([2 * h[a], d, d]), r)]
        out.append((1, lambda u, o=o: (u[:, o[0]] ** 2 + u[:, o[1]] ** 2 < 1) & (np.abs(u) < 1).all(1), cyl))
    def frame(a, c, s):                     # columns: x = thickness, y = up (axis a, sign s), z = axis c
        y, z = I[:, a] * s, I[:, c]; return np.stack([np.cross(y, z), y, z], 1)
    def wedge(a, c, s, h, y0, y1, z0, z1, th):   # high side at z1, in half-size units
        f = frame(a, c, s if z1 > z0 else s); e = [i for i in range(3) if i not in (a, c)][0]
        if z1 < z0: f = np.stack([-f[:, 0], f[:, 1], -f[:, 2]], 1)
        cen = np.zeros(3); cen[a] = s * (y0 + y1) / 2 * h[a]; cen[c] = (z0 + z1) / 2 * h[c]
        return ('W', cen, np.array([2 * h[e] * th, abs(y1 - y0) * h[a], abs(z1 - z0) * h[c]]), f)
    for a in range(3):
        for c in range(3):
            if a == c: continue
            e = 3 - a - c
            for s in (1, -1):
                for th in (1, .72):
                    for t in (-1, -.3, .1, .45):   # block up to t, tent above
                        def test(u, a=a, e=e, c=c, s=s, t=t, th=th):
                            y = u[:, a] * s; return (np.abs(u[:, e]) < th) & (np.abs(u[:, c]) < np.where(y < t, 1, (1 - y) / (1 - t)))
                        def build(h, a=a, e=e, c=c, s=s, t=t, th=th):
                            L = [wedge(a, c, s, h, t, 1, -1, 0, th), wedge(a, c, s, h, t, 1, 1, 0, th)]
                            if t > -1:
                                cen = np.zeros(3); cen[a] = s * (t - 1) / 2 * h[a]; z = 2 * h.copy(); z[a] = (t + 1) * h[a]; z[e] *= th; L.append(('B', cen, z, I))
                            return L
                        out.append((2 + (t > -1), test, build))
                for r in (.4, .65, .82):      # trapezoid
                    def test(u, a=a, c=c, s=s, r=r): return (np.abs(u[:, a]) < 1) & (np.abs(u[:, c]) < 1 - (1 - r) * (u[:, a] * s + 1) / 2)
                    def build(h, a=a, c=c, s=s, r=r):
                        z = 2 * h.copy(); z[c] *= r
                        return [('B', np.zeros(3), z, I), wedge(a, c, s, h, -1, 1, -1, -r, 1), wedge(a, c, s, h, -1, 1, 1, r, 1)]
                    out.append((3, test, build))
                if s == 1:
                    for q in (1, -1):
                        for sa in (1, -1): out.append((1, lambda u, a=a, c=c, q=q, sa=sa: (u[:, a] * sa < u[:, c] * q) & (np.abs(u) < 1).all(1), lambda h, a=a, c=c, q=q, sa=sa: [wedge(a, c, sa, h, -1, 1, -q, q, 1)]))
    return out


SHAPES = shapes()
ROUND = {3, 4, 5, 6, 7}                     # ellipsoids and cylinders


def fit(vs, axes=None, small=.3, pen=.035, flat=False):
    V = np.array([tuple(v) for v in vs], float); frames = []
    if axes is not None: frames.append(axes)
    cen = V.mean(0); _, _, w = np.linalg.svd(V - cen, full_matrices=False); w = w.T
    if w.shape == (3, 3):
        if np.linalg.det(w) < 0: w = w * [1, 1, -1]
        frames.append(w)
    P, vol = planes(vs)
    best = (-9, None)
    for F in frames:
        L = V @ F; lo, hi = L.min(0), L.max(0); h = np.maximum((hi - lo) / 2, .004); c = (lo + hi) / 2
        u = rng.uniform(-1, 1, (N, 3)); X = (c + u * h) @ F.T
        ins = (X @ P[:, :3].T < P[:, 3] + 1e-6).all(1) if len(P) else np.ones(N, bool)
        mx = 2 * h.max()
        for i, (n, test, build) in enumerate(SHAPES):
            if n > 1 and mx < small or flat and i in ROUND: continue
            t = test(u); q = (t & ins).sum() / max((t | ins).sum(), 1) - pen * (n - 1) * (1.6 if mx < .7 else 1)
            if q > best[0] + 1e-9: best = (q, (F, h, c, build))
    F, h, c, build = best[1]
    return [(k, F @ (c + p), s, F @ r) for k, p, s, r in build(h)], best[0]


class PartBuilder(Builder):
    """Same interface as Builder, but remembers how each primitive was made."""
    def add(self, vs, fs, col, M=None, glow=False, facet=0.0):
        m = self.M @ (M or Matrix()); W = [m @ Vector(v) for v in vs]
        ax = np.array(m.to_3x3().normalized()); ax = ax / np.maximum(np.linalg.norm(ax, axis=0), 1e-9)
        if np.linalg.det(ax) < 0: ax = ax * [-1, 1, 1]
        if abs(np.linalg.det(ax) - 1) > .02: ax = None
        self.parts.setdefault(self.cur, []).append((W, col, glow, ax, getattr(self, 'rows', None), getattr(self, 'kind', 'hull'), [tuple(reversed(f)) for f in fs] if m.determinant() < 0 else fs, facet))

    def _tube_faces(self, pts, rows, n, col, M, closed=False, **k):
        self.rows = (rows, n, closed); Builder._tube_faces(self, pts, rows, n, col, M, closed, **k); self.rows = None

    def ball(self, *a, **k): self.kind = 'ball'; Builder.ball(self, *a, **k); self.kind = 'hull'
    def tube(self, *a, **k): self.kind = 'tube'; Builder.tube(self, *a, **k); self.kind = 'hull'
    def ring(self, *a, **k): self.kind = 'tube'; Builder.ring(self, *a, **k); self.kind = 'hull'
    def crescent(self, *a, **k): self.kind = 'tube'; Builder.crescent(self, *a, **k); self.kind = 'hull'
    def loft(self, *a, **k): self.kind = 'loft'; Builder.loft(self, *a, **k); self.kind = 'hull'
    def blade(self, st, L, w, t, col, M=None, inset=None, icol=None, iglow=False, k=.38, irange=(0, 1), edge=None):
        st = list(st)
        while len(st) > 7:                  # drop the row that bends the outline least
            e = [abs(st[i][1] - (st[i - 1][1] + (st[i + 1][1] - st[i - 1][1]) * (st[i][0] - st[i - 1][0]) / (st[i + 1][0] - st[i - 1][0]))) + abs(st[i][2] - (st[i - 1][2] + (st[i + 1][2] - st[i - 1][2]) * (st[i][0] - st[i - 1][0]) / (st[i + 1][0] - st[i - 1][0]))) for i in range(1, len(st) - 1)]
            del st[1 + int(np.argmin(e))]
        def outline(f): return [((r - l) / 2 * w + (r + l) / 2 * w * f, q * L) for q, l, r in st] + [((r - l) / 2 * w - (r + l) / 2 * w * f, q * L) for q, l, r in reversed(st) if (l + r) * w * f > .02]
        self.plate(outline(1), t * .9, shade(edge or col, .18), M)
        if inset:
            rows = [s for s in st if irange[0] - .05 <= s[0] <= irange[1] + .05]
            for a, b_ in zip(rows, rows[1:]):
                c = [(s[2] - s[1]) / 2 * w for s in (a, b_)]; h = max(.05, k * w * (a[1] + a[2] + b_[1] + b_[2]) / 4); d = math.hypot(c[1] - c[0], (b_[0] - a[0]) * L)
                self.kind = 'plain'; Builder.box(self, h * 2 * .7, t * 2, d, icol or inset, (M or Matrix()) @ T((c[0] + c[1]) / 2, 0, (a[0] + b_[0]) / 2 * L) @ R('Y', math.degrees(math.atan2(c[1] - c[0], (b_[0] - a[0]) * L))), .01, glow=iglow); self.kind = 'hull'
        else: self.plate(outline(.5), t * 1.5, shade(col, -.1), M)
    def plate(self, out, t, col, M=None, bev=.03, **k):
        self.kind = 'plate'; Builder.plate(self, out, t, col, M, bev, **k); self.kind = 'hull'


def tris2d(out):
    from mathutils.geometry import tessellate_polygon
    return tessellate_polygon([[Vector((x, z, 0)) for x, z in out]])


def convert(item, size):
    W, col, glow, ax, rows, kind = item[:6]
    ext = max(max(v[i] for v in W) - min(v[i] for v in W) for i in range(3))
    if ext < size * .012: return []
    small = max(.16, size * .05)
    if kind == 'ball': got, _ = fit(W, ax, 99)
    elif kind == 'plain': got, _ = fit(W, ax, 99, flat=True)
    elif not rows and item[7] > .3 and ax is not None or not rows and item[7] > 0 and len(W) in range(10, 15):
        F = ax if ax is not None else np.eye(3); L = np.array([tuple(v) for v in W]) @ F; lo, hi = L.min(0), L.max(0); got = [('E', F @ ((lo + hi) / 2), hi - lo, F)]
    elif not rows: got, _ = fit(W, ax, small, flat=len(W) <= 16)
    elif len(item) > 7 and item[7] > .3 and kind == 'hull' and ax is not None:      # cut stone: one smooth gem instead of crooked halves
        L = np.array([tuple(v) for v in W]) @ ax; lo, hi = L.min(0), L.max(0); got = [('E', ax @ ((lo + hi) / 2), hi - lo, ax)]
    else:
        n, m, closed = rows; R_ = [W[i * m:(i + 1) * m] for i in range(n)]
        if kind == 'tube':
            cs = [sum(r, Vector()) / m for r in R_]; rad = [max((v - c).length for v in r) for r, c in zip(R_, cs)]
            if closed: cs.append(cs[0]); rad.append(rad[0])
            length = sum((b - a).length for a, b in zip(cs, cs[1:])); k = len(cs) - 1
            want = max(1, min(k, int(round(length / max(size * .1, .22))), 9)); straight = (cs[-1] - cs[0]).length / max(length, 1e-6)
            if straight > .985: want = 1 if max(rad) < 2.2 * max(min(rad), 1e-3) else min(2, k)
            idx = sorted({round(i * k / want) for i in range(want + 1)}); got = []
            for a, b in zip(idx, idx[1:]):
                d = cs[b] - cs[a]
                if d.length < 1e-4: continue
                ra, rb = rad[a], rad[b]; r = (ra + rb) / 2
                pts = [v for i in (a, b) for v in R_[i % n]]
                y = np.array(d.normalized()); x = np.cross(y, [0, 1, 0] if abs(y[1]) < .9 else [1, 0, 0]); x /= np.linalg.norm(x); F = np.stack([x, y, np.cross(x, y)], 1)
                if min(ra, rb) < .3 * max(ra, rb): got += fit(pts, F, small)[0]; continue
                L = np.array([tuple(v) for v in pts]) @ F; h = (L.max(0) - L.min(0)); c = np.array((cs[a] + cs[b]) / 2)
                got.append(('B', c, np.array([h[0] * .86, d.length + r * .5, h[2] * .86]), F))
        elif kind == 'plate':
            out = [(R_[1][i] + R_[2][i]) / 2 for i in range(m)]; nrm = (R_[2][0] - R_[1][0]); th = (sum(R_[3], Vector()) / m - sum(R_[0], Vector()) / m).length
            got = [];  up = np.array(ax[:, 1]) if ax is not None else None
            whole, q = fit(W, ax, small, flat=True); area = 0
            if up is None: return [(k, p, s, r, col, glow) for k, p, s, r in whole]
            A, B_ = np.array(ax[:, 0]), np.array(ax[:, 2]); flat = [(float(np.dot(A, p)), float(np.dot(B_, p))) for p in out]; off = float(np.dot(up, np.array(out[0])))
            area = abs(sum(flat[i][0] * flat[(i + 1) % m][1] - flat[(i + 1) % m][0] * flat[i][1] for i in range(m))) / 2
            if q > .9 and planes(W)[1] < area * th * 1.25: got = whole
            else:
                for t in tris2d(flat):
                    p = [np.array(flat[i]) for i in t] if isinstance(t[0], int) else [np.array(v[:2]) for v in t]
                    e = [np.linalg.norm(p[(i + 1) % 3] - p[(i + 2) % 3]) for i in range(3)]; i = int(np.argmax(e)); a, b, c = p[(i + 1) % 3], p[(i + 2) % 3], p[i]
                    L = e[i]; z = (b - a) / max(L, 1e-9); f = float(np.dot(c - a, z)); foot = a + z * f; hh = np.linalg.norm(c - foot)
                    if hh < size * .008 or L < size * .01: continue
                    y = (c - foot) / hh; W3 = lambda q: A * q[0] + B_ * q[1]
                    for z0, ln in ((a, f), (b, L - f)):
                        if ln < size * .006: continue
                        zz = W3((foot - z0) / ln); yy = W3(y); F = np.stack([np.cross(yy, zz), yy, zz], 1); cen = W3((z0 + foot) / 2 + y * hh / 2) + up * off
                        got.append(('W', cen, np.array([max(th, .03), hh, ln]), F))
        else:
            hv = planes(W)[1]; seg = [planes(R_[i] + R_[i + 1])[1] for i in range(n - 1)]
            if hv < 1.12 * sum(seg):
                got, q = fit(W, ax, small, flat=kind == 'loft')
                if q > .8 or ext < size * .14: return [(k, p, s, r, col, glow) for k, p, s, r in got]
            keep = list(range(n)); lim = 5 if ext > size * .3 else 3
            while len(keep) > lim:              # drop the ring that matters least
                cst = [abs(planes(R_[keep[i - 1]] + R_[keep[i + 1]])[1] - planes(R_[keep[i - 1]] + R_[keep[i]])[1] - planes(R_[keep[i]] + R_[keep[i + 1]])[1]) for i in range(1, len(keep) - 1)]
                del keep[1 + int(np.argmin(cst))]
            got = []
            for a, b in zip(keep, keep[1:]):
                pts = R_[a] + R_[b]; z = [max(v[i] for v in pts) - min(v[i] for v in pts) for i in range(3)]
                if max(z) < size * .012: continue
                got += fit(pts, ax, small, flat=kind == 'loft')[0]
    return [(k, p, s, r, col, glow) for k, p, s, r in got]


LIGHT = np.array([-.42, -.62, .66])


def convex(P, f):
    """Splits a face with dents (star, heart, leaf) into triangles."""
    q = P[list(f)]; c = [np.cross(q[(i + 1) % len(q)] - q[i], q[(i + 2) % len(q)] - q[(i + 1) % len(q)]) for i in range(len(q))]; n = sum(np.cross(q[i], q[(i + 1) % len(q)]) for i in range(len(q)))
    if len(f) < 4 or all(x @ n > -1e-5 * max(n @ n, 1e-9) for x in c): return [f]
    from mathutils.geometry import tessellate_polygon
    out = []
    for t in tessellate_polygon([[Vector(v) for v in q]]):
        a, b, d = (q[i] for i in t); t = t if np.cross(b - a, d - a) @ n > 0 else tuple(reversed(t)); out.append(tuple(f[i] for i in t))
    return out


def skin(item):
    """Exact version of a faceted shape: every face becomes thin blocks and wedges, shaded like cut stone."""
    W, col, glow, ax, rows, kind, fs, facet_ = item; P = np.array([tuple(v) for v in W]); ext = (P.max(0) - P.min(0)).max(); fs = [g for f in fs for g in convex(P, f)]; th = max(.03, min(.09, ext * .07)); out = []
    for n_, f in enumerate(fs):
        q = P[list(f)]; n = np.zeros(3)
        for i in range(len(q)): n += np.cross(q[i], q[(i + 1) % len(q)])
        ln = np.linalg.norm(n)
        if ln / 2 < ext * ext * .0006: continue
        n /= ln; e = [q[(i + 1) % len(q)] - q[i] for i in range(len(q))]; i = int(np.argmax([np.linalg.norm(x) for x in e]))
        z = e[i] / np.linalg.norm(e[i]); z = z - n * (z @ n); z /= np.linalg.norm(z); y = np.cross(n, z); o = q[i]
        a, h = (q - o) @ z, (q - o) @ y; levels = []
        for v in sorted(h):
            if not levels or v - levels[-1] > ext * .012: levels.append(v)
        def span(v):                        # left and right end of the face at height v
            x = []
            for k in range(len(q)):
                a0, h0, a1, h1 = a[k], h[k], a[(k + 1) % len(q)], h[(k + 1) % len(q)]
                if min(h0, h1) - 1e-6 <= v <= max(h0, h1) + 1e-6: x += [a0, a1] if abs(h1 - h0) < 1e-6 else [a0 + (a1 - a0) * min(1, max(0, (v - h0) / (h1 - h0)))]
            return min(x), max(x)
        tone = round(float(n @ LIGHT) * 5 + (n_ * 7 % 3 - 1) * .7) / 5 if facet_ else 0
        c = shade(col, .42 * tone if tone > 0 else .4 * tone); D = -n * th / 2
        def put(k, u0, u1, v0, v1, right=1, up=1):
            zz, yy = z * right, y * up; F = np.stack([np.cross(yy, zz), yy, zz], 1)
            if u1 - u0 > ext * .006 and v1 - v0 > ext * .006: out.append((k, o + z * (u0 + u1) / 2 + y * (v0 + v1) / 2 + D, np.array([th, v1 - v0, u1 - u0]), F, c, glow))
        for v0, v1 in zip(levels, levels[1:]):
            eps = (v1 - v0) * 1e-4; (l0, r0), (l1, r1) = span(v0 + eps), span(v1 - eps); L, R_ = max(l0, l1), min(r0, r1)
            if R_ < L - 1e-4: put('B', (l0 + l1) / 2, (r0 + r1) / 2, v0, v1); continue
            put('B', L, R_, v0, v1)
            if abs(l0 - l1) > 1e-4: put('W', min(l0, l1), L, v0, v1, 1, 1 if l0 < l1 else -1)
            if abs(r0 - r1) > 1e-4: put('W', R_, max(r0, r1), v0, v1, -1, 1 if r0 > r1 else -1)
    return out


ALPHA = ''.join(c for c in map(chr, range(35, 126)) if c not in '\\]|;')[:84]
B = len(ALPHA)
def enc(x, scale, width=2):
    half = B ** width // 2; v = int(round(x * scale)) + half; v = min(max(v, 0), B ** width - 1); s = ''
    for _ in range(width): s = ALPHA[v % B] + s; v //= B
    return s
def rotvec(r):
    q = Matrix(r.tolist()).to_quaternion(); q.normalize()
    if q.w < 0: q.negate()
    ax, an = q.to_axis_angle(); return [a * an for a in ax]


def mirror(parts):
    """The same pieces on the other side of the body, so left and right always match."""
    S_ = np.diag([-1., 1, 1]); return [(k, S_ @ p, z, S_ @ r @ np.diag([1., 1, -1]) if k == 'C' else S_ @ r @ S_, col, glow) for k, p, z, r, col, glow in parts]


def key(item, side=1): return tuple(sorted((round(side * v[0], 3) + 0., round(v[1], 3) + 0., round(v[2], 3) + 0.) for v in item[0])), str(item[1]), item[2]


def model(fn, d, budget, slots=None):
    b = PartBuilder(); J = fn(b, d); raw = []
    allv = [v for it in b.parts.values() for i in it for v in i[0]]; size = max(max(v[i] for v in allv) - min(v[i] for v in allv) for i in range(3))
    def area(p): x = np.sort(p[2]); return x[2] * x[1] * (3 if p[5] else 1) * (4 if sum(rgb(p[4])) < 130 and x[2] < .6 else 1)
    groups = {}; seen = {}
    for name, items in b.parts.items():
        for it in items:
            s = size if not slots else 2.2; twin = seen.get(key(it, -1)) if slots else None
            if twin and not twin[4]: twin[4] = name; continue
            cheap = convert(it, s)
            if cheap:
                x = [name, it, cheap, s, None]; groups.setdefault(name.split('-')[0] if slots else '', []).append(x)
                if slots: seen[key(it)] = x
    def many(x): return 2 if x[4] else 1
    out = []
    for g in groups.values():
        g.sort(key=lambda x: max(map(area, x[2])), reverse=True); use = []; n = 0
        for x in g:                         # first every piece in its simple form, big ones first ...
            if n + len(x[2]) * many(x) <= budget: use.append(x); n += len(x[2]) * many(x)
        def gain(x):
            W = x[1][0]; d = [max(v[i] for v in W) - min(v[i] for v in W) for i in range(3)]; return max(d) * sorted(d)[1] * (1 + 4 * (x[1][7] > .3) + 2 * bool(x[1][2]))
        for x in sorted(use, key=gain, reverse=True):   # ... then the most visible ones get their exact faces
            it = x[1]; W = it[0]; ext = max(max(v[i] for v in W) - min(v[i] for v in W) for i in range(3))
            if it[5] in ('ball', 'plain', 'plate') or ext < x[3] * .07 or len(it[6]) > 120: continue
            if it[7] < .3 and len(it[6]) > 10 and fit(W, it[3], .01)[1] > .93: continue
            exact = skin(it)
            if exact and n + (len(exact) - len(x[2])) * many(x) <= budget: n += (len(exact) - len(x[2])) * many(x); x[2] = exact
        for x in use:
            out += [(x[0], *p) for p in x[2]]
            if x[4]: out += [(x[4], *p) for p in mirror(x[2])]
    if slots:                                # a hair of difference in size: two faces in the same place would flicker
        rank = {id(p): i for i, p in enumerate(sorted(out, key=lambda p: -float(np.prod(np.sort(p[3])[1:]))))}
        out = [(*p[:3], p[3] + .003 + .0045 * (rank[id(p)] % 9), *p[4:]) for p in out]
    return out, J if isinstance(J, dict) else None


def jobs():
    gl = [(g, g['id']) for g in GEMS]
    return dict(Gems=('gem_', build_gem, gl, 300), Swords=('sword_', build_sword, gl, 84), Staffs=('staff_', build_staff, gl, 76), Armor=('armor_', build_armor, gl, 76),
                Pets=('', build_pet, [(p, p['id']) for p in PETS], 110), Eggs=('', build_egg, [(p, p['egg']) for p in PETS], 48), Monsters=('', build_monster, [(m, m['id']) for m in MONSTERS], 190))


def main(kinds):
    only = os.environ.get('ONLY')            # a few ids for a quick look, nothing is written to src
    for kind in kinds:
        pre, fn, items, budget = jobs()[kind]; items = [x for x in items if not only or any(o in x[1] for o in only.split(','))]; pal = {}; lines = []; stats = []; dump = {}
        for d, i in items:
            parts, J = model(fn, d, budget, kind == 'Armor'); stats.append(len(parts)); names = []; body = ''; dl = []
            for nm, k, p, s, r, col, glow in parts:
                if nm not in names: names.append(nm)
                if kind == 'Armor': p = p - np.array(limb(nm.split('-')[1])[0])
                q, rr = C @ p, C @ r; c = pal.setdefault(rgb(col), len(pal))
                body += 'BWEC'['BWEC'.index(k)] if not glow else 'bwec'['BWEC'.index(k)]
                body += ALPHA[names.index(nm)] + enc(c - B * B // 2, 1) + ''.join(enc(x, 200) for x in q) + ''.join(enc(max(x, .03) - 17, 200) for x in s) + ''.join(enc(x, 1100) for x in rotvec(rr))
                w = p + np.array(limb(nm.split('-')[1])[0]) if kind == 'Armor' else p; w = C @ w
                dl.append(dict(s=[float(x) for x in np.maximum(s, .03)], c=[float(x) for x in (*w, *rr.reshape(-1))], k=[x / 255 for x in rgb(col)], n=glow, t=0, h=dict(B='Block', W='Wedge', E='Ball', C='Cylinder')[k]))
            dump[pre + i] = dl
            j = ';'.join(f'{k} ' + ' '.join(f'{x:.3f}' for x in (C @ np.array(v))) for k, v in (J or {}).items())
            lines.append(f'{pre}{i}|{",".join(names)}|{j}|{body}')
        os.makedirs(ROOT + '/src/shared/Models', exist_ok=True); size = 0
        halves, room = [], 0                                          # Studio cannot edit scripts over 200,000 letters
        for l in lines:
            if not halves or room + len(l) > 165000: halves.append(('' if not halves else str(len(halves) + 1), [])); room = 0
            halves[-1][1].append(l); room += len(l)
        if not only:
            for old in '23456789':            # files of an earlier, bigger run
                if os.path.exists(f'{ROOT}/src/shared/Models/{kind}{old}.luau'): os.remove(f'{ROOT}/src/shared/Models/{kind}{old}.luau')
        for suffix, some in halves:
            src = ['--!strict', '-- GENERATED by blender/parts.py from the Blender models - do not edit by hand.', 'return {', '\tPalette = "' + ''.join('%02x%02x%02x' % c for c in pal) + '",', '\tData = [[', *some, ']],', '}']
            if only: continue
            open(f'{ROOT}/src/shared/Models/{kind}{suffix}.luau', 'w').write('\n'.join(src) + '\n'); size += len('\n'.join(src))
        if os.environ.get('DUMP'): json.dump(dump, open(f"{os.environ['DUMP']}/{kind}.json", 'w'))
        print(kind, len(items), 'parts min/avg/max', min(stats), sum(stats) // len(stats), max(stats), 'colours', len(pal), 'bytes', size, flush=True)


if __name__ == '__main__': main(sys.argv[1:] or list(jobs()))
