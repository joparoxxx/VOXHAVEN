"""BL-R6.3 original small vegetation: deterministic exposed-face meshes, no GLB."""
from pathlib import Path
import numpy as np, json, random, hashlib, zipfile, argparse, base64
from PIL import Image, ImageDraw, ImageFont
P=argparse.ArgumentParser();P.add_argument('--source',type=Path,required=True);P.add_argument('--out',type=Path,required=True);a=P.parse_args();out=a.out;out.mkdir(parents=True,exist_ok=True)
z=zipfile.ZipFile(a.source); old=json.loads(z.read('shared/registries/vegetation.json'))
species=['oak','birch','spruce','dark_oak','jungle','acacia','cherry_blossom','mangrove','willow','palm']
palette=[(109,80,56),(100,126,71),(126,145,79),(76,109,83),(75,99,55),(73,117,67),(137,148,75),(177,125,139),(77,113,83),(110,139,82),(91,137,80),(170,163,140),(83,108,59),(151,167,98),(172,94,87),(226,199,111),(215,210,179),(115,129,169),(117,83,51)]
def box(x,y,z,w,h,d,k): return tuple(round(v*16)/16 for v in (x-w/2,y,z-d/2,x+w/2,y+h,z+d/2))+(k,)
shapes=[]; ids=[]
for i,s in enumerate(species):
 b=11 if i==1 else 18 if i in (3,6) else 0; l=i+1
 parts=[box(0,0,0,.125,.625,.125,b),box(0,.375,0,.5,.375,.5,l)]
 if i==2: parts += [box(0,.75,0,.25,.25,.25,l)]
 elif i in (5,9):parts += [box(.1875,.625,0,.5,.1875,.25,l),box(-.1875,.625,0,.375,.1875,.25,l)]
 else:parts += [box(.0625,.75,0,.375,.25,.375,l)]
 shapes.append(parts);ids.append(s+'_sapling')
# Compact opaque clusters, no alpha overdraw or intersecting interior faces.
def add(id,parts): ids.append(id);shapes.append(parts)
add('leafy_bush',[box(0,0,0,.625,.375,.5,4),box(-.1875,.25,0,.375,.25,.375,1),box(.1875,.25,0,.375,.375,.375,2)])
add('berry_bush',[box(0,0,0,.625,.4375,.625,4),box(0,.375,0,.375,.1875,.375,1),box(.25,.1875,.1875,.125,.125,.125,14),box(-.25,.25,-.1875,.125,.125,.125,14)])
for name,cl,h in [('wildflower_red',14,.5),('wildflower_gold',15,.625),('wildflower_white',16,.5),('wildflower_blue',17,.625)]:
 add(name,[box(0,0,0,.125,h,.125,12),box(.125,.1875,0,.25,.125,.125,2),box(0,h-.0625,0,.375,.125,.125,cl),box(0,h-.0625,0,.125,.125,.375,cl),box(0,h+.0625,0,.125,.0625,.125,15)])
add('forest_fern',[box(0,0,0,.125,.5,.125,12),box(0,.1875,0,.625,.125,.125,5),box(0,.1875,0,.125,.125,.625,5),box(0,.3125,0,.375,.125,.125,2),box(0,.3125,0,.125,.125,.375,2),box(0,.5,0,.125,.125,.125,13)])
add('meadow_grass',[box(-.1875,0,0,.125,.3125,.125,12),box(0,0,.125,.125,.5,.125,2),box(.1875,0,-.125,.125,.375,.125,13)])
add('tall_grass',[box(-.125,0,.125,.125,.625,.125,12),box(.125,0,-.125,.125,.75,.125,2),box(0,0,0,.125,.375,.125,13)])
ATLAS=128;COLS=5
atlas=Image.new('RGB',(ATLAS,ATLAS),(85,92,69));tiles=[]
for i,b in enumerate(palette):
 rng=random.Random(9042+i);tile=Image.new('RGB',(16,16),b);d=ImageDraw.Draw(tile)
 for j in range(16):
  x,y=rng.randrange(16),rng.randrange(16);v=rng.choice([-9,-5,6,10]);d.rectangle((x,y,min(15,x+rng.randrange(1,3)),min(15,y+rng.randrange(1,3))),fill=tuple(max(0,min(255,k+v)) for k in b))
 t=np.pad(np.array(tile),((4,4),(4,4),(0,0)),mode='edge');atlas.paste(Image.fromarray(t),((i%5)*24,(i//5)*24));tiles.append(t)
atlas.save(out/'bl_r6_small_vegetation.png')
for i,t in enumerate(tiles):
 x,y=(i%5)*24,(i//5)*24;assert np.array_equal(np.asarray(atlas)[y:y+24,x:x+24],t)
def mesh(boxes,si):
 axes=[sorted({q[i] for q in boxes}|{q[i+3] for q in boxes}) for i in range(3)];dims=tuple(len(a)-1 for a in axes);occ=np.full(dims,-1,int)
 for q in boxes:occ[tuple(slice(axes[i].index(q[i]),axes[i].index(q[i+3])) for i in range(3))]=q[6]
 quads=[]
 for ax in range(3):
  u,v=(ax+1)%3,(ax+2)%3
  for sign in [-1,1]:
   for i in range(dims[ax]):
    grid=np.full((dims[u],dims[v]),-1,int)
    for j in range(dims[u]):
     for k in range(dims[v]):
      idx=[0]*3;idx[ax]=i;idx[u]=j;idx[v]=k; m=occ[tuple(idx)];idx[ax]+=sign
      if m>=0 and (idx[ax]<0 or idx[ax]>=dims[ax] or occ[tuple(idx)]<0):grid[j,k]=m
    for j in range(dims[u]):
     for k in range(dims[v]):
      m=int(grid[j,k]);
      if m<0:continue
      jj,kk=j+1,k+1
      while jj<dims[u] and grid[jj,k]==m:jj+=1
      while kk<dims[v] and np.all(grid[j:jj,kk]==m):kk+=1
      grid[j:jj,k:kk]=-1
      ps=[]
      for U,V in [(j,k),(jj,k),(jj,kk),(j,kk)]:
       p=[0.]*3;p[ax]=axes[ax][i+(sign==1)];p[u]=axes[u][U];p[v]=axes[v][V];ps.append(p)
      # Godot clockwise front faces; keep each quad's normal outward.
      if sign==1:ps=[ps[0],ps[3],ps[2],ps[1]]
      n=[0,0,0];n[ax]=sign
      tile=m;x,y=(tile%COLS)*24+4,(tile//COLS)*24+4
      # Side texture V always points downward, keeping bark grain vertical.
      us=[p[0 if ax in (1,2) else 2] for p in ps];vs=[p[2 if ax==1 else 1] for p in ps]
      # Full tile per merged quad (density can vary by face size).
      uv=[[ (x+16*(s-min(us))/(max(us)-min(us)))/ATLAS, (y+16*(max(vs)-t)/(max(vs)-min(vs)))/ATLAS] for s,t in zip(us,vs)]
      assert np.dot(np.cross(np.subtract(ps[1],ps[0]),np.subtract(ps[2],ps[0])),n)<0
      quads.append({'p':ps,'n':n,'uv':uv,'part':'plant','tile':tile})
 return quads
entries=[];encoded=[]
for i,id in enumerate(ids):
 q=mesh(shapes[i],i);p=np.array([p for f in q for p in f['p']]);bounds=[p.min(0).tolist(),p.max(0).tolist()];assert bounds[0][1]==0 and bounds[1][1]<=1 and len(q)*2<=200
 assert len({tuple(sorted(map(tuple,f['p']))) for f in q})==len(q)
 raw=bytearray()
 for f in q:
  xyz=[round(v*16)+128 for p in f['p'] for v in p];n=f['n'];axis=next(j for j in range(3) if n[j]);tile=f['tile'];x=(tile%5)*24+4;y=(tile//5)*24+4;flags=0
  for j,(u,v) in enumerate(f['uv']):
   U=round((u*128-x)/16);V=round((v*128-y)/16);assert U in (0,1) and V in (0,1);assert abs(u-(x+16*U)/128)<1e-9 and abs(v-(y+16*V)/128)<1e-9;flags|=U<<(2*j);flags|=V<<(2*j+1)
  raw.extend(xyz+[axis*2+int(n[axis]>0),tile,flags]);assert [ (k-128)/16 for k in raw[-15:-3]]==[v for p in f['p'] for v in p]
 encoded.append(base64.b64encode(raw).decode())
 src=next((e for e in old if e['id']==id),None);entries.append(dict(id=id,source=src['model'] if src else 'original procedural design',source_sha256=hashlib.sha256(z.read(src['model'])).hexdigest() if src else None,triangles=len(q)*2,bounds=bounds,author='VOXHAVEN procedural generator',license='owner review pending',status='offline_validated',quads=q));print(id,len(q)*2,bounds[1][1])
manifest=dict(version=1,source_archive=a.source.name,source_sha256=hashlib.sha256(a.source.read_bytes()).hexdigest(),atlas='bl_r6_small_vegetation.png',atlas_size=128,assets=[{k:v for k,v in e.items() if k!='quads'} for e in entries],limitations=['Visual only; no plant growth, harvesting or collision','Approximate texel density','Godot/device verification pending']);(out/'bl_r6_small_vegetation.json').write_text(json.dumps(manifest,indent=2)+'\n')
(out/'small_vegetation_data.gd').write_text('extends RefCounted\n# Generated by generate_small_vegetation.py.\nconst IDS = '+json.dumps(ids)+'\nconst TRIANGLES = '+json.dumps([e['triangles'] for e in entries])+'\nconst QUADS_BASE64 = [\n'+''.join('\t"'+s+'",\n' for s in encoded)+']\n')
W,H=1200,960; im=Image.new('RGB',(W,H),'#deddd0');draw=ImageDraw.Draw(im); right=np.array([.866,0,-.5]);up=np.array([-.2,.916,-.346]);depth=np.cross(right,up); depth/=np.linalg.norm(depth); tex=np.array(atlas);pixels=np.array(im);zb=np.full((H,W),-1e9); light=np.array([.4,.85,.35]);light/=np.linalg.norm(light)
def render(q,cx,cy,scale):
 for f in q:
  pts=np.array(f['p']);n=np.array(f['n']);
  if n@depth<=0:continue
  screen=np.stack([cx+scale*(pts@right),cy-scale*(pts@up)],axis=1);ds=pts@depth;uv=np.array(f['uv']);shade=.70+.30*max(0,float(n@light))
  for ix in [(0,1,2),(0,2,3)]:
   s=screen[list(ix)];d=ds[list(ix)];u=uv[list(ix)];lo=np.maximum(np.floor(s.min(0)).astype(int),0);hi=np.minimum(np.ceil(s.max(0)).astype(int),[W-1,H-1]);
   if np.any(hi<lo):continue
   xs,ys=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5); mat=np.stack([s[1]-s[0],s[2]-s[0]],1);w=(np.stack([xs-s[0,0],ys-s[0,1]],-1)@np.linalg.inv(mat).T);a,b=w[...,0],w[...,1];mask=(a>=-1e-7)&(b>=-1e-7)&(a+b<=1+1e-7);dd=d[0]+a*(d[1]-d[0])+b*(d[2]-d[0]);region=zb[lo[1]:hi[1]+1,lo[0]:hi[0]+1];mask&=dd>region;region[mask]=dd[mask];tt=u[0]+a[...,None]*(u[1]-u[0])+b[...,None]*(u[2]-u[0]);ij=np.clip((tt*ATLAS).astype(int),0,ATLAS-1);rgb=(tex[ij[...,1],ij[...,0]]*shade).astype(np.uint8);pixels[lo[1]:hi[1]+1,lo[0]:hi[0]+1][mask]=rgb[mask]
for i,e in enumerate(entries):render(e['quads'],120+(i%5)*240,175+(i//5)*240,125)
im=Image.fromarray(pixels);d=ImageDraw.Draw(im);font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',15);small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',13)
for i,e in enumerate(entries):
 x=120+(i%5)*240;y=194+(i//5)*240;d.text((x,y),e['id'].replace('_',' ').title(),font=font,fill='#363d31',anchor='mm');d.text((x,y+19),f"{e['triangles']} tris · {e['bounds'][1][1]:.2f} blocks",font=small,fill='#50584c',anchor='mm')
im.save(out/'vegetation_preview.png');print('PASS: geometry, padding, packed round-trip')
