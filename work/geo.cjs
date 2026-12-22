const fs=require('fs'),dir=process.env.LOCALAPPDATA.replace(/\\/g,'/')+'/',d=dir+'arnis-tile-cache/usgs-3dep-1m/';
const b=require('node:zlib').zstdDecompressSync(fs.readFileSync(dir+'arnis/osm-tiles/fa772821a48c40d8/north-america-20261124-085243.pmtiles/t/13/2386/3098.bin'))
let i=4,scale=b.toString('utf8',0,4)=='AOT2'?1e7:1e6
function u(){let n=0,a=1;while(i<b.length){let v=b[i++];n+=(v&127)*a;if(v<128)return n;a*=128}throw Error('end')}
function z(){let x=u();return x%2?-(x+1)/2:x/2}
let names=Array.from({length:u()},()=>{let n=u();return b.toString('utf8',i,i+=n)})
function tags(){let a={};for(let j=u();j>0;j--)a[names[u()]]=names[u()];return a}
for(let j=u();j>0;j--){u();u();u();tags()}
let ways=[]
for(let j=u();j>0;j--){u();i++;let t=tags(),lat=0,lon=0,p=Array.from({length:u()},()=>{lat+=z();lon+=z();return [Math.round((lon/scale+75.1280767)*85340*10)/10,Math.round((40.0880335-lat/scale)*111040*10)/10]});if(p.some(([x,y])=>Math.hypot(x,y)<330))ways.push({p,t})}
let ts=fs.readdirSync(d).filter(s=>s.endsWith('.tif')).map(s=>[s,...s.split(',').map(parseFloat)]).filter(([s,l,a,r,h])=>l<-75.1280767&&r>-75.1280767&&h>40.0880335&&a<40.0880335)
function read(s){let f=fs.readFileSync(d+s),n=f.readUInt32LE(4),tags={}
 for(let i=0;i<f.readUInt16LE(n);i++){let o=n+2+i*12,k=f.readUInt16LE(o),t=f.readUInt16LE(o+2),c=f.readUInt32LE(o+4);tags[k]=c==1&&t==3?f.readUInt16LE(o+8):f.readUInt32LE(o+8)}return {tags,f}}
const [s,l,a,r,h]=ts[1],{tags:t,f}=read(s)
function dem(x,z){
 const X=Math.floor((x/85340-75.1280767-l)/(r-l)*t[256]),Z=Math.floor((h-40.0880335+z/111040)/(h-a)*t[257])
 const o=f.readUInt32LE(t[324]+4*((X>>7)+(Z>>7)*Math.ceil(t[256]/128)))
 return f.readFloatLE(o+4*((X&127)+(Z&127)*128))}
const heights=Array.from({length:21},(_,j)=>Array.from({length:21},(_,i)=>Number((dem(i*50-500,j*50-500)-dem(0,0)).toFixed(2))))
let homes=[],roads=[]
for(let {p,t} of ways){
 if(t.building&&p.length>=4&&p.every(([x,y])=>Math.hypot(x,y)<380)){
  let area=Math.abs(p.slice(1).reduce((a,b,i)=>a+b[0]*p[i][1]-b[1]*p[i][0],0)/2)
  if(area<31)continue
  let hit=t.name=='100 York Apartments',height=hit?37:Math.min(29,Number(t['building:levels']|| (area>600?2:area<70?1:2))*3.25)
  homes.push([height,p.slice(0,-1).flat()])}
 if(t.highway&&p.length>1)roads.push([({trunk:5.65,primary:5.5,secondary:5,residential:3.45,service:2.8,tertiary:4,footway:1.2,path:.9,steps:1,unclassified:3.3})[t.highway]||2.9,p])
}
const len=3072,mask=Buffer.alloc(len*len*3)
for(let [w,p] of roads)for(let i=1;i<p.length;i++){
 let [x,y]=p[i-1],[u,v]=p[i],dx=u-x,dy=v-y,m=Math.hypot(dx,dy);if(!m)continue;
 let end=Math.min(len,(Math.max(x,u)+w+387)*4),end2=Math.min(len,(Math.max(y,v)+w+387)*4)
 for(let j=Math.max(0,Math.floor((Math.min(y,v)-w+381)*4));j<end2;j++)
 for(let k=Math.max(0,Math.floor((Math.min(x,u)-w+381)*4));k<end;k++){
 let a=k/4-384-x,b=j/4-384-y,c=Math.min(1,Math.max(0,(a*dx+b*dy)/(m*m))),distance=Math.hypot(a-c*dx,b-c*dy)
 let id=(j*len+k)*3
 if(distance<w+1.65)mask[id+1]=255
 if(w>1.5&&distance<w){
 mask[id]=255
 if(w>=3.4&&Math.abs(distance-.22)<.128)mask[id+2]=255
 if(w>4.8&&Math.abs(distance-3.47)<.15&&Math.floor(c*m/4)%2)mask[id+2]=125
 }
 }}
let zlib=require("node:zlib");function block(name,p){let data=Buffer.from(name),b=Buffer.alloc(p.length+12);b.writeUInt32BE(p.length);data.copy(b,4);p.copy(b,8);b.writeUInt32BE(zlib.crc32(b.subarray(4,-4)),b.length-4);return b}
let head=Buffer.alloc(13);head.writeUInt32BE(len);head.writeUInt32BE(len,4);head[8]=8;head[9]=2;
let raw=Buffer.alloc(mask.length+len);for(let j=0;j<len;j++)mask.copy(raw,j*(len*3+1)+1,j*len*3,(j+1)*len*3)
fs.writeFileSync("avenues.png",Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),block('IHDR',head),block('IDAT',zlib.deflateSync(raw)),block('IEND',Buffer.alloc(0))]))
fs.writeFileSync("york_data.gd","extends RefCounted\n# Â© OpenStreetMap contributors, ODbL. Elevation from USGS 3DEP.\nconst lots="+JSON.stringify(homes).replaceAll(']],',']],\n')+"\nconst terrain="+JSON.stringify(heights)+"\n")
console.log(homes.length,roads.length,dem(0,0),Math.min(...heights.flat()),Math.max(...heights.flat()),JSON.stringify(homes.find(v=>v[0]==37)))

