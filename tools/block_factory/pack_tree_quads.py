import json,base64,hashlib,pathlib
import sys
p=pathlib.Path(sys.argv[1]);m=json.loads((p/'bl_r6_all_trees.json').read_text());data=[]
for e in m['trees']:
 b=bytearray()
 for q in e['quads']:
  coords=[round(v*16) for v in q['p'][0]+q['p'][1]+q['p'][2]+q['p'][3]]
  ax=next(i for i,v in enumerate(q['n']) if v); n=ax*2+int(q['n'][ax]>0);tile=q['tile'];x=(tile%6)*40+4;y=(tile//6)*40+4
  flags=0
  for i,(u,v) in enumerate(q['uv']):
   a=round((u*256-x)/32);c=round((v*256-y)/32);assert a in [0,1] and c in [0,1];assert (x+32*a)/256==u and (y+32*c)/256==v;flags|=(a+2*c)<<(2*i)
  b.extend([v+128 for v in coords]+[n,tile,flags])
 assert len(b)==e['triangles']//2*15
 data.append(base64.b64encode(b).decode());del e['quads']
m['mesh_encoding']='15 bytes per quad: 12 signed grid coordinates biased by 128; normal axis/sign; tile index; 2 UV bits per vertex. Mesh source in world/tree_mesh_data_compact.gd.'
(p/'bl_r6_all_trees_compact.json').write_text(json.dumps(m,separators=(',',':'))+'\n')
s='extends RefCounted\n# Generated from original BL-R6.2 mesh data. 15 bytes per quad.\nconst QUADS_BASE64 = [\n'+''.join('\t"'+d+'",\n' for d in data)+']\n';(p/'tree_mesh_data_compact.gd').write_text(s)
