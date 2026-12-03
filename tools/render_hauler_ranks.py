"""Render the original 3D upgrade badges for visual review."""
import bpy, os
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
out=f'{root}/hauler_work/rank_renders';os.makedirs(out,exist_ok=True)
for rank in range(1,11):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=f'{root}/assets/block_library/equipment/hauler/ranks/hauler_rank_{rank:02d}.glb')
    bpy.ops.object.camera_add(location=(0,-2,.035));cam=bpy.context.object
    cam.rotation_euler=(Vector((0,0,.035))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type='ORTHO';cam.data.ortho_scale=.28;bpy.context.scene.camera=cam
    bpy.ops.object.light_add(type='AREA',location=(-1,-2,2));bpy.context.object.data.energy=150;bpy.context.object.data.size=3
    s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=8;s.cycles.use_denoising=False;s.world.color=(.18,.18,.18)
    s.render.resolution_x=250;s.render.resolution_y=180;s.render.resolution_percentage=100
    s.render.image_settings.file_format='PNG';s.render.filepath=f'{out}/{rank:02d}.png';bpy.ops.render.render(write_still=True)
