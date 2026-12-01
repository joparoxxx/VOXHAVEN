"""Render armor pieces from exported GLBs; no character fit is implied."""
import bpy, os, math
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for row,tier in enumerate(['wood','stone','iron','gold','diamond','heavensteal']):
    for col,family in enumerate(['armor','leggings','boots']):
        bpy.ops.import_scene.gltf(filepath=f'{root}/assets/block_library/equipment/armor/{tier}_{family}.glb')
        # Preserve left/right local origins and only translate the imported group.
        center={'armor':1.17,'leggings':.64,'boots':.11}[family]
        for obj in bpy.context.selected_objects: obj.location += Vector((col*1.05,0,-row*1.18-center))
    bpy.ops.object.text_add(location=(-1.5,0,-row*1.18-.06),rotation=(math.pi/2,0,0))
    bpy.context.object.data.body=tier.upper();bpy.context.object.data.size=.16
bpy.ops.object.camera_add(location=(1.05,-15,-2.95),rotation=(math.pi/2,0,0))
camera=bpy.context.object;camera.data.type='ORTHO';camera.data.ortho_scale=8
scene=bpy.context.scene;scene.camera=camera
bpy.ops.object.light_add(type='AREA',location=(0,-5,1));bpy.context.object.data.energy=900;bpy.context.object.data.size=9
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.world.color=(.18,.18,.18)
scene.render.resolution_x=900;scene.render.resolution_y=1300;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.filepath=f'{root}/assets/block_library/equipment/armor_preview.png'
bpy.ops.render.render(write_still=True)
