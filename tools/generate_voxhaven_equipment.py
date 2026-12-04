"""Original VOXHAVEN tools. Run: blender -b -t 1 --python tools/generate_voxhaven_equipment.py"""
import bpy, os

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
    # Different silhouettes remain readable even in monochrome and at colony zoom.
    # Width / thickness / height are selected per material rather than recolored.
    widths = {'wood': .30, 'stone': .39, 'iron': .36, 'gold': .42, 'diamond': .34, 'heavensteal': .40}
    thickness = {'wood': .12, 'stone': .19, 'iron': .14, 'gold': .10, 'diamond': .15, 'heavensteal': .16}
    w, d = widths[tier], thickness[tier]
    if family == 'pickaxe':
        box('head', (0,0,.69), (w,d,.11 if tier != 'stone' else .16), light)
        for sign in (-1, 1):
            box('tip', (sign*(w/2+.055),0,.64), (.11,d*.8,.08), dark)
        if tier == 'stone':
            box('rough_chunk',(-.09,0,.79),(.13,d*.9,.09),dark)
        elif tier == 'iron':
            box('reinforced_spine',(0,0,.78),(.16,d,.07),dark)
        elif tier == 'gold':
            box('swept_left',(-w/2-.14,0,.69),(.08,d*.75,.09),light)
            box('swept_right',(w/2+.14,0,.69),(.08,d*.75,.09),light)
        elif tier == 'diamond':
            box('crystal_crest',(0,0,.80),(.12,d,.13),light)
            box('crystal_left',(-.17,0,.77),(.08,d*.8,.07),dark)
        elif tier == 'heavensteal':
            box('wing_left',(-w/2-.07,0,.79),(.14,d*.8,.10),light)
            box('wing_right',(w/2+.07,0,.79),(.14,d*.8,.10),light)
            box('crown',(0,0,.83),(.08,d,.15),dark)
    elif family == 'axe':
        box('socket',(.015,0,.67),(.17,d,.16),dark)
        blade_h={'wood':.22,'stone':.31,'iron':.27,'gold':.34,'diamond':.28,'heavensteal':.36}[tier]
        box('blade',(.16,0,.67),(.13,d,blade_h),light)
        box('back',(-.11,0,.67),(.08,d*.9,.10),dark)
        if tier == 'stone':
            box('rough_edge',(.26,0,.62),(.08,d*.8,.17),dark)
        elif tier == 'iron':
            box('iron_hook',(-.17,0,.61),(.08,d*.9,.12),light)
        elif tier == 'gold':
            box('upper_flare',(.25,0,.79),(.08,d*.9,.10),light)
            box('lower_flare',(.25,0,.55),(.08,d*.9,.10),light)
        elif tier == 'diamond':
            box('crystal_step',(.25,0,.67),(.09,d*.8,.18),dark)
            box('crystal_tip',(.30,0,.67),(.05,d*.7,.08),light)
        elif tier == 'heavensteal':
            box('wing_top',(.25,0,.85),(.13,d*.8,.09),dark)
            box('wing_bottom',(.25,0,.49),(.13,d*.8,.09),dark)
            box('counterblade',(-.18,0,.67),(.10,d*.85,.22),light)
    else:
        head_h={'wood':.16,'stone':.25,'iron':.19,'gold':.14,'diamond':.22,'heavensteal':.22}[tier]
        box('head',(0,0,.68),(w,d*1.25,head_h),light)
        if tier == 'stone':
            box('rough_top',(-.08,0,.84),(.16,d,.07),dark)
        elif tier == 'iron':
            box('reinforced_end',(w/2+.035,0,.68),(.07,d*1.3,.22),dark)
        elif tier == 'gold':
            box('flared_left',(-w/2-.045,0,.68),(.09,d*1.3,.22),dark)
            box('flared_right',(w/2+.045,0,.68),(.09,d*1.3,.22),dark)
        elif tier == 'diamond':
            box('crystal_top',(0,0,.82),(.16,d,.10),dark)
            box('crystal_end',(w/2+.045,0,.68),(.09,d,.13),dark)
        elif tier == 'heavensteal':
            box('crown_left',(-.13,0,.84),(.09,d,.12),dark)
            box('crown_right',(.13,0,.84),(.09,d,.12),dark)
            box('weighted_end',(w/2+.05,0,.68),(.10,d*1.2,.16),dark)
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
if __name__ == '__main__':
    for tier, colors in TIERS.items():
        for family in ('pickaxe','axe','mallet'):
            add_tool(tier, family, *colors)
