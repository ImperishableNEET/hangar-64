// Decode Doom column posts to transparent canvases, then quantize to VIC-II.
function canvas(w,h){
 const c=new OffscreenCanvas(w,h)
 return c.getContext('2d',{willReadFrequently:true})
}
function graphics(get,put){
 const pal=get('PLAYPAL')
 function patch(k,crop=false){
  const a=get(k),v=new DataView(a.buffer,a.byteOffset,a.byteLength)
  const w=v.getUint16(0,true),h=v.getUint16(2,true)
  check(w>0&&w<=640&&h>0&&h<=480)
  const ctx=canvas(w,h),im=ctx.createImageData(w,h)
  let l=w,r=0,t=h,b=0
  for(let x=0;x<w;x++){
   let i=v.getUint32(8+4*x,true),posts=0
   while(a[i]!==255){
    const y=a[i],n=a[i+1]
    check(++posts<=h+1&&i+n+4<=a.length&&y+n<=h)
    if(n){l=Math.min(l,x);r=Math.max(r,x+1);t=Math.min(t,y);b=Math.max(b,y+n)}
    for(let j=0;j<n;j++){
     const p=a[i+3+j]*3,d=((y+j)*w+x)*4
     im.data[d]=pal[p];im.data[d+1]=pal[p+1];im.data[d+2]=pal[p+2];im.data[d+3]=255
    }
    i+=n+4
   }
  }
  ctx.putImageData(im,0,0)
  if(!crop)return ctx.canvas
  const cut=canvas(r-l,b-t);cut.drawImage(ctx.canvas,-l,-t);return cut.canvas
 }
 function resize(im,w,h){
  const ctx=canvas(w,h);ctx.imageSmoothingQuality='high';ctx.drawImage(im,0,0,w,h)
  return ctx.getImageData(0,0,w,h).data
 }
 const title=canvas(160,200)
 title.drawImage(patch('TITLEPIC'),0,0,160,200)
 title.fillStyle='black';title.fillRect(0,168,160,32)
 title.textAlign='center';title.font='bold 9px monospace'
 ;['FOR THE ANGRY VIDEO GAME NERD','C64   /   E1M1   HANGAR','FIRE  OR  SPACE'].forEach((str,i)=>{
  title.fillStyle=i===2?'white':'#ffca57';title.fillText(str,80,177+i*10,156)
 })
 const pixels=title.getImageData(0,0,160,200).data
 const colors=[0,0xffffff,0x96352f,0x75cec8,0x9a4cb1,0x57ac4d,0x312c97,0xe2e875,0xae5c24,0x664000,0xd36b65,0x444444,0x707070,0xa3f499,0x7067de,0xafafaf]
 const bitmap=bytes(8000),screen=bytes(1000),color=bytes(1000)
 const err=new Float64Array(512),best=new Float64Array(32)
 for(let i=0;i<1000;i++){
  for(let p=0;p<32;p++){
   const s=4*((8*Math.floor(i/40)+(p>>2))*160+4*(i%40)+(p&3))
   for(let j=0;j<16;j++){
    const rgb=colors[j]
    err[p*16+j]=(pixels[s]*1.14-(rgb>>16))**2+(pixels[s+1]*1.14-(rgb>>8&255))**2+(pixels[s+2]*1.14-(rgb&255))**2
   }
   best[p]=err[p*16]
  }
  const ids=[0]
  for(let k=1;k<4;k++){
   let low=Infinity,choice=0
   for(let j=0;j<16;j++){
    let sum=0
    for(let p=0;p<32;p++)sum+=Math.min(best[p],err[p*16+j])
    if(sum<low){low=sum;choice=j}
   }
   ids.push(choice)
   for(let p=0;p<32;p++)best[p]=Math.min(best[p],err[p*16+choice])
  }
  screen[i]=16*ids[1]+ids[2];color[i]=ids[3]
  for(let p=0;p<32;p++){
   let n=0
   while(n<3&&best[p]!==err[p*16+ids[n]])n++
   bitmap[i*8+(p>>2)]|=n<<(6-2*(p&3))
  }
 }
 put(0xa000,bitmap);put(0x8c00,screen);put(0x9000,color)
 function sprite(k,w=12,flash=false){
  const a=resize(patch(k,true),w,21),out=bytes(w===12?64:128)
  const fire=flash&&resize(patch('PISFA0'),14,9)
  for(let y=0;y<21;y++)for(let x=0;x<w;x++){
   const i=(y*w+x)*4,R=a[i],G=a[i+1],B=a[i+2],alpha=a[i+3],g=.299*R+.587*G+.114*B
   let p=0
   if(w===24){
    if(alpha>=100)p=g<68?1:g<126&&R>B*1.45?2:3
    if(flash&&y<9&&x>=5&&x<19&&fire[(y*14+x-5)*4+3]>90)p=3
   }else if(k.startsWith('STF')){
    if(alpha>=95)p=g<65?1:g<155?2:3
   }else if(alpha>=90)p=R>G*1.35||(y===3&&(x===5||x===6))?2:g>90?3:g<46?1:2
   out[(x>=12?64:0)+y*3+((x%12)>>2)]|=p<<(6-2*(x&3))
  }
  return out
 }
 let cursor=0x2800
 for(const k of ['PISGA0','SHTGA0','POSSA1','TROOA1','POSSF1','TROOF1','STFST00','PISGA0','SHTGA0']){
  const s=sprite(k,['PISGA0','SHTGA0'].includes(k)?24:12,cursor>=0x2a40)
  put(cursor,s);cursor+=s.length
 }
 ;['STFST00','STFST01','STFST02','STFKILL0','STFOUCH0','STFEVL0','STFST20','STFST40','STFDEAD0'].forEach((k,i)=>put(0x1dc0+64*i,sprite(k)))
 put(0x2b80,sprite('POSSB1'));put(0x2bc0,sprite('TROOB1'))
 ;['POSSC1','TROOC1','POSSE1','TROOE1'].forEach((k,i)=>put(0x3c00+64*i,sprite(k)))
 const chars=bytes(1888);chars.fill(85,16,32)
 const c=canvas(8,8);c.font='bold 10px monospace'
 Array.from(' ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/.-!%').forEach((ch,j)=>{
  c.clearRect(0,0,8,8);c.fillText(ch,1,7)
  const a=c.getImageData(0,0,8,8).data
  for(let p=0;p<64;p++)if(a[p*4+3]>95)chars[(194+j)*8+(p>>3)]|=128>>(p&7)
 })
 progress('Scaling wall textures')
 const mats=['WALL02_2','WALL01_1','COMP03_1','DOOR2_1','DOOR3_4','WALL00_1']
 const tiles=[],counts=[],index=new Map()
 function strips(m,width,heights){
  const im=patch(mats[m]),data=resize(im,im.width,im.height),hist=Array(256).fill(0)
  const gray=(a,i)=>Math.round(.299*a[i]+.587*a[i+1]+.114*a[i+2])
  for(let i=0;i<data.length;i+=4)hist[gray(data,i)]++
  const cut=data.length/200
  let l=0,h=255
  while(!hist[l])l++
  while(!hist[h])h--
  let r=cut
  while(l<h&&hist[l]<=r)r-=hist[l++]
  r=cut
  while(h>l&&hist[h]<=r)r-=hist[h--]
  const result=new Int32Array(width*heights.length*20)
  heights.forEach((ht,z)=>{
   const a=resize(im,width*4,ht)
   for(let u=0;u<width;u++)for(let j=0;j<20;j++){
    const t=8*j-80+(ht>>1),slot=(u*heights.length+z)*20+j
    if(t>=ht){result[slot]=-2;continue}
    if(t<=-8){result[slot]=[1,5,7].includes(j)?-254:-1;continue}
    const tile=bytes(8)
    for(let p=0;p<32;p++){
     const y=t+(p>>2),x=p&3
     let n=t>=0?1:0
     if(y>=0&&y<ht){
      const g=(gray(a,4*(y*width*4+u*4+x))-l)*255/Math.max(1,h-l)
      n=g<50?0:g<122?1:g<199?2:3
      if(y===0)n=3
      if(y===ht-1||(ht>=16&&y===1)||(!u&&!x))n=0
      if(ht>=16&&y>=ht-3&&y<ht-1)n=1
      if(m===4&&y>=(ht>>2)&&y<Math.floor(ht*.75))n=u>=width/4&&u<width*.75?3:0
     }
     tile[p>>2]|=n<<(6-x*2)
    }
    const key=String.fromCharCode(...tile)
    if(!index.has(key)){index.set(key,tiles.length);tiles.push(tile);counts.push(0)}
    const id=index.get(key);counts[id]++;result[slot]=id
   }
  })
  return result
 }
 const stock=mats.map((_,m)=>strips(m,8,[4,6,8,10,12,14,16,20,24,30,36,44,56,76,104,160]))
 const bank=mats.slice(0,5).map((_,m)=>strips(m,16,Array.from({length:48},(_,i)=>Math.round(6*28**(i/47)))))
 // Pick representative character patterns with weighted farthest-point sampling.
 const dist=new Float32Array(tiles.length).fill(1e8),ids=bytes(tiles.length)
 const cost=new Uint8Array(65536)
 for(let i=0;i<65536;i++)for(let j=0;j<8;j+=2)cost[i]+=((i>>j&3)-(i>>(j+8)&3))**2
 let pick=counts.indexOf(Math.max(...counts))
 for(let k=4;k<194;k++){
  const center=tiles[pick];chars.set(center,k*8)
  let high=-1
  for(let i=0;i<tiles.length;i++){
   const t=tiles[i];let d=0
   for(let j=0;j<8;j++)d+=cost[t[j]*256+center[j]]
   if(d<dist[i]){dist[i]=d;ids[i]=k}
   const score=dist[i]*Math.sqrt(counts[i])
   if(score>high){high=score;pick=i}
  }
 }
 put(0x2000,chars)
 const encode=s=>Uint8Array.from(s,n=>n<0?-n:ids[n])
 stock.forEach((s,m)=>put(0x5000+m*2560,encode(s)))
 const banks=bytes(81920).fill(255)
 bank.forEach((s,m)=>banks.set(encode(s),m*16384))
 return banks
}
