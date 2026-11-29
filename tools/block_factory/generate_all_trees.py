"""BL-R6 original tree mesh/atlas generator. No GLB export. Python + numpy + Pillow."""
from pathlib import Path
import numpy as np, json, random, hashlib, zipfile, argparse
from PIL import Image, ImageDraw
P=argparse.ArgumentParser();P.add_argument('--source',type=Path,required=True);P.add_argument('--out',type=Path,required=True);a=P.parse_args();out=a.out;out.mkdir(parents=True,exist_ok=True)
z=zipfile.ZipFile(a.source); old=json.loads(z.read('shared/registries/vegetation.json'))
species=['oak','birch','spruce','dark_oak','jungle','acacia','cherry_blossom','mangrove','willow','palm']; palette=[((112,83,57),(101,126,71)),((170,163,140),(124,143,77)),((99,76,57),(76,109,83)),((76,57,42),(75,99,55)),((111,81,49),(73,117,67)),((125,96,67),(137,148,75)),((104,73,61),(177,125,139)),((104,82,60),(77,113,83)),((124,99,65),(110,139,82)),((150,119,75),(91,137,80))]
def box(x,y,z,w,h,d,k): return (x-w/2,y,z-d/2,x+w/2,y+h,z+d/2,k)
# Refined BL2 medium-tree shapes. Runtime dimensions, 1/16 block grid.
shapes=[
 [box(0,0,0,.5,2.5,.5,0),box(0,1.875,0,1.5,.375,.375,0),box(0,2.125,0,2.5,.75,2.25,1),box(-.375,2.875,.125,1.75,.5625,1.75,1),box(.875,1.9375,0,.875,.6875,1.25,1),box(-.875,2.0,-.375,.875,.625,1.25,1)],
 [box(0,0,0,.375,3,.375,0),box(0,2.125,0,1.625,.875,1.625,1),box(.125,3,0,1.25,.75,1.25,1),box(-.6875,2.4375,.125,.625,.625,.875,1),box(.625,2.0625,-.125,.625,.625,.875,1)],
 [box(0,0,0,.5,4,.5,0),box(0,1.25,0,2.75,.625,2.75,1),box(0,1.875,0,2.125,.75,2.125,1),box(0,2.625,0,1.5,.75,1.5,1),box(0,3.375,0,.875,.625,.875,1),box(0,4,0,.375,.3125,.375,1)] ,
 # Dark oak: stout trunk, broad layered crown.
 [box(0,0,0,.75,2.625,.75,0),box(0,2,0,1.75,.375,.5,0),box(0,2.25,0,3.25,1,2.875,1),box(-.25,3.25,0,2.375,.75,2.125,1),box(1.25,2,0,.875,.75,1.5,1)],
 # Jungle: taller straight trunk, high layered canopy and lower branch.
 [box(0,0,0,.5,4.25,.5,0),box(.5,2.75,0,1.375,.375,.375,0),box(0,3.75,0,2.75,.875,2.5,1),box(-.25,4.625,0,1.875,.375,1.875,1),box(1,3,0,1.25,.75,1.375,1)],
 # Acacia: offset branch and flat crown.
 [box(0,0,0,.5,2.5,.5,0),box(.5,2.125,0,1.5,.5,.5,0),box(1,2.5,0,.5,.875,.5,0),box(0,3,0,1.75,.625,1.5,1),box(1.125,3.375,0,2.125,.5,1.875,1)],
 # Cherry: spreading pink clusters with visible dark branch.
 [box(0,0,0,.5,2.5,.5,0),box(0,1.875,0,1.75,.375,.375,0),box(0,2.5,0,2.75,.75,2.5,1),box(-.375,3.25,.125,1.75,.625,1.75,1),box(.875,2.125,0,1.125,.75,1.5,1),box(-1,2.25,-.375,1,.625,1.25,1)],
 # Mangrove: stepped aerial roots and dense low crown.
 [box(0,0,0,.5,2.875,.5,0),box(.5,0,0,.5,.75,.375,0),box(.25,.75,0,.5,.625,.375,0),box(-.5,0,0,.5,.75,.375,0),box(-.25,.75,0,.5,.625,.375,0),box(0,2.5,0,2.75,.875,2.5,1),box(0,3.375,0,1.875,.625,1.75,1)],
 # Willow: broad cap and hanging foliage curtains.
 [box(0,0,0,.5,2.75,.5,0),box(0,2.625,0,2.75,.75,2.75,1),box(0,3.375,0,1.75,.375,1.75,1),box(-1.125,1.25,0,.5,1.375,1.75,1),box(1.125,1.5,0,.5,1.125,1.75,1),box(0,1.625,1.125,1.25,1,.5,1)],
 # Palm: thin trunk, stepped radial fronds (not a pine canopy).
 [box(0,0,0,.375,4.25,.375,0),box(0,4.125,0,1.125,.625,1.125,1),box(0,3.875,0,2.875,.375,.625,1),box(0,3.875,0,.625,.375,2.875,1),box(-1.25,3.5,0,.375,.4375,.625,1),box(1.25,3.5,0,.375,.4375,.625,1),box(0,3.5,-1.25,.625,.4375,.375,1),box(0,3.5,1.25,.625,.4375,.375,1)]

]
# Quantize box endpoints (rather than widths) to the source grid.
shapes=[[tuple(round(v*16)/16 for v in q[:6])+(q[6],) for q in boxes] for boxes in shapes]
T=32;PAD=4;STRIDE=40;ATLAS=256;COLS=6
atlas=Image.new('RGB',(ATLAS,ATLAS),(85,92,69)); tiles=[]
for si,(b,l) in enumerate(palette):
 for kind,base in enumerate((b,l,tuple(min(255,v+20) for v in b))):
  rng=random.Random(1181+si*29+kind); tile=Image.new('RGB',(32,32),base);d=ImageDraw.Draw(tile)
  def c(off):return tuple(max(0,min(255,v+off)) for v in base)
  if kind==0:
   for _ in range(32):
    x,y=rng.randrange(32),rng.randrange(32);d.rectangle((x,y,min(31,x+rng.randrange(1,3)),min(31,y+rng.randrange(4,13))),fill=c(rng.choice([-15,-8,7,12])))
   if si==1:
    for y in [4,13,24]:
     x=rng.randrange(2,21);d.rectangle((x,y,x+7,y+2),fill=c(-51))
  elif kind==1:
   for _ in range(48):
    x,y=rng.randrange(32),rng.randrange(32);d.rectangle((x,y,min(31,x+rng.randrange(1,5)),min(31,y+rng.randrange(1,4))),fill=c(rng.choice([-12,-7,7,13])))
  else:
   for p in [3,7,11,15]:d.rectangle((p,p,31-p,31-p),outline=c(-14))
  tiles.append(tile);idx=len(tiles)-1; atlas.paste(Image.fromarray(np.pad(np.array(tile),((4,4),(4,4),(0,0)),mode='edge')),((idx%COLS)*40,(idx//COLS)*40))
atlas.save(out/'bl_r6_all_tree_atlas.png')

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
      tile=si*3+(1 if m==1 else 2 if ax==1 else 0);x,y=(tile%COLS)*40+4,(tile//COLS)*40+4
      # Side texture V always points downward, keeping bark grain vertical.
      us=[p[0 if ax in (1,2) else 2] for p in ps];vs=[p[2 if ax==1 else 1] for p in ps]
      # Full tile per merged quad (density can vary by face size).
      uv=[[ (x+32*(s-min(us))/(max(us)-min(us)))/ATLAS, (y+32*(max(vs)-t)/(max(vs)-min(vs)))/ATLAS] for s,t in zip(us,vs)]
      assert np.dot(np.cross(np.subtract(ps[1],ps[0]),np.subtract(ps[2],ps[0])),n)<0
      quads.append({'p':ps,'n':n,'uv':uv,'part':'foliage' if m==1 else 'wood','tile':tile})
 return quads
entries=[]
for si,s in enumerate(species):
 q=mesh(shapes[si],si);p=np.array([p for f in q for p in f['p']]); bounds=[p.min(0).tolist(),p.max(0).tolist()];assert len(q)*2<=200,(s,len(q)*2);assert bounds[0][1]==0;assert len({tuple(sorted(map(tuple,f['p']))) for f in q})==len(q)
 src=next(e for e in old if e['id']==s+'_tree_medium');entries.append(dict(id=s+'_tree_medium',species=s,source=src['model'],source_sha256=hashlib.sha256(z.read(src['model'])).hexdigest(),author='VOXHAVEN procedural generator',license='owner review pending',status='offline_validated',bounds=bounds,triangles=len(q)*2,parts=['wood','foliage'],quads=q));print(s,bounds,len(q)*2)
manifest=dict(version=2,source_archive=a.source.name,source_sha256=hashlib.sha256(a.source.read_bytes()).hexdigest(),atlas='bl_r6_all_tree_atlas.png',atlas_size=ATLAS,limitations=['Full tile mapped per greedy face: approximate texel density','Godot import and device performance pending'],trees=entries)
(out/'bl_r6_all_trees.json').write_text(json.dumps(manifest,separators=(',',':'))+'\n')
for idx,t in enumerate(tiles):
 x,y=(idx%COLS)*40,(idx//COLS)*40; assert np.array_equal(np.asarray(atlas)[y:y+40,x:x+40],np.pad(np.asarray(t),((4,4),(4,4),(0,0)),mode='edge'))
# Orthographic software preview of actual quad mesh, using atlas UV interpolation.
W,H=1250,760; im=Image.new('RGB',(W,H),'#deddd0');draw=ImageDraw.Draw(im); right=np.array([.866,0,-.5]);up=np.array([-.2,.916,-.346]);depth=np.cross(right,up); depth/=np.linalg.norm(depth); tex=np.array(atlas);pixels=np.array(im);zb=np.full((H,W),-1e9); light=np.array([.4,.85,.35]);light/=np.linalg.norm(light)
def render(q,cx,cy,scale):
 for f in q:
  pts=np.array(f['p']);n=np.array(f['n']);
  if n@depth<=0:continue
  screen=np.stack([cx+scale*(pts@right),cy-scale*(pts@up)],axis=1);ds=pts@depth;uv=np.array(f['uv']);shade=.70+.30*max(0,float(n@light))
  for ix in [(0,1,2),(0,2,3)]:
   s=screen[list(ix)];d=ds[list(ix)];u=uv[list(ix)];lo=np.maximum(np.floor(s.min(0)).astype(int),0);hi=np.minimum(np.ceil(s.max(0)).astype(int),[W-1,H-1]);
   if np.any(hi<lo):continue
   xs,ys=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5); mat=np.stack([s[1]-s[0],s[2]-s[0]],1);w=(np.stack([xs-s[0,0],ys-s[0,1]],-1)@np.linalg.inv(mat).T);a,b=w[...,0],w[...,1];mask=(a>=-1e-7)&(b>=-1e-7)&(a+b<=1+1e-7);dd=d[0]+a*(d[1]-d[0])+b*(d[2]-d[0]);region=zb[lo[1]:hi[1]+1,lo[0]:hi[0]+1];mask&=dd>region;region[mask]=dd[mask];tt=u[0]+a[...,None]*(u[1]-u[0])+b[...,None]*(u[2]-u[0]);ij=np.clip((tt*ATLAS).astype(int),0,ATLAS-1);rgb=(tex[ij[...,1],ij[...,0]]*shade).astype(np.uint8);pixels[lo[1]:hi[1]+1,lo[0]:hi[0]+1][mask]=rgb[mask]
for i,e in enumerate(entries):render(e['quads'],125+(i%5)*250,310+(i//5)*380,56)
im=Image.fromarray(pixels);d=ImageDraw.Draw(im)
from PIL import ImageFont
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',18);small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',16)
for i,e in enumerate(entries):
 d.text((125+(i%5)*250,337+(i//5)*380),e['species'].replace('_',' ').title(),font=font,fill='#363d31',anchor='mm');d.text((125+(i%5)*250,360+(i//5)*380),f"{e['triangles']} tris · {e['bounds'][1][1]:.2f} blocks",font=small,fill='#50584c',anchor='mm')
im.save(out/'tree_preview.png'); print('PASS: padding, bounds, nonduplicate faces, outward winding and triangle budget')

# Runtime literal data, so Godot export does not depend on raw JSON inclusion.
s='extends RefCounted\n# Generated from BL-R6 manifest; regenerate with generate_trees.py.\nconst QUADS = [\n'
for e in entries:
 s+='\t[ # '+e['id']+'\n'
 for q in e['quads']:
  s+='\t\t['+','.join(['Vector3('+','.join(map(str,v))+')' for v in [*q['p'],q['n']]]+['Vector2('+','.join(map(str,v))+')' for v in q['uv']])+'],\n'
 s+='\t],\n'
s+=']\n';(out/'tree_mesh_data_all.gd').write_text(s)
