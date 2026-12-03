"""Generate reusable +1..+10 cargo visual badges; they are not wired to gameplay."""
import bpy, os
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
out=f'{root}/assets/block_library/equipment/hauler/ranks';os.makedirs(out,exist_ok=True)
mat=bpy.data.materials.new('hauler_rank_accent');mat.diffuse_color=(.44,.82,.87,1);mat.use_nodes=True
mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=mat.diffuse_color
for rank in range(1,11):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    for i in range(rank):
        # Two rows of five tiny raised tiles; same origin for all ten ranks.
        x=(i%5-2)*.042;z=(i//5)*.045+.015
        bpy.ops.mesh.primitive_cube_add(size=1,location=(x,0,z))
        obj=bpy.context.object;obj.name='rank_mark';obj.dimensions=(.032,.025,.032)
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        obj.data.materials.append(mat)
    bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.join();bpy.context.object.name='rank_badge'
    bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.export_scene.gltf(filepath=f'{out}/hauler_rank_{rank:02d}.glb',export_format='GLB',use_selection=True,export_yup=True)
