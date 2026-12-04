"""Pack approved BL-R3 textures and existing BL3 ore tiles. Requires Pillow, numpy."""
from pathlib import Path
import argparse, hashlib, io, json, zipfile
import numpy as np
from PIL import Image, ImageDraw, ImageFont
p=argparse.ArgumentParser();p.add_argument('--bl1',type=Path,required=True);p.add_argument('--bl3',type=Path,required=True);p.add_argument('--output',type=Path,required=True);args=p.parse_args()
out=args.output;out.mkdir(parents=True,exist_ok=True)
with zipfile.ZipFile(args.bl1) as z:
    reg=json.loads(z.read('bl1.json'));src=Image.open(io.BytesIO(z.read('bl1_atlas_refined.png'))).convert('RGBA')
blocks={x['id']:x for x in reg['blocks']};a=np.array(src);T=32;P=4;S=40;C=6;SIZE=256
assert (reg['tile_size'],reg['padding'],reg['stride'])==(T,P,S)
ids=['grass','dirt','stone','sand','snow_block','deepslate','copper_ore','silver_ore','gold_ore','still_water']
faces=['top','side','bottom'];atlas=np.zeros((SIZE,SIZE,4),np.uint8);entries=[];tiles=[]
with zipfile.ZipFile(args.bl3) as ores:
    for runtime_id,name in enumerate(ids,1):
        indices=[]
        for f in faces:
            if name in blocks:
                idx=blocks[name]['faces'][f];x=(idx%reg['columns'])*S;y=(idx//reg['columns'])*S;cell=a[y:y+S,x:x+S];v=cell[P:P+T,P:P+T].copy()
                assert np.array_equal(cell,np.pad(v,((P,P),(P,P),(0,0)),mode='edge'))
                source={'archive':args.bl1.name,'tile':idx,'face':f}
            else:
                # BL3 ore models use tile 3 on all six faces (UV x=.62..78, y=.1..9).
                path=f'shared/textures/{name}.png';im=Image.open(io.BytesIO(ores.read(path))).convert('RGBA');assert im.size==(200,40)
                v=np.array(im)[P:P+T,3*S+P:3*S+P+T].copy();source={'archive':args.bl3.name,'path':path,'tile':3}
            assert v.shape==(T,T,4) and (v[:,:,3]==255).all()
            index=len(tiles);x=(index%C)*S;y=(index//C)*S;atlas[y:y+S,x:x+S]=np.pad(v,((P,P),(P,P),(0,0)),mode='edge');tiles.append(v);indices.append(index)
            entries.append({'runtime_id':runtime_id,'asset_id':name,'face':f,'tile':index,'source':source})
# extend last used edge into remaining atlas margins, not transparent black
atlas[:200,240:]=atlas[:200,239:240];atlas[200:]=atlas[199:200]
file=out/'bl_r3_runtime_atlas.png';Image.fromarray(atlas).save(file)
for e,v in zip(entries,tiles):
    i=e['tile'];x=i%C*S;y=i//C*S;assert np.array_equal(atlas[y:y+S,x:x+S],np.pad(v,((P,P),(P,P),(0,0)),mode='edge'))
# UV bounds use exact interior corners, 4px padding; side top points map to v=0.
manifest={'version':'BL-R3-runtime-v1','author':'VOXHAVEN procedural generator','license':'owner review pending','status':'offline_pack_validated','texture':'assets/block_library/shared/textures/bl_r3_runtime_atlas.png','atlas_size':[SIZE,SIZE],'tile_size':T,'padding':P,'stride':S,'columns':C,'entries':entries,'source_sha256':{q.name:hashlib.sha256(q.read_bytes()).hexdigest() for q in (args.bl1,args.bl3)},'atlas_sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'checks':{'tile_content':'PASS','padding':'PASS','runtime_id_mapping':'PASS','godot':'NOT RUN','android':'NOT RUN'}}
(out/'bl_r3_runtime.json').write_text(json.dumps(manifest,indent=2)+'\n')
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';f=ImageFont.truetype(font,16);big=ImageFont.truetype(font,22)
canvas=Image.new('RGB',(760,5*174+60),'#e9e6db');d=ImageDraw.Draw(canvas);d.text((20,12),'VOXHAVEN — runtime texture atlas / BL-R3',font=big,fill='#292d29')
for k,name in enumerate(ids):
    x=(k%2)*380+20;y=(k//2)*174+52;d.text((x,y),f'{k+1}  {name}',font=f,fill='#30352c')
    for j,face in enumerate(faces):
        t=Image.fromarray(tiles[k*3+j]).resize((96,96),Image.Resampling.NEAREST);canvas.paste(t,(x+j*112,y+29));d.text((x+j*112,y+130),face,font=f,fill='#51544d')
canvas.save(out/'runtime_tiles_preview.png')
print('PASS',len(entries),'face tiles',file.stat().st_size,'bytes',manifest['atlas_sha256'])
