"""Collectable gem models, about 2 studs tall, centred on the origin."""
from elements import *


def build_gem(b, g):
    gem_body(b, g)
    # glints of light, and small loose stones from Rare upwards
    u = g['index'] * 1.7
    for x, z, r in ((-.34 + .1 * math.sin(u), .44 + .1 * math.cos(u), .15), (.42, .1 + .2 * math.sin(u * 2), .09), (-.1, -.5, .07))[:2 + (g['tier'] > 2)]:
        b.kind = 'plain'
        for w, h in ((r * .22, r * 2), (r * 2, r * .22)): b.box(w, .03, h, '#ffffff', T(x, -.72, z), .005, glow=True)
        b.kind = 'hull'
    for i in range(max(0, g['tier'] - 1)):
        a = i * 2.4 + .6; b.bicrystal(.1, .34, mix(g['main'], g['second'], .4 * (i % 2)), T(1.22 * math.cos(a), -.1, 1.1 * math.sin(a)) @ R('Y', i * 40), 4, facet=.45)


def gem_body(b, g):
    c, c2, tr, k, t = g['main'], g['second'], g['trim'], g['shape'], g['tier']
    gold = '#f0b848'
    O = lambda n, s=1.7, d=.9, M=None, **kw: cutgem(b, OUT[n], s, d, c, M, **kw)
    swirl = lambda r, w, col: vein(b, [(r * f * math.cos(a), -.03, r * f * math.sin(a)) for f, a in [(i / 12, i * .55) for i in range(1, 13)]], w, col)
    if k == 'cabochon':
        b.lathe([(.95, -.5), (1.02, -.3), (.9, -.16)], 10, shade(c, -.25), facet=.3); b.lathe([(.84, -.16), (.8, .15), (.58, .42), (.25, .56)], 10, c, facet=.45)
    elif k in ('round', 'hex', 'drop', 'diamond', 'marquise', 'penta', 'triangle', 'nugget', 'wave', 'emerald', 'kite', 'star', 'heart', 'flower'):
        M = R('Y', 28) if k in ('marquise', 'kite', 'nugget') else None
        O(k, 1.55 if k == 'kite' else 1.75, 1, S(1, 1, -1) if k == 'triangle' and g['name'] else M)
        n = g['name']; y = -.52
        if n in ('Emberglass', 'Riverlight', 'Tempest Core', 'Mossheart', 'Starfern', 'Thunder Prism'):
            lc = {'Riverlight': '#d8ffff', 'Tempest Core': '#e8faff', 'Thunder Prism': '#80c8ff'}.get(n, c2)
            vein(b, [(-.38, y, -.35), (-.1, y, -.12), (-.02, y, .1), (.2, y, .14), (.34, y, .42)], .05, lc)
            if n in ('Mossheart', 'Starfern'):
                for i in range(4): b.leaf(.26, .12, .05, c2, T(-.3 + i * .17, y - .02, -.28 + i * .15) @ R('Y', 20 + (i % 2) * 60))
        if n == 'Duskrune': b.plate([(-.06, .55), (.34, .2), (.0, -.02), (0, -.6), (-.1, -.6), (-.1, .0), (.14, .2), (-.06, .36)], .1, c2, T(.02, y, 0), .01, glow=True)
        if n == 'Honeyveil':
            for x, z in ((0, .3), (.28, .08), (-.26, 0), (.04, -.28)): b.ring(.15, .025, c2, T(x, y, z), 6, 4)
        if n == 'Skydrop': cutgem(b, OUT['drop'], 1.0, .5, '#1070e8', T(0, -.34, -.05))
        if n == 'Silvermist': swirl(.5, .05, '#ffffff')
        if n == 'Lapis':
            for x, z in ((-.3, .1), (.3, .3), (.1, -.4), (-.1, .42)): b.diamond(.16, .2, .12, c2, T(x, y, z))
        if n == 'Tideheart': b.crescent(.4, .2, '#e8ffff', T(0, y, 0), 20, 250, .05)
        if k == 'flower':
            b.ball(.16, c2, T(0, -.5, 0), 8, 4)
            for a in range(5): b.spike(.05, .34, c2, T(0, -.5, 0) @ R('Y', a * 72))
        if n == 'Starforged':
            for x, z, s in ((0, .1, .5), (.22, .45, .3), (-.1, -.4, .36)): b.plate(scaled(starline(4, .5, .25), s), .05, gold, R('Y', 28) @ T(x, y, z), .01, glow=True)
    elif k == 'cubes':
        for x, y, z, s, col in ((0, 0, .25, 1, c2), (-.62, -.15, -.1, .5, c2), (.66, -.1, .05, .5, c), (-.2, -.5, -.5, .62, c), (.36, -.45, -.42, .4, c2)): b.box(s, s, s, mix(col, c, .25), T(x, y, z) @ R('Z', 32) @ R('X', 8), .04, facet=.4)
    elif k in ('oval', 'ovaliri'):
        M = R('Y', 55)
        cutgem(b, OUT['oval'], 1.7, 1.1, c if g['name'] != 'Black Opal' else '#2c2440', M, table=.62)
        cols = ['#ff4a90', '#40d8ff', '#70ff80', '#ffc040', '#a060ff'] if k == 'ovaliri' else ['#8ab4ff', '#ffe8c8', '#a8d0ff']
        for i in range(9 if k == 'ovaliri' else 4): b.diamond(.34, .26, .12, cols[i % len(cols)] if t > 2 else mix(cols[i % len(cols)], '#ffffff', .45), M @ T(.38 * math.cos(i * 2.4) * (i / 9) ** .4, -.6, .62 * math.sin(i * 2.4) * (i / 9) ** .4))
    elif k in ('prism', 'tiltprism'):
        M = R('Y', 20) if k[0] == 't' else Matrix()
        two = {'Tourmaline': (c2, c), 'Aurorite': ('#8a50ff', '#40e8b8')}.get(g['name'], (c, c))
        for s, col in ((-1, two[0]), (1, two[1])): b.lathe([(.5, 0), (.5, .62), (.03, 1.05)], 6, col, M @ S(1, 1, s), facet=.4)
        if g['name'] == 'Aurorite': b.tube([(-.3, -.44, -.5), (0, -.52, 0), (.3, -.44, .5)], .09, '#ff90e8', n=4, glow=True)
        if g['name'] == 'Stormglass': b.plate(scaled(BOLT, .9), .1, c2, T(0, -.5, 0), .02, glow=True)
    elif k in ('shard', 'thorn'):
        for x, l, a in ((0, 2, 0), (-.34, 1.15, -18), (.34, 1.2, 20)): b.crystal(.34 if x == 0 else .22, l, c, T(x, 0, -1 if x == 0 else -.8) @ R('Y', a), facet=.45)
        if k == 'shard': vein(b, [(-.1, -.3, -.7), (.05, -.34, -.2), (-.05, -.36, .1), (.1, -.3, .5)], .04, c2)
    elif k == 'root':
        b.crystal(.5, 1.5, c, T(0, 0, -.5) @ R('Y', 8), facet=.45)
        for a in range(6): b.horn([(.25 * math.cos(a), .25 * math.sin(a), -.35), (.5 * math.cos(a), .5 * math.sin(a), -.6), (.95 * math.cos(a), .95 * math.sin(a), -.95)], .14, '#7a8a3a')
        vein(b, [(0, -.42, -.4), (-.06, -.46, 0), (.14, -.4, .5)], .05, c2)
    elif k == 'leaf':
        cutgem(b, OUT['leafo'], 1.9, .5, c2, R('Y', 25)); cutgem(b, OUT['leafo'], 1.5, .62, c, R('Y', 25)); vein(b, [(-.42, -.32, -.8), (.36, -.34, .7)], .03, '#d8ffd0')
    elif k == 'coral':
        for p, r in (([(0, 0, -1), (0, 0, -.3), (.1, 0, .9)], .2), ([(0, 0, -.5), (-.5, 0, -.1), (-.7, 0, .55)], .16), ([(0, 0, -.4), (.5, 0, 0), (.75, 0, .4)], .16), ([(0, 0, .1), (.35, 0, .4), (.4, .1, .9)], .12), ([(-.4, 0, -.2), (-.8, 0, -.1), (-1, 0, .1)], .1)): b.tube(p, [r, r * .9, r * .75], c, n=6, facet=.35)
    elif k == 'rose':
        for lay, n, l, w, tilt in ((0, 6, .95, .8, 62), (1, 5, .8, .66, 40), (2, 4, .66, .5, 18)):
            for i in range(n): b.leaf(l, w, .16, mix(c2, c, .5 + .25 * lay) if lay == 2 else shade(c, -.25 + .12 * lay), R('X', 62) @ R('Z', i * 360 / n + lay * 30) @ R('X', tilt) @ T(0, 0, .05), curve=.15)
        b.ball(.2, c2, T(0, -.35, .2), 8, 5)
    elif k == 'crown':
        # heavy crown with crystal points; Infernal Crown reuses it in red
        b.lathe([(.78, -.75), (.9, -.45), (.84, -.42), (.72, -.72)], 12, tr if t > 2 else c, sy=.7)
        for i, a in enumerate(arc(7, -75, 75)):
            r = math.radians(a); h = (1.5 if i == 3 else 1.0 if i % 2 else .75)
            b.crystal(.17 if i != 3 else .24, h, mix(c, c2, .25 * (i % 2)), T(.82 * math.sin(r), -.6 * math.cos(r), -.55) @ R('Y', a * .28), 5, facet=.45)
        brooch(b, 'diamond', .42, g, T(0, -.72, -.45))
    elif k == 'scale':
        b.leaf(2.1, 1.3, .7, '#2c3438', T(-.35, 0, -.95) @ R('Y', 20), facet=.1)
        for r in range(4):
            for i in range(3 - r // 2): b.leaf(.55, .42, .16, ('#3c464a', '#4a565a')[(r + i) % 2], T(-.5 + .32 * i + r * .2, -.33, .05 + r * .24) @ R('Y', 200) @ R('X', -12))
        vein(b, [(-.3, -.38, -.75), (-.1, -.4, -.4), (.0, -.42, -.35), (.2, -.36, .1)], .07, c2)
    elif k == 'orb':
        b.ball(.85, c, n=12, m=8, facet=.35)
        if g['name'] == 'Aether Pearl':
            for a in (22, -22): b.ring(1.15, .05, '#60e0f0', R('Y', a) @ R('X', 78), 24, 4, glow=True)
        elif g['name'] == 'Malachite':
            for z in (-.35, 0, .35): b.ring((.85 ** 2 - z * z) ** .5 + .005, .035, c2, T(0, 0, z) @ R('X', 90), 16, 4)
        else: b.M = T(0, -.84, 0); swirl(.5, .05, c2); b.M = Matrix()
    elif k == 'rune':
        cutgem(b, OUT['penta'], 1.8, .9, c, R('Y', -20)); y = -.5
        for s in (1, .0):
            if s: b.ring(.4, .05, c2, T(0, y, -.08), 3, 4, 90, 450, glow=True)
        b.diamond(.16, .22, .1, c2, T(0, y, -.02), glow=True)
    elif k == 'sun': O('sun', 1.9, .8); b.ball(.32, c2, T(0, -.3, 0), 10, 6, glow=True)
    elif k == 'brilliant': cutgem(b, OUT['brilliant'], 1.9, 1.3, '#d4eeff', table=.66, facet=.5)
    elif k == 'phoenix':
        cutgem(b, OUT['drop'], 1.3, .7, c, S(1, 1, -1)); b.diamond(.4, .7, .5, c2, T(0, -.3, -.05), glow=True)
        for s in (1, -1):
            for i in range(5): b.leaf(1.25 - .13 * i, .3, .16, mix(c, '#d02818', .25 * i), S(s, 1, 1) @ T(.25, .05, -.1 - .1 * i) @ R('Y', 30 + 17 * i), curve=.05, facet=.3)
        b.tube([(0, 0, .2), (.06, -.05, .6), (.02, -.1, .85)], [.2, .14, .15], c, facet=.3); b.spike(.09, .3, c2, T(.1, -.1, .84) @ R('Y', 95)); fan(b, 'feather', 3, .3, 60, g, T(-.06, -.08, .9) @ R('Y', -35))
    elif k == 'moon': b.crescent(1, .55, '#dcd8fc', R('Y', -60), -75, 195, .24, 16, facet=.4); b.ball(.42, c, T(.3, 0, -.02), 10, 7, facet=.4)
    elif k == 'lotus':
        for n, l, sp, y in ((7, 1.0, 170, .15), (5, 1.15, 110, -.1), (3, 1.0, 50, -.3)): fan(b, 'petal', n, l, sp, g, T(0, y, -.55), .05)
        b.diamond(.5, .8, .4, '#70e0ff', T(0, -.42, -.05), glow=True)
    elif k == 'eye':
        cutgem(b, OUT['diamond'], 1.8, 1, '#2a2430', facet=.5); m = T(0, -.5, 0)
        b.plate([(z * 1.0, x * 1.05) for x, z in OUT['marquise']], .16, tr, m, .04); b.ball(.3, c2, m @ T(0, -.06, 0), 10, 6, sy=.4, glow=True); b.diamond(.12, .56, .2, '#100810', m @ T(0, -.17, 0), facet=0)
    elif k == 'dragon':
        b.bicrystal(.66, 2.3, '#e01c2c')
        mirrored(b, lambda s: (b.horn([(.45, 0, .2), (.95, -.05, .5), (.6, -.05, 1.15)], .17, '#a87850'), fan(b, 'gold', 3, .5, 70, g, T(.5, 0, .1) @ R('Y', 120))))
        vein(b, [(-.1, -.55, -.7), (.18, -.56, -.4), (-.16, -.6, -.05), (.1, -.58, .3), (-.06, -.56, .5)], .075, c2); dragonhead(b, .3, c2, c2, '#ffffff', T(.0, -.6, .55))
    elif k == 'heartcrown': O('heart', 1.7, .9, T(0, 0, -.25)); b.lathe([(.62, .28), (.68, .5), (.6, .5), (.55, .3)], 10, gold, sy=.6); [b.spike(.11, .5 if a else .75, gold, T(.62 * math.sin(math.radians(a)), -.38 * math.cos(math.radians(a)), .45)) for a in (-80, -40, 0, 40, 80)]; b.leaf(.6, .2, .1, gold, T(0, -.48, -.6))
    elif k == 'hourglass':
        for s in (1, -1): b.lathe([(.07, 0), (.62, .78), (.5, 1)], 8, mix(c, '#ffffff', .2), S(1, 1, s), facet=.45); b.lathe([(.72, .76), (.74, .9), (.52, 1.05)], 8, gold, S(1, 1, s))
        b.tube([(.3, -.42, .7), (-.1, -.3, .35), (0, -.12, 0), (.14, -.3, -.35), (-.3, -.42, -.7)], .05, '#ffd860', glow=True); b.ring(1, .03, gold, R('Y', 15) @ R('X', 80), 24, 4)
    elif k == 'eclipse': b.ball(.95, '#2c2834', n=12, m=8, facet=.5); b.ring(.42, .06, c, T(0, -.92, 0), 18, 5, glow=True); b.ball(.38, '#060408', T(0, -.84, 0), 12, 6, sy=.4); b.plate(scaled(starline(4, 1, .12), .8), .05, c2, T(0, -.84, 0), .01, glow=True); b.ring(1.25, .04, gold, R('Y', -15) @ R('X', 80), 28, 4)
    elif k == 'tree':
        O('emerald', 1.9, .9); y = -.52
        b.tube([(0, y, -.3), (0, y, .15)], .08, gold, glow=True)
        for a in (-70, -35, 0, 35, 70): b.horn([(0, y, .1), (.3 * math.sin(math.radians(a)), y, .4), (.5 * math.sin(math.radians(a)), y, .2 + .5 * math.cos(math.radians(a)))], .05, gold, glow=True); b.horn([(0, y, -.25), (.2 * math.sin(math.radians(a)), y, -.5), (.45 * math.sin(math.radians(a)), y, -.35 - .45 * math.cos(math.radians(a)))], .045, gold, glow=True)
    elif k == 'seraph':
        b.bicrystal(.55, 2.2, '#e4ecff'); b.plate(scaled(starline(4, 1, .15), .45), .1, '#fff0c0', T(0, -.5, .1), .01, glow=True); b.ring(.85, .03, gold, T(0, .1, .1), 24, 4)
        mirrored(b, lambda s: [b.leaf(1.15 - .15 * i, .28, .14, ('#e8e4f8', '#c8d4f8')[i % 2], T(.6, .05, -.25 - .1 * i) @ R('Y', 18 + 22 * i), facet=.35) for i in range(5)])
    elif k == 'bloom':
        b.ball(.8, '#2c7c80', T(0, 0, .2), 12, 8, facet=.5); fan(b, 'leaf', 7, .8, 220, g, T(0, -.3, -.75), .05); b.tube([(0, -.78, -.35), (.04, -.82, .1)], .06, gold, glow=True)
        for a in (-60, -20, 25, 65): b.leaf(.4, .24, .08, '#80f070', T(0, -.8, .1) @ R('Y', a), glow=True)
    elif k == 'galaxy': O('diamond', 2, 1); b.M = T(0, -.5, 0); swirl(.42, .05, '#ff90e0'); swirl(-.42, .05, '#80c0ff'); b.M = Matrix(); b.ring(1.15, .05, '#d8d4e8', R('Y', -18) @ R('X', 76), 28, 4); [b.spike(.16, .32, tr, T(0, -.1, .95 * s) @ R('X', 0 if s > 0 else 180)) for s in (1, -1)]
    elif k == 'zenith':
        for x, l, a in ((0, 1.3, 0), (-.25, .9, -9), (.25, .95, 9)):
            b.bicrystal(.4 if x == 0 else .28, l * 2, ('#e4eeff', '#c8d0ff')[x != 0], T(x * 1.2, 0, 0) @ R('Y', a * .6), facet=.6)
        b.plate(scaled(starline(4, 1, .12), .7), .06, '#ffffff', T(0, -.4, 0), .01, glow=True); b.ring(1.1, .03, '#c0d8ff', R('Y', 8) @ R('X', 78), 28, 4, glow=True)
    elif k == 'nullheart': cutgem(b, OUT['heart'], 1.9, 1, '#1e1828', facet=.4); b.ring(.32, .06, c, T(0, -.5, 0), 18, 5, glow=True); b.ball(.28, '#050308', T(0, -.46, 0), 12, 6, sy=.5); vein(b, [(-.75, -.2, .3), (-.5, -.4, .1), (-.35, -.5, 0)], .03, c); vein(b, [(.3, -.5, -.1), (.35, -.4, -.3), (.1, -.3, -.75)], .03, c)
    elif k == 'aureon': b.ball(.9, '#f4ecd8', n=12, m=8, facet=.35); b.plate(starline(8, .62, .72), .12, gold, T(0, -.84, 0), .03); b.ball(.34, '#fff0a0', T(0, -.84, 0), 12, 6, sy=.5, glow=True); [b.spike(.1, .3, gold, R('Y', a) @ T(0, 0, .88)) for a in range(0, 360, 45)]; b.ring(1.3, .03, gold, n=32, m=4)
    if t >= 5: floats(b, 6, 1.35, .34, g, flat=.5)
