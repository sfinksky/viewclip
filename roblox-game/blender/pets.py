"""45 pets (chibi, about 2.5-3 studs) and their 45 individual eggs."""
from elements import *

# name | body | belly | dark/accent | glow/gem | build tokens
RAW = {
'Common': '''
Puppy|#e8cfa0|#f6e8cc|#a8683c|#ffc838|quad ear:flop tail:stub collar tongue
Kitten|#f0983c|#fbe4c4|#c86420|#ff8a8a|quad ear:cat tail:up stripes whisk
Bunny|#f4eeee|#ffffff|#f0a0a8|#f08a98|quad ear:bunny tail:puff small
Lamb|#f4ead8|#f8e4cc|#9a6a4c|#604030|quad ear:flop tail:puff wool
Hedgehog|#f0cfa0|#f8e0bc|#6a4030|#402820|quad ear:round tail:none quills small
Fox|#e87028|#fbe8d0|#50281c|#ffffff|quad ear:fox tail:bush ruff
Fawn|#b87844|#f6e4c8|#7c4c2c|#ffffff|quad ear:deer tail:stub spots tall
Owl|#8c5c3c|#e8c89c|#5c3a28|#ffb020|bird wing:fold tuft eyering
''',
'Uncommon': '''
Moss Turtle|#8cb450|#c8dc90|#6a4c34|#70b838|turtle moss sprout
Leafcat|#a0d878|#f4f4dc|#58a840|#50b838|quad ear:leaf tail:leaf ruff:leaf whisk forehead
Pebble Pup|#8c8490|#a8a0a8|#6c6470|#8cb838|quad ear:flop tail:stub moss rocky
Rock Hamster|#8c8494|#ecd4b0|#6c6474|#f4a890|quad ear:round tail:none chubby rocky whisk
Cave Bat|#584c68|#74648a|#3c3248|#b078c8|bat ear:bat wing:bat fangs
Quartz Beetle|#ecdcc0|#f4ece0|#c8b090|#dcd0f4|beetle
Mini Golem|#8c8488|#a49c9c|#6c6468|#50d858|golem moss rocky
''',
'Rare': '''
Ruby Lynx|#c03c40|#f6dcc4|#7c2028|#f0304c|quad ear:lynx tail:pom spots cheekgem ruff
Sapphire Otter|#3c60d0|#dce4f8|#2c449c|#30a0ff|quad ear:round tail:wave collar whisk low
Amethyst Owl|#9454d0|#dcc4f4|#6c34a8|#b050ff|bird wing:fold tuft crestgem
Crystal Hare|#b0dcf4|#e8f6fc|#78b4dc|#60c8f8|quad ear:crystal tail:crystal small
Rune Fox|#2c8078|#e8f0ec|#1c5854|#50f0d8|quad ear:fox tail:bush ruff runes forehead
Coral Turtle|#f4c8b4|#f8dccc|#d8607c|#f88c98|turtle coral star
Tidal Seal|#4884d0|#e4ecf8|#2c60a8|#80e0ff|seal whisk runes
Mist Spirit|#c8b8f4|#e4dcfc|#a894e0|#c070f8|spirit forehead
''',
'Epic': '''
Frost Wolf|#88b4ec|#e8f2fc|#5c8cd0|#50c0ff|quad ear:fox tail:crystal ruff collargem crestice
Glacier Penguin|#3058c0|#f4f8fc|#2040a0|#70d0ff|penguin scarf crestice
Shadow Panther|#40345c|#5c4c80|#2c2244|#b050ff|quad ear:round tail:flame runes ruff forehead
Ember Salamander|#d04428|#f8a850|#90281c|#ffb428|quad ear:none tail:fire spines:fire low spotsglow
Thunder Hawk|#3458c0|#f0f0f4|#24408c|#ffc838|bird wing:bolt hawk chestgem
Lunar Deer|#5050a0|#d4d0f0|#383880|#ffe488|quad ear:deer tail:stub antler:moon tall runes ruff
Aurora Serpent|#b4ccf4|#f4e4fc|#90a8e8|#e0a0f4|serpent crest:crystal
''',
'Legendary': '''
Phoenix|#e84428|#ffb838|#a82420|#ffcc40|bird wing:flame tail:flame hawk chestgem crestfire
Storm Dragon|#4878d8|#c8e0fc|#d8b070|#40c8ff|quad dragon ear:none tail:dragon wing:dragon horn runes
Worldroot|#9c6c40|#b88454|#70482c|#40e060|tree
Sun Lion|#eec888|#fbe8c8|#f0981c|#ffb020|quad ear:round tail:sun mane:crystal forehead
Eclipse Raven|#443858|#5c4c78|#2c2440|#a860ff|bird wing:crystal halo:eclipse raven chestgem
''',
'Mythical': '''
Abyssal Leviathan|#3c68c8|#c4dcf8|#5c3cb0|#50d0ff|serpent fins bubbles runes
Seraph|#f8f0e4|#ffffff|#e0b458|#a0d8ff|quad ear:fox tail:feather wing:feather halo collargem ruff
Infernal Wyrm|#44343c|#f08428|#2c2028|#ff6c18|quad dragon ear:none tail:fire wing:dragon horn:fire chestlava runes
Genesis Kitsune|#f8f0ec|#ffffff|#f090b8|#68c050|quad ear:fox tail:nine flowers ruff:leaf forehead
Astral Griffin|#6058b0|#f4f2f8|#40388c|#a890ff|quad griffin ear:tuft tail:lion wing:crystal ruff runes
''',
'Secret': '''
Null Dragon|#383044|#504460|#221c2c|#b040ff|quad dragon ear:none tail:dragon wing:dragon horn:crystal voidcore floats
Chrono Sphinx|#e0bc84|#f0dcb4|#2c9c98|#40e0c8|quad ear:none tail:lion nemes clock collargem
Prism Hydra|#a0c0f4|#f4e8fc|#e0a8e8|#c0e0ff|hydra floats
''',
'Eternal': '''
Eternal Zenith|#e8e8f8|#ffffff|#c8b8f4|#a8dcff|quad dragon ear:none tail:dragon wing:crystal horn halo floats collargem
Aureon Prime|#fbf2dc|#ffffff|#e8b040|#ffc838|quad dragon ear:none tail:dragon wing:feather horn halo:sun floats collargem ring
'''}
PETS = []
for _r, _t in RAW.items():
    for _l in _t.strip().splitlines():
        n, a, be, d, gl, tk = _l.split('|')
        tok = {}
        for w in tk.split(): k, _, v = w.partition(':'); tok[k] = v or True
        PETS.append(dict(name=n, rarity=_r, main=a, belly=be, dark=d, second=gl, glow=gl, tok=tok, id='pet_' + n.lower().replace(' ', '_'), egg='egg_' + n.lower().replace(' ', '_'), trim=d, cloth=d, tier=3))
assert len(PETS) == 45


def face(b, p, M, w=.7, y=-.72, z=0, mouth=True, beak=False, es=1):
    t = p['tok']
    for s in (1, -1):
        if 'eyering' in t or p['name'] == 'Amethyst Owl': b.ball(.3, p['glow'] if 'eyering' in t else '#f4ecfc', M @ T(s * w * .55, y + .06, z + .08), 10, 5, sy=.35)
        b.ball(.2 * es, '#14121c', M @ T(s * w * .55, y, z + .08), 10, 6, sy=.45, sz=1.35); b.ball(.065 * es, '#ffffff', M @ T(s * w * .55 - .05, y - .09 * es, z + .19), 6, 4)
    if beak: b.hull([(s * .14, y + .1, z + q) for s in (1, -1) for q in (-.06, .1)] + [(0, y - (.38 if beak == 2 else .22), z - .08), (0, y + .05, z - .2)], '#f0a828' if 'raven' not in t else '#8c8898', M); return
    if mouth:
        b.hull([(s * .27, y + .1, z + q) for s in (1, -1) for q in (-.34, -.04)] + [(s * .2, y - .14, z + q) for s in (1, -1) for q in (-.3, -.1)], p['belly'], M)
        b.box(.15, .08, .1, '#2c1c20' if p['name'] not in ('Bunny', 'Crystal Hare') else '#f08a98', M @ T(0, y - .15, z - .09), .03)
        b.hull([(s * .1, y - .15, z - .2) for s in (1, -1)] + [(0, y - .15, z - .31), (0, y, z - .25)] , '#c84850', M)
    if 'whisk' in t: [b.box(.3, .02, .025, '#3c3030' if p['rarity'] != 'Rare' else '#ffffff', M @ T(s * .5, y - .06, z - .2 + .09 * i) @ R('Y', s * (8 - 14 * i)), .004) for s in (1, -1) for i in (0, 1)]
    if 'fangs' in t: [b.spike(.035, .11, '#ffffff', M @ T(s * .09, y - .16, z - .2) @ R('X', 180)) for s in (1, -1)]


def ears(b, p, M):
    k = p['tok'].get('ear'); c, d, be = p['main'], p['dark'], p['belly']
    def f(s):
        if k == 'flop': b.hull([(x, y, z) for x, z in ((.62, .55), (.82, .5), (1.0, -.1), (.86, -.35), (.72, -.2)) for y in (-.28, .22)], d, M)
        elif k in ('cat', 'fox', 'lynx', 'tuft'):
            h = {'cat': .55, 'fox': .8, 'lynx': .72, 'tuft': .5}[k]; m = M @ T(.46, 0, .52) @ R('Y', 16)
            b.hull([(-.26, -.12, 0), (.26, -.12, 0), (-.24, .14, 0), (.24, .14, 0), (.03, 0, h)], c, m); b.hull([(-.16, -.15, .04), (.16, -.15, .04), (.02, -.06, h * .8), (0, 0, .1)], be if k != 'cat' else '#f4a8a0', m)
            if k != 'cat': b.spike(.08, .3, d, m @ T(.03, 0, h * .72))
        elif k == 'bunny': b.leaf(1.15, .36, .2, c, M @ T(.28, .05, .5) @ R('Y', 12), belly=.6); b.leaf(.95, .2, .1, d, M @ T(.3, -.05, .56) @ R('Y', 12), belly=.6)
        elif k == 'crystal': b.crystal(.2, 1.15, p['glow'], M @ T(.28, .05, .5) @ R('Y', 12), 6, sq=.6)
        elif k == 'round': b.ball(.27, c, M @ T(.52, 0, .6), 9, 5, sy=.5); b.ball(.17, d if p['name'] != 'Rock Hamster' else p['glow'], M @ T(.52, -.1, .6), 8, 4, sy=.35)
        elif k == 'deer': b.leaf(.75, .38, .16, c, M @ T(.5, 0, .4) @ R('Y', 62)); b.leaf(.55, .22, .1, '#f4c8b4', M @ T(.55, -.06, .42) @ R('Y', 62))
        elif k == 'leaf': b.leaf(.9, .55, .18, d, M @ T(.42, 0, .5) @ R('Y', 20)); b.leaf(.6, .3, .1, '#c0e890', M @ T(.44, -.07, .56) @ R('Y', 20))
        elif k == 'bat': b.leaf(1.05, .75, .2, c, M @ T(.42, 0, .42) @ R('Y', 24)); b.leaf(.8, .5, .12, p['glow'], M @ T(.45, -.08, .48) @ R('Y', 24))
    b2 = b.M.copy()
    for s in (1, -1): b.M = b2 @ M @ S(s, 1, 1) @ M.inverted(); f(s)
    b.M = b2


def wings(b, p, M):
    k = p['tok'].get('wing'); g = {**p, 'id': 'x_x'}; c, d, gl, be = p['main'], p['dark'], p['glow'], p['belly']
    keep = b.M.copy(); b.M = keep @ M
    def f(s):
        if k == 'fold': [b.leaf(1.25 - .14 * i, .42, .14, (c, shade(c, .18), d)[i % 3], T(.72, -.1 + .14 * i, .35 - .1 * i) @ R('Y', 156 - 6 * i)) for i in range(4)]
        elif k in ('dragon', 'bat'):
            memb = {'Storm Dragon': '#2c88e8', 'Infernal Wyrm': '#e85018', 'Null Dragon': '#8430d0', 'Cave Bat': '#74587c'}[p['name']]; bone = d if p['name'] != 'Cave Bat' else c
            b.plate([(0, 0), (.35, .75), (1.5, 1.1), (1.7, .25), (1.3, .35), (1.05, -.15), (.72, .1), (.4, -.35)], .05, memb, T(.3, .3, 0), .01, facet=.1); b.tube([(.3, .28, -.05), (.65, .28, .78), (1.8, .28, 1.12), (2.02, .28, .2)], [.1, .09, .07, .01], bone); [b.tube([(.66, .27, .76), (x, .27, z)], [.05, .015], bone, n=4) for x, z in ((1.35, -.17), (.72, -.36))]
            if p['name'] != 'Cave Bat': b.spike(.07, .25, gl, T(1.8, .28, 1.1))
        else:
            n = 6; cols = {'feather': (be, shade(d, .45)), 'crystal': (mix(c, gl, .55), gl), 'bolt': (c, d), 'flame': (gl, '#f06820')}[k]
            if k == 'bolt': [b.plate(scaled(BOLT, .9), .07, gl, T(.9 + .25 * i, .18, .35 - .35 * i) @ R('Y', 60 + 22 * i), .01) for i in range(2)]
            [(b.crystal(.13, 1.5 - .12 * i, cols[i % 2], T(.35, .3, .1) @ R('Y', 24 + 20 * i), 5, sq=.5) if k == 'crystal' else b.leaf(1.6 - .13 * i, .34, .1, cols[i % 2], T(.35, .3, .1) @ R('Y', 24 + 20 * i), facet=.15)) for i in range(n)]
            b.tube([(.3, .28, 0), (.7, .24, .75), (1.0, .24, 1.15)], [.12, .11, .03], d)
    mirrored(b, lambda side: f(side)); b.M = keep


def tail(b, p, M):
    k = p['tok'].get('tail'); c, d, gl, be = p['main'], p['dark'], p['glow'], p['belly']
    up = [(0, 0, 0), (0, .5, .1), (0, .75, .55), (0, .6, 1.0)]
    if k == 'stub': b.leaf(.55, .3, .28, c, M @ R('X', -40))
    elif k == 'puff': b.ball(.27, '#ffffff' if p['name'] == 'Bunny' else c, M @ T(0, .1, .05), 8, 5)
    elif k == 'up': b.tube([Vector(q) for q in up], [.14, .15, .15, .1], c, M); b.ball(.14, d, M @ T(0, .6, 1.0), 7, 5)
    elif k == 'bush': b.leaf(1.25, .7, .62, c, M @ R('X', -42), belly=.55); b.leaf(.55, .46, .42, be if p['name'] == 'Fox' else gl, M @ R('X', -42) @ T(0, 0, .78), belly=.3)
    elif k == 'leaf': b.tube([(0, 0, 0), (0, .35, .1), (0, .45, .5)], .07, d, M); b.leaf(1.1, .65, .15, d, M @ T(0, .42, .4) @ R('Z', 60) @ R('Y', -15)); b.leaf(.9, .1, .17, '#c0e890', M @ T(0, .42, .45) @ R('Z', 60) @ R('Y', -15))
    elif k == 'pom': b.tube([(0, 0, 0), (0, .35, .3), (0, .4, .6)], .13, c, M); b.ball(.24, d, M @ T(0, .4, .75), 8, 5)
    elif k == 'wave': b.tube([(0, 0, 0), (0, .5, -.05), (0, .95, .25), (0, .95, .8), (0, .6, .95)], [.2, .24, .25, .2, .04], gl, M, facet=.3)
    elif k == 'crystal': [b.crystal(.15, l, mix(gl, '#ffffff', .25 * (i % 2)), M @ R('Z', z) @ R('X', x), 5) for i, (l, x, z) in enumerate(((1.15, -40, 0), (.85, -65, 20), (.85, -60, -25), (.7, -15, 0)))]
    elif k in ('flame', 'fire'): b.tube([(0, 0, 0), (0, .5, -.05), (0, .85, .3), (0, .75, .8)], [.18, .16, .13, .08], c if k == 'flame' else d, M); [b.leaf(l, .32, .22, q, M @ T(0, .76, .7) @ R('X', a), glow=True) for l, a, q in ((.75, 8, gl), (.55, -28, mix(gl, '#ff5010', .5) if k == 'fire' else gl), (.5, 40, gl))]
    elif k == 'dragon': b.tube([(0, 0, 0), (.1, .6, -.3), (.5, 1.0, -.45), (1.0, .8, -.4), (1.25, .35, -.35)], [.28, .22, .16, .1, .07], c, M); b.leaf(.5, .35, .12, gl, M @ T(1.22, .45, -.35) @ R('X', 82))
    elif k in ('lion', 'sun'): b.tube([(0, 0, 0), (0, .5, .0), (0, .75, .5), (0, .55, .95)], .085, c if p['name'] != 'Chrono Sphinx' else d, M); b.crystal(.2, .6, gl, M @ T(0, .55, .85))
    elif k == 'feather': [b.leaf(1.1, .32, .1, (be, shade(d, .4))[abs(i) % 2], M @ R('Z', 22 * i) @ R('X', -55)) for i in (-2, -1, 0, 1, 2)]
    elif k == 'nine': [b.leaf(1.55 - .1 * abs(i), .42, .34, (mix(d, '#ffffff', .25), d)[abs(i) % 2], M @ T(0, .1, 0) @ R('Y', 27 * i) @ R('X', -24), belly=.6) for i in range(-3, 4)]


def build_pet(b, p):
    t, c, d, be, gl = p['tok'], p['main'], p['dark'], p['belly'], p['glow']; G = {**p, 'id': 'x_x'}
    b.part('Body')
    fg = lambda m, s=.28: brooch(b, 'diamond', s, {**G, 'main': gl, 'trim': shade(d, .1)}, m, frame=True)
    def rune(pts): b.tube(pts, .035, gl, n=4, glow=True)
    if 'quad' in t:
        low, tall = 'low' in t, 'tall' in t; lg = .38 if low else .85 if tall else .58; hz = lg + 1.55 if not low else lg + 1.15; hy = -.62 if not low else -.8
        bw = .72 if 'chubby' in t else .5 if tall else .58
        b.loft([(-.75, bw * .72, .42, .18), (-.35, bw, .5, .2), (.45, bw * 1.02, .5, .2), (.8, bw * .7, .4, .18)], c, T(0, .15, lg + .38) @ R('X', -90)); b.box(bw * 1.3, .3, .7, be, T(0, -.55, lg + .36), .1)
        leg = lambda s: [(b.box(.36 if not tall else .28, .4 if not tall else .3, lg + .15, shade(c, -.06), T(bw * .72, y, lg / 2 + .07), .07), b.box(.4 if not tall else .3, .48 if not tall else .36, .22, be if p['rarity'] not in ('Common',) or 'ruff' not in t else d, T(bw * .72, y - .05, .11), .06)) for y in (-.35, .72)]
        mirrored(b, leg); H = T(0, hy, hz); hh = .62 if not tall else .5
        if 'small' in t and False: pass
        if 'dragon' in t or 'griffin' in t and False: b.tube([(0, -.35, lg + .5), (0, -.5, hz - .3)], [.4, .36], c, n=8)
        else: b.tube([(0, -.25, lg + .45), (0, hy + .1, hz - .3)], .36, c, n=8)
        w = .78 if not tall else .6
        b.loft([(-.55, w * .72, .5, .18), (-.3, w, .64, .22), (.3, w, .64, .24), (.58, w * .72, .46, .2)], c, H)
        if p['name'] in ('Chrono Sphinx',): pass
        face(b, p, H, w * .95, -.64, 0, beak=2 if 'griffin' in t else False, mouth='griffin' not in t); ears(b, p, H)
        tail(b, p, T(0, .85, lg + .5)); wings(b, p, T(0, .1, lg + .75)) if 'wing' in t else None
        if 'collar' in t: b.ring(.42, .07, '#5c3828' if p['name'] == 'Puppy' else shade(d, -.1), T(0, hy + .22, hz - .55) @ R('X', 70), 12, 5); fg(T(0, -.95, hz - .74), .26)
        if 'collargem' in t or 'chestgem' in t: fg(T(0, -.8, lg + .55), .3)
        if 'ruff' in t: [b.leaf(.5, .3, .16, d if t['ruff'] == 'leaf' and p['name'] == 'Leafcat' else be, T(0, hy + .06, hz - .5) @ R('Z', a) @ T(0, -.38, 0) @ R('X', 158)) for a in range(-75, 76, 25)]
        if 'stripes' in t: [b.box(.3, .04, .08, d, H @ T(x, -.62, .48) @ R('Y', 90) @ R('X', 0), .02) for x in (-.18, 0, .18)]; [b.box(bw * 2.08, .1, .3, d, T(0, .25 + .28 * i, lg + .68), .03) for i in range(3)]
        if 'spots' in t: [b.ball(.09, shade(be, .3) if p['name'] == 'Fawn' else d, T(s * bw * .98, .1 + .28 * i, lg + .45 + .14 * (i % 2)), 6, 4, sx=.4) for s in (1, -1) for i in range(3)]; b.box(.35, .5, .08, d, H @ T(0, -.2, .56), .03)
        if 'spotsglow' in t: [b.diamond(.16, .16, .16, gl, T(s * bw * .96, .0 + .28 * i, lg + .45 + .14 * (i % 2)), glow=True) for s in (1, -1) for i in range(3)]
        if 'wool' in t: [b.ball(.34, c, T(x, y, lg + .42 + z), 7, 5) for x, y, z in [(s * .42, y, z) for s in (1, -1) for y in (-.2, .25, .7) for z in (-.1, .28)]]; [b.ball(.3, c, H @ T(x, y, z), 7, 5) for x, y, z in ((-.5, -.25, .5), (0, -.38, .62), (.5, -.25, .5), (-.35, .25, .62), (.35, .25, .62), (0, .3, .2))]
        if 'quills' in t: [b.spike(.16, .5, (d, shade(d, .22))[(i + j) % 2], T(0, -.1 + .24 * j, lg + .45) @ R('Y', -84 + 24 * i) @ T(0, 0, .42) @ R('X', -28), n=5, sq=1) for i in range(8) for j in range(4)]; [b.spike(.17, .55, (d, shade(d, .22))[(i + j) % 2], H @ T(0, .1, 0) @ R('Y', -100 + 200 * i / 7) @ T(0, .24 * j, .5) @ R('X', -14 * j - 8), n=5, sq=1) for i in range(8) for j in range(5 if True else 0)]
        if 'rocky' in t: [b.box(.34, .3, .26, shade(c, (-.15, .12)[i % 2]), T(x, y, lg + z) @ R('Z', 20 * i), .08) for i, (x, y, z) in enumerate(((.45, .3, .7), (-.4, .1, .72), (.1, .6, .76), (-.5, .65, .4)))]; b.box(.4, .36, .16, shade(c, -.15), H @ T(-.1, .0, .6), .06)
        if 'moss' in t: [b.ball(.24, gl, M, 7, 4, sz=.45) for M in (H @ T(.15, -.1, .68), H @ T(-.15, .15, .64), T(-.3, .8, lg + .88))]
        if 'forehead' in t: fg(H @ T(0, -.66, .42), .26)
        if 'cheekgem' in t: [b.crystal(.1, .45, gl, H @ T(s * .68, -.3, -.15) @ R('Y', s * a), 5) for s in (1, -1) for a in (110, 145)]
        if 'crestice' in t: fan(b, 'crystal', 5, .36, 110, {**G, 'main': gl, 'second': '#ffffff'}, H @ T(0, -.2, .45), .1)
        if 'runes' in t: [rune([(s * (bw + .03), .0, lg + .2), (s * (bw + .04), .2, lg + .55), (s * (bw + .04), .45, lg + .3), (s * (bw + .03), .65, lg + .6)]) for s in (1, -1)]
        if 'spines' in t: [b.leaf(.5 - .04 * abs(i - 1), .3, .14, gl if i % 2 else '#ff7420', T(0, -.55 + .32 * i, lg + (.95 if i > 0 else 1.55)) @ R('X', -20), glow=i % 2 == 1) for i in range(5)]
        if 'antler' in t: mirrored(b, lambda s: (b.horn([(.22, hy, hz + .45), (.55, hy, hz + .8), (.5, hy, hz + 1.35)], .09, '#c8c4ec'), b.horn([(.42, hy, hz + .7), (.85, hy, hz + .85), (.95, hy, hz + 1.2)], .07, '#c8c4ec'), b.plate(scaled(starline(4, .5, .4), .28), .06, gl, T(.9, hy, hz + .55), .01))); b.crescent(.26, .16, gl, T(0, hy, hz + 1.25) @ R('Y', -60), -60, 200, .06, glow=True)
        if 'dragon' in t:
            hc = {'fire': '#ffa020', 'crystal': gl}.get(t['horn'], d)
            mirrored(b, lambda s: (b.horn([(.3, hy + .1, hz + .45), (.6, hy + .25, hz + .8), (.55, hy + .1, hz + 1.25)], .16, hc), b.spike(.12, .4, hc if t['horn'] != True else be, T(.68, hy + .1, hz) @ R('Y', 75))))
            [b.spike(.12, .34, hc, T(0, -.1 + .3 * i, lg + .85) @ R('X', -20)) for i in range(4)]; b.spike(.12, .4, hc, H @ T(0, -.1, .5))
        if 'chestlava' in t: [b.diamond(.36, .34, .2, (gl, '#ffb030')[i % 2], T(0, -.78 + .03 * i, lg + .2 + .24 * i), glow=True) for i in range(3)]
        if 'voidcore' in t: b.ring(.24, .06, gl, T(0, -.78, lg + .5), 14, 5, glow=True); b.ball(.2, '#08040c', T(0, -.74, lg + .5), 9, 5, sy=.4)
        if 'mane' in t: [b.leaf(.8, .44, .2, ('#f09018', '#ffc040')[(i + j) % 2], H @ T(0, .1 + .22 * j, 0) @ R('Y', i * 30) @ T(0, 0, .5), facet=.3) for i in range(12) for j in (0, 1)]
        if 'nemes' in t:
            b.loft([(-.62, .98, .3, .1, 0, .2), (.3, .9, .5, .2, 0, .16), (.74, .6, .5, .2, 0, 0)], d, H)
            mirrored(b, lambda s: (b.hull([(x, y, z) for x, z in ((.62, .3), (.98, .25), (1.02, -.9), (.5, -.95)) for y in (-.5, -.25)], d, H), [b.box(.42, .28, .07, '#f0c050', H @ T(.8, -.39, -.72 + .24 * i), .01) for i in range(5)])); b.box(1.3, .12, .14, '#f0c050', H @ T(0, -.62, .42), .03); fg(H @ T(0, -.7, .52), .3)
        if 'clock' in t: C = T(0, 1.0, 2.4); b.ring(1.05, .09, '#e0a840', C, 24, 4); [b.box(.07, .08, .2, '#ffe080', C @ R('Y', a) @ T(0, 0, .85), .01, glow=True) for a in range(0, 360, 30)]; gear(b, .34, .12, '#c89040', C @ T(1.15, 0, .5)); gear(b, .3, .12, '#c89040', C @ T(-1.15, 0, -.3))
        if 'halo' in t: b.ring(.55, .045, '#ffd860', T(0, hy, hz + 1.3) @ R('X', 80), 24, 4, glow=True) if t['halo'] is True else (b.ring(.95, .05, '#ffc838', T(0, .35, hz + .25), 26, 4), [b.spike(.1, .45, '#f0b038', T(0, .35, hz + .25) @ R('Y', a) @ T(0, 0, .95)) for a in range(-90, 91, 30)])
        if 'ring' in t: b.ring(1.45, .035, '#ffd860', T(0, .2, 1.3) @ R('Y', 14) @ R('X', 78), 32, 4, glow=True)
        if 'flowers' in t:
            for M in (H @ T(-.35, -.35, .6), H @ T(0, -.42, .66), H @ T(.35, -.35, .6), T(.55, -.2, lg + .7)): [b.leaf(.2, .17, .05, '#f890b8', M @ R('Y', a * 72)) for a in range(5)]; b.ball(.06, '#ffe080', M @ T(0, -.05, 0), 6, 4)
        if 'griffin' in t: [b.leaf(.45, .3, .14, be, H @ T(0, 0, .2) @ R('Z', a) @ T(0, .45, 0) @ R('X', 160)) for a in range(-80, 81, 32)]; fan(b, 'spike', 3, .5, 70, {**G, 'trim': '#e4e0f0'}, H @ T(0, 0, .5))
        if 'floats' in t: floats(b, 6, 1.8, .36, {**G, 'main': gl, 'second': '#ffffff'}, T(0, .2, 1.8), flat=.5)
    elif 'bird' in t or 'penguin' in t or 'bat' in t:
        pg = 'penguin' in t; r = .85 if not 'bat' in t else .62; zc = 1.0 if 'bat' not in t else .95
        b.loft([(zc - .75, r * .55, r * .5, .2), (zc - .35, r, r * .85, .3), (zc + .3, r * .95, r * .8, .3), (zc + .7, r * .6, r * .5, .25)], c); H = T(0, -.08, 1.95 if 'bat' not in t else 1.72)
        b.loft([(-.55, .62, .5, .22), (-.2, .84, .66, .26), (.35, .8, .64, .26), (.62, .45, .4, .2)], c, H)
        b.hull([(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, -.68, 1.35), (.62, -.7, .9), (.35, -.66, .4), (.2, -.8, .9))], be, T(0, -.06 if 'bat' not in t else .18, 0))
        if 'owl' in p['id'] or p['name'] in ('Owl', 'Amethyst Owl'): [b.leaf(.34, .28, .08, mix(be, d, .25), T(-.3 + .3 * i + (.15 if j else 0), -.84, 1.3 - .28 * j) @ R('X', 176)) for j in range(3) for i in range(3 - j % 2)]
        if pg: b.hull([(s * x, -.68, z) for s in (1, -1) for x, z in ((.55, .28), (.62, -.1), (.3, -.45), (.1, .1))] + [(0, -.6, 0)], be, H); [b.leaf(1.1, .42, .18, c, T(s * .75, 0, 1.35) @ R('Y', s * 150)) for s in (1, -1)]
        face(b, p, H, .8, -.68, 0, beak='bat' not in t and (2 if 'hawk' in t or 'raven' in t else 1), mouth='bat' in t); ears(b, p, H)
        [b.box(.4, .55, .16, '#f0a828' if 'bat' not in t and 'raven' not in t else d, T(s * .34, -.2, .1), .05) for s in (1, -1)]; [b.box(.18, .18, .3, '#f0a828' if 'bat' not in t and 'raven' not in t else d, T(s * .34, -.05, .25), .03) for s in (1, -1)]
        if 'wing' in t: wings(b, p, T(0, -.05, 1.15))
        if 'tuft' in t: [b.leaf(.75, .36, .2, d, H @ T(s * .3, -.3, .42) @ R('Y', s * 52)) for s in (1, -1)]
        if 'crestgem' in t: b.crystal(.14, .5, gl, H @ T(0, -.35, .5))
        if 'crestice' in t: fan(b, 'crystal', 5, .38, 120, {**G, 'main': gl, 'second': '#ffffff'}, H @ T(0, -.15, .45), .1)
        if 'scarf' in t: b.loft([(1.3, .84, .74, .25), (1.5, .86, .76, .25)], gl); brooch(b, 'snow', .36, {**G, 'main': '#ffffff', 'second': '#ffffff', 'trim': '#4890e0'}, T(0, -.86, 1.3)); [b.crystal(.13, .8, mix(gl, '#ffffff', .2), T(s * .85, .1, 1.45) @ R('Y', s * 125), 5) for s in (1, -1)]
        if 'chestgem' in t: fg(T(0, -.84, 1.05), .36)
        if 'hawk' in t or 'raven' in t: fan(b, 'gold', 4, .55, 80, {**G, 'trim': gl if 'hawk' in t else d}, H @ T(0, .05, .45) @ R('X', -25))
        if 'crestfire' in t: fan(b, 'gold', 5, .6, 110, {**G, 'trim': '#ff8420'}, H @ T(0, .1, .45) @ R('X', -15))
        if t.get('tail') == 'flame': [b.leaf(1.5 - .2 * abs(i), .36, .12, (gl, '#f06020')[abs(i) % 2], T(0, .6, .6) @ R('Z', 20 * i) @ R('X', -80 - 8 * (i % 2))) for i in (-2, -1, 0, 1, 2)]
        if 'halo' in t: b.ring(.95, .08, '#ffb030', H @ T(0, .5, .3), 26, 5, glow=True); b.ring(1.25, .025, '#e0a840', H @ T(0, .4, .2) @ R('Y', 16) @ R('X', 76), 28, 4)
    elif 'turtle' in t:
        sh = d; b.loft([(.45, 1.05, 1.2, .4), (.62, 1.12, 1.28, .42), (1.1, .86, 1.0, .4), (1.42, .42, .5, .22)], sh, T(0, .3, 0)); b.loft([(.34, .92, 1.08, .36), (.5, .98, 1.12, .38)], be, T(0, .3, 0))
        [b.lathe([(.34, 0), (.3, .07), (.2, .1)], 6, shade(sh, .18), T(.3 * 0 + x, .3 + y, z) @ R('Y', ax) @ R('X', ay)) for x, y, z, ax, ay in ((0, 0, 1.38, 0, 0), (.72, 0, 1.1, 48, 0), (-.72, 0, 1.1, -48, 0), (0, .8, 1.1, 0, -45), (.55, -.62, 1.06, 34, 34), (-.55, -.62, 1.06, -34, 34))]
        [b.box(.46, .55, .55, c, T(s * .72, y, .28) @ R('Z', s * 12), .12) for s in (1, -1) for y in (-.5, 1.05)]; H = T(0, -1.25, 1.15); b.tube([(0, -.6, .7), (0, -1.1, 1.0)], .32, c, n=8); b.loft([(-.45, .5, .42, .18), (-.2, .66, .55, .24), (.25, .64, .54, .24), (.48, .4, .34, .18)], c, H); face(b, p, H, .68, -.55, .05, mouth=False); b.tube([(-.14, -.57, -.16), (0, -.59, -.22), (.14, -.57, -.16)], .022, '#40302c', H, n=4)
        if 'moss' in t: b.loft([(1.18, .84, .98, .36), (1.4, .7, .8, .3), (1.52, .36, .4, .18)], gl, T(0, .3, 0)); [b.ball(.2, gl, T(.84 * math.cos(a), .3 + .98 * math.sin(a), 1.1), 7, 4, sz=.9) for a in [i * .7 for i in range(9)]]
        if 'sprout' in t: b.tube([(0, .3, 1.45), (0, .3, 1.75)], .05, '#58a030'); [b.leaf(.5, .32, .08, '#88d048', T(0, .3, 1.72) @ R('Y', a)) for a in (-62, 0, 62)]
        if 'coral' in t:
            for x, y, h in ((-.35, .5, 1), (.35, .2, .85), (.1, .9, .7)): b.tube([(x, y, 1.2), (x, y, 1.4 + h * .5)], [.12, .09], gl); [b.tube([(x, y, 1.5), (x + s * .26, y, 1.65), (x + s * .28, y, 1.6 + h * .4)], [.08, .07, .05], gl) for s in (1, -1)]
            [b.lathe([(.16, 0), (.2, .36), (.12, .34)], 8, '#a070d8', T(x, y, z) @ R('Y', a)) for x, y, z, a in ((-.8, .0, 1.05, -35), (-.7, .7, 1.05, -30))]; b.plate(scaled(OUT['star'], .6), .14, '#ffc040', T(0, -.5, 1.18) @ R('X', -42), .04)
    elif 'beetle' in t:
        b.loft([(-.9, .4, .25, .15), (-.3, .78, .5, .3), (.5, .78, .5, .3), (.95, .35, .25, .15)], c, T(0, .25, .75) @ R('X', -90)); b.loft([(.85, .8, .95, .3), (1.2, .62, .75, .3), (1.36, .25, .35, .1)], '#dcd0e4', T(0, .4, 0)); [b.crystal(.2 if i else .3, l, mix(gl, '#ffffff', .3 * (i % 2)), T(x, y, 1.05) @ R('Y', a) @ R('X', -12), facet=.4) for i, (x, y, l, a) in enumerate(((0, .45, 1.35, 0), (.35, .4, .95, 24), (-.35, .4, .95, -24), (0, .95, .8, 0), (.25, .05, .6, 15)))]
        H = T(0, -.95, .95); b.loft([(-.45, .45, .4, .18), (-.1, .62, .5, .22), (.3, .55, .45, .2), (.46, .3, .25, .1)], c, H); face(b, p, H, .62, -.5, .05, mouth=False); b.tube([(-.1, -.5, -.18), (0, -.52, -.23), (.1, -.5, -.18)], .02, '#40302c', H, n=4)
        mirrored(b, lambda s: ([b.horn([(.55, y, .7), (1.05, y, .75), (1.15, y, .02)], .11, d) for y in (-.3, .25, .8)], b.horn([(.2, -1.0, 1.35), (.35, -1.15, 1.75), (.6, -1.3, 1.7)], .07, d)))
    elif 'golem' in t:
        b.box(1.15, .85, .95, c, T(0, 0, 1.0), .16); H = T(0, 0, 1.95); b.box(1.35, 1.0, .95, shade(c, .08), H, .16); b.box(.6, .5, .2, shade(c, -.1), H @ T(.1, 0, .55), .06)
        face(b, p, H, .7, -.52, .05, mouth=False); b.tube([(-.16, -.52, -.16), (0, -.53, -.24), (.16, -.52, -.16)], .025, '#2c2428', H, n=4)
        mirrored(b, lambda s: (b.box(.42, .46, .45, d, T(.78, 0, 1.25), .1), b.box(.56, .62, .66, shade(c, .05), T(.98, -.08, .78), .16), b.box(.5, .62, .55, d, T(.34, 0, .28), .12))); cutgem(b, OUT['diamond'], .42, .3, gl, T(0, -.48, 1.05)); [b.ball(.24, '#80b030', M, 7, 4, sz=.5) for M in (H @ T(-.5, -.1, .46), H @ T(-.6, .2, .4), T(.8, 0, 1.52), T(-.82, .1, 1.5))]
    elif 'seal' in t:
        b.tube([(0, 1.45, .35), (0, .9, .42), (0, .2, .62), (0, -.35, 1.1), (0, -.5, 1.6)], [.18, .42, .68, .62, .5], c, n=10); H = T(0, -.55, 1.95); b.loft([(-.5, .5, .48, .2), (-.15, .72, .6, .26), (.3, .66, .56, .26), (.55, .36, .32, .15)], c, H); b.hull([(s * x, y, z) for s in (1, -1) for x, y, z in ((.3, -1.0, 1.5), (.5, -.9, 1.0), (.4, -.6, .3), (.1, -1.08, 1.1))], be); face(b, p, H, .72, -.6, .05)
        mirrored(b, lambda s: (b.leaf(.9, .45, .16, d, T(.55, -.3, .7) @ R('Y', 125)), b.leaf(.75, .4, .14, d, T(.05, 1.4, .38) @ R('Z', -50) @ R('X', -70)))); [rune([(s * .68, .1, .6), (s * .7, .0, .9), (s * .62, .3, 1.0), (s * .6, .5, .7)]) for s in (1, -1)]
    elif 'spirit' in t:
        b.part('Body'); [b.ball(r, c if i % 2 else shade(c, .15), T(x, y, z), 10, 7) for i, (x, y, z, r) in enumerate(((0, 0, 1.9, .8), (.65, .1, 1.75, .52), (-.65, .1, 1.75, .52), (.4, .1, 2.4, .5), (-.35, .1, 2.45, .52), (0, .2, 2.6, .5)))]; b.tube([(0, 0, 1.4), (.05, 0, .9), (.3, .05, .55), (.1, .05, .25), (-.35, 0, .2)], [.6, .42, .3, .2, .03], c, n=9); face(b, p, T(0, -.05, 1.85), .7, -.74, .05, mouth=False); b.hull([(-.1, -.85, 1.68), (.1, -.85, 1.68), (0, -.85, 1.57), (0, -.7, 1.65)], '#8040a0'); fg(T(0, -.72, 2.38) @ R('X', -12), .36); [b.ball(r, be, T(x, 0, z), 7, 5) for x, z, r in ((1.3, 1.2, .16), (-1.35, 2.3, .18), (-1.1, .9, .12))]; [b.crescent(.34, .16, d, T(s * .8, -.38, 1.6) @ S(s, 1, 1), 0, 280, .06) for s in (1, -1)]
    elif 'serpent' in t:
        pts = [(1.2 * math.cos(a) * (1 - .1 * i / 10), .55 + .75 * math.sin(a), .32 + .02 * i) for i, a in enumerate([-.3 + i * .62 for i in range(11)])]; b.tube([(1.75, -.35, .25)] + pts + [(.2, -.1, .75), (0, -.3, 1.3), (0, -.3, 1.85)], [.05] + [.2 + .016 * i for i in range(11)] + [.4, .38, .36], c, n=9, facet=.2)
        H = T(0, -.4, 2.25); b.loft([(-.48, .52, .46, .2), (-.15, .74, .6, .26), (.3, .68, .56, .26), (.55, .36, .32, .15)], c, H); face(b, p, H, .74, -.6, 0); b.hull([(s * x, y, z) for s in (1, -1) for x, y, z in ((.24, -.64, 1.85), (.3, -.62, 1.3), (.26, -.48, .8), (.05, -.74, 1.3))], be)
        if 'fins' in t: mirrored(b, lambda s: ([b.leaf(.85 - .12 * i, .3, .08, (gl, d)[i % 2], H @ T(.6, .1, .1) @ R('Y', 30 + 32 * i)) for i in range(3)], b.leaf(.9, .5, .1, d, T(1.5, -.25, .3) @ R('Y', 20 + 0) @ R('X', 20)))); fan(b, 'petal', 4, .55, 100, {**G, 'main': d, 'second': gl}, H @ T(0, .1, .45)); [b.ball(r, '#90e0ff', T(x, -.4, z), 8, 5) for x, z, r in ((1.2, 2.0, .15), (1.4, 2.5, .1), (-1.2, 2.3, .13))]; rune([(-.9, -.3, .5), (-.5, -.42, .35), (-.1, -.45, .5)])
        else: fan(b, 'crystal', 5, .5, 130, {**G, 'main': '#90e0e8', 'second': '#e890e8'}, H @ T(0, .1, .4), .1); [b.crystal(.14, .55, ('#e890e8', '#90e8d8', '#a0a8ff')[i % 3], T(0, .1, 1.1 + .35 * i) @ R('X', -65), 5) for i in range(4)]; [b.crystal(.16, .7, ('#e890e8', '#90a8ff')[i % 2], T(x, y, .5) @ R('Y', a), 5) for i, (x, y, a) in enumerate(((1.25, .4, 25), (-1.2, .5, -25), (.5, 1.3, 10), (-.6, 1.3, -10)))]; fg(T(0, -.74, 1.5), .3)
    elif 'tree' in t:
        b.loft([(0, .75, .7, .25), (.35, .55, .5, .2), (1.0, .5, .45, .18)], d); H = T(0, 0, 1.45); b.box(1.25, 1.0, 1.05, c, H, .14); face(b, p, H, .7, -.52, .05, mouth=False); b.hull([(-.12, -.53, -.18), (.12, -.53, -.18), (0, -.53, -.32), (0, -.45, -.2)], '#802c20', H); cutgem(b, OUT['diamond'], .4, .3, gl, T(0, -.55, .62))
        [b.horn([(.4 * math.cos(a), .4 * math.sin(a), .3), (.8 * math.cos(a), .8 * math.sin(a), .15), (1.2 * math.cos(a), 1.2 * math.sin(a), 0)], .2, d) for a in range(6)]; [b.ball(r, ('#48a038', '#68bc48')[i % 2], T(x, y, z), 8, 6, sz=.8) for i, (x, y, z, r) in enumerate(((0, .1, 2.5, .8), (.75, .1, 2.2, .55), (-.75, .1, 2.2, .55), (.4, -.35, 2.45, .5), (-.4, -.35, 2.45, .5), (0, .5, 2.2, .6)))]; [b.bicrystal(.13, .55, gl, T(x, -.45, z)) for x, z in ((-1.1, 1.75), (1.15, 1.8), (-.7, 2.85), (.1, 3.2), (1.0, 2.65), (-1.2, .5), (1.25, .55))]; mirrored(b, lambda s: b.horn([(.55, -.1, 1.0), (1.0, -.2, .9), (1.1, -.35, 1.3)], .13, c))
    elif 'hydra' in t:
        b.loft([(-.8, .5, .4, .18), (-.3, .8, .55, .22), (.5, .8, .55, .22), (.85, .45, .4, .18)], c, T(0, .25, .95) @ R('X', -90)); [b.box(.42, .46, .7, c, T(s * .6, y, .35), .08) for s in (1, -1) for y in (-.35, .8)]; fg(T(0, -.72, 1.0), .5)
        for x, hc, top, cr in ((-1.0, '#e0a0f0', 1.95, '#c060f0'), (1.0, '#f8d890', 1.95, '#ffb040'), (0, c, 2.6, '#60a0ff')): b.tube([(x * .4, -.2, 1.1), (x * .8, -.45, 1.5), (x, -.5, top - .3)], [.36, .32, .3], hc, n=8); H = T(x, -.55, top) @ S(.72 if x else .82); b.loft([(-.48, .5, .46, .2), (-.15, .74, .62, .26), (.3, .68, .56, .26), (.55, .36, .32, .15)], hc, H); face(b, p, H, .74, -.62, 0); fan(b, 'crystal', 4, .5, 130, {**G, 'main': cr, 'second': '#ffffff'}, H @ T(0, .1, .4), .1)
        [b.crystal(.2, .9, q, T(x, 1.0, .9) @ R('Y', a) @ R('X', -45), 5) for x, a, q in ((0, 0, '#60d0f0'), (.4, 35, '#f090d0'), (-.4, -35, '#a080f8'))]; floats(b, 7, 1.8, .36, {**G, 'main': '#a0e0ff', 'second': '#ffa0f0'}, T(0, .2, 1.8), flat=.5)


# ------------------------------------------------------------- eggs ------
def eggprof(z):
    """Radius of the egg at height z (0..2.6)."""
    f = max(0, min(1, z / 2.6)); return 1.0 * (math.sin(math.pi * f ** .82)) ** .62 if 0 < f < 1 else 0


def epos(a, z, o=0):
    """Matrix on the shell: -Y outwards, +Z up. a=0 is the front."""
    r = eggprof(z) + o; dz = (eggprof(z + .05) - eggprof(z - .05)) / .1
    return R('Z', a) @ T(0, -r, z) @ R('X', -math.degrees(math.atan(dz)) * -1)


def build_egg(b, p):
    n, c, d, be, gl, t, r = p['name'], p['main'], p['dark'], p['belly'], p['glow'], p['tok'], p['rarity']; b.part('Egg')
    G = {**p, 'id': 'x_x', 'main': gl}
    shell = lambda col, facet=.25, k=1, **kw: b.lathe([(max(eggprof(z) * k, .02), z) for z in (0, .08, .3, .65, 1.05, 1.45, 1.85, 2.2, 2.45, 2.57, 2.6)], 14, col, facet=facet, **kw)
    lay = lambda rows, l, w, cols, off=0, tilt=168: [b.leaf(l, w, .12, cols[(i + j) % len(cols)], epos(360 * (i + .5 * (j % 2)) / m, z, off) @ R('X', tilt), facet=.15) for j, (z, m) in enumerate(rows) for i in range(m)]
    dots = lambda col, rr=.16: [b.ball(rr * (1 + .3 * (i % 2)), col, epos(a, z, -.02), 9, 4, sy=.3) for i, (a, z) in enumerate(((-35, 1.7), (20, 2.0), (35, 1.3), (-15, 1.15), (70, 1.75), (-75, 1.3), (110, 1.2), (-120, 1.8), (160, 1.4)))]
    cat = lambda col, inn, h=.6: [(b.hull([(-.25, -.1, 0), (.25, -.1, 0), (-.22, .12, 0), (.22, .12, 0), (.05, 0, h)], col, T(s * .48, 0, 2.1) @ S(s, 1, 1) @ R('Y', 20)), b.hull([(-.15, -.13, .04), (.15, -.13, .04), (.04, -.05, h * .8), (0, 0, .1)], inn, T(s * .48, 0, 2.1) @ S(s, 1, 1) @ R('Y', 20))) for s in (1, -1)]
    paw = lambda col, s, M: (b.ball(.3 * s, col, M, 9, 4, sy=.25, sz=.85), [b.ball(.12 * s, col, M @ T(x * s, 0, z * s), 7, 4, sy=.5, sz=1.3) for x, z in ((-.32, .25), (-.12, .42), (.12, .42), (.32, .25))])
    rocks = lambda cols: [b.lathe([(.36, 0), (.33, .1), (.2, .16)], 6, cols[(i + j) % len(cols)], epos(360 * (i + .5 * (j % 2)) / m, z, -.04) @ R('X', 90), facet=.2) for j, (z, m) in enumerate(((.35, 7), (.9, 9), (1.45, 9), (1.95, 7), (2.35, 4))) for i in range(m)]
    if r in ('Common', 'Uncommon'):
        if n == 'Puppy': shell('#f0e4cc'); paw(d, 1, epos(0, 1.3)); [paw(d, .5, epos(a, z)) for a, z in ((-48, 2.0), (48, 2.0), (-62, .8), (62, .9), (180, 1.5), (130, 1), (-130, 1.2))]
        elif n == 'Kitten': shell(c); [b.leaf(.85, .2, .06, d, epos(a, z, .0) @ R('Y', 90 * s)) for z in (.6, 1.1, 1.6, 2.05) for a, s in ((-55, 1), (55, -1), (150, 1))]
        elif n == 'Bunny': shell('#e8e0e8'); [(b.leaf(.95, .36, .1, '#ffffff', T(s * .2, -.72, 1.75) @ R('X', -25) @ R('Y', s * 10), belly=.6), b.leaf(.75, .2, .1, d, T(s * .21, -.79, 1.8) @ R('X', -25) @ R('Y', s * 10), belly=.6), b.ball(.3, '#f4b0b8', epos(s * 50, .7), 9, 4, sy=.25)) for s in (1, -1)]; b.ball(.3, '#ffffff', epos(0, .75, .05), 8, 5, sy=.5); b.ball(.42, '#f8f4f8', epos(0, 1.35), 10, 4, sy=.3)
        elif n == 'Lamb': shell('#f4e8d4'); [b.ball(.34, ('#f8eedc', '#efe0c8')[(i + j) % 2], epos(360 * (i + .5 * (j % 2)) / m, z, -.08), 7, 5) for j, (z, m) in enumerate(((.4, 8), (.85, 10), (1.3, 10), (1.75, 8), (2.15, 6), (2.45, 3))) for i in range(m)]
        elif n == 'Hedgehog': shell(d); [b.spike(.15, .36, '#e0ac74', epos(360 * (i + .5 * (j % 2)) / m, z, -.06) @ R('X', 55), sq=.8) for j, (z, m) in enumerate(((.45, 7), (.95, 9), (1.45, 8), (1.9, 7), (2.3, 4))) for i in range(m)]
        elif n == 'Fox': shell(c); cat(c, '#fbe8d0'); [b.leaf(.8, .6, .12, '#fbe8d0', epos(a, .7, .0) @ R('X', -10), belly=.35) for a in range(-180, 180, 30)]
        elif n == 'Fawn': shell(c); dots('#fbe8d0'); [b.leaf(.7, .6, .12, '#fbe8d0', epos(a, .6) @ R('X', -12), belly=.35) for a in range(-180, 180, 30)]
        elif n in ('Owl',): shell(d); lay(((.9, 9), (1.3, 10), (1.7, 9), (2.1, 8)), .55, .42, (c, shade(c, -.2), shade(c, .15))); [b.leaf(.85, .42, .14, be, epos(s * 20, 2.25, .0) @ R('Y', s * 140)) for s in (1, -1)]
        elif n == 'Moss Turtle': shell('#54702c'); [b.lathe([(.42, 0), (.38, .08), (.25, .12)], 6, '#7a9838', epos(a, z, -.03) @ R('X', 90)) for a, z in ((0, 1.35), (52, 1.1), (-52, 1.1), (30, 1.95), (-30, 1.95), (100, 1.4), (-100, 1.4), (180, 1.3))]; [b.ball(.3, '#88c030', epos(a, z, -.05), 7, 5, sy=.5) for a, z in ((0, 2.45), (60, 2.35), (-60, 2.35), (150, 2.35), (75, .8), (-70, .85), (-50, .75), (55, .65))]; [b.leaf(.6, .6, .12, '#d8c890', epos(a, .1), belly=.35) for a in range(-180, 180, 40)]
        elif n == 'Leafcat': shell('#a8ecc0'); cat('#a8ecc0', '#50b850'); [b.leaf(l, w, .08, '#70c838', epos(a, z, .03) @ R('Y', q)) for a, z, l, w, q in ((0, 1.2, .9, .55, 15), (40, .9, .6, .36, 30), (-45, .8, .6, .36, -55), (70, 1.0, .5, .3, 40))]; b.tube([epos(a, .75 + .1 * math.sin(a / 20), .05).to_translation() for a in range(-60, 76, 15)], .05, '#4c9a30')
        elif n == 'Cave Bat': shell('#5c4c6c'); [b.plate([(0, .1), (.25, .3), (.95, .55), (.85, .05), (.62, .12), (.45, -.25), (.2, -.05), (0, -.45)], .1, '#9c68b8', epos(s * 24, 1.35, .12) @ S(s, 1, 1) @ T(-.34, 0, 0), .02) for s in (1, -1)]; b.leaf(.7, .2, .12, '#9c68b8', epos(0, 1.15, .12))
        elif n == 'Quartz Beetle': shell('#dcd4dc'); [b.crystal(.17, .65, '#c898ec', epos(a, z, -.1) @ R('X', x) @ R('Y', 0), 5) for a, z, x in ((0, 2.5, 20), (55, 2.1, 40), (-55, 2.1, 40), (60, .6, 35), (-60, .6, 35), (85, .5, 50), (-85, .8, 50), (180, 1.5, 50))]; cutgem(b, OUT['diamond'], .5, .2, '#c898ec', epos(0, 1.3, .04))
        else:
            shell('#3c5c20' if n == 'Mini Golem' else '#5c5460'); rocks(('#8c8488', '#787074') if n == 'Mini Golem' else ('#a49c9c', '#888084') if n == 'Pebble Pup' else ('#5c5868', '#e0b480', '#747080'))
            if n == 'Mini Golem': [b.crystal(.14 if z < 2.4 else .2, .5, '#68e040', epos(a, z, -.08) @ R('X', 25), 5) for a, z in ((0, 2.5), (48, 1.7), (-48, 1.6), (180, 1.6))]
            if n == 'Pebble Pup': b.lathe([(.58, 0), (.52, .14)], 10, '#5c5458', epos(0, 1.25, 0) @ R('X', 90)); paw('#d8d0c8', .8, epos(0, 1.15, .18))
        return
    # Rare and above: faceted jewel egg with metal band, themed ornaments
    jewel = {'Ruby Lynx': '#d01c30', 'Mist Spirit': '#c0b4dc', 'Rune Fox': '#187060', 'Coral Turtle': '#f07878', 'Phoenix': '#c82818', 'Worldroot': '#3c7030', 'Sun Lion': '#f0a030', 'Seraph': '#f4e8f4', 'Genesis Kitsune': '#f088b0', 'Astral Griffin': '#3c2c98', 'Chrono Sphinx': '#2c9080', 'Eternal Zenith': '#d8e0fc', 'Aureon Prime': '#f8ecd0', 'Aurora Serpent': '#90b8e8', 'Infernal Wyrm': '#40303c', 'Null Dragon': '#30203c', 'Lunar Deer': '#2c3088', 'Glacier Penguin': '#2450c8', 'Prism Hydra': '#b0a0f0', 'Tidal Seal': '#1c98b0', 'Crystal Hare': '#90d8e4', 'Ember Salamander': '#8c2424'}.get(n, c)
    shell(jewel, .55)
    silver = n in ('Sapphire Otter', 'Crystal Hare', 'Rune Fox', 'Tidal Seal', 'Mist Spirit', 'Frost Wolf', 'Shadow Panther', 'Lunar Deer', 'Aurora Serpent', 'Eternal Zenith', 'Glacier Penguin', 'Null Dragon')
    mt = '#b8b8cc' if silver else '#d8a450'
    if n == 'Null Dragon': mt = '#585068'
    if r in ('Rare', 'Epic'):
        zb = .85; b.lathe([(eggprof(zb) + .03, zb - .13), (eggprof(zb) + .08, zb), (eggprof(zb + .13) + .03, zb + .13)], 16, mt)
        bow = {'Ruby Lynx': '#c0182c', 'Ember Salamander': '#c02828', 'Coral Turtle': '#f490a0', 'Crystal Hare': '#90d4e8', 'Aurora Serpent': '#c090e8', 'Frost Wolf': '#98c4ec', 'Mist Spirit': '#b894e4'}.get(n, mix(jewel, gl, .3))
        for s in (1, -1): b.hull([(s * x, y, z) for x, y, z in ((.04, -1.12, .5), (.42, -1.2, .7), (.46, -1.12, .38), (.42, -.98, .55), (.04, -1.0, .45))], bow); b.plate([(.02 * s, 0), (.2 * s, 0), (.42 * s, -.38), (.24 * s, -.34), (.14 * s, -.46)], .08, shade(bow, -.15), T(0, -1.05, .45) @ R('X', 14), .01)
        b.box(.17, .2, .17, shade(bow, .15), T(0, -1.13, .5), .04); k = {'Glacier Penguin': 'snow', 'Thunder Hawk': 'bolt', 'Lunar Deer': 'round'}.get(n, 'diamond'); brooch(b, k, .42, {**G, 'trim': mt, 'second': '#ffffff' if k == 'snow' else gl}, T(0, -1.06, .92))
    else:
        for s in range(-3, 4): b.leaf(.85 - .07 * abs(s), .32, .14, mt if s % 2 == 0 else shade(mt, -.2), epos(s * 24, .22, .03) @ R('Y', s * -9), curve=0); 
        for a in range(100, 261, 32): b.leaf(.6, .32, .14, mt, epos(a, .22, .03))
        brooch(b, 'diamond', .5, {**G, 'trim': shade(mt, .2)}, epos(0, .95, .14)); b.lathe([(.5, 0), (.56, .08), (.4, .2)], 12, mt)
        if n not in ('Null Dragon', 'Sun Lion', 'Chrono Sphinx', 'Worldroot', 'Genesis Kitsune'): fan(b, 'gold', 3, .42, 90, {**G, 'trim': mt}, T(0, -.22, 2.3)); b.crystal(.11, .5, gl, T(0, -.2, 2.42), 5)
    wing = lambda cols, l=1.15, m=5, z=1.3, lean=28, w=.3: mirrored(b, lambda s: [b.leaf(l * (1 - .1 * i), w, .1, cols[i % len(cols)], T(.82, -.15, z - .14 * i) @ R('Y', lean + 20 * i), facet=.15) for i in range(m)])
    sidecry = lambda col, z=.5: mirrored(b, lambda s: [b.crystal(.11, l, mix(col, '#ffffff', .2 * (i % 2)), T(.88, -.1, z) @ R('Y', a), 5) for i, (l, a) in enumerate(((.75, 24), (.55, 52), (.45, 80)))])
    swirl = lambda col, rr=.1, turns=1.4, z0=1.1, z1=2.4, glow=False: b.tube([epos(a, z0 + (z1 - z0) * i / 20, .04).to_translation() for i, a in [(i, -120 + 360 * turns * i / 20) for i in range(21)]], [rr * (1 - .5 * i / 20) for i in range(21)], col, n=5, glow=glow)
    horns = lambda col, pts, rr=.14: mirrored(b, lambda s: b.horn(pts, rr, col))
    if n == 'Ruby Lynx': cat('#d8a450', '#8c1828', .7); [b.box(.6, .03, .035, mt, T(s * .9, -.75, z) @ R('Y', s * q), .005) for s in (1, -1) for z, q in ((1.0, -10), (.8, 8))]
    elif n == 'Sapphire Otter': b.crescent(.5, .34, '#d8ecfc', epos(20, 1.55, .08), -40, 200, .1); swirl('#a8d0f4', .11, .7, 1.2, 1.9); b.crystal(.15, .5, gl, T(0, 0, 2.45))
    elif n == 'Amethyst Owl': [b.leaf(1.15 - .12 * i, .34, .1, ('#a878dc', '#c49cec')[i % 2], T(s * (.3 + .17 * i), -.7 + .15 * i, 2.1 - .1 * i) @ R('Y', s * (165 - 9 * i))) for s in (1, -1) for i in range(4)]; horns(mt, [(.15, -.5, 2.2), (.6, -.3, 2.35), (.85, -.2, 2.8)], .1); brooch(b, 'diamond', .36, {**G, 'trim': mt}, T(0, -.72, 2.15)); fan(b, 'crystal', 3, .4, 60, G, T(0, 0, 2.5))
    elif n == 'Crystal Hare': [b.crystal(.2, 1.0, '#b8ecf8', T(s * .35, 0, 2.2) @ R('Y', s * 14), sq=.6) for s in (1, -1)]; wing(('#c8d0dc',), .7, 3, .8, 20, .2)
    elif n == 'Rune Fox': cat('#2c8078', '#50e0c8', .7); sidecry('#30c0a0'); [b.tube([epos(a, z + q, .03).to_translation() + Vector((x, 0, 0)) for x, q in ((-.1, -.25), (.1, 0), (-.1, .1), (.05, .3))], .03, gl, n=4, glow=True) for a, z in ((-48, 1.6), (48, 1.6))]; b.plate([(0, -.35), (.28, .0), (.34, .4), (.12, .18), (-.12, .18), (-.34, .4), (-.28, 0)], .06, gl, epos(0, 1.65, .05), .01, glow=True)
    elif n == 'Coral Turtle': b.plate(scaled(OUT['star'], .7), .16, '#ffc040', T(0, -.25, 2.55), .04); [b.leaf(.65, .2, .1, '#fcd0c8', T(0, -1.02, 1.1) @ R('Y', a)) for a in range(-60, 61, 20)]; [b.ball(.1, '#fff4ec', epos(a, 1.9 + .25 * math.cos(math.radians(a * 2)), .02), 7, 5) for a in range(-90, 91, 30)]; mirrored(b, lambda s: (b.tube([(.9, 0, .4), (1.25, 0, .8), (1.25, 0, 1.4)], [.1, .09, .06], '#f88c88'), b.tube([(1.2, 0, .85), (1.5, 0, 1.1), (1.5, 0, 1.3)], [.07, .06, .04], '#f88c88')))
    elif n == 'Tidal Seal': swirl('#a0e8f0', .13, 1.2); sidecry(gl); [b.ball(q, '#90e4f8', T(x, -.3, z), 7, 5) for x, z, q in ((-1.15, 2.1, .12), (1.15, 1.7, .1), (1.25, 2.1, .07))]; b.crystal(.15, .5, gl, T(0, 0, 2.45))
    elif n == 'Mist Spirit': swirl('#e4dcf4', .16, 1.5); b.crescent(.36, .2, '#f4f0fc', epos(0, 1.65, .05), 0, 280, .08); sidecry('#b080f0'); b.crystal(.14, .45, gl, T(0, 0, 2.45))
    elif n in ('Frost Wolf', 'Glacier Penguin'): [b.leaf(.75, .5, .14, ('#f4faff', '#c0e0fc')[i % 2], epos(i * 36, 2.3, .0) @ R('X', 172)) for i in range(10)]; fan(b, 'crystal', 5, .4, 100, {**G, 'main': '#a8dcff', 'second': '#ffffff'}, T(0, 0, 2.3), .1); sidecry('#70a8ff')
    elif n == 'Shadow Panther': sidecry('#9050f0'); swirl('#8050b8', .12, .9, 1.5, 2.5); [b.horn([(s * .5, 0, 2.1), (s * 1.0, 0, 2.2), (s * .9, 0, 2.85)], .14, '#7040a8') for s in (1, -1)]
    elif n == 'Ember Salamander': swirl('#ffa020', .09, 1.6, 1.1, 2.5, True); sidecry('#ff8420'); fan(b, 'crystal', 3, .45, 60, G, T(0, 0, 2.35))
    elif n == 'Thunder Hawk': wing((mt, shade(mt, .2)), 1.1); b.plate(scaled(BOLT, 1.1), .1, '#ffe060', epos(0, 1.8, .06), .02, glow=True); fan(b, 'gold', 5, .45, 110, {**G, 'trim': mt}, T(0, -.1, 2.35))
    elif n == 'Lunar Deer': horns('#c0c0dc', [(.45, 0, 2.2), (.95, 0, 2.5), (.85, 0, 3.1)], .11); horns('#c0c0dc', [(.8, 0, 2.5), (1.15, 0, 2.6), (1.2, 0, 2.95)], .08); b.crescent(.32, .2, gl, epos(0, 1.45, .06) @ R('Y', -60), -60, 200, .06, glow=True); [b.plate(scaled(starline(4, .5, .3), .3), .05, '#fff0c0', epos(a, z, .03), .01, glow=True) for a, z in ((0, 2.1), (-30, 1.9), (32, 1.95), (50, 1.4), (-52, 1.4))]; sidecry('#7080f0')
    elif n == 'Aurora Serpent': swirl('#a0f0c8', .14, 1.5); swirl('#e0a0f4', .09, 1.5, 1.25, 2.55); sidecry('#a080f0')
    elif n == 'Phoenix': wing((gl, '#f06820', '#ffb038'), 1.5, 6, 1.0, 12, .34); cutgem(b, OUT['drop'], .6, .3, gl, epos(0, 1.75, .1)); b.tube([epos(0, 1.45, .1).to_translation(), epos(12, 1.9, .15).to_translation(), epos(5, 2.3, .2).to_translation()], [.16, .1, .12], '#f8a030'); b.spike(.07, .25, '#ffe080', epos(5, 2.3, .25) @ R('Y', 80))
    elif n == 'Storm Dragon': lay(((1.5, 9), (1.85, 8), (2.2, 6)), .5, .45, ('#2c68d8', '#4888f0')); dragonhead(b, .75, mt, shade(mt, .3), gl, T(-.1, -.55, 2.35)); sidecry(gl)
    elif n == 'Worldroot': [b.horn([epos(a, .3, .1).to_translation(), epos(a + 50, 1.1, .15).to_translation(), epos(a + 20, 1.9, .12).to_translation(), epos(a + 90, 2.5, .1).to_translation()], .2, ('#7c5434', '#8c6440')[i % 2]) for i, a in enumerate(range(-160, 160, 50))]; [b.leaf(.4, .26, .08, '#58b838', epos(a, 2.3, .1) @ R('X', -40) @ R('Y', 30)) for a in range(0, 360, 36)]; b.bicrystal(.28, .9, gl, epos(0, 1.5, .15)); fan(b, 'crystal', 3, .45, 80, G, T(0, 0, 2.45))
    elif n == 'Sun Lion': lay(((1.5, 11), (1.9, 10), (2.3, 8)), .8, .42, ('#f0a028', '#ffc850', '#d88020'), .05, 150); b.box(.62, .5, .5, '#f8d080', T(0, -.72, 2.05), .14); [b.ball(.09, '#402010', T(s * .17, -.98, 2.12), 6, 4) for s in (1, -1)]; b.box(.3, .2, .2, '#fbe4b0', T(0, -1.0, 1.93), .06); b.box(.12, .06, .08, '#803818', T(0, -1.11, 1.99), .02)
    elif n == 'Eclipse Raven': lay(((1.4, 10), (1.8, 8), (2.2, 6)), .55, .4, ('#3c3060', '#54448c')); b.crescent(.62, .3, '#ffc040', epos(28, 1.75, .18), -150, 120, .1, glow=True); b.hull([(-.2, -.5, 2.3), (.1, -.5, 2.55), (.1, -.5, 2.2), (-.2, -.2, 2.3), (.1, -.1, 2.5), (.6, -.75, 2.2)], '#3c3060'); sidecry('#ffb030')
    elif n == 'Abyssal Leviathan': mirrored(b, lambda s: (b.crescent(.45, .25, '#68b0f0', T(.85, -.45, .75), -90, 190, .14), b.crescent(.35, .2, '#8c68d8', T(1.05, -.2, 1.35), -90, 190, .12))); floats(b, 6, 1.35, .36, G, T(0, 0, 1.7)); swirl('#50b0f8', .07, 1, 1.4, 2.3, True)
    elif n == 'Seraph': wing(('#ffffff', '#e0d4f4'), 1.35, 6, 1.35, 14, .36); b.ring(.55, .05, '#ffd860', T(0, 0, 2.95) @ R('X', 80), 24, 4, glow=True); floats(b, 4, 1.5, .34, G, T(0, 0, 1.9))
    elif n == 'Infernal Wyrm': horns('#b02828', [(.4, 0, 2.15), (1.1, 0, 2.2), (1.0, 0, 2.95)], .2); [b.tube([epos(a, .6, .02).to_translation(), epos(a + 14, 1.1, .03).to_translation(), epos(a - 6, 1.5, .03).to_translation(), epos(a + 12, 2.1, .03).to_translation()], .05, gl, n=4, glow=True) for a in range(-150, 180, 42)]; floats(b, 4, 1.4, .36, {**G, 'main': '#f03020', 'second': '#ff8040'}, T(0, 0, 1.6))
    elif n == 'Genesis Kitsune': lay(((1.0, 9), (1.4, 9), (1.8, 8), (2.2, 6)), .6, .5, ('#f8a8c8', '#f088b0', '#fcc4d8')); cat('#f8a8c8', mt, .55); swirl('#58a848', .1, 1.1, .5, 2.2); [b.leaf(.3, .2, .05, '#fcb0d0', T(x, -.3, z) @ R('Y', a)) for x, z, a in ((-1.3, 2.3, 30), (1.3, 2.0, -40), (-1.35, 1.0, 70), (1.25, .9, 10))]; cutgem(b, OUT['diamond'], .65, .4, '#28b050', epos(0, 1.0, .3))
    elif n == 'Astral Griffin': wing(('#f0ecf8', '#c8c0e8'), 1.2, 5, 1.0, 14, .32); b.plate(scaled(starline(4, 1, .25), .8), .1, mt, epos(0, 1.65, .08), .02); b.hull([(.3, -.4, 2.6), (.3, -.1, 2.1), (.6, -.6, 2.55), (.6, -.4, 2.2), (.75, -.2, 2.5)], '#f4f2f8'); b.hull([(.6, -.62, 2.5), (.66, -.5, 2.3), (1.0, -.72, 2.3), (.7, -.3, 2.45)], '#ffb830'); floats(b, 4, 1.4, .36, G, T(0, 0, 1.7)); [b.ball(.045, '#ffffff', epos(a, z, 0), 5, 3, glow=True) for a, z in ((-35, 1.4), (30, 2.0), (-20, 2.1), (48, 1.5), (-55, 1.9))]
    elif n == 'Null Dragon': b.ring(.42, .08, gl, epos(0, 1.6, .05), 22, 5, glow=True); b.ball(.38, '#050208', epos(0, 1.6, 0), 12, 6, sy=.4); [b.hull([Vector(q) * s + Vector((x, y, z)) for q in ((0, 0, .5), (.25, .1, 0), (-.2, .12, -.05), (.05, -.2, -.1), (0, 0, -.5))], '#584878', facet=.4) for x, y, z, s in ((-.9, -.3, 2.3, .9), (1.0, -.2, 2.1, .8), (-1.2, -.1, 1.2, .7), (1.2, -.2, .8, .7), (-.6, -.7, 2.6, .5), (.65, -.6, .4, .6))]; b.ring(1.35, .035, gl, T(0, 0, 1.4) @ R('Y', 14) @ R('X', 76), 30, 4, glow=True); dragonhead(b, .7, '#4c4064', '#706090', gl, T(-.45, -.45, 2.45) @ S(-1, 1, 1)); floats(b, 6, 1.5, .3, G, T(0, 0, 1.5))
    elif n == 'Chrono Sphinx': b.lathe([(.72, 1.85), (.66, 2.2), (.35, 2.6)], 8, '#2c9080'); [b.box(.12, .1, .7, '#f0c050', T(x, -.6 + abs(x) * .3, 2.15) @ R('X', -24), .02) for x in (-.45, -.22, 0, .22, .45)]; b.box(.4, .3, .4, '#e8b860', T(0, -.72, 2.05), .1); R0 = T(0, 0, 1.3) @ R('Y', -14) @ R('X', 78); b.ring(1.4, .1, mt, R0, 32, 4); [b.box(.05, .24, .16, '#40302c', R0 @ R('Y', a) @ T(0, 0, 1.44), .01) for a in range(0, 360, 30)]; gear(b, .3, .1, mt, epos(-35, 1.5, .06)); gear(b, .24, .1, mt, epos(36, 1.6, .06)); floats(b, 4, 1.5, .32, G, T(0, 0, 2.0))
    elif n == 'Prism Hydra': [(b.tube([(x * .9, -.5, .7), (x * 1.15, -.55, 1.5), (x * .8, -.4, 2.2)], [.2, .17, .14], q, facet=.3), dragonhead(b, .55, q, '#ffffff', gl, T(x * .85, -.45, 2.35) @ S(1 if x >= 0 else -1, 1, 1))) for x, q in ((-.85, '#d880f0'), (.85, '#50d8b8'))]; b.tube([(0, .1, 2.2), (-.1, -.1, 2.7), (0, -.15, 3.0)], [.22, .17, .14], '#70a8f8'); dragonhead(b, .55, '#70a8f8', '#ffffff', gl, T(0, -.15, 3.1)); [b.diamond(.3, .3, .1, ('#ff90c0', '#90ffc0', '#ffe080', '#80c0ff')[i % 4], epos(-50 + 25 * i, 1.5 + .25 * (i % 2), .0)) for i in range(5)]; floats(b, 6, 1.5, .32, {**G, 'main': '#a0e0ff', 'second': '#ff90f0'}, T(0, 0, 1.7))
    elif n == 'Eternal Zenith': b.plate(scaled(starline(4, 1, .22), 1.1), .1, '#ffffff', epos(0, 1.65, .1), .02, glow=True); b.plate(scaled(starline(4, .6, .3), .9), .1, '#e8d8a8', epos(0, 1.65, .06) @ R('Y', 45), .02); wing(('#f0ecfc', '#d0c8ec'), 1.0, 4, .9, 14, .32); b.ring(.6, .045, '#f0e0ff', T(0, 0, 2.95) @ R('X', 80), 26, 4, glow=True); b.ring(1.35, .04, '#c0d8ff', T(0, 0, 1.45) @ R('Y', 8) @ R('X', 78), 32, 4, glow=True); floats(b, 6, 1.5, .34, G, T(0, 0, 1.9))
    elif n == 'Aureon Prime': b.ball(.42, '#ffd050', epos(0, 1.6, .02), 12, 6, sy=.4, glow=True); b.ring(.48, .08, mt, epos(0, 1.6, .08), 20, 5); [b.spike(.11, .5, mt, T(0, .15, 1.5) @ R('Y', a) @ T(0, 0, 1.05)) for a in range(-105, 106, 21)]; [b.ring(1.35, .05, '#ffc840', T(0, 0, z) @ R('Y', q) @ R('X', 78), 32, 4, glow=True) for z, q in ((1.35, 12), (1.0, -12))]; [b.spike(.1, .5, '#ffe080', T(0, 0, 1.4) @ R('Y', 90 * s) @ T(0, 0, 1.2)) for s in ()]
