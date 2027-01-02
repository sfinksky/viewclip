"""80 armour sets, each split into 4 slots and into R15 limbs.

Part names are  <Slot>-<R15 limb>  e.g. Chest-LeftUpperArm, plus _Glow.
Limb boxes are the blocky R15 rig (5.3 studs tall incl. head), so every
mesh can be welded to one limb and moves with the normal animations.
Character right is -X in Blender (the figure faces the camera at -Y).
"""
from elements import *

# limb: centre (x for the Left side), size
LIMBS = dict(Head=((0, 0, 4.6), (1.2, 1.2, 1.2)), UpperTorso=((0, 0, 3.2), (2, 1, 1.6)), LowerTorso=((0, 0, 2.2), (2, 1, .4)),
             UpperArm=((1.5, 0, 3.369), (1, 1, 1.169)), LowerArm=((1.5, 0, 2.776), (1, 1, 1.052)), Hand=((1.5, 0, 2.15), (1, 1, .3)),
             UpperLeg=((.5, 0, 1.579), (1, 1, 1.217)), LowerLeg=((.5, 0, .799), (1, 1, 1.193)), Foot=((.5, 0, .15), (1, 1, .3)))
LEATHER, DARK = '#5a3a2a', '#3c2820'


def limb(name):
    """('LeftUpperArm') -> centre, size"""
    for side, s in (('Left', 1), ('Right', -1)):
        if name.startswith(side): c, z = LIMBS[name[len(side):]]; return (c[0] * s, c[1], c[2]), z
    return LIMBS[name]


def hat(b, g):
    k, c, tr = g['helmet'], g['cloth'], g['trim']; lea = mix(c, LEATHER, .35)
    band = lambda z, col=tr, r=.68, h=.14: b.loft([(z, r, r, .2), (z + h, r, r, .2)], col)
    studs = lambda z, r=.69: [b.box(.07, .05, .07, '#c8c0b0', T(x, -r, z), .01) for x in (-.36, 0, .36)]
    dome = lambda z0, h, col, r=.65: b.loft([(z0, r, r, .2), (z0 + h * .45, r * .96, r * .96, .24), (z0 + h * .8, r * .68, r * .68, .25), (z0 + h, r * .3, r * .3, .12)], col)
    if k in ('cap', 'dome'):
        dome(4.86, .62 if k == 'cap' else .74, lea); band(4.84); studs(4.91)
        b.box(.2, 1.3, .1, tr, T(0, 0, 5.34 if k == 'cap' else 5.42), .03); [b.box(.1, .5, .34, lea, T(s * .64, .1, 4.68), .03) for s in (1, -1)]
    elif k == 'brim': b.loft([(4.98, .98, .98, .4), (5.06, .96, .96, .4)], lea); dome(5.02, .46, lea, .62); band(5.05, tr, .645, .12)
    elif k == 'cone': b.loft([(4.88, .68, .68, .2), (5.1, .62, .62, .22), (5.6, .2, .2, .08), (5.78, .03, .03, .01)], c if g['name'] != 'Peridot' else lea); band(4.84, tr, .7, .16); studs(4.92, .71); b.box(.14, .05, .5, tr, T(0, -.47, 5.25) @ R('X', -38), .01)
    elif k == 'boxhat': b.loft([(4.88, .64, .64, .12), (5.5, .7, .7, .12)], c); band(4.9, shade(c, -.3)); studs(4.97); b.loft([(5.48, .72, .72, .12), (5.56, .72, .72, .12)], shade(c, .15))
    elif k == 'robin': b.hull([(x * .68, y, z) for x in (-1, 1) for y, z in ((-.85, 4.95), (.68, 4.9), (.68, 5.1), (-.6, 5.1))] + [(x * .1, y, z) for x in (-1, 1) for y, z in ((-.3, 5.45), (.4, 5.7))], c); band(4.86, shade(c, -.25), .69, .12); b.leaf(.8, .2, .05, '#f0e0d0', T(.66, .0, 5.0) @ R('X', -35))
    elif k == 'beret': b.loft([(4.94, .68, .68, .22), (5.12, .78, .78, .28), (5.32, .7, .7, .28), (5.46, .36, .36, .15)], mix(c, LEATHER, .2)); band(4.84, shade(c, -.35), .67, .14); studs(4.91); b.leaf(.5, .22, .05, tr, T(.6, -.5, 5.0) @ R('Y', -35))
    elif k == 'hood':
        b.loft([(3.98, .74, .7, .22, 0, .1), (4.5, .74, .68, .2, 0, .12), (4.52, .5, .3, .15, 0, .4)], c) if False else None
        b.hull([(x * .72, y, z) for x in (-1, 1) for y, z in ((.5, 3.95), (.78, 4.1), (.8, 4.9), (.5, 4.9))], c)
        for s in (1, -1): b.hull([(s * x, y, z) for x in (.61, .75) for y, z in ((-.62, 4.15), (.6, 3.98), (.7, 5.0), (-.72, 4.95))], shade(c, -.05)); b.tube([(s * .68, -.64, 4.12), (s * .69, -.75, 4.9), (s * .4, -.76, 5.28), (0, -.76, 5.5)], .065, tr, n=5)
        for s in (1, -1): b.hull([(s * x, y, z) for x, z in ((.75, 4.9), (.6, 4.92), (0, 5.5), (0, 5.32), (.45, 5.28)) for y in (-.74, .62)] + [(0, .85, 5.2), (s * .5, .82, 4.95)], c)
    else: helm(b, g)


def helm(b, g):
    k, t, c, tr = g['helmet'], g['tier'], g['cloth'], g['trim']; mt = plate(g); acc = tr
    dome = lambda: b.loft([(4.84, .68, .68, .2), (5.1, .67, .67, .22), (5.34, .5, .5, .22), (5.46, .22, .22, .1)], mt)
    cheeks = lambda d=.5, low=4.15: ([b.hull([(s * x, y, z) for x in (.62, .74) for y, z in ((-d - .12, 4.9), (-d, low + .1), (.1, low), (.68, low + .15), (.68, 4.9))], mt) for s in (1, -1)], b.box(1.4, .14, .78, mt, T(0, .68, 4.52), .05))
    dome()
    if t == 1:
        if k == 'kettle': b.loft([(4.84, .98, .98, .4), (4.94, .7, .7, .22)], shade(mt, -.08)); [b.box(.1, .5, .4, LEATHER, T(s * .64, 0, 4.62), .03) for s in (1, -1)]
        else: cheeks(.42, 4.3)
        b.loft([(4.82, .73, .73, .22), (4.95, .73, .73, .22)], shade(mt, .18))
        if k in ('ridge', 'visorup'): b.hull([(x, y, z) for x in (-.07, .07) for y, z in ((-.74, 4.84), (-.5, 5.42), (0, 5.6), (.6, 5.4), (.7, 4.9))], tr)
        if k == 'visorup': b.hull([(s * .72, -.3, 4.9) for s in (1, -1)] + [(s * .7, -.72, 4.86) for s in (1, -1)] + [(0, -.95, 4.82), (0, -.6, 5.2)], shade(mt, .1)); b.spike(.1, .4, mt, T(0, 0, 5.42))
        if g['shoulder'] and g['crest'] == 'gem': brooch(b, 'diamond', .28, g, T(0, -.77, 5.0))
        return
    sealed = t == 6
    cheeks(.62, 4.0 if t > 2 else 4.1)
    b.hull([(s * x, y, z) for s in (1, -1) for x, y, z in ((.2, -.82, 4.84), (.76, -.6, 4.88), (.76, -.5, 5.0), (.16, -.8, 5.16))], tr)          # brow
    [b.hull([(s * x, y, z) for x in (.6, .8) for y, z in ((-.76, 4.9), (-.62, 4.9), (-.56, 4.05), (-.66, 4.12))], tr) for s in (1, -1)]                       # cheek trim
    if t == 2:   # closed knight visor with a dark slit, like the Crystal Knight
        b.hull([(s * .64, -.5, z) for s in (1, -1) for z in (4.08, 4.62)] + [(0, -.86, 4.14), (0, -.84, 4.6)], mt); b.box(1.15, .2, .2, '#0c0e18', T(0, -.57, 4.73), .02); b.hull([(x, y, z) for x in (-.05, .05) for y, z in ((-.9, 4.12), (-.88, 4.9), (-.6, 4.9), (-.6, 4.12))], tr)
    if sealed:
        b.box(1.26, .22, .9, '#0a0812', T(0, -.6, 4.46), .03)
        [b.hull([(s * .66, -.5, z) for z in (4.04, 4.7)] + [(s * .28, -.84, 4.06), (s * .5, -.74, 4.72), (s * .62, -.78, 4.3), (s * .3, -.6, 4.06)], mt) for s in (1, -1)]
        if g['name'] == 'Nullheart': [b.box(.2, .06, .05, g['main'], T(s * .2, -.73, 4.66) @ R('Y', s * 14), .01, glow=True) for s in (1, -1)]
    brooch(b, 'round' if g['crest'] in ('moon', 'halo') else 'diamond', (.3, .3, .34, .38, .42, .44, .46)[t], g, T(0, -.84, 5.04))
    crest(b, g, t)


def crest(b, g, t):
    k, c, c2, tr = g['crest'], g['main'], g['second'], g['trim']; top = T(0, -.3, 5.28); sz = (.3, .3, .42, .46, .6, .66, .8)[t]
    both = lambda f: mirrored(b, lambda s: f())
    if k == 'gem': b.crystal(.13, sz * 1.1, c, top, 5)
    elif k == 'crystal': fan(b, 'crystal', 5, sz, 100, g, top @ R('X', -6), .1, 1.9)
    elif k == 'crown': [b.spike(.15, sz * (1.5 if a == 0 else .95), tr, T(.66 * math.sin(math.radians(a)), -.66 * math.cos(math.radians(a)), 5.02) @ R('Z', a) @ R('X', 12)) for a in (-100, -66, -33, 0, 33, 66, 100)]; [b.crystal(.08, sz * .7, c, T(.68 * math.sin(math.radians(a)), -.68 * math.cos(math.radians(a)), 5.06) @ R('Z', a) @ R('X', 10), 5) for a in (-50, 50)]
    elif k == 'feather': both(lambda: [b.leaf(sz * (1.35 - .15 * i), .24, .1, mix(c, g['cloth'], .25 * i), T(.62, -.1 + .12 * i, 4.9) @ R('Y', 18 + 16 * i)) for i in range(4)]); fan(b, 'feather', 3, sz, 50, g, top, 0)
    elif k == 'petal': fan(b, 'petal', 5, sz * 1.15, 120, g, top @ T(0, .1, 0), 0, 1.35); fan(b, 'petal', 3, sz * .8, 60, g, top @ T(0, -.25, -.1), 0, 1.3); (both(lambda: [b.leaf(sz * .9, .26, .08, '#4c9a3c', T(.5, -.1, 5.2) @ R('Y', a)) for a in (25, 60)]) if t > 4 else None)
    elif k == 'moon': b.crescent(.36, .2, tr, T(0, -.55, 5.62), 180, 360, .1)
    elif k == 'horn':
        dk = {'Runeflame': '#5a4840', 'Dragonfire': '#b83a28', 'Nullheart': '#3c3050', 'Abyssal Tear': '#7a6a98', 'Wyrmstone': '#c8b080'}.get(g['name'], tr)
        both(lambda: b.horn([(.52, -.1, 5.15), (1.0, -.16, 5.3), (1.02, -.3, 5.75 + sz * .5)], .17 + .02 * t, dk))
        if t >= 5: both(lambda: b.horn([(.3, -.3, 5.3), (.5, -.35, 5.55), (.42, -.4, 5.95)], .1, dk)); b.crystal(.14, sz * 1.1, c, top, 5)
        if t == 4: fan(b, 'scale', 3, .5, 60, g, top, 0)
        if g['name'] == 'Nullheart': both(lambda: b.horn([(.72, -.27, 5.3), (1.0, -.33, 5.45), (1.0, -.46, 5.85)], .05, c, glow=True))
    elif k == 'wing': both(lambda: [b.leaf(sz * (1.5 - .2 * i), .22, .09, ('#f4f0f8', mix(c, '#ffffff', .6))[i % 2], T(.66, .0, 4.95 - .1 * i) @ R('X', 14) @ R('Y', 14 + 20 * i)) for i in range(4)]); b.crystal(.1, sz * .8, c, top, 5) if t > 2 else b.spike(.1, .4, tr, top)
    elif k == 'halo': b.ring(.78, .05, tr, T(0, .25, 5.25), 26, 5); [b.spike(.08, .36, tr, T(0, .25, 5.25) @ R('Y', a) @ T(0, 0, .78)) for a in (-60, -30, 0, 30, 60)]; b.spike(.12, .5, tr, top)
    elif k == 'gear': gear(b, .78, .12, tr, T(0, .2, 5.3), 12); b.crystal(.13, .6, c, top, 5); both(lambda: gear(b, .28, .1, shade(tr, -.15), T(.68, -.1, 5.05)))
    elif k == 'antler': both(lambda: (b.horn([(.4, -.1, 5.2), (.8, -.1, 5.5), (1.15, -.15, 6.05)], .11, tr), b.horn([(.72, -.1, 5.45), (.65, -.15, 5.8), (.78, -.15, 6.15)], .08, tr), b.horn([(.85, -.1, 5.55), (1.2, -.1, 5.6), (1.4, -.1, 5.8)], .07, tr), [b.leaf(.3, .18, .05, '#58b040', T(x, -.13, z) @ R('Y', a)) for x, z, a in ((1.1, 5.95, 30), (1.32, 5.75, 70), (.72, 6.0, -10), (.9, 5.6, 110))])); b.crystal(.14, .5, c, top, 5)
    elif k == 'star': fan(b, 'spike', 5, sz, 110, g, top, .05, 1.8); b.plate(scaled(starline(4, .5, .25), .7), .1, tr, T(0, -.1, 6.5 if t > 4 else 6.1), .02)
    elif k == 'sun': [b.spike(.11, sz * (1.15 if i % 2 == 0 else .75), tr, T(0, -.2, 5.05) @ R('Y', a) @ T(0, 0, .55)) for i, a in enumerate(range(-96, 97, 24))]


def plate(g):
    t = g['tier']
    return {'Seraph Prism': '#ece4ea', 'Eternal Zenith': '#eeecf8', 'Aureon Prime': '#f4ecd8', 'Nullheart': '#2c2438', 'Abyssal Tear': '#2c2644', 'Infernal Crown': '#341c20', 'Genesis Bloom': '#2c5430', 'Astral Sovereign': '#2c2670', 'Diamond': '#9a9cb0', 'Runeflame': '#4c3c38', 'Wyrmstone': '#3c5440', 'Nightbloom': '#4c3468', 'Aether Pearl': '#e0e0ec', 'Solarflare': '#e0d4bc', 'Morganite': '#dcaabc'}.get(g['name'], ('', '#8e8e9a', '#9698ac', g['cloth'], g['cloth'], g['cloth'], g['cloth'])[t])


def skirt(b, g, t):
    """Legs-LowerTorso: belt, tabard and side tassets."""
    c, tr = g['cloth'], g['trim']; lea = mix(c, LEATHER, .35)
    b.part('Legs-LowerTorso')
    def flap(w0, w1, h, col, trim, M, tip=.25, em=None):
        o = [(-w0, 0), (w0, 0), (w1, -h + tip), (0, -h), (-w1, -h + tip)]
        b.plate([(x * 1.0, z) for x, z in o], .09, trim, M, .02); b.plate([(x * .78, z * .9) for x, z in o], .07, col, M @ T(0, -.035, 0), .01)
        if em: em(M @ T(0, -.085, -h * .55))
    if t == 0:
        b.box(2.16, 1.16, .2, '#4a3024', T(0, 0, 2.36), .04); b.box(.36, .08, .3, '#b8b0a8', T(0, -.6, 2.36), .03); b.box(.2, .1, .15, '#4a3024', T(0, -.61, 2.36), .01)
        b.box(2.08, 1.08, .36, lea, T(0, 0, 2.14), .05)
        for y, r in ((-.56, 0), (.56, 180)):
            for s in (1, -1): b.plate([(.06 * s, 0), (1.02 * s, 0), (1.1 * s, -.72), (.3 * s, -.84)], .1, tr, T(0, y, 2.3) @ R('X', -7 if y < 0 else 7), .02); b.plate([(.14 * s, 0), (.96 * s, 0), (1.0 * s, -.6), (.36 * s, -.71)], .1, lea if y > 0 else c, T(0, y * 1.05, 2.3) @ R('X', -7 if y < 0 else 7), .02)
        mirrored(b, lambda s: b.plate([(-.5, 0), (.5, 0), (.52, -.7), (-.52, -.7)], .1, tr, T(1.07, 0, 2.3) @ R('Z', 90) @ R('X', -7), .02)); return
    mt = plate(g); beltc = '#5c4030' if t == 1 else tr
    b.box(2.18, 1.18, .24, beltc, T(0, 0, 2.38), .05); b.box(2.08, 1.08, .36, shade(c, -.2), T(0, 0, 2.14), .05)
    if t == 1: b.box(.36, .1, .3, '#c0b8b0', T(0, -.62, 2.38), .03); b.box(.2, .12, .15, beltc, T(0, -.63, 2.38), .01)
    else: brooch(b, 'diamond', (.3, .3, .32, .36, .42, .44, .5)[t], g, T(0, -.66, 2.4))
    ln = (0, .95, 1.0, 1.0, 1.12, 1.2, 1.3)[t]
    rune = None
    if t >= 3: rune = lambda m: (b.diamond(.13, .26, .06, g['second'] if t > 3 else g['main'], m, glow=True), b.box(.03, .03, .4, g['second'] if t > 3 else g['main'], m @ T(0, .0, -.0), .005, glow=True))
    elif t >= 1: rune = lambda m: b.plate(scaled(OUT['diamond'], .28), .04, tr, m, .01)
    for r in (0, 180): flap(.34, .36, ln, c, tr, R('Z', r) @ T(0, -.64, 2.3) @ R('X', -4), .26, rune if r == 0 else None)
    kind = {'petal': 'petal', 'feather': 'feather', 'scale': 'scale', 'leaf': 'leaf', 'root': 'leaf'}.get(g['shoulder'])
    def tasset(s):
        lay = 1 if t < 2 else 2 if t < 4 else 3
        for i in range(lay):
            col = (c if t == 1 else mt) if i == 0 else mix(mt, c, .5)
            h = ln * (.72 + .2 * i) ; M = T(.62 + .08 * i, -.56 + .06 * i, 2.32) @ R('Z', 18 + 26 * i) @ R('X', -12)
            if kind and t >= 2: b.leaf(h * 1.15, .6, .12, mix({'leaf': '#3c8a38'}.get(kind, g['main'] if kind == 'petal' else tr if kind == 'scale' else plate(g)), c, .25 * i), M @ R('X', 180), curve=-.02, facet=.15)
            else: flap(.34, .3, h, col, tr if t > 1 else shade(mt, -.05), M, .2)
        # side + back
        if kind and t >= 2: [b.leaf(ln * 1.15, .6, .12, mix(c, plate(g), .3 * (i % 2)), T(1.08, .05 + .3 * i, 2.32) @ R('Z', 90 + 14 * i) @ R('X', 170), facet=.15) for i in range(2)]
        else: flap(.46, .42, ln * .85, c if t == 1 else mt, tr if t > 1 else c, T(1.1, .1, 2.32) @ R('Z', 90) @ R('X', -10), .14)
        flap(.34, .3, ln * .8, c, tr if t > 1 else c, T(.66, .6, 2.32) @ R('Z', 168) @ R('X', -6), .14)
    mirrored(b, tasset)


def shoulder(b, g, t):
    """Motif on top of the pauldron; local origin = shoulder, +X outwards."""
    k, c, c2, tr = g['shoulder'], g['main'], g['second'], g['trim']; s = (.3, .3, .5, .56, .7, .78, .92)[t]
    O = T(1.72, -.05, 3.98)
    if k == 'crystal': [b.crystal(.14 * s / .5, s * l, mix(c, c2, .3 * (i % 2)), O @ T(x, y, 0) @ R('Y', a), 5) for i, (x, y, l, a) in enumerate(((.1, -.15, 1.35, 38), (.25, .15, 1.0, 62), (-.1, .1, 1.05, 14), (.22, -.3, .8, 78)))]
    elif k in ('feather', 'petal', 'leaf'):
        cols = {'feather': (plate(g), mix(plate(g), c, .35)), 'petal': (c, mix(c, c2, .4)), 'leaf': ('#3c8a38', '#5cae48')}[k]
        if g['name'] == 'Phoenix Heart': cols = ('#c8501c', '#e8803c')
        for j in range(2):
            for i in range(4): b.leaf(s * (1.5 - .15 * i - .3 * j), s * .42, .13, cols[(i + j) % 2], O @ T(.0, -.2 + .32 * j, .0) @ R('Y', 30 + 22 * i), curve=.05, facet=.18)
        if k == 'leaf': brooch(b, 'flower', .5, g, O @ T(.1, -.5, .05)); b.leaf(.5, .22, .08, c, O @ T(.1, -.2, .1) @ R('Y', 15))
    elif k == 'scale': [b.leaf(s * (1.25 - .2 * r), .34, .12, mix('#c83c28' if t == 4 else '#5c7a50', '#4a2420' if t == 4 else '#2c3c30', .5 * (i % 2)), O @ T(.05 - .1 * r, -.36 + .24 * i, .05 - .1 * r) @ R('Y', 45 + 26 * r)) for r in range(3) for i in range(4)]; b.horn([(1.9, 0, 4.0), (2.4, 0, 4.1), (2.6, 0, 4.6)], .15, c if t == 4 else tr)
    elif k == 'wing': [b.leaf(s * (1.5 - .2 * i), .28, .1, ('#f4f0f8', '#dcdcec')[i % 2], O @ R('Y', 30 + 24 * i)) for i in range(4)]
    elif k == 'wave': b.crescent(.5, .3, mix(c, tr, .4), O @ T(.12, -.1, .1), -60, 170, .14); b.crescent(.36, .2, '#e0f4fa', O @ T(.14, -.2, .08), -60, 170, .1)
    elif k == 'spike': [b.spike(.16, s * l, tr if t < 6 else '#3c3050', O @ T(x, 0, 0) @ R('Y', a)) for x, l, a in ((-.05, 1.0, 12), (.12, 1.35, 40), (.25, 1.05, 68))]; ([b.spike(.07, s * l * .9, c, O @ T(x, -.1, 0) @ R('Y', a), glow=True) for x, l, a in ((.12, 1.25, 40), (.25, .95, 68))] if t == 6 else None)
    elif k == 'horn': b.horn([(1.6, 0, 3.95), (2.35, 0, 3.95), (2.65, 0, 4.55)], .24, g['cloth']); b.horn([(2.05, -.1, 3.96), (2.38, -.12, 4.05), (2.66, -.03, 4.57)], .09, c, glow=True); b.horn([(1.6, -.1, 3.85), (2.2, -.1, 3.7), (2.5, -.1, 4.0)], .16, g['cloth'])
    elif k == 'gear': gear(b, .5, .16, tr, O @ T(.2, -.1, .12), 12); b.bicrystal(.13, .5, c, O @ T(.2, -.2, .12))
    elif k == 'root': b.horn([(1.3, -.3, 3.95), (2.0, -.35, 4.15), (2.3, -.1, 3.9), (2.5, 0, 4.5)], .15, tr); b.horn([(1.3, .2, 4.0), (1.9, .2, 4.2), (2.2, .1, 4.7)], .12, tr); [b.leaf(l, .32, .08, ('#4ca038', '#7cc850')[i % 2], O @ T(.1, -.2 + .15 * i, .05) @ R('Y', a)) for i, (l, a) in enumerate(((.9, 20), (.95, 48), (.8, 75), (.6, 100)))]
    elif k == 'plate' and t >= 3: b.spike(.2, s * .9, tr, O @ R('Y', 50))


def cape(b, g):
    c, tr = g['cloth'], g['trim']; col = {'Nullheart': '#3c2058', 'Eternal Zenith': '#d4d8fc', 'Aureon Prime': '#fbf2dc'}[g['name']]
    b.part('Chest-UpperTorso')
    for i, (x, w, l) in enumerate(((-.95, .62, 2.75), (-.35, .62, 2.5), (.35, .62, 2.5), (.95, .62, 2.75))):
        M = T(x, .66, 3.85) @ R('X', 10) @ R('Y', -x * 11)
        o = [(-w * .5, 0), (w * .5, 0), (w * .85, -l * .75), (w * .25, -l), (0, -l * .86), (-w * .45, -l * .98), (-w * .8, -l * .72)]
        b.plate(o, .05, tr if g['name'] != 'Nullheart' else g['main'], M, .01, glow=g['name'] == 'Nullheart'); b.plate([(x_ * .88, z * .965) for x_, z in o], .09, col, M, .01)


def build_armor(b, g):
    t, c, c2, tr = g['tier'], g['main'], g['second'], g['trim']; cl = g['cloth']; lea = mix(cl, LEATHER, .35)
    b.part('Helmet-Head'); hat(b, g)
    if t == 6:
        if g['name'] != 'Nullheart': b.ring(1.0, .04, tr if g['name'][0] == 'A' else '#d8e4ff', T(0, .1, 6.2) @ R('X', 78) if g['name'][0] == 'E' else T(0, .35, 5.5), 30, 5, glow=g['name'][0] == 'E')
        [b.float_gem(s * 1.35, .1, z, .5, mix(c, c2, .3), None) for s in (1, -1) for z in (5.3, 6.1)]
    elif t == 5:
        [b.float_gem(s * (1.15 + .15 * i), 0, 5.0 + .55 * i, .34, c) for s in (1, -1) for i in range(2)]
        if g['name'] in ('Seraph Prism', 'Genesis Bloom'): b.ring(.85, .045, tr, T(0, .2, 5.6), 24, 5)
        if g['name'] == 'Astral Sovereign': b.ring(1.05, .04, tr, T(0, 0, 5.65) @ R('Y', 12) @ R('X', 76), 28, 4); b.ring(.9, .03, c2, T(0, 0, 5.75) @ R('Y', -10) @ R('X', 76), 28, 4)
    skirt(b, g, t)
    # ---------------- chest -------------------------------------------
    b.part('Chest-UpperTorso')
    if t == 0:
        b.box(2.1, 1.1, 1.5, lea, T(0, 0, 3.16), .06)
        pat = g['index'] % 4
        if g['name'] in ('Fluorite', 'Tourmaline', 'Aventurine'): b.box(1.0, .06, 1.3, tr, T(.5, -.55, 3.1), .01); b.box(.96, .06, 1.3, cl, T(-.5, -.55, 3.1), .01)
        elif g['name'] in ('Moonstone', 'Aquamarine'): b.box(1.5, .06, 1.3, '#d8ccb0' if g['name'] == 'Moonstone' else cl, T(0, -.55, 3.1), .01); [b.box(.16, .08, 1.3, tr, T(s * .55, -.56, 3.1), .01) for s in (1, -1)]
        elif pat == 0: [b.box(.03, .04, 1.3, shade(lea, -.3), T(x, -.555, 3.1) @ R('Y', a), .005) for x in (-.5, 0, .5) for a in (32, -32)]
        elif pat == 1: b.box(.16, .06, 1.2, cl, T(0, -.55, 3.1), .01); [b.box(.3, .05, .04, '#d8b888', T(0, -.58, 2.75 + .2 * i) @ R('Y', 28 * (-1) ** i), .005) for i in range(5)]
        elif pat == 2: b.box(.5, .07, 1.8, tr, T(0, -.54, 3.1) @ R('Y', 38), .01) if g['name'] in ('Mist Quartz',) else [b.box(1.0, .05, .06, tr, T(0, -.56, 2.75 + .22 * i) @ R('Y', -24), .005) for i in range(4)]
        else: b.leaf(.9, .2, .05, tr, T(-.1, -.56, 2.6) @ R('Y', 15)); [b.leaf(.3, .14, .04, tr, T(-.06 + .05 * i, -.57, 2.75 + .2 * i) @ R('Y', 50 * (-1) ** i)) for i in range(4)]
        # mantle with coloured hem
        b.loft([(3.56, 1.24, .74, .12), (3.64, 1.24, .74, .12), (4.02, .78, .56, .16)], tr); b.loft([(3.66, 1.19, .71, .12), (4.06, .74, .54, .16)], cl)
        b.hull([(-.7, -.72, 3.62), (.7, -.72, 3.62), (0, -.74, 3.24), (-.7, -.6, 3.7), (.7, -.6, 3.7), (0, -.6, 3.3)], tr); b.hull([(-.58, -.76, 3.64), (.58, -.76, 3.64), (0, -.78, 3.34), (-.58, -.6, 3.7), (.58, -.6, 3.7), (0, -.6, 3.4)], cl)
        b.loft([(3.98, .7, .6, .2), (4.14, .66, .58, .2)], shade(cl, -.12))
        if g['name'] == 'Mist Quartz': mirrored(b, lambda s: b.hull([(x, y, z) for x, y, z in ((.3, -.66, 3.95), (.78, -.3, 4.0), (.9, -.5, 4.4), (.84, .3, 4.45), (.74, .4, 4.0), (.38, -.6, 3.95))], cl))
        brooch(b, g['brooch'], .34, {**g, 'tier': 0}, T(0, -.84, 3.66))
    else:
        mt = plate(g); up = 1 + .02 * t
        b.box(2.08, 1.06, 1.5, mix(cl, DARK, .5) if t == 1 else shade(mt, -.25), T(0, 0, 3.16), .05)
        b.hull([(s * x, y, z) for s in (1, -1) for x, y, z in ((1.0, -.52, 3.92), (1.06, -.56, 3.3), (.7, -.6, 2.62), (.0, -.8 * up, 3.42), (.0, -.66, 2.6), (.5, -.66, 3.9))], mt)        # breastplate
        b.hull([(s * x, y, z) for s in (1, -1) for x, y, z in ((1.0, .52, 3.92), (1.02, .6, 3.3), (.7, .58, 2.65), (.5, .68, 3.8))], shade(mt, -.08))
        if t == 1:
            b.hull([(s * .03, y, z) for s in (1, -1) for y, z in ((-.84, 3.42), (-.69, 2.62), (-.6, 3.0))], shade(mt, .25))
            b.loft([(3.62, 1.02, .78, .25), (3.86, .96, .74, .3), (4.1, .7, .62, .25)], cl); b.hull([(-.7, -.76, 3.72), (.7, -.76, 3.72), (0, -.92, 3.36), (0, -.6, 3.5), (-.6, -.6, 3.85), (.6, -.6, 3.85)], shade(cl, .08))
            if g['index'] % 3 == 0: b.box(.2, .06, 1.3, LEATHER, T(-.3, -.72, 3.2) @ R('Y', 35), .01)
            brooch(b, g['brooch'], .4, {**g, 'tier': 1}, T(0, -.94, 3.64))
        else:
            # layered trims: collar V, mid band, abdomen chevrons
            mirrored(b, lambda s: (b.tube([(.95, -.6, 3.9), (.55, -.72, 3.78), (0, -.9 * up, 3.1)], .065, tr, n=5), b.tube([(1.04, -.58, 3.15), (.6, -.72, 2.98), (0, -.86, 2.78)], .055, tr, n=5)))
            b.loft([(3.9, .82, .68, .22), (4.14, .74, .66, .22)], tr); b.loft([(3.92, .7, .7, .2), (4.2, .64, .6, .2)], mt)
            if t >= 4: mirrored(b, lambda s: b.leaf(.75, .26, .12, tr, T(.25, -.82, 3.5) @ R('Y', 62)))
            kind = g['brooch']
            brooch(b, kind, (0, 0, .62, .7, .8, .86, .95)[t], g, T(0, -.95 * up, 3.42))
            if t >= 3: mirrored(b, lambda s: b.tube([(.35, -.78, 3.0), (.5, -.76, 3.2), (.75, -.7, 3.25), (.9, -.64, 3.5)], .022, c2 if g['name'] != 'Diamond' else c, n=4, glow=True))
    if t == 6: cape(b, g)
    fine_chest(b, g, t, lea)
    # ---------------- arms ---------------------------------------------
    def arm(side):
        b.part(f'Chest-{side}UpperArm'); mt = plate(g) if t else lea
        b.box(1.1, 1.1, 1.16, (mix(cl, LEATHER, .5) if t < 2 else shade(mt, -.35)), T(1.5, 0, 3.46), .05)
        if t == 0:
            b.box(1.2, 1.22, .5, tr, T(1.54, 0, 3.66) @ R('Y', 7), .06); b.box(1.18, 1.2, .46, mix(cl, lea, .5 if g['index'] % 2 else .1), T(1.56, 0, 3.74) @ R('Y', 7), .08, top=(.88, .9)); [b.box(.08, .05, .08, '#c8c0b0', T(1.54 + x, -.63, 3.66), .01) for x in (-.35, .4)]
        else:
            n = 2 if t < 3 else 3
            for i in range(n):
                w = .68 - .05 * i; z = 3.5 + .2 * (n - 1 - i) if False else 3.84 - .2 * i
                M = T(1.56 + .05 * i, 0, z) @ R('Y', 14 + 5 * i)
                b.loft([(-.16, w + .05 * i, .68, .14), (0, w + .02, .66, .16), (.22, w * .62, .48, .18)], shade(mt, .1 - .1 * i), M)
                if t >= 2 or g['name'] in ('Coralflare', 'Labradorite', 'Glowroot', 'Prismleaf'): b.loft([(-.21, w + .06 * i + .025, .7, .14), (-.13, w + .06 * i + .025, .7, .14)], tr, M)
            if t == 1 and g['name'] == 'Spinel': b.ball(.11, c, T(1.6, -.7, 3.8), 8, 5); b.plate([(-.12, 0), (.12, 0), (.2, -.8), (0, -.7), (-.16, -.85)], .05, cl, T(1.6, -.72, 3.75), .01)
            if t >= 2: shoulder(b, g, t)
            if t >= 3: brooch(b, 'diamond', .3 + .03 * (t - 3), g, T(1.66, -.74, 3.78) @ R('Z', 8))
        b.part(f'Chest-{side}LowerArm')
        if t == 0:
            b.box(1.12, 1.12, .52, lea if g['index'] >= 10 else LEATHER, T(1.5, 0, 2.66), .05); [b.box(1.15, 1.15, .1, mix(tr, LEATHER, .35), T(1.5, 0, z), .03) for z in (2.42, 2.9)]; [b.box(.07, .04, .07, '#c8c0b0', T(1.5 + x, -.57, 2.66), .01) for x in (-.3, .3)]
        else:
            b.loft([(2.34, .54, .54, .12), (2.6, .58, .58, .14), (2.98, .66, .64, .16)], mt, T(1.5, 0, 0)); b.loft([(2.94, .69, .67, .16), (3.04, .69, .67, .16)], tr if t > 1 else shade(mt, .2), T(1.5, 0, 0)); b.loft([(2.3, .57, .57, .12), (2.4, .57, .57, .12)], tr if t > 1 else shade(mt, -.2), T(1.5, 0, 0))
            if t >= 2: brooch(b, 'diamond', (.0, 0, .3, .36, .42, .46, .5)[t], g, T(1.5 + .1, -.66, 2.7) if t < 4 else T(2.14, -.1, 2.7) @ R('Z', 70))
            [b.box(.03, .9, .05, c if t > 2 else shade(mt, .3), T(2.12, 0, z), .005, glow=t > 2) for z in (2.56, 2.7, 2.84)]
            if t >= 4: b.spike(.16, .55 + .1 * (t - 4), tr, T(2.05, .2, 2.95) @ R('Y', 24)); b.spike(.12, .4, tr, T(2.0, -.25, 2.95) @ R('Y', 20))
            if t == 5: b.float_gem(2.1, -.35, 2.2, .3, c)
    mirrored(b, arm)
    # ---------------- legs + boots --------------------------------------
    def leg(side):
        mt = plate(g) if t else lea; pants = mix(cl, DARK, .7) if t < 2 else shade(mt, -.45)
        b.part(f'Legs-{side}UpperLeg'); b.box(1.04, 1.06, 1.1, pants, T(.5, 0, 1.6), .04)
        if t >= 2: b.hull([(.5 + x, y, z) for x, y, z in ((-.4, -.5, 2.0), (.5, -.5, 2.0), (-.42, -.54, 1.35), (.5, -.54, 1.35), (.05, -.68, 1.7))], mt)
        b.part(f'Legs-{side}LowerLeg')
        b.box(1.05, 1.07, .5, pants, T(.5, 0, 1.1), .04)
        if t == 0: b.box(1.09, 1.11, .16, mix(tr, LEATHER, .4), T(.5, 0, 1.06), .03); b.box(.2, .06, .18, '#b8b0a8', T(.62, -.57, 1.06), .02)
        else:
            b.hull([(.5 + x, y, z) for x, y, z in ((-.34, -.52, 1.34), (.34, -.52, 1.34), (-.4, -.52, 1.1), (.4, -.52, 1.1), (0, -.55, .82), (0, -.78, 1.14), (0, -.58, 1.46))], shade(mt, .12))
            if t >= 2: brooch(b, 'diamond', (0, 0, .28, .34, .38, .42, .46)[t], g, T(.5, -.76, 1.16))
            if t >= 4: [b.spike(.1, .4, tr, T(.5 + s * .3, -.6, 1.2) @ R('Y', s * 24)) for s in (1, -1)]
        b.part(f'Boots-{side}LowerLeg')
        if t < 2:
            b.box(1.12, 1.14, .6, LEATHER if t else mix(cl, LEATHER, .8), T(.5, 0, .56), .05); b.loft([(.78, .6, .61, .08), (.94, .62, .63, .08)], mix(tr, LEATHER, .5) if t == 0 else '#7a5238', T(.5, 0, 0)); b.box(1.15, 1.17, .1, DARK, T(.5, 0, .5), .03)
        else:
            b.loft([(.2, .55, .56, .12), (.5, .57, .58, .12), (.92, .64, .64, .14)], mt, T(.5, 0, 0)); b.loft([(.86, .67, .67, .14), (.96, .67, .67, .14)], tr, T(.5, 0, 0))
            b.hull([(.5 + x, y, z) for x, y, z in ((-.1, -.6, .9), (.1, -.6, .9), (0, -.76, .7), (-.28, -.56, .3), (.28, -.56, .3), (0, -.7, .26))], shade(mt, .15))
            if t >= 4: b.spike(.14, .45, tr, T(1.12, .1, .85) @ R('Y', 18))
        b.part(f'Boots-{side}Foot'); col = (LEATHER if t else mix(cl, LEATHER, .8)) if t < 2 else mt
        b.hull([(.5 + x, y, z) for s in (1, -1) for x, y, z in ((s * .56, .58, 0), (s * .56, .58, .34), (s * .56, -.3, .36), (s * .58, -.78, 0), (s * .5, -.8, .2), (s * .3, -.92, 0))] + ([(.5, -1.02, .04), (.5, -.9, .24)] if t > 1 else []), col)
        if t < 2: b.hull([(.5 + s * .6, y, z) for s in (1, -1) for y in (.62, -.84) for z in (0, .07)], DARK)
        else: b.hull([(.5 + s * x, y, z) for s in (1, -1) for x, y, z in ((.6, -.5, 0), (.6, -.55, .14), (.34, -.98, 0), (.3, -.95, .16))] + [(.5, -1.1, .02), (.5, -1.02, .2)], tr)
        b.part(f'Boots-{side}LowerLeg')             # straps, buckles and studs
        for z in (.34, .66):
            b.box(1.2, 1.22, .08, mix(LEATHER, DARK, .3) if t < 3 else tr, T(.5, 0, z), .01); b.box(.2, .06, .16, '#e8c060' if t else '#b8b0a8', T(.66, -.64, z), .02)
        b.part(f'Legs-{side}UpperLeg')
        for z in (1.42, 1.9): b.box(1.1, 1.12, .07, mix(tr, DARK, .25), T(.5, 0, z), .01)
        if t: [b.box(.09, .05, .09, shade(tr, .3), T(.5 + x, -.62, 1.9), .01) for x in (-.3, .3)]
    mirrored(b, leg)


def fine_chest(b, g, t, lea):
    """Small work that makes a set look forged: belt, buckle, rivets, back plates, neck studs, glowing lines."""
    mt = plate(g) if t else lea; c, c2, tr = g['main'], g['second'], g['trim']; metal = '#c8c0b0' if t == 0 else shade(tr, .3)
    b.part('Chest-UpperTorso')
    b.box(2.2, 1.2, .22, mix(LEATHER, DARK, .25), T(0, 0, 2.5), .02); b.box(.56, .1, .36, metal, T(0, -.63, 2.5), .03); b.diamond(.26, .3, .16, c, T(0, -.72, 2.5))
    for s in (1, -1):
        for x, z in ((.9, 3.78), (.98, 3.3), (.86, 2.82)): b.box(.1, .08, .1, metal, T(s * x, -.64, z) @ R('Y', 45), .01)
        b.box(.34, .3, .36, LEATHER, T(s * .78, -.62, 2.42), .04); b.box(.36, .32, .12, shade(LEATHER, -.25), T(s * .78, -.62, 2.56), .02); b.box(.08, .04, .1, metal, T(s * .78, -.79, 2.5), .01)
        b.box(.16, 1.16, .1, shade(mt, .2), T(s * .62, 0, 4.03), .01)
        if t >= 3: b.box(.05, .04, .5, c, T(s * .46, -.84, 3.12) @ R('Y', s * 24), .005, glow=True)
    for i, w in enumerate((1.3, 1.05, .8)):        # back: overlapping plates and a stone
        b.box(w, .14, .36, shade(mt, .12 - .1 * i), T(0, .7 - .03 * i, 3.72 - .34 * i), .05); b.box(w * 1.04, .1, .06, tr, T(0, .76 - .03 * i, 3.55 - .34 * i), .01)
    b.diamond(.36, .5, .24, c, T(0, .84, 3.5))
    b.part('Helmet-Head')
    for s in (1, -1): b.box(.08, .24, .24, metal, T(s * .68, 0, 4.66) @ R('X', 45), .02); b.diamond(.1, .16, .12, c, T(s * .74, 0, 4.66))


def mannequin(b, skin='#c8a888'):
    b.part('Body')
    b.loft([(4.0, .5, .5, .14), (4.1, .6, .6, .18), (5.1, .6, .6, .18), (5.2, .5, .5, .14)], skin)
    [b.box(.11, .05, .26, '#181418', T(s * .22, -.6, 4.66), .02) for s in (1, -1)]
    b.box(2, 1, 2, '#4a4650', T(0, 0, 3), .05)
    for s in (1, -1): b.box(1, 1, 2, skin, T(s * 1.5, 0, 3), .06); b.box(1, 1, 2, '#3c3844', T(s * .5, 0, 1), .05)


def build_preview(b, g): mannequin(b); build_armor(b, g)
