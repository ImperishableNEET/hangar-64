importScripts('convert.js','graphics.js')
onmessage=({data:{buf,stock,cart}})=>{
 try{
  const {level,get}=wad(buf)
  const prg=new Uint8Array(stock),crt=new Uint8Array(cart)
  function put(addr,data){
   prg.set(data,addr-2049+2)
   for(let i=0;i<data.length;i++){
    const p=addr+i
    crt[64+8208+16+Math.floor(p/8192)*8208+p%8192]=data[i]
   }
  }
  progress('Tracing E1M1')
  mapData(level,put)
  progress('Arranging SID voices')
  music(get('D_E1M1'),put)
  progress('Converting sprites and title')
  const banks=graphics(get,put)
  for(let n=0;n<10;n++)crt.set(banks.subarray(n*8192,n*8192+8192),64+(7+n)*8208+16)
  postMessage({prg,crt},[prg.buffer,crt.buffer])
 }catch(e){console.error(e.stack);postMessage({error:e instanceof RangeError||e instanceof TypeError?'Unreadable WAD. Try an unmodified PC Ultimate Doom IWAD.':e.message})}
}
