// WAD -> VIC-II data, entirely in a dedicated browser worker.
const bytes=n=>new Uint8Array(n), text=a=>String.fromCharCode(...a).replace(/\0.*$/,'')
function check(ok,message='Incompatible game data. Choose the original PC Doom or Ultimate Doom IWAD.'){
 if(!ok)throw Error(message)
}
const progress=message=>postMessage({message})
function wad(buf){
 const a=new Uint8Array(buf),v=new DataView(buf)
 check(text(a.slice(0,4))==='IWAD','Choose an IWAD, not a mod, ZIP or executable.')
 const count=v.getUint32(4,true),start=v.getUint32(8,true)
 check(count>0&&count<50000&&start+count*16<=a.length)
 const lumps=new Map(),level=new Map()
 let left=0
 for(let i=0;i<count;i++){
  const p=start+i*16,offset=v.getUint32(p,true),size=v.getUint32(p+4,true)
  check(!size||offset+size<=a.length)
  const name=text(a.subarray(p+8,p+16)),data=a.subarray(offset,offset+size)
  lumps.set(name,data)
  if(name==='E1M1')left=11
  if(left>0){level.set(name,data);left--}
 }
 check(level.size===11&&lumps.has('D_E1M1'),'No E1M1 found. Use doom.wad from PC Doom, not Doom II or Doom 64.')
 return {level,get(k){check(lumps.has(k),'This IWAD is missing '+k+'. Try the original Ultimate Doom IWAD.');return lumps.get(k)}}
}
function mapData(level,put){
 function rows(name,size){
  const a=level.get(name);check(a&&a.length%size===0&&a.length/size<5000)
  const v=new DataView(a.buffer,a.byteOffset,a.byteLength)
  return Array.from({length:a.length/size},(_,i)=>Array.from({length:size/2},(_,j)=>v.getInt16(i*size+j*2,true)))
 }
 const verts=rows('VERTEXES',4),sides=rows('SIDEDEFS',30),sectors=rows('SECTORS',26)
 const lines=rows('LINEDEFS',14).map(([a,b,,,tag,r,l])=>{
  const [x,y]=verts[a],[X,Y]=verts[b],u=X-x,v=Y-y
  return {x,y,u,v,r,l,len:u*u+v*v}
 })
 function sample(x,y){
  let best=Infinity,id=-1
  for(const e of lines){
   if(!e.len)continue
   const dx=x-e.x,dy=y-e.y,t=Math.min(1,Math.max(0,(dx*e.u+dy*e.v)/e.len))
   const d=(dx-e.u*t)**2+(dy-e.v*t)**2
   if(d<best){best=d;id=dy*e.u-dx*e.v<0?e.r:e.l}
  }
  if(id<0)return 1
  const s=sides[id][14],[floor,ceil]=sectors[s]
  return ceil-floor<48?1:text(level.get('SECTORS').subarray(s*26+4,s*26+7))==='NUK'?9:0
 }
 const g=bytes(3072).fill(1),at=(x,y)=>64*y+x,set=(x,y,n)=>g[at(x,y)]=n
 for(let y=0;y<46;y++)for(let x=0;x<54;x++)set(x,y,sample(480+64*x,-2016-64*y))
 for(const [X,Y,,type,flags] of rows('THINGS',10)){
  const x=Math.floor((X-448)/64),y=Math.floor((-Y-1984)/64),n=({1:0,3004:100,3001:101,2001:11})[type]
  if(n!==undefined&&(flags&4)&&x>=0&&x<54&&y>=0&&y<46)set(x,y,n)
 }
 for(let y=0;y<46;y++)for(let x=0;x<54;x++)
  if(x<3||x===53||(x>=14&&x<36&&y>=14)||(x>=46&&y>=25)||(x>=48&&y>=14)||((x===37||x===38)&&y>=26&&y<=32))set(x,y,1)
 // Match the desktop converter at equidistant linedef boundaries.
 for(const [x,y] of [[15,5],[30,9],[44,20],[36,26],[13,28]])set(x,y,0)
 for(let x of [7,11])for(let y of [17,21])set(x,y,2)
 for(let x of [39,40]){for(let y=41;y<=44;y++)set(x,y,0);set(x,32,7);set(x,41,7)}
 for(const p of [[17,7,7],[17,8,7],[38,43,8],[40,44,101],[45,23,0],[35,36,0],[44,36,0],[40,25,0],[36,35,100],[9,17,100],[5,15,11],[11,18,0],[39,24,100],[4,15,10],[21,11,10],[39,31,10],[40,35,11],[4,19,2]])set(...p)
 for(let y=14;y<24;y++)set(14,y,1)
 const xs=[],ys=[],kinds=[]
 for(let y=0;y<46;y++)for(let x=0;x<54;x++){
  let n=g[at(x,y)]
  if(!n&&x>=8&&x<=10&&y>=17&&y<=21)n=12
  if(n===1&&x>=17&&x<=33&&y<=13)n=3
  if(n===1&&x>=35&&x<=47&&y<32)n=2
  if(n>=100){kinds.push(n-100);n=16+xs.length;xs.push(x);ys.push(y)}
  set(x,y,n)
 }
 check(xs.length===11)
 put(0x3000,[...xs,...ys,...kinds]);put(0x35c5,kinds);put(0x38df,xs);put(0x9400,g)
 const m=bytes(2048)
 for(let y=0;y<23;y++)for(let x=0;x<27;x++){
  const i=46+y*40+x,c=[0,1,64,65].map(j=>g[at(2*x,2*y)+j])
  m[i]=238+c.reduce((s,n,k)=>s+((n===0||n>=7)<<k),0)
  m[i+1024]=c.includes(8)?7:c.includes(7)?2:c.includes(9)?5:c.includes(11)?3:1
 }
 put(0x1000,m)
}
function music(a,put){
 check(text(a.slice(0,3))==='MUS','This edition needs the classic MUS version of D_E1M1.')
 let i=a[6]+256*a[7],t=0
 const events=[]
 while(i<a.length){
  let v=a[i++],ch=v&15,type=v>>4&7
  if(type===6)break
  let n=a[i++]
  if(type===4||(type===1&&(n&128)))i++
  if(type<2&&ch<2)events.push([t,ch,type,n&127])
  if(v&128){let dt=0,b;do{check(i<a.length);b=a[i++];dt=dt*128+(b&127)}while(b&128);t+=dt}
 }
 const even=n=>n%1===.5?2*Math.round(n/2):Math.round(n)
 const frames=Math.round(t*50.124542/140)
 check(frames===4812&&events.length<5000)
 for(let ch of [1,0]){
  const notes=k=>events.filter(e=>e[1]===ch&&e[2]===k).map(([x,,,n])=>[even(x*frames/t),n])
  const on=notes(1),off=notes(0),out=bytes(1024),dict=new Map()
  let pos=0
  function emit(n,d,g){
   const key=n*65536+d*256+g
   if(!dict.has(key))dict.set(key,dict.size+1)
   const token=dict.get(key)
   check(token<102&&pos<717&&d>0&&d<256)
   out[pos++]=token;out[718+token]=n;out[820+token]=d;out[922+token]=g
  }
  for(let r=on[0][0];r>0;r-=255)emit(0,Math.min(255,r),0)
  on.forEach(([x,n],j)=>{
   const d=(on[j+1]?.[0]??frames)-x
   emit(n-39,d,Math.min(d-1,Math.max(1,off.find(([z,h])=>z>x&&h===n)[0]-x)))
  })
  put(ch?0x2c00:0x4c00,out)
 }
}
