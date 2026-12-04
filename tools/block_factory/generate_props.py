"""BL-R7.2: reuse original source GLB geometry; no GLB export. Requires numpy, Pillow, trimesh, generate_construction.py."""
import argparse,base64,hashlib,io,json,zipfile
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
import trimesh
from generate_construction import MATERIALS,make_tile,source_quads,density_quads,pack
SHAPES=['table','bench','chair','shelf','chest','crate','barrel','furnace','bed','workbench','planter','lantern','statue','arch']
ACCENTS=[('fabric','78888a','plaster'),('pillow','d0c9b4','plaster'),('brass','b69a58','metal'),('hearth','49474a','basalt'),('soil','69523c','granite'),('amber','c9a15c','plaster')]
def accent(shape,p,ax,sg):
    lo,hi=p.min(0),p.max(0)
    if shape=='bed':
        if lo[1]>=.75 and hi[1]>.75 and lo[2]>=-.8125 and hi[2]<=-.4375: return 21
        if lo[1]>=.5 and lo[0]>=-.4375 and hi[0]<=.4375 and lo[2]>=-.875 and hi[2]<=.875: return 20
    if shape=='chest' and lo[2]>=.375 and hi[2]>.375 and lo[0]>=-.0625 and hi[0]<=.0625 and lo[1]>=.4375 and hi[1]<=.6875:return 22
    if shape=='furnace' and lo[0]>=-.25 and hi[0]<=.25 and lo[1]>=.25 and hi[1]<=.75 and lo[2]>=-.25:return 23
    if shape=='planter' and ax==1 and sg==1 and lo[1]==.125:return 24
    if shape=='lantern' and lo[1]>=.125 and hi[1]<=.5 and ax!=1 and max(abs(lo[0]),abs(hi[0]),abs(lo[2]),abs(hi[2]))<=.125:return 25
    return 255

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--source',type=Path,required=True);ap.add_argument('--out',type=Path,required=True);a=ap.parse_args();out=a.out;out.mkdir(parents=True,exist_ok=True)
    z=zipfile.ZipFile(a.source);assert z.testzip() is None;materials=list(MATERIALS);atlas=Image.new('RGB',(256,256),(111,110,103));tiles=[]
    for i,(name,base,mode) in enumerate([(n,*v) for n,v in MATERIALS.items()]+ACCENTS):
        tile=make_tile(name,base,mode);tiles.append(tile);x,y=i%6*40,i//6*40;atlas.paste(Image.fromarray(np.pad(tile,((4,4),(4,4),(0,0)),mode='edge')),(x,y))
        assert np.array_equal(np.asarray(atlas)[y:y+40,x:x+40],np.pad(tile,((4,4),(4,4),(0,0)),mode='edge'))
    atlas.save(out/'bl_r7_props_atlas.png');templates={};keys={};records=[]
    for cat in ['functional','decoration']:
        for r in json.loads(z.read(f'shared/registries/{cat}.json')):
            raw=z.read(r['model']);m=trimesh.load(io.BytesIO(raw),file_type='glb',force='mesh',process=False);shape=r['id'].split('_')[-1];mat=r['id'].removeprefix(cat+'_').removesuffix('_'+shape);key=(m.vertices.tobytes(),m.faces.tobytes(),m.visual.uv.tobytes());assert np.allclose(m.bounds,r['bounds']) and len(m.faces)==r['triangles'] and np.isfinite(m.vertices).all() and (m.area_faces>0).all()
            if shape not in templates:
                qs=source_quads(m);new=density_quads(qs);assert len(new)*2<=200;assert len({tuple(sorted(map(tuple,p))) for p,*_ in new})==len(new)
                ar=lambda qq:sum(np.linalg.norm(np.cross(p[1]-p[0],p[3]-p[0])) for p,*_ in qq)
                assert np.isclose(ar(qs),ar(new));pts=np.array([p for p,*_ in new]).reshape(-1,3);assert np.allclose([pts.min(0),pts.max(0)],m.bounds)
                data=bytearray();acc=[]
                for q in new:
                    p,ax,sg,uv=q;code=accent(shape,p,ax,sg);b=pack([q])+bytes([code]);data.extend(b);acc.append(code);b=np.frombuffer(b,np.uint8);assert np.array_equal((b[:12].astype(int)-128).reshape(4,3)/16,p) and b[12]==ax*2+(sg==1) and np.array_equal(b[13:21].reshape(4,2)/16,uv) and b[21]==code
                templates[shape]=(new,m.bounds.tolist(),len(m.faces),bytes(data),acc);keys[shape]=key
            assert keys[shape]==key
            records.append(dict(id=r['id'],category=cat,source=r['model'],source_sha256=hashlib.sha256(raw).hexdigest(),shape=SHAPES.index(shape),material=materials.index(mat),triangles=len(templates[shape][0])*2,status='offline_validated'))
    assert len(records)==len(set(r['id'] for r in records))==150 and len(templates)==14
    manifest=dict(version='BL-R7.2',author='VOXHAVEN procedural generator',license='owner review pending',source_archive=a.source.name,source_sha256=hashlib.sha256(a.source.read_bytes()).hexdigest(),atlas='bl_r7_props_atlas.png',size=256,materials=materials,accents=[x[0] for x in ACCENTS],shapes=[dict(id=k,bounds=templates[k][1],original_triangles=templates[k][2],triangles=len(templates[k][0])*2,accent_quads=sum(x!=255 for x in templates[k][4])) for k in SHAPES],assets=records,limitations=['visual assets only; no placement, crafting, lighting, farming, collision or interaction','deep mip bleed possible','Android testing pending'])
    (out/'bl_r7_props.json').write_text(json.dumps(manifest,separators=(',',':'))+'\n')
    gd='extends RefCounted\n# BL-R7.2 generated; 22 bytes per quad (last byte: accent tile or 255).\nconst IDS = '+json.dumps([r['id'] for r in records])+'\nconst SHAPE_INDEX = '+json.dumps([r['shape'] for r in records])+'\nconst MATERIAL_INDEX = '+json.dumps([r['material'] for r in records])+'\nconst SHAPES = '+json.dumps(SHAPES)+'\nconst TRIANGLES = '+json.dumps([len(templates[k][0])*2 for k in SHAPES])+'\nconst QUADS_BASE64 = [\n'+''.join('\t"'+base64.b64encode(templates[k][3]).decode()+'",\n' for k in SHAPES)+']\n';(out/'props_data.gd').write_text(gd)
    # Orthographic software rasterizer of actual textured geometry.
    W,H=1200,1000;pix=np.array(Image.new('RGB',(W,H),'#deded3'));zb=np.full((H,W),-1e9);right=np.array([.866,0,-.5]);up=np.array([-.2,.916,-.346]);depth=np.cross(right,up);depth/=np.linalg.norm(depth);light=np.array([.4,.85,.35]);light/=np.linalg.norm(light)
    for i,shape in enumerate(SHAPES):
        cx=i%4*300+150;cy=i//4*250+180;qs,bounds,_,_,acc=templates[shape];mid=(np.array(bounds[0])+np.array(bounds[1]))/2;mid[1]=0;scale=65
        for (pts,ax,sg,uv),code in zip(qs,acc):
            n=np.zeros(3);n[ax]=sg
            if n@depth<=0:continue
            tex=tiles[([0,2,1,0,3,0,2,4,0,2,7,3,4,6][i]) if code==255 else code];p=pts-mid;screen=np.stack([cx+scale*(p@right),cy-scale*(p@up)],1);ds=p@depth;shade=.70+.30*max(0,float(n@light))
            for ix in [(0,1,2),(0,2,3)]:
                s=screen[list(ix)];d=ds[list(ix)];u=uv[list(ix)];lo=np.maximum(np.floor(s.min(0)).astype(int),0);hi=np.minimum(np.ceil(s.max(0)).astype(int),[W-1,H-1]);
                if np.any(hi<lo):continue
                xs,ys=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5);mat=np.stack([s[1]-s[0],s[2]-s[0]],1);w=(np.stack([xs-s[0,0],ys-s[0,1]],-1)@np.linalg.inv(mat).T);aa,bb=w[...,0],w[...,1];mask=(aa>=-1e-7)&(bb>=-1e-7)&(aa+bb<=1+1e-7);dd=d[0]+aa*(d[1]-d[0])+bb*(d[2]-d[0]);region=zb[lo[1]:hi[1]+1,lo[0]:hi[0]+1];mask&=dd>region;region[mask]=dd[mask];tt=u[0]+aa[...,None]*(u[1]-u[0])+bb[...,None]*(u[2]-u[0]);ij=np.clip((tt*32).astype(int),0,31);rgb=(tex[ij[...,1],ij[...,0]]*shade).astype(np.uint8);pix[lo[1]:hi[1]+1,lo[0]:hi[0]+1][mask]=rgb[mask]
    im=Image.fromarray(pix);d=ImageDraw.Draw(im);font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',15);head=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',20)
    for i,k in enumerate(SHAPES):
        x=i%4*300+150;y=i//4*250+211;d.text((x,y),k.title(),font=head,anchor='mm',fill='#353b31');d.text((x,y+23),f'{len(templates[k][0])*2} triangles',font=font,anchor='mm',fill='#52574d')
    im.save(out/'props_preview.png');print('PASS 150 sources, 14 templates, 26 padded tiles, geometry, exact encoding');print([(k,templates[k][2],len(templates[k][0])*2,sum(x!=255 for x in templates[k][4])) for k in SHAPES])
if __name__=='__main__':main()
