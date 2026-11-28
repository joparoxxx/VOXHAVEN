#!/usr/bin/env python3
"""Generate original 32px terrain textures and atlas; no external assets."""
import hashlib, json, random
from pathlib import Path
from PIL import Image
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "generated_blocks"
GROUPS = {
"grass": ("grass,dry_grass,snowy_grass,forest_grass,jungle_grass,autumn_grass", "#648746"),
"dirt": ("dirt,coarse_dirt,rooted_dirt,packed_dirt,farmland,wet_farmland", "#795538"),
"stone": ("stone,cobblestone,smooth_stone,mossy_stone,cracked_stone", "#777b80"),
"sand": ("sand,red_sand,white_sand,wet_sand,black_sand", "#d7bc83"),
"gravel": ("gravel,fine_gravel,rocky_gravel", "#85817a"),
"clay": ("clay,red_clay,hardened_clay", "#a3948e"),
"mud": ("mud,wet_mud,packed_mud", "#594738"),
"rock": ("deepslate,granite,diorite,andesite,tuff,calcite,basalt,blackstone,obsidian,volcanic_rock,bedrock", "#55565e"),
"snow": ("snow_block,powder_snow,snow_layer", "#dce8ed"),
"organic": ("podzol,mycelium,moss_block,peat", "#62563e"),
"water": ("still_water,flowing_water,shallow_water,deep_water,water_source,waterfall,river_current,water_foam,murky_water,swamp_water,hot_spring_water,toxic_water", "#408ab9"),
"lava": ("still_lava,flowing_lava,lava_source,lavafall", "#e85a20"),
"ice": ("ice,packed_ice,blue_ice,cracked_ice", "#a1d9e8"),
}
OVERRIDES = {"dry_grass":"#a6a05a","snowy_grass":"#dce8ed","forest_grass":"#486b39","jungle_grass":"#398447","autumn_grass":"#a48b43","red_sand":"#b56c40","white_sand":"#e5dfc6","wet_sand":"#a79568","black_sand":"#42454a","red_clay":"#aa5945","granite":"#aa8072","diorite":"#c4c2b9","calcite":"#e2dfd2","obsidian":"#30283f","moss_block":"#567b3e","mycelium":"#88718b","deep_water":"#245e91","shallow_water":"#64b8cf","water_foam":"#d8f3f6","swamp_water":"#526e48","murky_water":"#63765d","hot_spring_water":"#63b9ac","toxic_water":"#87b53e","blue_ice":"#65a9d7"}
def rgb(h): return tuple(bytes.fromhex(h[1:]))
def texture(name, group, base, face):
    rng=random.Random(int.from_bytes(hashlib.sha256((name+face).encode()).digest()[:8],"big"))
    im=Image.new("RGBA",(32,32))
    for y in range(32):
        for x in range(32):
            c=base
            if group=="grass" and (face=="bottom" or (face=="side" and y>5+(x//3)%3)):
                c=rgb("#795538")
            d=rng.choice([-13,-7,0,0,5,10])
            if group in ("water","lava"):
                d += 16 if (y+(x//8))%9==0 else 0
            if group=="gravel":
                d += ((x//3*7+y//3*11)%5-2)*8
            if name=="farmland" or name=="wet_farmland":
                d += -18 if x%8<2 else 5
            alpha=180 if group=="water" else 225 if group=="ice" else 255
            im.putpixel((x,y),tuple(max(0,min(255,k+d)) for k in c)+(alpha,))
    return im
def main():
    OUT.mkdir(parents=True,exist_ok=True)
    entries=[]
    tiles=[]
    for group,(names,color) in GROUPS.items():
        for name in names.split(","):
            faces={}
            for face in ("top","side","bottom"):
                faces[face]=len(tiles)
                tiles.append(texture(name,group,rgb(OVERRIDES.get(name,color)),face))
            entries.append({"id":name,"group":group,"faces":faces,"solid":group not in ("water","lava"),"render_pass":"liquid" if group in ("water","lava") else "transparent" if group=="ice" else "opaque","status":"prototype"})
    assert len(entries)==69 and len({e["id"] for e in entries})==69
    cols=16
    atlas=Image.new("RGBA",(cols*32,((len(tiles)+cols-1)//cols)*32))
    for i,tile in enumerate(tiles): atlas.paste(tile,((i%cols)*32,(i//cols)*32))
    atlas.save(OUT/"atlas.png")
    (OUT/"registry.json").write_text(json.dumps({"tile_size":32,"columns":cols,"blocks":entries},indent=2)+"\n")
    print(f"Generated {len(entries)} prototype blocks, {len(tiles)} face tiles")
if __name__=="__main__": main()
