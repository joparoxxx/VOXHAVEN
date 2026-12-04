"""Generate original modular VOXHAVEN armor prototypes with Blender 4.3+."""
import bpy, os, importlib.util
root=os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
spec=importlib.util.spec_from_file_location('vox_equipment',f'{root}/tools/generate_voxhaven_equipment.py')
core=importlib.util.module_from_spec(spec);spec.loader.exec_module(core)
out=f'{root}/assets/block_library/equipment/armor';os.makedirs(out,exist_ok=True)

def joined(name, pieces, pivot):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in pieces: obj.select_set(True)
    bpy.context.view_layer.objects.active=pieces[0]
    bpy.ops.object.join()
    obj=bpy.context.object;obj.name=name
    bpy.context.scene.cursor.location=pivot
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    return obj

def armor(tier,family,dark,light):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    objects=[]
    if family=='armor':
        # Protective plates leave the inside open for a future fitted character.
        plates=[core.box('front',(0,-.17,1.17),(.56,.055,.60),light),
                core.box('back',(0,.17,1.17),(.56,.055,.60),dark),
                core.box('left',(-.29,0,1.17),(.05,.34,.60),dark),
                core.box('right',(.29,0,1.17),(.05,.34,.60),dark)]
        if tier in ('stone','iron','gold','diamond','heavensteal'):
            plates += [core.box('shoulder_l',(-.34,0,1.50),(.17,.42,.10),light),core.box('shoulder_r',(.34,0,1.50),(.17,.42,.10),light)]
        if tier in ('iron','diamond','heavensteal'):
            plates += [core.box('center',(0,-.205,1.20),(.12,.025,.45),dark)]
        if tier in ('gold','heavensteal'):
            plates += [core.box('crest',(0,-.22,1.40),(.15,.025,.13),light)]
        objects.append(joined('chest',plates,(0,0,0)))
    else:
        for side,sign in [('left',-1),('right',1)]:
            x=sign*.16
            if family=='leggings':
                pieces=[core.box('thigh_front',(x,-.105,.64),(.24,.04,.50),light),
                        core.box('thigh_back',(x,.105,.64),(.24,.04,.50),dark),
                        core.box('outer',(x+sign*.12,0,.64),(.04,.21,.50),dark)]
                if tier in ('stone','iron','gold','diamond','heavensteal'):
                    pieces.append(core.box('knee',(x,-.14,.42),(.25,.05,.10),light))
                if tier in ('diamond','heavensteal'):
                    pieces.append(core.box('ridge',(x+sign*.14,0,.72),(.05,.22,.24),light))
                if tier=='heavensteal':
                    pieces.append(core.box('wing',(x+sign*.18,0,.84),(.10,.20,.12),dark))
                pivot=(x,0,.89)
            else:
                pieces=[core.box('toe',(x,-.09,.09),(.26,.35,.18),light),
                        core.box('heel',(x,.10,.11),(.26,.13,.22),dark)]
                if tier in ('stone','iron','gold','diamond','heavensteal'):
                    pieces.append(core.box('cuff',(x,0,.22),(.28,.27,.08),dark))
                if tier in ('gold','diamond','heavensteal'):
                    pieces.append(core.box('toe_cap',(x,-.27,.10),(.27,.06,.15),dark))
                if tier=='heavensteal':
                    pieces.append(core.box('wing',(x+sign*.15,0,.27),(.10,.22,.10),light))
                pivot=(x,0,.24)
            objects.append(joined(side,pieces,pivot))
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects: obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    assert sum(len(o.data.polygons)*2 for o in objects)<=200
    bpy.ops.export_scene.gltf(filepath=f'{out}/{tier}_{family}.glb',export_format='GLB',use_selection=True,export_yup=True)

for tier,colors in core.TIERS.items():
    for family in ('armor','leggings','boots'): armor(tier,family,*colors)
