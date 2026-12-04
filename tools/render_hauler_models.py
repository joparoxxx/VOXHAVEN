"""Render independent multiview previews from exported Hauler GLBs."""
import bpy, os
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
source=f'{root}/assets/block_library/equipment/hauler/models'
out=f'{root}/hauler_work/renders';os.makedirs(out,exist_ok=True)
assets=['wood_hand_carry','stone_shoulder_sack','copper_carrier_frame','iron_wheelbarrow','diamond_hauler_cart','heavensteal_haven_sled']
directions={'front':(0,-4,0),'back':(0,4,0),'left':(-4,0,0),'right':(4,0,0),
            'top':(0,0,4),'bottom':(0,0,-4),'three_quarter':(3,-4,2.5),'other_quarter':(-3,4,2.5)}
for name in assets:
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=f'{source}/{name}.glb')
    bpy.ops.object.camera_add();camera=bpy.context.object;camera.data.type='ORTHO';camera.data.ortho_scale=2.35
    scene=bpy.context.scene;scene.camera=camera
    bpy.ops.object.light_add(type='AREA',location=(0,-3,4));bpy.context.object.data.energy=450;bpy.context.object.data.size=6
    bpy.ops.object.light_add(type='AREA',location=(3,2,2));bpy.context.object.data.energy=180;bpy.context.object.data.size=5
    scene.render.engine='CYCLES';scene.cycles.samples=8;scene.cycles.use_denoising=False
    scene.world.color=(.28,.28,.28);scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'
    target=Vector((0,-.18,.30))
    for angle,vec in directions.items():
        camera.location=target+Vector(vec)
        camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=f'{out}/{name}_{angle}.png'
        bpy.ops.render.render(write_still=True)
