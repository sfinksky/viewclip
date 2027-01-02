"""Renders the part-built maps: python preview.py parts.json outdir"""
import bpy, json, sys, math, os
from mathutils import Matrix, Vector
data = json.load(open(sys.argv[1])); out = sys.argv[2]
V = lambda x, y, z: Vector((x, -z, y))      # Roblox (Y up) -> Blender (Z up)
CAMS = {'Shops': [('shop_smith', (-3, 13, 30), (0, 12, -18), 56), ('shop_egg', (-4, 13, 11), (-52, 12, 14), 56), ('shop_gem', (4, 13, 11), (52, 12, 14), 56)], 'Hub': [('hub_overview', (0, 120, 215), (0, 0, 5), 50), ('hub_spawn', (0, 15, 92), (0, 9, 0), 70), ('hub_farm', (-62, 30, 30), (-118, 0, -20), 60)],
**{k: [('arena_' + k.lower(), (0, 26 if k != 'World' else 34, 3050 if k != 'World' else 3062), (0, 4, 2988), 58)] for k in ('Mine', 'Crypt', 'Ice', 'Fire', 'Celestial', 'Void', 'World')}}
for name, parts in data.items():
    if len(sys.argv) > 3 and name not in sys.argv[3].split(','): continue
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; mats = {}; meshes = {}
    def prim(h):
        if h not in meshes:
            if h == 'Ball': bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=.5)
            elif h == 'Cylinder': bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=.5, depth=1, rotation=(0, math.pi / 2, 0)); bpy.ops.object.transform_apply(rotation=True)
            elif h == 'Wedge':   # Roblox wedge: high side at +Z
                me = bpy.data.meshes.new('w'); me.from_pydata([(-.5, -.5, -.5), (.5, -.5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (-.5, .5, .5), (.5, .5, .5)], [], [(0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)]); meshes[h] = me; return me
            else: bpy.ops.mesh.primitive_cube_add(size=1)
            o = bpy.context.object; meshes[h] = o.data; bpy.data.objects.remove(o)
        return meshes[h]
    A = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    for p in parts:
        key = (*[round(c, 3) for c in p['k']], p['n'], p['t'])
        if key not in mats:
            m = bpy.data.materials.new('m'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; col = [c ** 2.2 for c in p['k']] + [1]; b.inputs['Base Color'].default_value = col; b.inputs['Roughness'].default_value = .8; b.inputs['Alpha'].default_value = 1 - p['t']
            if p['n']: b.inputs['Emission Color'].default_value = col; b.inputs['Emission Strength'].default_value = 1.1
            mats[key] = m
        me = prim(p['h']); o = bpy.data.objects.new('p', me); sc.collection.objects.link(o)
        if not me.materials: me.materials.append(mats[key])
        o.material_slots[0].link = 'OBJECT'; o.material_slots[0].material = mats[key]
        x, y, z, *r = p['c']; M = Matrix(((r[0], r[1], r[2], x), (r[3], r[4], r[5], y), (r[6], r[7], r[8], z), (0, 0, 0, 1)))
        o.matrix_world = A @ M @ Matrix.Diagonal((*p['s'], 1))
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.45, .68, .95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
    s = bpy.data.lights.new('s', 'SUN'); s.energy = 3; s.angle = .05; so = bpy.data.objects.new('s', s); so.rotation_euler = (.7, .25, .5); sc.collection.objects.link(so)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.use_denoising = False; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 1100, 620; sc.render.image_settings.file_format = 'JPEG'
    for n, pos, look, fov in CAMS[name]:
        c = bpy.data.cameras.new('c'); c.angle = math.radians(fov); c.clip_end = 5000; co = bpy.data.objects.new('c', c); sc.collection.objects.link(co); a, b = V(*pos), V(*look); co.location = a; co.rotation_euler = (b - a).to_track_quat('-Z', 'Y').to_euler(); sc.camera = co; sc.render.filepath = os.path.join(out, n + '.jpg'); bpy.ops.render.render(write_still=True)
