"""Original VOXHAVEN hauling prop prototypes; run with Blender 4.3+.

blender -b -t 1 --python tools/generate_hauler_models.py
Y-up in exported glTF, one unit per block, visual-only, no baked animation.
"""
import bpy, os, math
from mathutils import Vector

ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
OUT=os.path.join(ROOT,'assets/block_library/equipment/hauler/models')
os.makedirs(OUT,exist_ok=True)
PALETTE={'wood':(.38,.20,.09,1),'light':(.63,.42,.22,1),'dark':(.15,.09,.055,1),
         'fabric':(.60,.52,.36,1),'seam':(.30,.25,.16,1),'copper':(.70,.34,.16,1),
         'iron':(.28,.33,.36,1),'teal':(.12,.63,.62,1),'navy':(.07,.13,.23,1),
         'sky':(.43,.81,.90,1),'load':(.46,.31,.19,1)}
material=bpy.data.materials.new('hauler_vertex_colors');material.use_nodes=True
nodes=material.node_tree.nodes
vertex=nodes.new('ShaderNodeVertexColor');vertex.layer_name='Color'
principled=nodes.get('Principled BSDF');principled.inputs['Roughness'].default_value=.85
material.node_tree.links.new(vertex.outputs['Color'],principled.inputs['Base Color'])

def colorize(obj,color):
    attr=obj.data.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='CORNER')
    for item in attr.data:item.color=PALETTE[color]
    obj.data.materials.append(material)
    return obj

def box(name,pos,size,color):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    obj=bpy.context.object;obj.name=name;obj.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return colorize(obj,color)

def sack_body():
    # Tapered textile silhouette, with a broader lower portion and sloped shoulders.
    verts=[(-.23,-.16,0),(.23,-.16,0),(.23,.16,0),(-.23,.16,0),
           (-.16,-.12,.48),(.16,-.12,.48),(.16,.12,.48),(-.16,.12,.48)]
    faces=[(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]
    mesh=bpy.data.meshes.new('sack_mesh');mesh.from_pydata(verts,[],faces);mesh.update()
    obj=bpy.data.objects.new('sack_body',mesh);bpy.context.collection.objects.link(obj)
    return colorize(obj,'fabric')

def beam(name,a,b,width,depth,color):
    a,b=Vector(a),Vector(b);m=(a+b)*.5
    obj=box(name,m,(width,depth,(a-b).length),color)
    obj.rotation_euler[0]=math.atan2(-(b.y-a.y),b.z-a.z)
    obj.rotation_euler[1]=math.atan2((b.x-a.x),math.sqrt((b.y-a.y)**2+(b.z-a.z)**2))
    return obj

def wheel(name,x,y,z,r,color):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8,radius=r,depth=.10,location=(x,y,z),rotation=(0,math.pi/2,0))
    obj=bpy.context.object;obj.name=name
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    return colorize(obj,color)

def merge(objects,name):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join();obj=bpy.context.object;obj.name=name
    bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    return obj

def create(asset_id):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    parts=[];moving=[]
    if asset_id=='wood_hand_carry':
        parts += [box('crate',(0,0,.22),(.50,.36,.44),'light'),
                  box('binding_front',(0,-.187,.22),(.07,.014,.44),'dark'),
                  box('binding_top',(0,0,.445),(.07,.36,.014),'dark'),
                  box('rim', (0,0,.41),(.52,.38,.055),'wood')]
    elif asset_id=='stone_shoulder_sack':
        parts += [sack_body(),box('folded_top',(0,0,.51),(.24,.20,.09),'fabric'),
                  box('tie',(0,0,.49),(.28,.23,.04),'seam'),
                  box('knot',(.14,-.01,.49),(.08,.09,.07),'seam')]
    elif asset_id=='copper_carrier_frame':
        parts += [box('cargo_basket',(0,0,.31),(.48,.30,.42),'light'),
                  box('frame_left',(-.28,0,.34),(.06,.39,.64),'copper'),
                  box('frame_right',(.28,0,.34),(.06,.39,.64),'copper'),
                  box('bottom',(0,0,.055),(.62,.42,.07),'wood'),
                  box('crossbar',(0,.19,.57),(.60,.05,.055),'copper'),
                  box('strap_left',(-.16,-.165,.31),(.055,.035,.38),'dark'),
                  box('strap_right',(.16,-.165,.31),(.055,.035,.38),'dark')]
    elif asset_id=='iron_wheelbarrow':
        parts += [box('tray',(0,0,.39),(.60,.76,.18),'wood'),
                  box('side_l',(-.29,0,.53),(.06,.76,.20),'light'),
                  box('side_r',(.29,0,.53),(.06,.76,.20),'light'),
                  box('front',(0,.35,.53),(.60,.06,.20),'light'),
                  box('rear',(0,-.35,.53),(.60,.06,.20),'light'),
                  beam('handle_l',(-.23,-.33,.36),(-.30,-.90,.60),.06,.06,'iron'),
                  beam('handle_r',(.23,-.33,.36),(.30,-.90,.60),.06,.06,'iron'),
                  box('leg_l',(-.22,-.24,.18),(.07,.07,.36),'iron'),
                  box('leg_r',(.22,-.24,.18),(.07,.07,.36),'iron')]
        moving.append(wheel('wheel_center',0,.39,.17,.17,'iron'))
    elif asset_id=='diamond_hauler_cart':
        parts += [box('floor',(0,0,.34),(.72,.76,.12),'wood'),
                  box('wall_l',(-.34,0,.55),(.07,.76,.34),'iron'),
                  box('wall_r',(.34,0,.55),(.07,.76,.34),'iron'),
                  box('wall_front',(0,.35,.55),(.72,.07,.34),'light'),
                  box('wall_back',(0,-.35,.55),(.72,.07,.34),'light'),
                  box('rim_front',(0,.39,.72),(.72,.06,.07),'teal'),
                  box('rim_back',(0,-.39,.72),(.72,.06,.07),'teal'),
                  beam('shaft_l',(-.26,-.36,.33),(-.30,-1.05,.54),.055,.055,'iron'),
                  beam('shaft_r',(.26,-.36,.33),(.30,-1.05,.54),.055,.055,'iron')]
        moving += [wheel('wheel_left',-.43,0,.22,.22,'iron'),wheel('wheel_right',.43,0,.22,.22,'iron')]
    elif asset_id=='heavensteal_haven_sled':
        parts += [box('platform',(0,0,.27),(.78,1.00,.13),'navy'),
                  box('rail_left',(-.36,0,.38),(.08,.94,.10),'iron'),
                  box('rail_right',(.36,0,.38),(.08,.94,.10),'iron'),
                  box('rear_core',(0,.40,.48),(.22,.18,.32),'sky'),
                  box('runner_l',(-.30,0,.15),(.12,.92,.07),'sky'),
                  box('runner_r',(.30,0,.15),(.12,.92,.07),'sky'),
                  box('wing_l',(-.47,.12,.25),(.18,.42,.06),'iron'),
                  box('wing_r',(.47,.12,.25),(.18,.42,.06),'iron'),
                  beam('tether',(0,-.48,.35),(0,-1.03,.50),.055,.055,'iron')]
    frame=merge(parts,'frame')
    bpy.ops.object.select_all(action='DESELECT');frame.select_set(True)
    for obj in moving:obj.select_set(True)
    bpy.context.view_layer.objects.active=frame
    tris=sum(sum(len(p.vertices)-2 for p in obj.data.polygons) for obj in [frame]+moving)
    assert tris<=200,(asset_id,tris)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,asset_id+'.glb'),export_format='GLB',use_selection=True,export_yup=True)
    print('HAULER_MODEL',asset_id,'triangles',tris,'movable_wheels',len(moving))

for name in ('wood_hand_carry','stone_shoulder_sack','copper_carrier_frame','iron_wheelbarrow','diamond_hauler_cart','heavensteal_haven_sled'):
    create(name)
