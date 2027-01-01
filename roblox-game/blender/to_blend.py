"""Makes one editable .blend per kind from the exported GLB files:  python to_blend.py <kind>"""
import bpy, sys, glob, os
here = os.path.dirname(os.path.abspath(__file__)); kind = sys.argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
y = 0
for f in sorted(glob.glob(f'{here}/../import/{kind}_*.glb')):
    name = os.path.basename(f)[:-4]; before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    new = [o for o in bpy.data.objects if o not in before]; coll = bpy.data.collections.new(name); bpy.context.scene.collection.children.link(coll)
    for o in new:
        for c in list(o.users_collection): c.objects.unlink(o)
        coll.objects.link(o)
    roots = [o for o in new if o.parent is None]; top = max((o.location.y for o in roots), default=0)
    for o in roots: o.location.y += y
    y += top + 14
for m in bpy.data.materials: m.use_backface_culling = False
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f'{here}/../blend/{kind}.blend'), compress=True)
print('SAVED', kind, len([o for o in bpy.data.objects if o.type == 'MESH']), 'meshes')
