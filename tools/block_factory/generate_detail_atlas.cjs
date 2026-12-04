// VOXHAVEN original terrain atlas generator. Node.js, no dependencies.
function buildAtlas(){
const W=512,T=32,P=4,S=40,C=12;
const bases=[[100,135,70],[121,86,59],[125,129,132],[202,181,128],[213,226,231],[73,72,82],[125,129,132],[125,129,132],[125,129,132],[78,130,153],[155,113,65]];
const ore=[[174,110,70],[184,199,207],[211,172,66]];
let pix=new Uint8Array(W*W),pal=[],map=new Map();
function col(a){let k=a.map(x=>Math.max(0,Math.min(255,Math.round(x/5)*5))).join(",");if(!map.has(k)){if(pal.length>=256)throw Error("palette full");map.set(k,pal.length);pal.push(k.split(",").map(Number))}return map.get(k)}
function hash(x,y,s){let h=Math.imul(x+71,374761393)^Math.imul(y+113,668265263)^Math.imul(s+1,1442695041);h=Math.imul(h^(h>>>13),1274126177);return ((h^(h>>>16))>>>0)/4294967296}
function noise(x,y,g,s){let a=x/g,b=y/g,i=Math.floor(a),j=Math.floor(b),u=a-i,v=b-j;u=u*u*(3-2*u);v=v*v*(3-2*v);return (hash(i,j,s)*(1-u)+hash(i+1,j,s)*u)*(1-v)+(hash(i,j+1,s)*(1-u)+hash(i+1,j+1,s)*u)*v}
function shade(a,d){return a.map(x=>x+d)}
function tile(b,v,f){let a=new Uint8Array(T*T),seed=b*1009+v*73+f*13;for(let y=0;y<T;y++)for(let x=0;x<T;x++){
let base=bases[b-1],d=0,edge=Math.min(x,y,31-x,31-y),fade=Math.min(1,edge/2),n=hash(x,y,seed),large=noise(x,y,7,seed),small=noise(x,y,3,seed+11);
if(b===1&&f===2)base=bases[1];
if(b===1&&f===1){let fringe=5+Math.floor(noise(x,0,5,seed)*4);if(x===0||x===31)fringe=6;base=y<fringe?bases[0]:bases[1];if(y===fringe-1)d-=10}
if(b===1&&f!==2&&(f===0||base===bases[0])){d+=Math.round((large-.5)*4)*5+(n>.84?10:n<.12?-10:0);if(hash(Math.floor(x/2),Math.floor(y/3),seed+9)>.87)d-=5}
else if(b===2||b===1){d+=Math.round((large-.5)*4)*5+(n>.92?15:n<.10?-10:0);if(small>.82)d+=10}
else if(b===3||b===6||b>=7&&b<=9){d+=Math.round((large-.5)*5)*5;let gx=x+Math.floor(y/6)*3;let seam=(gx%11===0&&hash(Math.floor(gx/11),Math.floor(y/6),seed)>.52)||(y%9===0&&small<.34);if(seam)d-=15;else if(n>.87)d+=10;if(b>=7&&b<=9){let q=noise(x,y,4,seed+37);if(q>.68&&edge>1){base=ore[b-7];d=q>.82?15:q>.75?5:-10}}}
else if(b===4){d+=Math.round((large-.5)*3)*5+(n>.86?5:n<.14?-5:0)}
else if(b===5){d+=Math.round((large-.5)*3)*5+(n>.95?5:n<.05?-5:0)}
else if(b===10){d+=Math.round((large-.5)*2)*5}
else if(b===11){let row=y%8;d+=row===0?-20:row===1?10:Math.round((noise(x,y*3,9,seed)-.5)*4)*5;if(row>1&&row<7&&small>.75)d-=5}
if(b!==11)d=Math.round(d*fade/5)*5;
a[y*T+x]=col(shade(base,d))}
return a}
pix.fill(col([100,115,91]));let entries=[];for(let b=1;b<=11;b++){for(let v=0;v<(b<=6?4:1);v++){for(let f=0;f<(b===11?1:3);f++){let i=b===11?84:v===0?(b-1)*3+f:30+(v-1)*18+(b-1)*3+f;let a=tile(b,v,f);let ox=i%C*S,oy=Math.floor(i/C)*S;for(let y=0;y<S;y++)for(let x=0;x<S;x++)pix[(oy+y)*W+ox+x]=a[Math.max(0,Math.min(31,y-P))*T+Math.max(0,Math.min(31,x-P))];entries.push({block:b,variant:v,face:f,tile:i})}}}
if(entries.length!==85||new Set(entries.map(x=>x.tile)).size!==85)throw Error("slot coverage");
for(let e of entries){let ox=e.tile%C*S,oy=Math.floor(e.tile/C)*S;for(let y=0;y<S;y++)for(let x=0;x<S;x++){if(pix[(oy+y)*W+ox+x]!==pix[(oy+Math.max(P,Math.min(P+T-1,y)))*W+ox+Math.max(P,Math.min(P+T-1,x))])throw Error("padding")}}
function be(n){return [n>>>24,(n>>>16)&255,(n>>>8)&255,n&255]}
function crc(a){let c=0xffffffff;for(let v of a){c^=v;for(let i=0;i<8;i++)c=(c>>>1)^((c&1)?0xedb88320:0)}return (c^0xffffffff)>>>0}
function chunk(t,d){let k=[...t].map(x=>x.charCodeAt(0)),a=k.concat(Array.from(d));return be(d.length).concat(a,be(crc(a)))}
let raw=new Uint8Array((W+1)*W);for(let y=0;y<W;y++)raw.set(pix.subarray(y*W,(y+1)*W),y*(W+1)+1);
// Standards-compliant zlib stored blocks, deterministic and dependency-free.
let z=[0x78,0x01],aa=1,bb=0;for(let i=0;i<raw.length;i+=65535){let n=Math.min(65535,raw.length-i);z.push(i+n===raw.length?1:0,n&255,n>>>8,(~n)&255,((~n)>>>8)&255);for(let j=i;j<i+n;j++){let v=raw[j];z.push(v);aa=(aa+v)%65521;bb=(bb+aa)%65521}}z.push(...be((bb<<16)|aa));
let png=[137,80,78,71,13,10,26,10].concat(chunk("IHDR",be(W).concat(be(W),[8,3,0,0,0])),chunk("PLTE",pal.flat()),chunk("IDAT",z),chunk("IEND",[]));return {png,entries,palette:pal.length};
}
const fs = require('node:fs');
const path = require('node:path');
const out = process.argv[2] || path.join(__dirname, '../../assets/block_library/shared/textures/bl_v1_detail_atlas.png');
const result = buildAtlas();
fs.writeFileSync(out, Buffer.from(result.png));
console.log('85 padded tiles; palette=' + result.palette);
