"""Combine generated multiview PNG renders into a reviewable overview."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
root=Path(__file__).resolve().parent.parent
names=['wood_hand_carry','stone_shoulder_sack','copper_carrier_frame','iron_wheelbarrow','diamond_hauler_cart','heavensteal_haven_sled']
titles=['WOOD | HAND CARRY','STONE | SACK','COPPER | CARRIER','IRON | WHEELBARROW','DIAMOND | CART','HEAVENSTEAL | HAVEN SLED']
views=['front','back','left','right','top','bottom','three_quarter','other_quarter']
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',16)
bg=(31,36,40);sheet=Image.new('RGB',(960,720),bg);d=ImageDraw.Draw(sheet)
for i,(name,title) in enumerate(zip(names,titles)):
    im=Image.open(root/f'hauler_work/renders/{name}_three_quarter.png').convert('RGB')
    x=(i%3)*320;y=(i//3)*360;sheet.paste(im,(x,y+30));d.text((x+12,y+7),title,font=font,fill=(231,226,213))
output=root/'assets/block_library/equipment/hauler';output.mkdir(parents=True,exist_ok=True)
sheet.save(output/'hauler_preview.png',optimize=True)
small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',12)
review=Image.new('RGB',(8*180,6*205),bg);d=ImageDraw.Draw(review)
for i,name in enumerate(names):
    for j,view in enumerate(views):
        im=Image.open(root/f'hauler_work/renders/{name}_{view}.png').convert('RGB').resize((180,180))
        review.paste(im,(j*180,i*205+22));d.text((j*180+4,i*205+4),f'{i+1} {view}',font=small,fill='white')
review.save(output/'hauler_multiview.png',optimize=True)
badges=Image.new('RGB',(1250,430),bg);d=ImageDraw.Draw(badges)
for rank in range(1,11):
    x=(rank-1)%5*250;y=(rank-1)//5*215
    im=Image.open(root/f'hauler_work/rank_renders/{rank:02d}.png').convert('RGB')
    badges.paste(im,(x,y+27));d.text((x+12,y+5),f'+{rank}',font=font,fill=(225,225,225))
badges.quantize(colors=128).save(output/'rank_preview.png',optimize=True)
