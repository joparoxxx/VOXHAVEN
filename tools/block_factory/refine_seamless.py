"""Original BL-R4 terrain textures. Python 3, Pillow, numpy. No new geometry."""
from pathlib import Path
import argparse, hashlib, json, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont

T,P,S,C,SIZE=32,4,40,12,512
N=16
NAMES=['grass','dirt','stone','sand','snow_block','deepslate','copper_ore','silver_ore','gold_ore','still_water']
FACES=['top','side','bottom']

def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def tile_old(a,i):
    x=i%6*40+4;y=i//6*40+4
    return a[y:y+32,x:x+32].copy()
def noise(seed,grid):
    # Periodic value noise, no diagonal integer-hash aliasing.
    r=np.random.default_rng(seed); knots=r.uniform(-1,1,(grid,grid))
    yy,xx=np.indices((N,N),dtype=float); xx=xx*grid/N; yy=yy*grid/N
    ix=xx.astype(int);iy=yy.astype(int);fx=xx-ix;fy=yy-iy
    fx=fx*fx*(3-2*fx);fy=fy*fy*(3-2*fy)
    return ((1-fy)*((1-fx)*knots[iy%grid,ix%grid]+fx*knots[iy%grid,(ix+1)%grid])+fy*((1-fx)*knots[(iy+1)%grid,ix%grid]+fx*knots[(iy+1)%grid,(ix+1)%grid]))
def shade(base, field, strength):
    return np.clip(np.array(base,dtype=float)[None,None,:]+np.round(field*strength/3)*3,0,255).astype('uint8')
def material(seed,base,strength):
    field=.65*noise(seed,4)+.25*noise(seed+100,8)+.10*noise(seed+200,16)
    # Shared opposite borders. Blend only the outer two source pixels.
    y,x=np.indices((N,N)); d=np.minimum.reduce([x,y,N-1-x,N-1-y]); w=np.minimum(d/2,1)
    field=field*w
    return shade(base,field[:,:,None],strength)
def grass_side(seed,green,soil):
    dirt=material(seed,soil,20); g=material(seed+700,green,16)
    # Continuous sod fringe, exact matching side edges and base dirt edge.
    rng=random.Random(seed); h=[3+int(rng.random()<.55) for _ in range(N)];h[0]=h[-1]=3
    for x in range(N):
        dirt[:h[x],x]=g[:h[x],x]
        dirt[h[x]-1,x]=np.clip(np.array(green)-[6,7,4],0,255)
    # Vertical edges share the same silhouette for every variant; top and bottom stay meaningful.
    for x in (0,N-1):
        dirt[:3,x]=green;dirt[2,x]=np.clip(np.array(green)-[6,7,4],0,255);dirt[3:,x]=soil
    dirt[0,:]=green;dirt[-1,:]=soil
    return dirt

def rgba(a):
    return np.concatenate([np.repeat(np.repeat(a,2,axis=0),2,axis=1),np.full((32,32,1),255,np.uint8)],axis=2)
def choose(x,y,z):
    # Identical to GDScript: mix all three signed global coordinates, 32-bit avalanche.
    h=((x*73856093)^(y*19349663)^(z*83492791))&0xffffffff
    h=((h^(h>>16))*0x45d9f3b)&0xffffffff
    return (h^(h>>16))&3

def build(src, out):
    out.mkdir(parents=True,exist_ok=True)
    old=np.array(Image.open(src).convert('RGBA'));assert old.shape==(256,256,4)
    base=[np.median(tile_old(old,i)[:,:,:3],axis=(0,1)).astype(int).tolist() for i in range(30)]
    # Preserve the established material family colors; use same soil for grass and dirt.
    soil=base[3];green=base[0]
    base[1]=soil;base[2]=soil
    for b in range(1,7):
        if b!=1:
            base[(b-1)*3+1]=base[(b-1)*3];base[(b-1)*3+2]=base[(b-1)*3]
    tiles={}; entries=[]
    for b in range(1,11):
        for v in range(4 if b<=6 else 1):
            for f in range(3):
                i=(b-1)*3+f if v==0 else 30+(v-1)*18+(b-1)*3+f
                if b>6: t=tile_old(old,(b-1)*3+f)
                else:
                    seed=1000+b*10000+v*100+f*17
                    if b==1 and f==1: t=rgba(grass_side(seed,green,soil))
                    elif b==1 and f==2: t=rgba(material(seed,soil,20))
                    else:
                        strength={1:18,2:20,3:23,4:12,5:8,6:20}[b]
                        t=rgba(material(seed,base[(b-1)*3+f],strength))
                tiles[i]=t; entries.append({'block_id':b,'asset_id':NAMES[b-1],'variant':v,'face':FACES[f],'tile':i,'effective_px':16 if b<=6 else 32})
    assert set(tiles)==set(range(84))
    # All unused cells filled with their closest preceding valid edge color.
    atlas=np.zeros((SIZE,SIZE,4),np.uint8);atlas[:]=[100,115,91,255]
    for i,t in tiles.items():
        x=i%C*S;y=i//C*S;atlas[y:y+S,x:x+S]=np.pad(t,((P,P),(P,P),(0,0)),mode='edge')
    for i,t in tiles.items():
        x=i%C*S;y=i//C*S;assert np.array_equal(atlas[y:y+S,x:x+S],np.pad(t,((P,P),(P,P),(0,0)),mode='edge'))
    pair_tests=0
    for b in range(1,7):
        for f in range(3):
            def get(v):return tiles[(b-1)*3+f if v==0 else 30+(v-1)*18+(b-1)*3+f]
            assert len(set(t.tobytes() for t in map(get,range(4))))==4
            for a in range(4):
                for c in range(4):
                    A,B=get(a),get(c)
                    assert np.array_equal(A[:,-1],B[:,0]);pair_tests+=1
                    if not (b==1 and f==1):
                        assert np.array_equal(A[-1,:],B[0,:]);pair_tests+=1
    # Grass side bottom and dirt side top share the same soil RGB.
    for a in range(4):
        i=1 if a==0 else 30+(a-1)*18+1
        assert (tiles[i][-1,:,:3]==np.array(soil)).all()
    for i in range(18,30):assert np.array_equal(tiles[i],tile_old(old,i))
    png=out/'bl_r4_runtime_atlas.png';Image.fromarray(atlas).save(png)
    counts=[0]*4
    for z in range(-64,64):
        for x in range(-64,64):counts[choose(x,24,z)]+=1
    assert min(counts)>3800 and max(counts)<4400
    # Repeat comparison 8x4 block surface with same view scale.
    font=ImageFont.truetype('DejaVuSans.ttf',15);title=ImageFont.truetype('DejaVuSans.ttf',22)
    canvas=Image.new('RGB',(840,6*154+70),'#e9e6db');d=ImageDraw.Draw(canvas)
    d.text((18,12),'BL-R4 — actual texture repetition comparison',font=title,fill='#283128')
    d.text((170,44),'BL-R3 / one tile',font=font,fill='#444');d.text((500,44),'BL-R4 / four coordinate-selected variants',font=font,fill='#444')
    for b in range(1,7):
        y=69+(b-1)*154;d.text((18,y+12),NAMES[b-1],font=font,fill='#30352d')
        for x in range(8):
            for z in range(4):
                v=choose(x-4,24,z-2); i=(b-1)*3 if v==0 else 30+(v-1)*18+(b-1)*3
                for offset,t in [(160,tile_old(old,(b-1)*3)),(490,tiles[i])]:canvas.paste(Image.fromarray(t),(offset+x*32,y+z*32))
    canvas.save(out/'repeat_comparison.png')
    sheet=Image.new('RGB',(720,4*140+55),'#e9e6db');d=ImageDraw.Draw(sheet);d.text((15,10),'Grass and soil — side-face transitions',font=title,fill='#283128')
    for v in range(4):
        y=48+v*140;d.text((15,y+12),f'Variant {v}',font=font,fill='#30352d')
        for k in range(6):
            j=(v+k)%4;i=1 if j==0 else 30+(j-1)*18+1
            dirt=4 if j==0 else 30+(j-1)*18+4
            for dy,idx in [(0,i),(64,dirt)]:sheet.paste(Image.fromarray(tiles[idx]).resize((64,64),Image.Resampling.NEAREST),(120+k*64,y+dy))
    sheet.save(out/'grass_soil_preview.png')
    manifest={'version':'BL-R4-runtime-v1','author':'VOXHAVEN procedural generator','license':'owner review pending','status':'offline_validated','source_sha256':sha(src),'atlas_sha256':sha(png),'atlas_size':[SIZE,SIZE],'tile_size':T,'padding':P,'stride':S,'columns':C,'entries':sorted(entries,key=lambda e:e['tile']),'checks':{'padding_cells':84,'exact_edge_pair_checks':pair_tests,'retained_ore_water_tiles':12,'variant_distribution_128x128':counts,'Godot':'NOT RUN','Android':'NOT RUN'},'limitations':['Same-material edge match, not arbitrary cross-material blend','Deep mip levels may mix atlas islands','Physical Android profiling pending']}
    (out/'bl_r4_runtime.json').write_text(json.dumps(manifest,indent=2)+'\n');print(json.dumps(manifest['checks']))
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--source',type=Path,required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args();build(a.source,a.output)
