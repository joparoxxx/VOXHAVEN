"""Render the rank overlays with the iron pickaxe as a composition example."""
import bpy, os, math
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
for index in range(10):
    x = (index % 5) * .9
    z = -(index // 5) * 1.2
    for path in (f'{root}/assets/block_library/equipment/models/iron_pickaxe.glb',
                 f'{root}/assets/block_library/equipment/ranks/rank_{index+1:02d}.glb'):
        bpy.ops.import_scene.gltf(filepath=path)
        bpy.context.selected_objects[0].location = (x,0,z)
    bpy.ops.object.text_add(location=(x-.12,0,z-.15), rotation=(math.pi/2,0,0))
    bpy.context.object.data.body = f'+{index+1}'
    bpy.context.object.data.size = .18
bpy.ops.object.camera_add(location=(1.8,-12,-.27), rotation=(math.pi/2,0,0))
cam=bpy.context.object; cam.data.type='ORTHO'; cam.data.ortho_scale=5.1
scene=bpy.context.scene; scene.camera=cam
bpy.ops.object.light_add(type='AREA',location=(1,-5,2))
bpy.context.object.data.energy=900; bpy.context.object.data.size=8
scene.render.engine='CYCLES'; scene.cycles.samples=16; scene.cycles.use_denoising=False
scene.world.color=(.18,.18,.18)
scene.render.resolution_x=1200; scene.render.resolution_y=600; scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.filepath=f'{root}/assets/block_library/equipment/ranks_preview.png'
bpy.ops.render.render(write_still=True)
