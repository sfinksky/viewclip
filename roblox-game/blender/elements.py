"""Motifs shared by gems, weapons and armour (fans, brooches, cut gems...)."""
import math
from lib import *


# ---- 2D outlines, roughly radius .5, (x, z) ---------------------------
def ngon(n, r=.5, a=90, sx=1, sz=1): return [(r * sx * math.cos(math.radians(a + 360 * i / n)), r * sz * math.sin(math.radians(a + 360 * i / n))) for i in range(n)]
def starline(n, r=.5, q=.45, a=90): return [((r if i % 2 == 0 else r * q) * math.cos(math.radians(a + 180 * i / n)), (r if i % 2 == 0 else r * q) * math.sin(math.radians(a + 180 * i / n))) for i in range(2 * n)]
def petalline(n, r=.5, q=.3, a=90):
    o = []
    for i in range(n):
        for da, rr in ((-.5, q), (-.28, .82), (0, 1), (.28, .82)):
            t = math.radians(a + 360 / n * (i + da)); o.append((r * rr * math.cos(t), r * rr * math.sin(t)))
    return o


OUT = dict(
    diamond=[(0, .6), (.42, 0), (0, -.6), (-.42, 0)], square=[(.4, .3), (.3, .4), (-.3, .4), (-.4, .3), (-.4, -.3), (-.3, -.4), (.3, -.4), (.4, -.3)],
    round=ngon(10), oval=ngon(10, sx=.78, sz=1.15), hex=ngon(6), triangle=[(-.5, .38), (.5, .38), (0, -.5)], star=starline(5, .6),
    heart=[(0, .22), (.2, .44), (.42, .42), (.54, .2), (.46, -.06), (0, -.56), (-.46, -.06), (-.54, .2), (-.42, .42), (-.2, .44)],
    drop=[(0, .68), (.22, .22), (.4, -.08), (.38, -.34), (.18, -.52), (-.18, -.52), (-.38, -.34), (-.4, -.08), (-.22, .22)],
    emerald=[(.42, .38), (.28, .54), (-.28, .54), (-.42, .38), (-.42, -.38), (-.28, -.54), (.28, -.54), (.42, -.38)],
    marquise=[(0, .68), (.24, .34), (.34, 0), (.24, -.34), (0, -.68), (-.24, -.34), (-.34, 0), (-.24, .34)],
    penta=[(-.1, .55), (.34, .5), (.56, -.02), (.3, -.5), (-.46, -.44), (-.56, .16)],
    nugget=[(-.06, .58), (.3, .56), (.48, .2), (.36, -.36), (-.02, -.58), (-.38, -.46), (-.46, -.06), (-.3, .36)],
    wave=[(-.6, -.1), (-.3, .2), (-.05, .28), (.1, .44), (.44, .4), (.6, .12), (.4, -.2), (.1, -.26), (-.1, -.44), (-.5, -.4)],
    kite=[(0, .75), (.3, .2), (.12, -.75), (-.12, -.75), (-.3, .2)], flower=petalline(5, .58), lotus=petalline(6, .6, .35), rose=petalline(7, .55, .75),
    sun=starline(12, .58, .78), brilliant=[(-.62, .2), (-.38, .44), (.38, .44), (.62, .2), (0, -.55)], leafo=[(0, .7), (.26, .36), (.36, 0), (.2, -.4), (0, -.64), (-.2, -.4), (-.36, 0), (-.26, .36)])


def scaled(o, s, sz=None): return [(x * s, z * (sz or s)) for x, z in o]


def cutgem(b, out, size, depth, col, M=None, table=.58, glow=False, facet=.42):
    """Faceted stone from an outline: girdle, crown with table, pavilion."""
    o = scaled(out, size); n = len(o)
    cx, cz = sum(p[0] for p in o) / n, sum(p[1] for p in o) / n
    f = lambda s, y: [(cx + (x - cx) * s, y, cz + (z - cz) * s) for x, z in o]
    pts = f(table, -depth * .5) + f(1, -depth * .12) + f(1, depth * .08) + f(.4, depth * .5)
    b._tube_faces(pts, 4, n, col, M, glow=glow, facet=facet)


def vein(b, pts, r, col, M=None, glow=True): b.tube(pts, r, col, M, n=4, glow=glow)


BOLT = [(.08, .5), (-.2, .02), (-.02, .06), (-.1, -.5), (.2, .08), (.02, .04)]


def brooch(b, kind, s, g, M=None, frame=True):
    """Set stone on a metal backplate, lying in the XZ plane, facing -Y."""
    M = M or Matrix(); tr, c = g['trim'], g['main']
    if g['tier'] < 1: tr = shade('#b8a888', -.05)
    if kind in ('snow', 'bolt', 'leaf', 'coral', 'eye', 'void'):
        base = {'eye': 'marquise', 'void': 'round'}.get(kind, 'diamond' if kind == 'bolt' else 'hex')
        o = OUT[base]
        if kind == 'eye': o = [(z, x) for x, z in o]
        if frame: b.plate(scaled(o, s * 1.35), s * .22, tr, M, s * .08)
        m2 = M @ T(0, -s * .14, 0)
        if kind == 'snow':
            for a in (0, 60, 120): b.box(s * .14, s * .2, s * 1.1, g['second'], m2 @ R('Y', a), s * .02)
            b.diamond(s * .4, s * .5, s * .4, c, m2)
        elif kind == 'bolt':
            cutgem(b, o, s, s * .3, c, m2); b.plate(scaled(BOLT, s), s * .2, g['second'], m2 @ T(0, -s * .1, 0), s * .02, glow=True)
        elif kind == 'leaf':
            for a in (-45, 0, 45, 180): b.leaf(s * .6, s * .3, s * .2, c, m2 @ R('Y', a))
        elif kind == 'coral':
            for a, l in ((-40, .6), (0, .8), (40, .6), (180, .5)): b.crystal(s * .09, s * l, c, m2 @ R('Y', a))
        elif kind == 'eye':
            cutgem(b, o, s, s * .3, c, m2, glow=True); b.diamond(s * .16, s * .55, s * .3, '#120818', m2 @ T(0, -s * .1, 0), facet=.1)
        else:
            b.ring(s * .5, s * .09, c, m2, 16, 5, glow=True); b.ball(s * .36, '#0a0612', m2, 10, 6, sy=.5)
        return
    o = OUT.get(kind, OUT['diamond'])
    if kind == 'sun':
        if frame: b.plate(scaled(starline(10, .5, .6), s * 1.9), s * .2, tr, M, s * .05)
        o = OUT['round']
    elif kind == 'star':
        if frame: b.plate(scaled(starline(4, .6, .5), s * 1.5), s * .2, tr, M, s * .05)
        o = starline(8 if g['tier'] > 2 else 5, .62, .5)
    elif frame: b.plate(scaled(o, s * 1.32), s * .22, tr, M, s * .07)
    cutgem(b, o, s, s * .42, c, M @ T(0, -s * .14, 0))


def fan(b, kind, n, size, spread, g, M=None, r0=0, big=1.35, y=0):
    """Fan of n elements in the XZ plane around +Z; the middle one is biggest."""
    M = M or Matrix(); c, c2, tr = g['main'], g['second'], g['trim']
    for i, a in enumerate(arc(n, -spread / 2, spread / 2)):
        mid = 1 - abs(i - (n - 1) / 2) / max((n - 1) / 2, .5)
        l = size * (1 + (big - 1) * mid)
        m = M @ R('Y', a) @ T(0, y, r0)
        if kind == 'crystal': b.crystal(l * .17, l, mix(c, c2, .12 + .3 * (i % 2)), m, 5)
        elif kind == 'petal': b.leaf(l, l * .5, l * .14, mix(c, c2, .35 * (i % 2)), m, curve=.12)
        elif kind == 'feather':
            fc = {'seraph_prism': '#f4eef8', 'abyssal_tear': '#4a3a80'}.get(g['id'].split('_', 1)[1], mix(g['main'], g['cloth'], .35))
            b.leaf(l, l * .3, l * .1, shade(fc, .15 * (i % 2)), m, belly=.55)
        elif kind == 'leaf': b.leaf(l, l * .42, l * .1, ('#4a9a38', '#6cbc48')[i % 2], m, curve=.1)
        elif kind == 'spike': b.spike(l * .15, l, tr, m)
        elif kind == 'darkspike': b.spike(l * .17, l, g['cloth'], m); b.spike(l * .07, l * .8, c, m @ T(0, -l * .07, 0), glow=True)
        elif kind == 'scale': b.leaf(l, l * .5, l * .16, mix(g['trim'], g['cloth'], .5 * (i % 2)), m, curve=.15)
        elif kind == 'gold': b.leaf(l, l * .28, l * .16, tr, m, belly=.3)


def floats(b, n, rad, size, g, M=None, z=0, flat=.55, a0=20):
    for i in range(n):
        a = math.radians(a0 + 360 * i / n)
        b.float_gem(rad * math.cos(a), rad * flat * math.sin(a), z + size * .8 * math.sin(i * 2.4), size, mix(g['main'], g['second'], .25 * (i % 2)), M)


def gear(b, r, t, col, M=None, teeth=10):
    o = []
    for i in range(teeth):
        for da, rr in ((-.3, .8), (-.2, 1), (.2, 1), (.3, .8)):
            a = 2 * math.pi * (i + da) / teeth; o.append((r * rr * math.cos(a), r * rr * math.sin(a)))
    n = len(o); inn = [(r * .55 * math.cos(math.atan2(z, x)), r * .55 * math.sin(math.atan2(z, x))) for x, z in o]
    pts = [(x, -t / 2, z) for x, z in o] + [(x, t / 2, z) for x, z in o] + [(x, t / 2, z) for x, z in inn] + [(x, -t / 2, z) for x, z in inn]
    b._tube_faces(pts, 4, n, col, M, closed=True)
    for a in (0, 90): b.box(r * 1.15, t * .6, r * .16, col, (M or Matrix()) @ R('Y', a + 45), .01)


def dragonhead(b, s, col, horn, eye, M=None):
    """Side-view dragon head looking towards +X."""
    M = M or Matrix()
    b.hull([(-.3 * s, y * .24 * s, z * s) for y in (-1, 1) for z in (-.2, .24)] + [(.1 * s, y * .22 * s, z * s) for y in (-1, 1) for z in (-.16, .22)] + [(.62 * s, y * .12 * s, z * s) for y in (-1, 1) for z in (-.04, .08)], col, M, facet=.15)
    b.hull([(-.1 * s, y * .16 * s, z * s) for y in (-1, 1) for z in (-.3, -.2)] + [(.5 * s, y * .08 * s, z * s) for y in (-1, 1) for z in (-.24, -.18)], shade(col, -.2), M)
    for y in (-1, 1):
        b.horn([(-.15 * s, y * .16 * s, .2 * s), (-.45 * s, y * .24 * s, .42 * s), (-.85 * s, y * .22 * s, .45 * s)], .09 * s, horn, M)
        b.diamond(.16 * s, .12 * s, .1 * s, eye, M @ T(.1 * s, y * .22 * s, .08 * s), glow=True)
    for i in range(3): b.spike(.07 * s, .24 * s, horn, M @ T((-.05 - .14 * i) * s, 0, .2 * s) @ R('Y', -40))
