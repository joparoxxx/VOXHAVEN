import bpy, os
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
tiers=['wood','stone','iron','gold','diamond','heavensteal']
for row,tier in enumerate(tiers):
    for col,family in enumerate(['pickaxe','axe','mallet']):
        bpy.ops.import_scene.gltf(filepath=f'{root}/assets/block_library/equipment/models/{tier}_{family}.glb')
        obj=bpy.context.selected_objects[0]
        obj.location=(col*1.05,0,-row*1.05)
    bpy.ops.object.text_add(location=(-1.55,0,-row*1.05+0.35), rotation=(1.570796,0,0))
    label=bpy.context.object; label.data.body=tier.upper(); label.data.size=0.16
bpy.ops.object.camera_add(location=(1.05,-15,-2.2), rotation=(1.570796,0,0))
camera=bpy.context.object; camera.data.type='ORTHO'; camera.data.ortho_scale=7.4
bpy.context.scene.camera=camera
bpy.ops.object.light_add(type='AREA',location=(0,-5,1))
bpy.context.object.data.energy=900; bpy.context.object.data.shape='DISK'; bpy.context.object.data.size=9
scene=bpy.context.scene; scene.render.engine='CYCLES'; scene.cycles.samples=16; scene.cycles.use_denoising=False
scene.world.color=(0.18,0.18,0.18)
scene.render.resolution_x=900; scene.render.resolution_y=1200; scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'; scene.render.filepath=f'{root}/assets/block_library/equipment/equipment_preview.png'
bpy.ops.render.render(write_still=True)
