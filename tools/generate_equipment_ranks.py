"""Generate reusable +1..+10 visual overlays. Run with Blender 4.3+ in background."""
import bpy, os

root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
out = os.path.join(root, 'assets/block_library/equipment/ranks')
os.makedirs(out, exist_ok=True)
mat = bpy.data.materials.new('rank_marks')
mat.diffuse_color = (0.84, 0.72, 0.43, 1)
mat.use_nodes = True
bsdf = mat.node_tree.nodes.get('Principled BSDF')
bsdf.inputs['Base Color'].default_value = mat.diffuse_color
bsdf.inputs['Roughness'].default_value = 0.7

def make_mark(x, z):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, -0.061, z))
    obj = bpy.context.object
    obj.dimensions = (.075, .034, .035)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)

for level in range(1, 11):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    # Five rows. First five marks extend left of the shaft; 6–10 extend
    # right. A mark is added at every rank, so all ten silhouettes differ.
    for i in range(level):
        make_mark(-.047 if i < 5 else .047, .17 + .068 * (i % 5))
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    bpy.context.scene.cursor.location = (0,0,0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    assert len(bpy.context.object.data.polygons) * 2 <= 120
    bpy.ops.export_scene.gltf(filepath=f'{out}/rank_{level:02d}.glb', export_format='GLB', use_selection=True, export_yup=True)
