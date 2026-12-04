"""Render sword/bow prototype overview from exported GLBs."""
import bpy, os, math
root=os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
for row,tier in enumerate(['wood','stone','iron','gold','diamond','heavensteal']):
    for col,family in enumerate(['sword','bow']):
        bpy.ops.import_scene.gltf(filepath=f'{root}/assets/block_library/equipment/models/{tier}_{family}.glb')
        bpy.context.selected_objects[0].location=(col*1.15,0,-row*1.2)
    bpy.ops.object.text_add(location=(-1.35,0,-row*1.2+.45),rotation=(math.pi/2,0,0))
    bpy.context.object.data.body=tier.upper(); bpy.context.object.data.size=.16
bpy.ops.object.camera_add(location=(.55,-15,-2.5),rotation=(math.pi/2,0,0))
cam=bpy.context.object; cam.data.type='ORTHO'; cam.data.ortho_scale=8.3
scene=bpy.context.scene; scene.camera=cam
bpy.ops.object.light_add(type='AREA',location=(0,-5,1)); bpy.context.object.data.energy=900; bpy.context.object.data.size=9
scene.render.engine='CYCLES'; scene.cycles.samples=16; scene.cycles.use_denoising=False; scene.world.color=(.18,.18,.18)
scene.render.resolution_x=850; scene.render.resolution_y=1300; scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'; scene.render.filepath=f'{root}/assets/block_library/equipment/weapons_preview.png'
bpy.ops.render.render(write_still=True)
