"""BL-R7.1: original architecture material refinement, using existing GLB geometry only.
No GLB export. Requires numpy, Pillow, trimesh. Source ZIPs are not modified.
"""
import argparse,base64,hashlib,io,json,math,random,zipfile
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
import trimesh

MATERIALS={
'oak_plank':('a0845d','wood'),'birch_plank':('c4b58d','wood'),'spruce_plank':('80664d','wood'),'dark_wood':('624b3e','wood'),
'stone_brick':('858689','brick'),'cobble':('797c7b','cobble'),'sandstone':('c5ad7e','sandstone'),'clay_brick':('a76d58','brick'),
'slate':('626b75','slate'),'limestone':('b5b3a0','limestone'),'granite':('a58b82','granite'),'basalt':('53565b','basalt'),
'marble':('c9c7bd','marble'),'adobe':('ad9273','adobe'),'moss_brick':('78816a','moss'),'iron_panel':('93999b','metal'),
'copper_panel':('a77858','metal'),'white_plaster':('d4d0c0','plaster'),'terracotta':('b08068','terracotta'),'dark_brick':('59565a','brick')}
SHAPES=['block','slab','stairs','wall','pillar','arch','gate','fence','roof','tower','bridge']
T,P,STRIDE,COLS,SIZE=32,4,40,6,256

def make_tile(name,base,mode):
    rng=random.Random(int(hashlib.sha256(('R7:'+name).encode()).hexdigest()[:16],16)); base=np.array(tuple(bytes.fromhex(base)),dtype=int)
    # Work on a 31x31 periodic domain and duplicate edges for exact matching.
    # Small wrapped patches create low contrast material texture without a diagonal hash pattern.
    n=31; yy,xx=np.indices((n,n)); a=np.zeros((n,n),dtype=int); tint=np.zeros((n,n,3),dtype=int)
    def patch(x,y,w,h,value):
        a[np.ix_((np.arange(y,y+h)%n),(np.arange(x,x+w)%n))]=value
    for _ in range(72):
        patch(rng.randrange(n),rng.randrange(n),rng.randrange(1,5),rng.randrange(1,4),rng.choice([-7,-4,3,6]))
    if mode=='wood':
        for row,y in enumerate([0,8,16,24]):
            h=([8,8,8,7][row]); a[y:y+h]+=rng.choice([-5,0,5]); a[y,:]=-19; a[(y+1)%n,:]=8
            seam=[5,20,11,25][row];a[y:y+h,seam]=-14
            for _ in range(7):patch(rng.randrange(n),y+rng.randrange(2,h),rng.randrange(4,13),1,rng.choice([-8,-5,5,8]))
        a[[0],:]=-19
    elif mode in ('brick','moss','adobe','sandstone','limestone','terracotta','basalt'):
        rows=4 if mode in ('brick','moss','terracotta') else 2
        heights=[8,8,8,7] if rows==4 else [16,15]
        y=0
        for row,h in enumerate(heights):
            offset=0 if row%2==0 else 8
            for k in range(2):
                x=(offset+16*k)%n; w=16 if k==0 else 15
                ids=np.arange(x,x+w)%n;a[np.ix_(np.arange(y,y+h),ids)]+=rng.choice([-7,0,5]);a[y:y+h,x]=-18;a[y:y+h,(x+1)%n]+=5
            a[y,:]=-21 if mode not in ('adobe','sandstone','limestone') else -14;a[(y+1)%n,:]+=7
            y+=h
        if mode=='moss':
            for _ in range(11):
                x,y=rng.randrange(n),rng.randrange(n);tint[np.ix_(np.arange(y,y+2)%n,np.arange(x,x+rng.randrange(2,6))%n)]=[-10,5,-11]
    elif mode=='cobble':
        # Periodic nearest seed cells, mortar wherever two cells touch.
        seeds=[(4,4),(15,2),(26,6),(9,15),(23,17),(3,25),(17,26),(28,27)]
        d=np.stack([np.minimum(abs(xx-x),n-abs(xx-x))**2+np.minimum(abs(yy-y),n-abs(yy-y))**2 for x,y in seeds]); ids=d.argmin(0)
        a+=np.array([rng.randrange(-9,10) for _ in seeds])[ids];edge=(ids!=np.roll(ids,1,0))|(ids!=np.roll(ids,1,1));a[edge]=-22
    elif mode=='slate':
        for y in [0,5,13,22]:a[y,:]=-15;a[(y+1)%n,:]+=6
    elif mode=='granite':
        for _ in range(85):patch(rng.randrange(n),rng.randrange(n),rng.randrange(1,3),rng.randrange(1,3),rng.choice([-15,-8,9,15]))
    elif mode=='marble':
        for y in range(n):
            x=(y+round(2*math.sin(y*2*math.pi/n)))%n;a[y,x]=-13;a[y,(x+1)%n]=-6
    elif mode=='metal':
        a[0,:]=-19;a[:,0]=-19;a[1,:]=10;a[:,1]=10
        for y in (4,26):
            for x in (4,26):a[y:y+2,x:x+2]=-21;a[y,x]=14
    elif mode=='plaster':
        a=np.rint(a*.6).astype(int)
    im=np.clip(base+a[...,None]+tint,0,255).astype(np.uint8)
    im=np.pad(im,((0,1),(0,1),(0,0)),mode='wrap')
    assert np.array_equal(im[0],im[-1]) and np.array_equal(im[:,0],im[:,-1])
    return im

def source_quads(mesh):
    assert len(mesh.vertices)%4==0 and len(mesh.faces)==len(mesh.vertices)//2
    out=[]
    for i in range(len(mesh.vertices)//4):
        p=mesh.vertices[i*4:i*4+4];f=mesh.faces[i*2:i*2+2]-i*4
        assert set(f.flatten())=={0,1,2,3}
        n=np.cross(p[f[0,1]]-p[f[0,0]],p[f[0,2]]-p[f[0,0]]); n=n/np.linalg.norm(n)
        axis=int(np.argmax(abs(n)));sgn=int(round(n[axis]));assert np.count_nonzero(np.abs(n)>1e-6)==1
        # Godot clockwise order.
        if np.dot(np.cross(p[1]-p[0],p[2]-p[0]),n)>0:p=p[[0,3,2,1]]
        assert np.dot(np.cross(p[1]-p[0],p[2]-p[0]),n)<0
        assert np.allclose(p*16,np.rint(p*16))
        out.append((p,axis,sgn))
    return out

def density_quads(qs):
    result=[]
    for p,ax,sign in qs:
        # Tile on a 1-block grid, clipping the UV range instead of stretching on slabs and narrow posts.
        u=2 if ax==0 else 0;v=2 if ax==1 else 1
        def split(lo,hi):return [lo]+[float(x) for x in range(math.floor(lo)+1,math.ceil(hi)) if lo<x<hi]+[hi]
        uu=split(p[:,u].min(),p[:,u].max());vv=split(p[:,v].min(),p[:,v].max())
        n=np.zeros(3);n[ax]=sign
        for l,r in zip(uu,uu[1:]):
            for b,t in zip(vv,vv[1:]):
                pts=np.zeros((4,3));pts[:,ax]=p[0,ax];pts[:,u]=[l,r,r,l];pts[:,v]=[b,b,t,t]
                if np.dot(np.cross(pts[1]-pts[0],pts[2]-pts[0]),n)>0:pts=pts[[0,3,2,1]]
                uv=np.stack([pts[:,u]-math.floor(l),1-(pts[:,v]-math.floor(b))],axis=1)
                assert np.all((uv>=0)&(uv<=1)) and np.allclose(uv*16,np.rint(uv*16))
                result.append((pts,ax,sign,uv))
    return result

def pack(qs):
    data=bytearray()
    for p,ax,sign,uv in qs:
        data.extend((np.rint(p*16).astype(int)+128).flatten().tolist());data.append(ax*2+(sign==1));data.extend(np.rint(uv*16).astype(int).flatten().tolist())
    return bytes(data)

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--bl34',type=Path,required=True);ap.add_argument('--bl567',type=Path,required=True);ap.add_argument('--out',type=Path,required=True);args=ap.parse_args();out=args.out;out.mkdir(parents=True,exist_ok=True)
    archives=[zipfile.ZipFile(args.bl34),zipfile.ZipFile(args.bl567)];assert all(z.testzip() is None for z in archives)
    materials=list(MATERIALS);atlas=Image.new('RGB',(SIZE,SIZE),(111,110,103));tiles=[]
    for i,(name,(base,mode)) in enumerate(MATERIALS.items()):
        tile=make_tile(name,base,mode);tiles.append(tile);pad=np.pad(tile,((P,P),(P,P),(0,0)),mode='edge');atlas.paste(Image.fromarray(pad),((i%COLS)*STRIDE,(i//COLS)*STRIDE))
    atlas.save(out/'bl_r7_architecture_atlas.png')
    arr=np.array(atlas)
    for i,tile in enumerate(tiles):
        x,y=(i%COLS)*STRIDE,(i//COLS)*STRIDE;assert np.array_equal(arr[y:y+STRIDE,x:x+STRIDE],np.pad(tile,((P,P),(P,P),(0,0)),mode='edge'))
    templates={};geometry_keys={};records=[]
    for z,cat in zip(archives,['construction','structures']):
        for r in json.loads(z.read(f'shared/registries/{cat}.json')):
            raw=z.read(r['model']); m=trimesh.load(io.BytesIO(raw),file_type='glb',force='mesh',process=False);shape=r['id'].split('_')[-1];mat=r['id'].removeprefix('structures_').removesuffix('_'+shape)
            key=(m.vertices.tobytes(),m.faces.tobytes(),m.visual.uv.tobytes());assert np.allclose(m.bounds,r['bounds']) and len(m.faces)==r['triangles'] and np.isfinite(m.vertices).all() and (m.area_faces>0).all()
            if shape not in templates:
                qs=source_quads(m);new=density_quads(qs)
                orig_area=sum(np.linalg.norm(np.cross(p[1]-p[0],p[3]-p[0])) for p,ax,sg in qs)
                new_area=sum(np.linalg.norm(np.cross(p[1]-p[0],p[3]-p[0])) for p,ax,sg,uv in new);assert np.isclose(orig_area,new_area)
                assert len({tuple(sorted(map(tuple,p))) for p,*_ in new})==len(new)
                assert np.allclose(np.array([p for p,*_ in new]).reshape(-1,3).min(0),m.bounds[0]) and np.allclose(np.array([p for p,*_ in new]).reshape(-1,3).max(0),m.bounds[1])
                assert len(new)*2<=200,(shape,len(new)*2)
                data=pack(new)
                for i,(p,ax,sg,uv) in enumerate(new):
                    b=np.frombuffer(data[i*21:(i+1)*21],np.uint8);assert np.array_equal((b[:12].astype(int)-128).reshape(4,3)/16,p) and b[12]==ax*2+(sg==1) and np.array_equal(b[13:].reshape(4,2)/16,uv)
                templates[shape]=(new,m.bounds.tolist(),len(m.faces),data);geometry_keys[shape]=key
            assert key==geometry_keys[shape],r['id']
            records.append({'id':r['id'],'source':r['model'],'source_sha256':hashlib.sha256(raw).hexdigest(),'shape':SHAPES.index(shape),'material':materials.index(mat),'triangles':len(templates[shape][0])*2,'status':'offline_validated'})
    assert len(records)==160 and len({r['id'] for r in records})==160 and len(templates)==11
    manifest={'version':'BL-R7.1','author':'VOXHAVEN procedural generator','license':'owner review pending','source_archives':{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in [args.bl34,args.bl567]},'atlas':'bl_r7_architecture_atlas.png','size':SIZE,'tile':T,'padding':P,'materials':materials,'shapes':[{'id':k,'bounds':templates[k][1],'original_triangles':templates[k][2],'triangles':len(templates[k][0])*2} for k in SHAPES],'assets':records,'limitations':['visual mesh library only; no construction placement/collision/recipes or persisted IDs','4px padding does not eliminate all deep-mip bleed','Android tests pending']}
    (out/'bl_r7_architecture.json').write_text(json.dumps(manifest,separators=(',',':'))+'\n')
    gd='extends RefCounted\n# Generated by generate_construction.py; shared shape quads, 21 bytes each.\nconst MATERIALS = '+json.dumps(materials)+'\nconst SHAPES = '+json.dumps(SHAPES)+'\nconst TRIANGLES = '+json.dumps([len(templates[k][0])*2 for k in SHAPES])+'\nconst QUADS_BASE64 = [\n'+''.join('\t"'+base64.b64encode(templates[k][3]).decode()+'",\n' for k in SHAPES)+']\n'
    (out/'architecture_data.gd').write_text(gd)
    # Actual before/after tile preview: source interior tile index 3, repeated 2x2.
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',15);head=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',22)
    im=Image.new('RGB',(1000,5*186+55),'#e5e3d8');d=ImageDraw.Draw(im);d.text((18,12),'BL-R7.1  |  Original → refined material tiles (2×2 repeat)',font=head,fill='#30362e')
    for i,name in enumerate(materials):
        x=(i%4)*250;y=55+(i//4)*186;old=Image.open(io.BytesIO(archives[0].read('shared/textures/'+name+'.png'))).convert('RGB').crop((124,4,156,36));new=Image.fromarray(tiles[i]);d.text((x+12,y),name.replace('_',' ').title(),font=font,fill='#343a32')
        for j,t in enumerate([old,new]):
            panel=Image.new('RGB',(64,64));
            for a in range(2):
                for b in range(2):panel.paste(t,(a*32,b*32))
            im.paste(panel.resize((112,112),Image.Resampling.NEAREST),(x+8+j*120,y+26))
        d.text((x+8,y+141),'Before',font=font,fill='#55594f');d.text((x+128,y+141),'After',font=font,fill='#55594f')
    im.save(out/'materials_comparison.png')
    # Render source-derived refined meshes using actual tile UVs and clockwise outward normals.
    W,H=1200,1050;pix=np.array(Image.new('RGB',(W,H),'#deded3'));zb=np.full((H,W),-1e9);right=np.array([.866,0,-.5]);up=np.array([-.2,.916,-.346]);depth=np.cross(right,up);depth/=np.linalg.norm(depth);light=np.array([.4,.85,.35]);light/=np.linalg.norm(light)
    for i,shape in enumerate(SHAPES):
        cx=(i%4)*300+150;cy=(i//4)*340+225;qs,bounds,_,_=templates[shape];mid=(np.array(bounds[0])+np.array(bounds[1]))/2;mid[1]=0;tex=tiles[[0,4,1,2,6,7,3,0,8,4,0][i]];scale=75
        for pts,ax,sg,uv in qs:
            n=np.zeros(3);n[ax]=sg
            if n@depth<=0:continue
            p=pts-mid;screen=np.stack([cx+scale*(p@right),cy-scale*(p@up)],1);ds=p@depth;shade=.70+.30*max(0,float(n@light))
            for ix in [(0,1,2),(0,2,3)]:
                s=screen[list(ix)];d=ds[list(ix)];u=uv[list(ix)];lo=np.maximum(np.floor(s.min(0)).astype(int),0);hi=np.minimum(np.ceil(s.max(0)).astype(int),[W-1,H-1]);
                if np.any(hi<lo):continue
                xs,ys=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5);mat=np.stack([s[1]-s[0],s[2]-s[0]],1);w=(np.stack([xs-s[0,0],ys-s[0,1]],-1)@np.linalg.inv(mat).T);a,b=w[...,0],w[...,1];mask=(a>=-1e-7)&(b>=-1e-7)&(a+b<=1+1e-7);dd=d[0]+a*(d[1]-d[0])+b*(d[2]-d[0]);region=zb[lo[1]:hi[1]+1,lo[0]:hi[0]+1];mask&=dd>region;region[mask]=dd[mask];tt=u[0]+a[...,None]*(u[1]-u[0])+b[...,None]*(u[2]-u[0]);ij=np.clip((tt*32).astype(int),0,31);rgb=(tex[ij[...,1],ij[...,0]]*shade).astype(np.uint8);pix[lo[1]:hi[1]+1,lo[0]:hi[0]+1][mask]=rgb[mask]
    im=Image.fromarray(pix);d=ImageDraw.Draw(im)
    for i,k in enumerate(SHAPES):
        x=(i%4)*300+150;y=(i//4)*340+264;d.text((x,y),k.title(),font=head,anchor='mm',fill='#353b31');d.text((x,y+26),f'{len(templates[k][0])*2} triangles',font=font,anchor='mm',fill='#52574d')
    im.save(out/'architecture_preview.png')
    print('PASS: 160 source models, 11 equivalent templates, 20 exact repeat edges and padded cells, mesh bounds/area/UV round-trip')
    print([(k,templates[k][2],len(templates[k][0])*2) for k in SHAPES]);print('atlas bytes', (out/'bl_r7_architecture_atlas.png').stat().st_size,'data bytes',(out/'architecture_data.gd').stat().st_size)
if __name__=='__main__':main()
