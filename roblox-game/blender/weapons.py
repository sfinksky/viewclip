"""80 swords and 80 staffs. Grip centre is the origin, tip points +Z."""
from elements import *

BL = dict(
    straight=[(0, 1, 1), (.84, .95, .95), (1, 0, 0)], wide=[(0, .9, .9), (.86, 1.3, 1.3), (1, 0, 0)], leaf=[(0, .8, .8), (.3, .7, .7), (.74, 1.1, 1.1), (1, 0, 0)],
    wideleaf=[(0, .75, .75), (.45, .95, .95), (.76, 1.3, 1.3), (1, 0, 0)], cleaver=[(0, .9, .9), (.74, 1.1, 1.05), (1, -1.0, 1.3)],
    notch=[(0, 1, 1), (.2, 1, 1), (.25, .55, 1), (.33, .55, 1), (.38, 1, 1), (.56, 1, 1), (.61, .55, 1), (.68, .55, 1), (.73, .95, 1), (.86, .9, .9), (1, 0, 0)],
    hilted=[(0, .8, .8), (.1, 1.3, 1.3), (.2, .75, .75), (.86, .75, .75), (1, 0, 0)], spear=[(0, .9, .9), (.62, .85, .85), (.78, 1.4, 1.4), (1, 0, 0)],
    flare=[(0, .8, .8), (.08, 1.45, 1.45), (.2, .9, .9), (.8, 1.1, 1.1), (1, 0, 0)], step=[(0, .9, .9), (.3, .95, .95), (.36, 1.4, 1.4), (.44, .9, .9), (.84, .9, .9), (1, 0, 0)],
    barbed=[(0, .8, .8), (.14, .9, .9), (.24, 1.55, 1.55), (.26, .8, .8), (.46, .85, .85), (.56, 1.5, 1.5), (.58, .75, .75), (.78, .95, .95), (1, 0, 0)],
    saber=[(0, .9, .8), (.3, .9, .7), (.45, 1.1, .6), (.68, .95, 1.1), (.86, .1, 1.6), (1, -1.9, 1.9)], cutlass=[(0, .8, .8), (.3, .75, .9), (.6, 1.0, 1.1), (.8, .8, 1.5), (1, -1.2, 1.2)],
    sickle=[(0, .7, .7), (.16, 1.3, .6), (.3, 1.7, .2), (.38, 1.4, .2), (.58, 1.3, .9), (.78, .4, 1.5), (.9, -.7, 1.5), (1, -1.3, 1.3)],
    taperwide=[(0, .8, .8), (.1, 1.25, 1.25), (.2, .95, .95), (.55, .8, .8), (.82, 1.1, 1.1), (1, 0, 0)],
    reaver=[(0, .7, .8), (.18, 1.5, .8), (.22, .9, .8), (.5, .9, .7), (.66, 1.7, .6), (.7, 1.1, .6), (.84, .2, 1.1), (1, -.9, .9)])


def guard(b, k, g, w, metal):
    """Everything between grip and blade, centred on z=0."""
    c, c2, tr, t = g['main'], g['second'], g['trim'], g['tier']
    mt = metal if t < 2 else tr
    side = lambda f: mirrored(b, lambda s: f())
    bar = lambda up, l=1, ta=.5: b.hull([(0, y * .17, z) for y in (-1, 1) for z in (-.15, .15)] + [(w * l, y * .17 * ta, z * ta + up) for y in (-1, 1) for z in (-.16, .16)], mt)
    if k == 'bar': side(lambda: (bar(0, .8, .8), b.box(.2, .36, .4, mt, T(w * .85, 0, 0) @ R('Y', -12), .05)))
    elif k == 'blocks': side(lambda: (bar(0, .8, .9), b.box(.28, .44, .5, mt, T(w * .85, 0, 0), .06)))
    elif k == 'wing': side(lambda: bar(-.14, 1, .55))
    elif k == 'up': side(lambda: (bar(.06, .7, .8), b.spike(.16, .5, mt, T(w * .66, 0, .02) @ R('Y', 48))))
    elif k == 'hook': side(lambda: (bar(.04, .7, .7), b.horn([(w * .55, 0, 0), (w * 1.1, 0, .02), (w * 1.05, 0, -.45)], .18, mt), b.spike(.1, .3, mt, T(w * .7, 0, .08) @ R('Y', 30))))
    elif k == 'leaf': side(lambda: [b.leaf(w * l, .34, .2, mix(mt, c, .55 if t < 2 else .1), T(.08, 0, 0) @ R('Y', a)) for a, l in ((62, 1.05), (100, .9), (35, .7))])
    elif k == 'petal': side(lambda: [b.leaf(w * l, .4, .2, mix(mt, c, .6), T(.05, 0, 0) @ R('Y', a), curve=.05) for a, l in ((55, .95), (88, 1.05), (118, .8))])
    elif k == 'jewel': side(lambda: (bar(.02, .85, .7), b.plate(scaled(OUT['diamond'], .6), .34, tr, T(w * .92, 0, .02), .05), cutgem(b, OUT['diamond'], .36, .44, c, T(w * .92, 0, .02)), b.spike(.1, .3, tr, T(w * .5, 0, -.1) @ R('Y', 160))))
    elif k == 'ice': side(lambda: ([b.crystal(.13, l, mix(c, c2, .4), T(w * x, 0, 0) @ R('Y', a), 5) for x, l, a in ((.4, .7, 35), (.65, .65, 60), (.85, .5, 88))], bar(0, .9, .6), [b.spike(.06, .38, c2, T(w * x, 0, -.08) @ R('Y', 180)) for x in (.45, .75)]))
    elif k == 'crystal': side(lambda: [b.crystal(.14, l, mix(c, c2, f), T(.1, 0, 0) @ R('Y', a), 5) for l, a, f in ((1.0, 40, 1), (1.1, 75, 0), (.75, 105, .6))])
    elif k == 'dragon':
        col = '#8a7850' if t == 2 else '#c03a28'
        side(lambda: (b.horn([(0, 0, 0), (w * .5, 0, .16), (w * .9, 0, 0)], .24, col), dragonhead(b, .55, col, tr if t > 2 else '#c8b078', c2, T(w * .9, 0, .02) @ R('Y', 12))))
    elif k == 'wave': side(lambda: (b.crescent(.42, .24, mix(tr, c, .5), T(w * .68, 0, .04), 200, 440, .12), b.horn([(0, 0, 0), (w * .4, 0, -.12), (w * .8, 0, -.3)], .18, tr)))
    elif k == 'sun': [b.spike(.13, .95 if i % 3 == 0 else .6, tr, R('Y', i * 30) @ T(0, 0, .2)) for i in range(12)]
    elif k == 'lotus': side(lambda: [b.leaf(w * l, .42, .2, mix(c, c2, .35 * (i % 2)) if i != 3 else tr, T(0, 0, 0) @ R('Y', a), curve=.06, facet=.25) for i, (a, l) in enumerate(((30, .85), (58, 1.1), (88, 1.05), (118, .75)))])
    elif k == 'feather': side(lambda: [b.leaf(w * l, .3, .15, mix('#f0eaf6' if t > 4 else mix(c, '#c84a20', .4), c, .12 * i), T(.06, 0, -.02) @ R('Y', a), facet=.15) for i, (a, l) in enumerate(((38, 1.2), (58, 1.25), (78, 1.1), (98, .9), (118, .7)))])
    elif k == 'moon': side(lambda: (b.crescent(.5, .2, tr, T(w * .62, 0, .18), 190, 390, .12), bar(0, .5, .7)))
    elif k == 'spikes': side(lambda: (bar(.05, .85, .5), b.spike(.15, .6, tr, T(w * .8, 0, .05) @ R('Y', 62)), b.spike(.13, .5, tr, T(w * .5, 0, .08) @ R('Y', 25)), b.spike(.12, .42, tr, T(w * .55, 0, -.06) @ R('Y', 145))))
    elif k == 'eye': side(lambda: (b.horn([(.1, 0, 0), (w * .7, 0, .22), (w * 1.35, 0, -.06)], .2, tr), b.spike(.1, .4, tr, T(w * .5, 0, -.05) @ R('Y', 150))))
    elif k == 'crown': side(lambda: (bar(.1, .9, .7), [b.spike(.12, l, tr, T(w * x, 0, .12) @ R('Y', a)) for x, l, a in ((.35, .45, 8), (.62, .5, 20), (.9, .6, 35))], b.ball(.1, c, T(w * .95, -.02, .08), 8, 5)))
    elif k == 'star': side(lambda: (b.crescent(.55, .22, tr, T(w * .6, 0, .2), 180, 400, .13), b.spike(.15, .95, tr, T(.15, 0, 0) @ R('Y', 90)), b.leaf(.6, .2, .14, tr, T(.1, 0, -.05) @ R('Y', 145))))
    elif k == 'gear': side(lambda: (bar(0, .7, .8), gear(b, .36, .2, tr, T(w * .85, 0, .02)), b.diamond(.16, .2, .3, c, T(w * .85, 0, .02))))
    elif k == 'root': side(lambda: (b.horn([(0, 0, 0), (w * .6, 0, -.14), (w * 1.1, .05, .35)], .2, tr), b.horn([(.1, 0, 0), (w * .6, -.1, .2), (w * .9, 0, -.25)], .14, shade(tr, -.15)), [b.leaf(.36, .2, .08, '#5cb83c', T(w * x, -.06, z) @ R('Y', a)) for x, z, a in ((1.0, .3, 70), (.7, .05, 20), (.85, -.2, 120))]))
    elif k == 'claw': side(lambda: (b.horn([(.1, 0, 0), (w * .9, 0, -.15), (w * 1.35, 0, .62)], .26, mix(g['cloth'], tr, .3)), b.horn([(.1, 0, 0), (w * .6, 0, -.25), (w * .75, 0, -.75)], .17, mix(g['cloth'], tr, .3)), b.spike(.06, .5, c, T(w * .45, -.16, -.08) @ R('Y', 75), glow=True)))


def build_sword(b, g):
    t, c, c2, tr = g['tier'], g['main'], g['second'], g['trim']
    metal = ('#8c8a88', '#a8a8b4', '#b0b2c4', '#a4a8c0', '#b8b4c4', '#c0bccc', '#d8d4e4')[t]
    metal = {'Onyx': '#6a6876', 'Black Opal': '#34303e', 'Obsidian Eye': '#5a5070', 'Nullheart': '#4a4058', 'Abyssal Tear': '#4c4468', 'Infernal Crown': '#b03428', 'Nightbloom': '#7a68a0', 'Runeflame': '#6a5a54', 'Wyrmstone': '#9a8860', 'Aureon Prime': '#f4ecd8', 'Eternal Zenith': '#e4e8ff', 'Morganite': '#e4b0c4', 'Dragonfire': '#a84030', 'Eclipse Stone': '#584a60', 'Phoenix Heart': '#c87038', 'Genesis Bloom': '#d0b078', 'Seraph Prism': '#dcd0c0', 'Worldroot': '#9c9a70'}.get(g['name'], metal)
    L = (3.0, 3.2, 3.5, 3.7, 4.0, 4.2, 4.5)[t]; w = (.3, .31, .35, .37, .4, .42, .46)[t]; gw = (.62, .68, .8, .85, .95, 1.0, 1.1)[t]
    grip = ('#6a4630', '#5c3a2a', mix(g['cloth'], '#402c28', .4), g['cloth'], g['cloth'], g['cloth'], g['cloth'])[t]
    gz = .62
    b.lathe([(.13, -.55), (.15, -.3), (.13, 0), (.15, .3), (.13, .55)], 8, grip)
    for i in range(5): b.box(.3, .3, .045, shade(grip, -.3), T(0, 0, -.42 + .21 * i) @ R('Y', 14), .01)
    cuff = metal if t < 2 else tr
    for z in (-.5, .46): b.lathe([(.18, z - .05), (.2, z), (.18, z + .05)], 8, cuff)
    # pommel
    b.plate(scaled(OUT['diamond'], .62 + .05 * t), .34, cuff, T(0, 0, -.78), .07); cutgem(b, OUT['diamond'], .36 + .04 * t, .46, c, T(0, 0, -.78))
    if t >= 4: [b.spike(.09, .34, tr, T(s * .1, 0, -.68) @ R('Y', s * 105)) for s in (1, -1)]; b.crystal(.1, .45, c, T(0, 0, -1.08) @ R('X', 180), 5)
    guard(b, g['guard'], g, gw, metal) if False else None
    keep = b.M.copy(); b.M = keep @ T(0, 0, gz); guard(b, g['guard'], g, gw, metal); b.M = keep
    # blade
    st = BL[g['blade']]; M = T(0, 0, gz + .1)
    if t == 0:
        b.blade(st, L, w, .1, metal, M)
        for i in range(3): b.box(.16, .015, .02, shade(metal, -.45), T(.08 - .1 * (i % 2), -.085, 1.3 + i * .8) @ R('Y', 35 - 50 * (i % 2)), .002)
    else:
        ic = {'Alexandrite': c2, 'Runeflame': '#3a2420', 'Tideheart': '#1c7c98', 'Nightbloom': '#3a1c60', 'Eclipse Stone': '#2a2030', 'Nullheart': '#1c1228', 'Infernal Crown': '#4c1818', 'Genesis Bloom': '#1c7038', 'Astral Sovereign': '#3a2ca0', 'Dragonfire': '#5c1c1c', 'Worldroot': '#1c6a30', 'Runic Emerald': '#14502c', 'Diamond': '#3a90b8', 'Moonveil': '#2c3c90', 'Obsidian Eye': '#30204c', 'Aureon Prime': '#d8a040', 'Sovereign Ruby': '#a01028', 'Chrono Crystal': '#1c7088', 'Phoenix Heart': '#d85a18', 'Celestite Crown': '#2c60d8', 'Starforged': '#2840c0'}.get(g['name'], c)
        b.blade(st, L, w, .12 + .012 * t, metal, M, inset=ic, k=(0, .2, .34, .46, .5, .52, .5)[t], irange=(0, .8 if t == 1 else .93), edge=shade(metal, .25))
        y = -(.12 + .012 * t) - .03
        if t >= 3 or g['name'] in ('Runeflame', 'Duskrune', 'Tempest Core', 'Emerald', 'Solarflare', 'Ruby', 'Aether Pearl'):
            cols = g['second'] if t > 2 or g['name'] != 'Ruby' else '#ff5060'
            hot = g['name'] in ('Infernal Crown', 'Dragonfire', 'Phoenix Heart', 'Thunder Prism', 'Tempest Core', 'Nullheart')
            cx = lambda f: next(((r - l) * w / 2 * (1 - u) + (r2 - l2) * w / 2 * u for (a, l, r), (a2, l2, r2) in zip(st, st[1:]) if a <= f <= a2 for u in [(f - a) / (a2 - a)]), 0)
            z0 = gz + .1
            if hot: b.tube([(cx(f) + .05 * (-1) ** i, y, z0 + f * L) for i, f in enumerate(arc(9, .04, .84))], .03 if t < 4 else .04, cols, n=4, glow=True)
            else:
                b.tube([(cx(f), y + .01, z0 + f * L) for f in arc(8, .08, .82)], .014, cols, n=4, glow=True)
                for i, f in enumerate((.28, .46, .64)): b.diamond(.13, .24, .08, cols, T(cx(f), y, z0 + f * L), glow=True) if i % 2 == 0 or t < 3 else b.ring(.07, .018, cols, T(cx(f), y, z0 + f * L), 10, 4, glow=True)
        if g['name'] in ('Tideheart', 'Nightbloom', 'Genesis Bloom', 'Worldroot'):
            vc = {'Tideheart': '#b8ecf4', 'Nightbloom': '#8a70b0', 'Genesis Bloom': '#d8b878', 'Worldroot': tr, 'Astral Lotus': '#d8b8ff'}[g['name']]
            p = [(.3 * math.sin(i * .9), -.26 * math.cos(i * .9) * .9, gz + .2 + i * L * .075) for i in range(11)]
            b.tube(p, [.06 * (1 - i / 13) for i in range(11)], vc, n=5)
            if g['name'] != 'Tideheart': [b.leaf(.34, .18, .08, c if g['name'] == 'Nightbloom' else '#5cb83c' if g['name'] == 'Worldroot' else '#d8b878', T(*p[i]) @ R('Y', 60 * (-1) ** i)) for i in (3, 5, 7, 9)]
    # centre stone
    kind = {'sun': 'sun', 'eye': 'eye', 'moon': 'round', 'star': 'star', 'gear': 'round'}.get(g['guard'], 'round' if g['name'] in ('Aether Pearl', 'Moonveil', 'Twilight Orb') else {'Lapis': 'square', 'Citrine': 'square', 'Aquamarine': 'square', 'Moonstone': 'oval', 'Emberglass': 'hex', 'Mist Quartz': 'hex', 'Genesis Bloom': 'lotus'}.get(g['name'], 'diamond'))
    s = (.4, .46, .56, .62, .7, .74, .84)[t]
    for r in (0, 180): brooch(b, kind, s, {**g, 'trim': cuff if t else '#8c8a88'}, T(0, 0, gz) @ R('Z', r) @ T(0, -.14, 0))
    if t == 4 and g['name'] == 'Chrono Crystal': gear(b, .5, .1, tr, T(0, .02, gz + .55))
    if t == 5: b.ring(.8, .025, mix(c2, tr, .4), T(0, 0, gz + L * .62) @ R('Y', 12) @ R('X', 82), 26, 4, glow=True); floats(b, 4, .95, .34, g, T(0, 0, gz + 1.6), flat=.3)
    if t == 6:
        if g['name'] == 'Nullheart': b.ring(.26, .05, c, T(.0, -.02, gz + L * .6), 18, 5, glow=True, flat=3); b.ball(.22, '#040208', T(0, 0, gz + L * .6), 12, 6)
        else: b.ring(1.05 if t else 0, .03, c2 if g['name'][0] == 'E' else tr, T(0, .05, gz + (L * .66 if g['name'][0] == 'E' else .1)) , 30, 4, glow=g['name'][0] == 'E')
        b.ring(1.0, .03, c, T(0, 0, gz + L * .7) @ R('Y', -14) @ R('X', 80), 28, 4, glow=True) if g['name'][0] == 'A' else None
        floats(b, 6, 1.1, .4, g, T(0, 0, gz + 1.7), flat=.3)


def build_staff(b, g):
    t, c, c2, tr, k, nm = g['tier'], g['main'], g['second'], g['trim'], g['staff'], g['name']
    wood = '#a8703c' if t == 0 else '#8a5230'
    iron = '#8c8c96'
    shaft = (wood, wood, mix(g['cloth'], '#382428', .35), g['cloth'], g['cloth'], g['cloth'], g['cloth'])[t]
    if nm in ('Seraph Prism', 'Eternal Zenith', 'Aureon Prime', 'Solarflare', 'Aether Pearl'): shaft = '#e8e0e8'
    if nm == 'Worldroot': shaft = '#7a5638'
    mt = iron if t < 2 else tr
    hw = (wood if k in ('hook', 'ringspike', 'moon', 'antler', 'vinering', 'petals', 'sun', 'wavehook', 'thornring', 'frame', 'cage', 'mossring') else iron) if t == 0 else (wood if k in ('twistprongs', 'hook', 'orbclaw', 'branch', 'swirl', 'hexring', 'petals', 'coral', 'cage') else iron) if t == 1 else tr
    top, bot = 2.3, -2.5
    b.lathe([(.11, bot), (.125, 0), (.115, top)], 8, shaft)
    wr = ('#7a3c2c', mix(g['cloth'], '#5a3030', .2), shade(shaft, -.3), c, c, c, c)[t]
    if t < 3:
        b.lathe([(.145, -.6), (.15, .1)], 8, wr)
        for i in range(4): b.box(.31, .31, .035, shade(wr, -.3), T(0, 0, -.5 + .17 * i) @ R('Y', 12), .006)
    else:
        y = -.135
        for z in (1.55, 1.15, .75): b.diamond(.09, .24, .08, c2, T(0, y, z), glow=True)
        sp = [(.17 * math.cos(i * .8), .17 * math.sin(i * .8), .3 + i * .17) for i in range(10)]; b.tube(sp, .035, tr, n=4)
        sp = [(.17 * math.cos(i * .8), .17 * math.sin(i * .8), -1.9 + i * .14) for i in range(8)]; b.tube(sp, .035, tr, n=4)
    for z in (-.66, .16) if t < 2 else (-1.5, 0, 1.9): b.lathe([(.15, z - .06), (.18, z), (.15, z + .06)], 8, mt)
    # foot
    if t < 2: b.lathe([(.13, bot - .12), (.2, bot), (.2, bot + .16), (.13, bot + .26)], 6, iron)
    else:
        b.plate(scaled(OUT['diamond'], .62 + .05 * t), .32, mt, T(0, 0, bot), .07); cutgem(b, OUT['diamond'], .36 + .04 * t, .44, c, T(0, 0, bot))
        if t >= 3: b.crystal(.13, .6, c, T(0, 0, bot - .25) @ R('X', 180), 5); [b.spike(.09, .4, mt, T(s * .1, 0, bot + .05) @ R('Y', s * 40)) for s in (1, -1)]
    b.lathe([(.14, top - .16), (.22, top - .06), (.2, top + .06), (.13, top + .14)], 8, mt)
    if t in (1, 2, 3, 4, 5, 6): brooch(b, 'diamond', .24 + .035 * t, {**g, 'trim': mt, 'tier': 3}, T(0, -.13, top + .02))
    s = (.8, .86, 1.0, 1.1, 1.25, 1.35, 1.5)[t]                      # head scale
    H = T(0, 0, top + .1) @ S(s); O = H @ T(0, 0, .72)
    keep = b.M.copy(); b.M = keep @ H
    side = lambda f: mirrored(b, lambda _: f())
    stone = lambda z=.72, sz=.62, hh=.95: b.bicrystal(sz * .44, hh * .98, c, T(0, 0, z))
    G = {**g, 'trim': hw}
    prong = lambda p, r=.12, col=None: side(lambda: b.horn(p, r, col or hw))
    if k in ('prongs', 'twistprongs', 'horns', 'prongsx', 'orbclaw'):
        wide = .62 if k in ('horns', 'prongsx') else .46
        prong([(.02, 0, .05), (wide, 0, .25), (wide * 1.05, 0, .7), (wide * .8, 0, 1.15)], .15)
        if k == 'twistprongs': b.tube([(.12 * math.cos(i), .12 * math.sin(i), -.5 + i * .09) for i in range(8)], .06, hw)
        if k == 'horns' and t > 2: prong([(.3, 0, .2), (.8, 0, .3), (.95, 0, .75)], .1)
        if k == 'prongsx': side(lambda: (b.horn([(.4, 0, .5), (.75, 0, .6), (.95, 0, .95)], .09, hw), b.crystal(.07, .34, c2, T(.82, 0, .95)), b.crystal(.06, .3, c2, T(.82, 0, .5) @ R('X', 180))))
        b.ball(.36, c, T(0, 0, .72), 10, 7, facet=.35) if k == 'orbclaw' else stone()
        if k == 'orbclaw': [b.ring(.34, .025, c2, T(0, 0, .72 + z) @ R('X', 90), 14, 4) for z in (-.1, .1)]
    elif k in ('hook', 'wavehook', 'swirl'):
        b.tube([(0, 0, 0), (-.25, 0, .25), (-.52, 0, .7), (-.3, 0, 1.2), (.15, 0, 1.32), (.48, 0, 1.05), (.5, 0, .8)], [.13, .14, .14, .13, .12, .1, .03], hw)
        if k != 'hook' or t == 0: b.horn([(0, 0, .1), (.35, 0, .2), (.5, 0, .55)], .1, hw if k != 'wavehook' else '#7a9ab0')
        stone(.75, .5, .7)
        if g['tier'] == 0 and nm == 'Jade': [b.leaf(.3, .18, .06, '#7ab840', T(0, 0, z) @ R('Y', a)) for z, a in ((.0, 75), (.25, -75))]
    elif k in ('ringspike', 'vinering', 'mossring', 'thornring', 'hexring', 'runering', 'cage', 'frame'):
        n = {'hexring': 6, 'frame': 4}.get(k, 16)
        if k == 'runering':
            for i in range(8): b.box(.34, .22, .3, hw if t == 3 else '#6a5850', T(0, 0, .72) @ R('Y', i * 45 + 22) @ T(0, 0, .62), .06); b.diamond(.1, .16, .08, c2, T(0, -.12, .72) @ R('Y', i * 45 + 22) @ T(0, 0, .62), glow=True)
        else: b.ring(.55, .075, hw, T(0, 0, .72), n, 5, 90, 450)
        if k == 'ringspike': [b.spike(.1, .34, mt if t else hw, T(0, 0, .72) @ R('Y', a) @ T(0, 0, .58)) for a in (0, 90, 270)]
        if k == 'frame': [b.box(.17, .2, .17, iron, T(0, 0, .72) @ R('Y', a) @ T(0, 0, .55) @ R('Y', 45), .03) for a in (0, 90, 270)]
        if k == 'cage': b.ring(.55, .06, hw, T(0, 0, .72) @ R('Z', 90), 16, 5); b.ring(.56, .05, mt, T(0, 0, .72) @ R('X', 90), 16, 5); b.spike(.09, .3, mt, T(0, 0, 1.27))
        if k == 'vinering': [b.leaf(.26, .15, .05, '#7ab840', T(0, 0, .72) @ R('Y', a) @ T(0, 0, .56) @ R('Y', 60)) for a in (-100, -45, 0, 50, 110)]
        if k == 'mossring': [b.ball(.14, '#7a9a30', T(0, 0, .72) @ R('Y', a) @ T(0, 0, .58), 7, 4) for a in (-60, -35, 120)]
        if k == 'thornring': [b.spike(.06, .24, hw, T(0, 0, .72) @ R('Y', a) @ T(0, 0, .58)) for a in range(-120, 121, 40)]
        stone(.72, .46, .72)
    elif k in ('moon', 'eclipse'):
        b.crescent(.72, .42, hw, T(0, 0, .8) @ R('Y', 0), 30, 300, .15, 14)
        if k == 'eclipse':
            b.ball(.34, '#3a1c18', T(.14, 0, .78), 10, 7); b.ring(.35, .05, c, T(.14, -.02, .78), 18, 5, glow=True); [b.plate(scaled(starline(4, .5, .3), .34), .06, c, T(x, 0, z), .01) for x, z in ((.72, .78), (.5, 1.25), (-.68, .8), (.0, 1.5))]
        elif t >= 3: b.ball(.34, '#58a8f8', T(.14, 0, .78), 10, 7, facet=.35)
        else: b.diamond(.42, .7, .36, c, T(.16, 0, .8), facet=.4)
        if t >= 3: side(lambda: (b.box(.012, .012, .3, hw, T(.45, 0, .2), .002), b.diamond(.1, .2, .1, c, T(.45, 0, 0))))
    elif k in ('antler', 'branch', 'roots', 'coral'):
        col = {'Starfern': '#6aa84c', 'Coralflare': c}.get(nm, hw)
        prong([(0, 0, 0), (.42, 0, .2), (.5, 0, .7), (.62, 0, 1.15)], .12, col); prong([(.38, 0, .3), (.7, 0, .5), (.8, 0, .85)], .08, col); prong([(.4, 0, .6), (.3, 0, .9), (.36, 0, 1.2)], .07, col)
        if k == 'roots': prong([(.1, 0, .1), (.55, -.1, .5), (.35, 0, 1.1), (.02, 0, 1.3)], .13, '#6a4a30'); side(lambda: [b.leaf(.3, .18, .06, '#68c040', T(x, 0, z) @ R('Y', a)) for x, z, a in ((.6, .5, 80), (.66, 1.05, 40), (.3, 1.25, 10), (.5, .2, 110))])
        if k == 'branch': side(lambda: [b.leaf(.28, .17, .05, '#9ac840', T(x, 0, z) @ R('Y', a)) for x, z, a in ((.8, .8, 50), (.55, .3, 100))])
        if k == 'coral': b.tube([(0, 0, .2), (.05, 0, .7), (.2, 0, 1.25)], [.16, .13, .08], c, facet=.3)
        else: stone(.72, .5, .8)
    elif k in ('petals', 'lotus', 'leafprongs', 'bloom'):
        pc = {'Bloomstone': '#a8683c', 'Emberbloom': '#9a6038', 'Prismleaf': '#8a9a4c', 'Labradorite': iron, 'Nightbloom': '#3c1c58'}.get(nm)
        for n, l, sp, y in (((5, .8, 150, .08), (4, .7, 100, -.12)) if k != 'leafprongs' else ((4, .8, 110, 0),)):
            for i, a in enumerate(arc(n, -sp / 2, sp / 2)): b.leaf(l, l * .5, .13, pc or mix(c, c2, .4 * (i % 2)), T(0, y, .05) @ R('Y', a), curve=.1 if y < 0 else 0, facet=.25)
        if k == 'bloom':
            b.ring(.75, .05, tr, T(0, .05, .75), 20, 5, 0, 300); [b.leaf(.6, .4, .12, mix(c, c2, .2 * (i % 2)), T(0, -.06, .72) @ R('Y', i * 60), curve=.15, facet=.25) for i in range(6)]; b.ball(.13, c2, T(0, -.16, .72), 8, 5, glow=True)
        else: stone(.62, .46, .9)
    elif k in ('sun', 'solar', 'star', 'zenith'):
        if k == 'sun': b.ring(.42, .08, hw, T(0, 0, .72), 16, 5); [b.spike(.1, .36, hw, T(0, 0, .72) @ R('Y', a) @ T(0, 0, .44)) for a in range(0, 360, 45 if t == 0 else 30)]; stone(.72, .46, .66)
        elif k == 'solar': b.ball(.38, c2, T(0, 0, .85), 12, 7, glow=True); b.ring(.48, .07, tr, T(0, 0, .85), 20, 5); [b.spike(.1, .5 if i % 2 else .34, tr if i % 2 else '#f4ecd8', T(0, 0, .85) @ R('Y', i * 22.5) @ T(0, 0, .5)) for i in range(16)]; side(lambda: b.horn([(.05, 0, 0), (.6, -.08, .25), (.62, -.08, .8)], .14, '#f4ecd8')); b.ring(1.0, .04, c, T(0, 0, .85) @ R('Y', -18) @ R('X', 76), 30, 4, glow=True)
        else:
            [b.spike(.15 if i % 2 == 0 else .1, (.85 if i % 4 == 0 else .7) if i % 2 == 0 else .42, (tr if nm == 'Starforged' else mix(c, '#ffffff', .45)) if i % 2 == 0 else c, T(0, 0, .85) @ R('Y', i * 45), sq=.5) for i in range(8)]
            b.diamond(.34, .42, .44, c, T(0, 0, .85), glow=t > 4); b.ring(.72, .03, tr, T(0, .02, .85), 26, 4)
            if t >= 5: side(lambda: b.leaf(.55, .2, .12, tr, T(.05, 0, .05) @ R('Y', 60)))
    elif k in ('crown', 'crownjewel', 'crystals'):
        if k == 'crystals': fan(b, 'crystal', 5, .7, 120, g, T(0, 0, .15), .05, 1.7); side(lambda: b.horn([(0, 0, .0), (.5, 0, .1), (.62, 0, .5)], .12, hw))
        else:
            b.lathe([(.3, .15), (.52, .38), (.56, .5), (.48, .5)], 10, tr if nm != 'Infernal Crown' else '#3a2420', sy=.8)
            if k == 'crownjewel': b.ball(.42, '#a01830', T(0, 0, .72), 10, 6); [b.tube([(.52 * math.sin(r), -.42 * math.cos(r), .45), (.62 * math.sin(r), -.5 * math.cos(r), .85), (.1 * math.sin(r), -.08 * math.cos(r), 1.15)], .05, tr) for r in [i * math.pi / 3 for i in range(6)]]; b.box(.1, .1, .36, tr, T(0, 0, 1.32), .02); b.box(.28, .1, .1, tr, T(0, 0, 1.36), .02)
            else: [b.crystal(.13 if a else .2, .95 if a == 0 else .62 if abs(a) < 50 else .5, mix(c, c2, .1 if a else .25), T(.48 * math.sin(math.radians(a)), -.3 * math.cos(math.radians(a)), .36) @ R('Y', a * .3), 5) for a in (-80, -40, 0, 40, 80)]
            brooch(b, 'diamond', .34, {**g, 'trim': mt}, T(0, -.46, .42))
    elif k in ('wings', 'wingring', 'orbwing'):
        side(lambda: [b.leaf(.95 - .1 * i, .24, .1, mix({'Seraph Prism': '#f0ecf8', 'Phoenix Heart': '#d8602c'}.get(nm, tr), c, .1 * (i % 2)), T(.16, 0, .25) @ R('Y', 25 + 21 * i), curve=0, facet=.15) for i in range(5 if k == 'wings' else 3)])
        if k == 'orbwing': b.ball(.38, c, T(0, 0, .75), 10, 7, glow=False, facet=.4); b.spike(.08, .35, tr, T(0, 0, 1.15))
        elif nm == 'Phoenix Heart': cutgem(b, OUT['heart'], .72, .4, c, T(0, -.05, .75))
        else: stone(.75, .55, .95)
        if k == 'wingring' or t == 5: b.ring(.72 if k == 'wingring' else .36, .03, tr, T(0, .05, .8) if k == 'wingring' else T(0, 0, 1.45) @ R('X', 80), 24, 4)
    elif k == 'dragon':
        col = '#8a6c40' if t == 2 else '#c02c24'
        b.ball(.32, c, T(.02, 0, .65), 9, 6, facet=.4)
        b.tube([(0, 0, -.1), (.35, 0, .05), (.58, 0, .5), (.45, 0, 1.0), (.05, 0, 1.25)], [.12, .15, .16, .15, .14], col); dragonhead(b, .5, col, tr, c2, T(-.15, 0, 1.25) @ S(-1, 1, 1))
        [b.spike(.06, .2, tr, T(0, 0, .65) @ R('Y', a) @ T(0, 0, .6)) for a in (20, 50, 80, 110)]; b.horn([(0, 0, 0), (-.4, 0, .15), (-.5, 0, .5)], .1, col)
        if t > 2: side(lambda: (b.plate([(.45, .5), (1.2, 1.1), (1.1, .5), (.95, .3), (.85, -.05), (.65, .2)], .06, '#d84830', T(0, .08, 0), .01), b.horn([(.45, .08, .5), (.9, .08, 1.1), (1.25, .08, 1.05)], .06, col)))
    elif k in ('wave', 'cloud'):
        if k == 'wave': b.crescent(.72, .5, '#1c7c98', T(-.02, .06, .75), 60, 290, .2, 14); b.crescent(.8, .2, '#c0e0ec', T(-.02, .02, .75), 50, 300, .16, 14); b.horn([(.1, 0, 0), (.6, 0, .2), (.68, 0, .6)], .13, '#c0e0ec'); stone(.62, .46, .7)
        else: [b.ball(r, '#b4b4cc', T(x, 0, z), 9, 6) for x, z, r in ((-.34, .35, .24), (.34, .35, .24), (0, .25, .26), (-.16, .42, .2), (.18, .42, .2))]; stone(.85, .5, .9)
    elif k == 'orbit':
        b.ball(.36, c, T(0, 0, .74), 10, 7, facet=.45) if t else None
        if t == 1: b.ring(.56, .05, hw, T(0, 0, .74) @ R('Y', -12) @ R('X', 76), 22, 4); b.lathe([(.12, 0), (.26, .3), (.2, .42)], 8, iron)
        else: [b.box(.34, .22, .2, hw, T(0, 0, .74) @ R('Y', a) @ T(0, 0, .6), .05) for a in (20, 80, 140, 220, 290)]; vein(b, [(-.2, -.32, .9), (0, -.37, .74), (-.04, -.37, .7), (.2, -.32, .55)], .03, c2)
    elif k == 'twist':
        b.tube([(.2 * math.cos(i * .9), .2 * math.sin(i * .9), -.35 + i * .1) for i in range(9)], [.08] * 8 + [.03], iron); prong([(.05, 0, .1), (.36, 0, .4), (.4, 0, .9)], .13, iron); stone(.85, .5, .8)
    elif k == 'eye':
        side(lambda: (b.horn([(.02, 0, .15), (.5, 0, .2), (1.0, 0, .68)], .15, hw), b.horn([(.02, 0, 1.25), (.5, 0, 1.2), (.95, 0, .74)], .14, hw), b.spike(.1, .5, hw, T(.45, 0, 1.1) @ R('Y', 30)), b.spike(.1, .4, hw, T(.45, 0, .3) @ R('Y', 140))))
        b.ball(.36, c, T(0, 0, .7), 10, 7, glow=True); b.diamond(.12, .56, .2, '#100818', T(0, -.34, .7), facet=0); b.spike(.12, .45, hw, T(0, 0, 1.2))
    elif k == 'bolts':
        stone(.75, .55, .95); prong([(.05, 0, .05), (.5, 0, .2), (.62, 0, .65)], .13)
        for s_ in (1, -1):
            for z, r in ((.95, 50), (.35, 105)): b.tube([R('Y', s_ * r) @ Vector(p) + Vector((0, 0, z)) for p in ((0, 0, .25), (.1, 0, .45), (-.04, 0, .58), (.08, 0, .95))], [.05, .045, .04, .01], c, n=4, glow=True)
    elif k == 'clock':
        b.ring(.7, .08, tr, T(0, .05, .75), 24, 4, 40, 320); b.ring(.56, .03, '#4a3428', T(0, .05, .75), 24, 4, 40, 320); [b.box(.05, .1, .12, c2, T(0, .0, .75) @ R('Y', a) @ T(0, 0, .64), .01) for a in range(-130, 31, 32)]
        stone(.75, .42, .85); gear(b, .24, .1, tr, T(.62, 0, 1.15)); gear(b, .2, .1, tr, T(.78, 0, .6)); gear(b, .22, .1, tr, T(-.55, 0, .15)); b.ring(.5, .03, tr, T(0, 0, .75) @ R('Y', 20) @ R('X', 75), 22, 4)
    elif k in ('claw', 'void'):
        dk = mix(g['cloth'], tr, .4)
        prong([(.02, 0, 0), (.7, 0, .15), (.85, 0, .7), (.5, 0, 1.35)], .17, dk); prong([(.05, -.1, .05), (.4, -.15, .25), (.45, -.12, .75)], .1, dk)
        if k == 'claw': cutgem(b, OUT['drop'], .8, .5, c, T(0, 0, .75)); b.plate(scaled(starline(4, .5, .25), .5), .1, tr, T(0, 0, 1.45), .02)
        else: b.ball(.3, '#040208', T(.05, 0, .85), 12, 7); b.ring(.38, .07, c, T(.05, 0, .85), 22, 5, glow=True); b.ring(.55, .03, c2, T(.05, 0, .85) @ R('Y', -15) @ R('X', 72), 24, 4, glow=True); b.crescent(1.05, .35, dk, T(.1, .06, .85), 60, 200, .16)
    if t >= 5: floats(b, 6, 1.15, .3, g, T(0, 0, .8), flat=.35)
    b.M = keep
