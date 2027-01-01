"""Low-poly building blocks for the game's Blender asset generator.

Modelling space: Z up, character/front faces -Y, 1 unit = 1 stud.
Every face takes its colour from one shared palette texture, so all models
can use a single texture in Roblox. Faces marked glow=True go to a separate
"<part>_Glow" mesh which is meant to become Neon in Studio.
"""
import math, colorsys, os
import bpy, bmesh
from mathutils import Matrix, Vector

PAL_N, PAL_PX = 64, 16         # 64x64 colours, 16 px each -> 1024x1024 texture


def T(x=0, y=0, z=0): return Matrix.Translation((x, y, z))
def R(axis, deg): return Matrix.Rotation(math.radians(deg), 4, axis)
def S(x=1, y=None, z=None):
    y = x if y is None else y
    z = x if z is None else z
    return Matrix.Diagonal((x, y, z, 1))


def rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def shade(h, f):
    """f>0 lighter, f<0 darker."""
    c = rgb(h)
    c = [v + (255 - v) * f if f > 0 else v * (1 + f) for v in c]
    return '#%02x%02x%02x' % tuple(int(max(0, min(255, v))) for v in c)


def mix(a, b, t):
    return '#%02x%02x%02x' % tuple(int(x + (y - x) * t) for x, y in zip(rgb(a), rgb(b)))


class Palette:
    def __init__(self): self.idx = {}

    def uv(self, col):
        # quantise so tiny shade differences share a cell
        q = tuple(min(255, int(round(v / 12)) * 12) for v in rgb(col))
        i = self.idx.setdefault(q, len(self.idx))
        if i >= PAL_N * PAL_N: raise RuntimeError('palette full')
        return ((i % PAL_N + .5) / PAL_N, (i // PAL_N + .5) / PAL_N)

    def sort(self):
        """Neighbouring cells get similar colours, so mipmaps do not bleed."""
        def key(c):
            h, l, sat = colorsys.rgb_to_hls(*(v / 255 for v in c))
            hb = -1 if sat < .12 else int(h * 30)
            return hb, l if hb % 2 else -l
        self.idx = {c: i for i, c in enumerate(sorted(self.idx, key=key))}

    def image(self, path):
        from PIL import Image
        im = Image.new('RGB', (PAL_N, PAL_N), (128, 128, 128))
        for c, i in self.idx.items():
            im.putpixel((i % PAL_N, PAL_N - 1 - i // PAL_N), c)
        im.resize((PAL_N * PAL_PX,) * 2, Image.NEAREST).save(path)


PAL = Palette()
LIGHT = Vector((-.45, -.6, .66)).normalized()


class Builder:
    def __init__(self):
        self.parts, self.cur, self.M = {}, 'Main', Matrix()

    def part(self, name): self.cur = name; return self

    def add(self, vs, fs, col, M=None, glow=False, facet=0.0):
        m = self.M @ (M or Matrix())
        vs = [m @ Vector(v) for v in vs]
        if m.determinant() < 0: fs = [tuple(reversed(f)) for f in fs]
        self.parts.setdefault(self.cur + ('_Glow' if glow else ''), []).append((vs, fs, col, facet))

    # ---- primitives -------------------------------------------------
    def hull(self, pts, col, M=None, **k):
        bm = bmesh.new()
        for p in pts: bm.verts.new(p)
        r = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=list({g for g in r['geom_interior'] + r['geom_unused'] if isinstance(g, bmesh.types.BMVert)}), context='VERTS')
        bmesh.ops.dissolve_limit(bm, angle_limit=.02, verts=bm.verts, edges=bm.edges)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.verts.index_update()
        self.add([v.co.copy() for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces], col, M, **k)
        bm.free()

    def box(self, sx, sy, sz, col, M=None, bev=.04, top=(1, 1), **k):
        x, y, z = sx / 2, sy / 2, sz / 2
        b = min(bev, x * .9, y * .9, z * .9)
        pts = []
        for i in (-1, 1):
            for j in (-1, 1):
                for l in (-1, 1):
                    fx, fy = top if l > 0 else (1, 1)
                    X, Y = x * fx, y * fy
                    pts += [(i * (X - b), j * (Y - b), l * z), (i * X, j * (Y - b), l * (z - b)), (i * (X - b), j * Y, l * (z - b))]
        self.hull(pts, col, M, **k)

    def loft(self, rings, col, M=None, **k):
        """rings: (z, half_x, half_y, chamfer[, ox, oy]) rounded rectangles."""
        pts, fs = [], []
        for r in rings:
            z, hx, hy, c = r[:4]
            ox, oy = (r[4], r[5]) if len(r) > 4 else (0, 0)
            c = min(c, hx * .98, hy * .98)
            pts += [(ox + x, oy + y, z) for x, y in ((hx - c, -hy), (hx, -hy + c), (hx, hy - c), (hx - c, hy), (-hx + c, hy), (-hx, hy - c), (-hx, -hy + c), (-hx + c, -hy))]
        self._tube_faces(pts, len(rings), 8, col, M, **k)

    def _tube_faces(self, pts, rows, n, col, M, closed=False, **k):
        fs = []
        for i in range(rows if closed else rows - 1):
            for j in range(n):
                a, b = i * n, ((i + 1) % rows) * n
                fs.append((a + j, a + (j + 1) % n, b + (j + 1) % n, b + j))
        if not closed:
            fs += [tuple(reversed(range(n))), tuple(range((rows - 1) * n, rows * n))]
        self.add(pts, fs, col, M, **k)

    def lathe(self, prof, n, col, M=None, sx=1, sy=1, **k):
        pts = [(r * sx * math.cos(2 * math.pi * (j + .5) / n), r * sy * math.sin(2 * math.pi * (j + .5) / n), z) for r, z in prof for j in range(n)]
        self._tube_faces(pts, len(prof), n, col, M, **k)

    def ball(self, r, col, M=None, n=10, m=6, sx=1, sy=1, sz=1, **k):
        prof = [(max(r * math.sin(math.pi * i / m), r * .02), -r * sz * math.cos(math.pi * i / m)) for i in range(m + 1)]
        self.lathe(prof, n, col, M, sx, sy, **k)

    def tube(self, pts, rad, col, M=None, n=6, flat=1, **k):
        pts = [Vector(p) for p in pts]
        if not isinstance(rad, (list, tuple)): rad = [rad] * len(pts)
        out, up = [], None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if up is None: up = d.cross(Vector((0, 1, 0)) if abs(d.y) < .9 else Vector((1, 0, 0))).normalized()
            up = (up - d * up.dot(d)).normalized()
            sd = d.cross(up)
            for j in range(n):
                a = 2 * math.pi * (j + .5) / n
                out.append(p + (up * math.cos(a) + sd * math.sin(a) * flat) * max(rad[i], .004))
        self._tube_faces(out, len(pts), n, col, M, **k)

    def ring(self, Rr, r, col, M=None, n=20, m=5, a0=0, a1=360, taper=False, flat=1, **k):
        """Ring/arc in the XZ plane. Angle 0 = +X, 90 = +Z."""
        full = abs(a1 - a0) >= 360
        cnt = n if full else n + 1
        pts = []
        for i in range(cnt):
            t = i / n
            a = math.radians(a0 + (a1 - a0) * t)
            rr = max(r * (math.sin(math.pi * t) ** .7 if taper and 0 < t < 1 else (0 if taper else 1)), .004)
            for j in range(m):
                b = 2 * math.pi * (j + .5) / m
                q = Rr + rr * math.cos(b)
                pts.append((q * math.cos(a), rr * flat * math.sin(b), q * math.sin(a)))
        self._tube_faces(pts, cnt, m, col, M, closed=full, **k)

    def crescent(self, Rr, w, col, M=None, a0=-60, a1=240, t=.12, n=14, **k):
        """Flat crescent moon in XZ, thickest in the middle of the arc."""
        pts = []
        for i in range(n + 1):
            f = i / n
            a = math.radians(a0 + (a1 - a0) * f)
            ww = max(w * math.sin(math.pi * f), .006)
            tt = max(t * math.sin(math.pi * f) ** .5, .004)
            c, s = math.cos(a), math.sin(a)
            for q, y in ((Rr, 0), (Rr - ww / 2, -tt), (Rr - ww, 0), (Rr - ww / 2, tt)):
                pts.append((q * c, y, q * s))
        self._tube_faces(pts, n + 1, 4, col, M, **k)

    def plate(self, out, t, col, M=None, bev=.03, **k):
        """Extruded 2D outline (x,z), thickness along Y, bevelled rim."""
        n = len(out)
        area = sum(out[i][0] * out[(i + 1) % n][1] - out[(i + 1) % n][0] * out[i][1] for i in range(n))
        if area < 0: out = out[::-1]
        ins = []
        for i in range(n):
            p, a, b = Vector(out[i]), Vector(out[i - 1]), Vector(out[(i + 1) % n])
            d1, d2 = (p - a).normalized(), (b - p).normalized()
            n1, n2 = Vector((-d1.y, d1.x)), Vector((-d2.y, d2.x))
            m = n1 + n2
            m = m / max(m.dot(m) / 2, .35)
            ins.append(p + m * bev)
        h = t / 2
        b = min(bev, h * .9)
        pts = [(p.x, -h, p.y) for p in ins] + [(x, -h + b, z) for x, z in out] + [(x, h - b, z) for x, z in out] + [(p.x, h, p.y) for p in ins]
        self._tube_faces(pts, 4, n, col, M, **k)

    def blade(self, st, L, w, t, col, M=None, inset=None, icol=None, iglow=False, k=.38, irange=(0, 1), edge=None):
        """st: list of (f, left, right); a left value < 0 bends the blade."""
        rows, cols = [], []
        def sec(f, l, r):
            x0, x1 = -l * w, r * w
            c, hw = (x0 + x1) / 2, (x1 - x0) / 2
            tt = t * min(1, hw / (w * .5)) if hw < w * .5 else t
            return x0, x1, c, hw, max(tt, .003)
        V = []
        for f, l, r in st:
            x0, x1, c, hw, tt = sec(f, l, r)
            V += [(x0, 0, f * L), (c, -tt, f * L), (x1, 0, f * L), (c, tt, f * L)]
        n = len(st)
        left, right = [], []
        for i in range(n - 1):
            a, b = i * 4, i * 4 + 4
            left += [(a, a + 1, b + 1, b), (a + 3, a, b, b + 3)]
            right += [(a + 1, a + 2, b + 2, b + 1), (a + 2, a + 3, b + 3, b + 2)]
        caps = [(3, 2, 1, 0), tuple(range(n * 4 - 4, n * 4))]
        e = edge or col
        self.add(V, left, shade(e, .18), M)
        self.add(V, right + caps, shade(col, -.1), M)
        if inset:
            pts = []
            rowsn = [s for s in st if irange[0] <= s[0] <= irange[1]]
            for f, l, r in rowsn:
                x0, x1, c, hw, tt = sec(f, l, r)
                e_ = .014
                yk, kk = tt * (1 - k) + e_, hw * k
                if hw < .02: yk, kk = .006, .006
                z = f * L if f < 1 else L * .96
                pts += [(c - kk, -yk, z), (c, -tt - e_, z), (c + kk, -yk, z), (c + kk, yk, z), (c, tt + e_, z), (c - kk, yk, z)]
            self._tube_faces(pts, len(rowsn), 6, icol or inset, M, glow=iglow, facet=0 if iglow else .12)

    # ---- organic / crystal elements pointing along +Z -----------------
    def crystal(self, r, h, col, M=None, n=6, glow=False, sq=1, facet=.3):
        p = [(r * .72 * math.cos(a), r * .72 * sq * math.sin(a), 0) for a in [2 * math.pi * (i + .5) / n for i in range(n)]]
        p += [(r * math.cos(a), r * sq * math.sin(a), h * .62) for a in [2 * math.pi * (i + .5) / n for i in range(n)]]
        p += [(0, 0, h)]
        self.hull(p, col, M, glow=glow, facet=facet)

    def bicrystal(self, r, h, col, M=None, n=6, glow=False, facet=.45):
        """Double-pointed crystal centred on the origin."""
        ring = [(r * math.cos(2 * math.pi * (i + .5) / n), r * math.sin(2 * math.pi * (i + .5) / n)) for i in range(n)]
        self.hull([(x, y, h * .12) for x, y in ring] + [(x * .8, y * .8, -h * .16) for x, y in ring] + [(0, 0, h / 2), (0, 0, -h / 2)], col, M, glow=glow, facet=facet)

    def spike(self, r, h, col, M=None, n=4, glow=False, sq=.6):
        self.hull([(r * math.cos(a), r * sq * math.sin(a), 0) for a in [2 * math.pi * i / n for i in range(n)]] + [(0, 0, h)], col, M, glow=glow, facet=.08)

    def diamond(self, w, h, d, col, M=None, n=4, glow=False, low=.5, facet=.32):
        """Cut gem facing the camera: pointed bipyramid with a bevel ring."""
        z = h * (low - .5)
        p = [(0, 0, h / 2), (0, 0, -h / 2), (w / 2, 0, z), (-w / 2, 0, z)]
        p += [(w * .22 * sx, -d / 2 * sy, z + h * .16 * sz) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        self.hull(p, col, M, glow=glow, facet=facet)

    def leaf(self, l, w, t, col, M=None, curve=0, glow=False, belly=.4, facet=.1):
        st = [(0, .25), (belly * .5, .8), (belly, 1), (.75, .62), (1, 0)]
        V = []
        for f, h in st:
            hw, y = max(w / 2 * h, .004), -curve * f * f * l
            tt = max(t / 2 * (.5 + h / 2) if f < 1 else .003, .003)
            V += [(-hw, y, f * l), (0, y - tt, f * l), (hw, y, f * l), (0, y + tt, f * l)]
        self._tube_faces(V, len(st), 4, col, M, glow=glow, facet=facet)

    def horn(self, pts, r, col, M=None, n=6, **k):
        m = len(pts) - 1
        # smooth the control polygon once (Chaikin) for a nicer curve
        P = [Vector(pts[0])]
        for a, b in zip(pts, pts[1:]):
            a, b = Vector(a), Vector(b)
            P += [a.lerp(b, .25), a.lerp(b, .75)]
        P.append(Vector(pts[-1]))
        N = len(P) - 1
        self.tube(P, [r * (1 - (i / N) ** 1.5) for i in range(N + 1)], col, M, n=n, **k)

    def float_gem(self, x, y, z, s, col, M=None, glow=False):
        self.diamond(s * .5, s, s * .4, col, (M or Matrix()) @ T(x, y, z), glow=glow)

    # ---- output --------------------------------------------------------
    def tris(self):
        return {p: sum(len(f) - 2 for _, fs, _, _ in items for f in fs) for p, items in self.parts.items()}

    def objects(self, prefix, mats, coll=None, flip=False):
        objs = []
        for pname, items in self.parts.items():
            bm = bmesh.new()
            uvl = bm.loops.layers.uv.new('UVMap')
            for vs, fs, col, facet in items:
                bv = [bm.verts.new((-v.x, -v.y, v.z) if flip else v) for v in vs]
                new = []
                for f in fs:
                    if len(set(f)) < 3: continue
                    try: new.append(bm.faces.new([bv[i] for i in f]))
                    except ValueError: pass
                bmesh.ops.recalc_face_normals(bm, faces=new)
                # flat triangles of warped quads look random: split them cleanly
                for fc in new:
                    fc.normal_update()
                    c = col
                    if facet:
                        nn = fc.normal.copy()
                        if flip: nn.x, nn.y = -nn.x, -nn.y
                        c = shade(col, max(-.5, min(.42, (nn.dot(LIGHT) - .5) * facet * 1.25)))
                    uv = PAL.uv(c)
                    for lp in fc.loops: lp[uvl].uv = uv
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5) if False else None
            bmesh.ops.triangulate(bm, faces=bm.faces)
            bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges)
            name = f'{prefix}{pname}'
            me = bpy.data.meshes.new(name)
            bm.to_mesh(me); bm.free()
            me.materials.append(mats[1 if pname.endswith('_Glow') else 0])
            ob = bpy.data.objects.new(name, me)
            (coll or bpy.context.scene.collection).objects.link(ob)
            objs.append(ob)
        return objs


def mirrored(b, fn):
    """Run fn(side) for both body sides. Character right is -X here."""
    keep = b.M.copy()
    for side, sx in (('Left', 1), ('Right', -1)):
        b.M = keep @ S(sx, 1, 1)
        fn(side)
    b.M = keep


def arc(n, a0, a1):
    return [a0 + (a1 - a0) * (i / (n - 1) if n > 1 else .5) for i in range(n)]
