"""Contact sheets: python render.py <gems|swords|staffs|armor> [rarity ...]"""
import sys, os
import bpy
from PIL import Image, ImageDraw, ImageFont
from lib import *
from catalog import GEMS, TEXT, ORDER


def materials(tex):
    img = bpy.data.images.load(tex, check_existing=False)
    out = []
    for name, em in (('Palette', .0), ('Glow', 1.15)):
        m = bpy.data.materials.new(name); m.use_nodes = True
        nt = m.node_tree; p = nt.nodes['Principled BSDF']
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; t.interpolation = 'Closest'
        nt.links.new(t.outputs['Color'], p.inputs['Base Color'])
        p.inputs['Roughness'].default_value = .5
        if em: nt.links.new(t.outputs['Color'], p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = em
        out.append(m)
    return out


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup(w, h, cam_loc, target, ortho, samples=14):
    s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.cycles.samples = samples; s.cycles.use_denoising = True; s.cycles.max_bounces = 3
    s.render.resolution_x, s.render.resolution_y = w, h
    s.view_settings.view_transform = 'Standard'
    wd = bpy.data.worlds.new('W'); s.world = wd; wd.use_nodes = True
    bg = wd.node_tree.nodes['Background']; bg.inputs[0].default_value = (.50, .54, .68, 1); bg.inputs[1].default_value = .75
    s.render.film_transparent = True
    def sun(rot, e, col):
        l = bpy.data.lights.new('L', 'SUN'); l.energy = e; l.color = col; l.angle = .15
        o = bpy.data.objects.new('L', l); o.rotation_euler = [math.radians(a) for a in rot]; s.collection.objects.link(o)
    sun((48, 0, -32), 2.7, (1, .95, .88)); sun((70, 0, 140), 1.6, (.7, .8, 1))
    c = bpy.data.cameras.new('C'); c.type = 'ORTHO'; c.ortho_scale = ortho; o = bpy.data.objects.new('C', c)
    o.location = cam_loc; o.rotation_euler = (Vector(target) - Vector(cam_loc)).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(o); s.camera = o


def font(sz):
    for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default(sz)


def sheet(items, build, out, cols, cell, size, view=(0, -30, 6), rot=0, title='', px=300, samples=14, zc=0):
    if os.environ.get('DRAFT'): px, samples = int(px * .62), 8
    """items: [(name, rarity, data)], build(b, data). cell=(w,h) studs."""
    reset(); rows = -(-len(items) // cols); cw, ch = cell
    bs = []
    for i, (n, r, d) in enumerate(items):
        b = Builder(); build(b, d); bs.append(b)
    tex = out + '.pal.png'
    import tempfile
    # fill the palette first, then load it
    dummy = [None, None]
    class M: pass
    mats = [bpy.data.materials.new('a'), bpy.data.materials.new('b')]
    objs = []
    up = Vector(view).normalized()
    import mathutils
    vq = (-Vector(view)).to_track_quat('-Z', 'Y'); right, upv = vq @ Vector((1, 0, 0)), vq @ Vector((0, 1, 0))
    for i, b in enumerate(bs):
        e = bpy.data.objects.new('E', None); bpy.context.scene.collection.objects.link(e)
        x, z = (i % cols - (cols - 1) / 2) * cw, ((rows - 1) / 2 - i // cols) * ch
        e.location = right * x + upv * (z + ch * .06) ; e.rotation_euler = (0, 0, math.radians(rot))
        for o in b.objects(f'i{i}_', mats): o.parent = e; o.location = (0, 0, -zc); objs.append(o)
    PAL.image(tex); real = materials(tex)
    for o in objs:
        o.data.materials[0] = real[1 if o.name.split('.')[0].endswith('_Glow') else 0]
    W, H = int(cols * cw * px / cw), int(rows * ch * px / cw)
    setup(W, H, tuple(Vector(view)), (0, 0, 0), max(cols * cw, rows * ch), samples)
    raw = out + '.raw.png'; bpy.context.scene.render.filepath = raw; bpy.ops.render.render(write_still=True); os.remove(tex)
    im = Image.open(raw).convert('RGBA'); os.remove(raw); hd = 46 if title else 0
    bg = Image.new('RGBA', (W, H + hd), '#10162a'); dr = ImageDraw.Draw(bg); rp = H // rows
    for i, (n, r, d) in enumerate(items):
        x, y = i % cols * px, hd + i // cols * rp
        dr.rectangle((x + 3, y + 3, x + px - 4, y + rp - 4), fill='#18203a', outline='#34406a')
    bg.alpha_composite(im, (0, hd)); f = font(int(px * .068))
    for i, (n, r, d) in enumerate(items):
        x, y = i % cols * px + px / 2, hd + i // cols * rp + rp - px * .075
        col = TEXT[r]
        if r == 'Secret': dr.rectangle((x - px * .4, y - px * .05, x + px * .4, y + px * .05), fill='#efe6d4')
        dr.text((x, y), n, col, font=f, anchor='mm')
    if title: dr.text((W / 2, hd / 2), title, '#ffffff', font=font(24), anchor='mm')
    bg.convert('RGB').save(out, quality=92); return bs


if __name__ == '__main__':
    from gems import build_gem
    from weapons import build_sword, build_staff
    kind = sys.argv[1]; rar = sys.argv[2:] or ORDER
    od = os.environ.get('OUT', '../previews'); os.makedirs(od, exist_ok=True)
    if kind in ('pets', 'eggs'):
        from pets import PETS, build_pet, build_egg
        for r in rar if sys.argv[2:] else list(dict.fromkeys(p['rarity'] for p in PETS)):
            it = [(p['name'] + (' Egg' if kind == 'eggs' else ''), r, p) for p in PETS if p['rarity'] == r]
            bs = sheet(it, build_pet if kind == 'pets' else build_egg, f'{od}/{kind}_{r.lower()}.jpg', min(4 if len(it) > 5 else 5, len(it)), (4.8, 5.0) if kind == 'pets' else (3.9, 4.5), 1, (0, -30, 6), 32 if kind == 'pets' else 0, f'{r} {kind}'.upper(), 320, zc=1.75 if kind == 'pets' else 1.55)
            print(r, kind, 'max tris', max(sum(b.tris().values()) for b in bs))
        sys.exit()
    if kind == 'monsters':
        from monsters import MONSTERS, build_monster
        for rk in rar if sys.argv[2:] else 'EDCBAS':
            it = [(m['name'], 'Common', m) for m in MONSTERS if m['rank'] == rk]
            bs = sheet(it, lambda b, m: build_monster(b, m, preview=True), f'{od}/monsters_{rk}.jpg', 3, (8.2, 8.4), 1, (0, -30, 5), 22, f'{rk} RANK MONSTERS', 420, zc=3.2)
            print(rk, 'max tris', max(sum(b.tris().values()) for b in bs))
        sys.exit()
    for r in rar:
        it = [(g['name'], r, g) for g in GEMS if g['rarity'] == r]
        cols = {20: 10, 15: 8, 10: 5, 7: 7, 5: 5, 3: 3}[len(it)]
        o = f'{od}/{kind}_{r.lower()}.jpg'; t = f'{r} {kind}'.upper()
        if kind == 'gems': bs = sheet(it, build_gem, o, min(cols, 5), (3.1, 3.1), 1, (0, -30, 5), 0, t)
        if kind == 'swords': bs = sheet(it, build_sword, o, cols, (3.1, 7.4) if t[:6] != 'SECRET' else (3.6, 8.4), 1, (0, -30, 3), 12, t, 240 if cols > 7 else 320, zc=1.75 if t[:6] != 'SECRET' else 2)
        if kind == 'staffs': bs = sheet(it, build_staff, o, cols, (3.6, 8.4) if cols > 5 else (4.4, 10.4), 1, (0, -30, 3), 12, t, 240 if cols > 7 else 320, zc=.6 if cols > 5 else 1.1)
        if kind == 'armor':
            from armor import build_preview
            bs = sheet(it, build_preview, o, 5 if len(it) > 7 else cols, (5.6, 7.2 if r in ('Common', 'Uncommon', 'Rare', 'Epic') else 8.6), 1, (0, -30, 5), -14, t, 330, zc=2.75 if r in ('Common', 'Uncommon', 'Rare', 'Epic') else 3.15)
        print(r, kind, 'max tris', max(sum(b.tris().values()) for b in bs))
