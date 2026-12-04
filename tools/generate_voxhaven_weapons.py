"""Generate original VOXHAVEN swords and bows with Blender 4.3+."""
import bpy, os, math, importlib.util
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
spec=importlib.util.spec_from_file_location('vox_equipment', os.path.join(root,'tools/generate_voxhaven_equipment.py'))
core=importlib.util.module_from_spec(spec); spec.loader.exec_module(core)

def segment(name, a, b, width, depth, color):
    midpoint=(Vector(a)+Vector(b)) / 2
    obj=core.box(name, midpoint, (width,depth,(Vector(b)-Vector(a)).length),color)
    obj.rotation_euler[1]=math.atan2(b[0]-a[0],b[2]-a[2])
    return obj

def weapon(tier, family, dark, light):
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    wood=(.29,.14,.06,1)
    if family == 'sword':
        core.box('grip',(0,0,.15),(.09,.10,.30),wood)
        core.box('pommel',(0,0,.04),(.14,.13,.08),dark)
        guard={'wood':.24,'stone':.28,'iron':.34,'gold':.40,'diamond':.30,'heavensteal':.42}[tier]
        core.box('guard',(0,0,.31),(guard,.14,.09),dark)
        widths={'wood':.13,'stone':.19,'iron':.16,'gold':.13,'diamond':.19,'heavensteal':.19}
        w=widths[tier]
        core.box('blade',(0,0,.66),(w,.09,.62),light)
        core.box('tip',(0,0,1.00),(w*.60,.08,.10),dark)
        if tier=='stone': core.box('chipped_edge',(.12,0,.71),(.055,.08,.28),dark)
        if tier=='iron': core.box('crossguard_tip',(-.20,0,.35),(.07,.12,.11),light)
        if tier=='gold':
            core.box('left_guard',(-.20,0,.39),(.08,.12,.16),light)
            core.box('right_guard',(.20,0,.39),(.08,.12,.16),light)
        if tier=='diamond':
            core.box('crystal_left',(-.13,0,.72),(.07,.08,.24),dark)
            core.box('crystal_right',(.13,0,.72),(.07,.08,.24),dark)
        if tier=='heavensteal':
            core.box('wing_left',(-.22,0,.41),(.12,.11,.15),light)
            core.box('wing_right',(.22,0,.41),(.12,.11,.15),light)
            core.box('crown_tip',(0,0,1.09),(.08,.08,.08),light)
    else:
        # A segmented, blocky arc and a taut string form an original bow profile.
        wide={'wood':.24,'stone':.25,'iron':.27,'gold':.30,'diamond':.27,'heavensteal':.30}[tier]
        string_x=-.16
        points=[(string_x,0,.08),(.04,0,.20),(wide,0,.50),(.04,0,.80),(string_x,0,.92)]
        limb={'wood':.07,'stone':.12,'iron':.08,'gold':.055,'diamond':.09,'heavensteal':.10}[tier]
        for i in range(4): segment('limb',points[i],points[i+1],limb,.10,light if i in (1,2) else dark)
        segment('string',(string_x,0,.08),(string_x,0,.92),.017,.025,(.76,.73,.63,1))
        core.box('grip',(wide,0,.50),(.12,.13,.20),wood)
        if tier=='stone': core.box('stone_counterweight',(.10,0,.50),(.12,.12,.17),dark)
        if tier=='iron': core.box('iron_sight',(wide+.08,0,.57),(.08,.10,.08),dark)
        if tier=='gold':
            core.box('tip_upper',(string_x,0,.98),(.10,.10,.12),light)
            core.box('tip_lower',(string_x,0,.02),(.10,.10,.12),light)
        if tier=='diamond':
            core.box('crystal_upper',(.08,0,.82),(.12,.10,.12),dark)
            core.box('crystal_lower',(.08,0,.18),(.12,.10,.12),dark)
        if tier=='heavensteal':
            core.box('wing_upper',(.02,0,.94),(.18,.10,.08),light)
            core.box('wing_lower',(.02,0,.06),(.18,.10,.08),light)
            core.box('crest',(wide+.09,0,.50),(.10,.11,.18),dark)
    bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.join(); bpy.context.scene.cursor.location=(0,0,0); bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    assert len(bpy.context.object.data.polygons)*2 <= 200
    bpy.ops.export_scene.gltf(filepath=f'{core.OUT}/{tier}_{family}.glb',export_format='GLB',use_selection=True,export_yup=True)

for tier, colors in core.TIERS.items():
    for family in ('sword','bow'): weapon(tier,family,*colors)
