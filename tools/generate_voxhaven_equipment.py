"""Original VOXHAVEN tools. Run: blender -b -t 1 --python tools/generate_voxhaven_equipment.py"""
import bpy, math, os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
OUT = os.path.join(ROOT, 'assets/block_library/equipment/models')
os.makedirs(OUT, exist_ok=True)
TIERS = {
    'wood': ((0.42, 0.23, 0.10, 1), (0.64, 0.40, 0.19, 1)),
    'stone': ((0.30, 0.34, 0.32, 1), (0.53, 0.55, 0.49, 1)),
    'iron': ((0.25, 0.31, 0.35, 1), (0.63, 0.70, 0.71, 1)),
    'gold': ((0.53, 0.28, 0.025, 1), (0.95, 0.68, 0.12, 1)),
    'diamond': ((0.025, 0.35, 0.38, 1), (0.17, 0.76, 0.72, 1)),
    'heavensteal': ((0.075, 0.11, 0.22, 1), (0.34, 0.65, 0.85, 1)),
}

def box(name, center, size, color):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    attr = obj.data.color_attributes.new(name='Color', type='FLOAT_COLOR', domain='CORNER')
    for item in attr.data: item.color = color
    obj.data.materials.append(material)
    return obj

def add_tool(tier, family, dark, light):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    handle=(0.29,0.14,0.06,1)
    box('shaft', (0,0,0.34), (0.10,0.10,0.68), handle)
    box('grip', (0,0,0.10), (0.115,0.115,0.12), dark)
    box('collar', (0,0,0.58), (0.15,0.14,0.10), dark)
    if family == 'pickaxe':
        box('head', (0,0,0.68), (0.39,0.13,0.12), light)
        box('left_tip', (-0.24,0,0.65), (0.12,0.10,0.08), dark)
        box('right_tip', (0.24,0,0.65), (0.12,0.10,0.08), dark)
    elif family == 'axe':
        box('head', (0.075,0,0.65), (0.22,0.14,0.18), dark)
        box('blade', (0.20,0,0.65), (0.10,0.13,0.28), light)
        box('back', (-0.11,0,0.65), (0.12,0.14,0.10), light)
    else:
        box('head', (0,0,0.66), (0.34,0.19,0.19), light)
        box('end_left', (-0.17,0,0.66), (0.06,0.20,0.20), dark)
        box('end_right', (0.17,0,0.66), (0.06,0.20,0.20), dark)
    if tier == 'heavensteal':
        box('sky_inlay', (0,-0.076,0.65), (0.055,0.008,0.12), (0.56,0.88,0.97,1))
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj=bpy.context.object
    bpy.context.scene.cursor.location=(0,0,0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    assert len(obj.data.polygons)*2 <= 200
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f'{tier}_{family}.glb'), export_format='GLB', use_selection=True, export_yup=True)

material=bpy.data.materials.new('voxhaven_tool_vertex_color')
material.use_nodes=True
nodes=material.node_tree.nodes
vertex=nodes.new('ShaderNodeVertexColor')
vertex.layer_name='Color'
material.node_tree.links.new(vertex.outputs['Color'], nodes.get('Principled BSDF').inputs['Base Color'])
nodes.get('Principled BSDF').inputs['Roughness'].default_value=0.85
for tier, colors in TIERS.items():
    for family in ('pickaxe','axe','mallet'):
        add_tool(tier, family, *colors)
