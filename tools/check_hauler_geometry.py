"""Report exported mesh bounds and triangle counts after Blender glTF reimport."""
import bpy, glob, os, math
from mathutils import Vector
root=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
paths=sorted(glob.glob(f'{root}/assets/block_library/equipment/hauler/models/*.glb'))
assert len(paths)==6
for path in paths:
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=path)
    meshes=[o for o in bpy.context.selected_objects if o.type=='MESH']
    assert meshes
    points=[obj.matrix_world @ Vector(corner) for obj in meshes for corner in obj.bound_box]
    lo=[min(v[i] for v in points) for i in range(3)]
    hi=[max(v[i] for v in points) for i in range(3)]
    tris=sum(sum(len(p.vertices)-2 for p in obj.data.polygons) for obj in meshes)
    assert 0 < tris <= 200 and all(math.isfinite(v) for v in lo+hi)
    print('VALID_MODEL',os.path.basename(path),'size_xyz',*[round(hi[i]-lo[i],3) for i in range(3)],'triangles',tris,'meshes',len(meshes))
