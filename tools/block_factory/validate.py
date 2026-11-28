import json
from pathlib import Path
from PIL import Image, ImageDraw
p=Path(__file__).resolve().parents[2]/"assets/generated_blocks"
r=json.loads((p/"registry.json").read_text())
blocks=r["blocks"]
assert len(blocks)==69 and len({b["id"] for b in blocks})==69
assert sum(b["group"] in ("water","lava","ice") for b in blocks)==20
s=r["tile_size"]; cols=r["columns"]
assert s==32 and cols==16
im=Image.open(p/"atlas.png").convert("RGBA")
assert im.size==(512,416)
indices=[i for b in blocks for i in b["faces"].values()]
assert sorted(indices)==list(range(207))
preview=Image.new("RGB",(800,((len(blocks)+7)//8)*110),"#252a30")
d=ImageDraw.Draw(preview)
for n,b in enumerate(blocks):
    i=b["faces"]["top"]; x=(i%cols)*s; y=(i//cols)*s
    tile=im.crop((x,y,x+s,y+s))
    assert tile.getbbox()
    if b["group"]=="water": assert tile.getchannel("A").getextrema()[1]<255
    xx=(n%8)*100; yy=(n//8)*110
    tile=tile.resize((64,64),Image.Resampling.NEAREST)
    preview.paste(tile,(xx+18,yy+8),tile)
    d.text((xx+3,yy+76),b["id"].replace("_","\n"),fill="white")
preview.save(p/"preview.png")
print("Validated 69 registry entries and 207 atlas tiles")
