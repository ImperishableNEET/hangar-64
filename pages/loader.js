const $=id=>document.getElementById(id)
const say=t=>$('status').textContent=t
const url=(bytes,type)=>URL.createObjectURL(new Blob([bytes],{type}))
async function load(path,sha){
 const r=await fetch(path,{credentials:'omit',referrerPolicy:'no-referrer'})
 if(!r.ok)throw Error('Could not load player files. Check your connection and retry.')
 const buf=await r.arrayBuffer()
 if(sha){
  const actual=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',buf)),b=>b.toString(16).padStart(2,'0')).join('')
  if(actual!==sha)throw Error('Emulator integrity check failed. Reload to retry.')
 }
 return buf
}
const decode=bytes=>new TextDecoder().decode(bytes)
async function emulator(){
 const cdn='https://cdn.jsdelivr.net/npm/'
 const [js,wasm,archive]=await Promise.all([
  load(cdn+'7z-wasm@1.2.0/7zz.es6.js','f2010cb8d734cac7290a2b27278b30f2bbcd0d354f900173b4cad6b7d46a767a'),
  load(cdn+'7z-wasm@1.2.0/7zz.wasm','e16c6997e2eaa89575c0dd1f305074be629c3f4d87246244d37fd19debc8a285'),
  load(cdn+'@emulatorjs/core-vice_x64sc@4.2.3/vice_x64sc-wasm.data','77f58884c81b58721cbc4754ffc5574838219258e9390630c352a494a3f335ab')
 ])
 const lib=url(js,'text/javascript')
 const module=await import(lib)
 URL.revokeObjectURL(lib)
 const zip=await module.default({locateFile:n=>n,wasmBinary:new Uint8Array(wasm),print:()=>{}})
 zip.FS.writeFile('/vice.7z',new Uint8Array(archive))
 zip.callMain(['x','/vice.7z'])
 const read=name=>zip.FS.readFile('/'+name)
 return {runtime:url(read('vice_x64sc_libretro.js'),'text/javascript'),wasm:read('vice_x64sc_libretro.wasm'),license:decode(read('license.txt'))}
}
function compile(buf,stock,cart){
 return new Promise((resolve,reject)=>{
  const worker=new Worker('worker.js')
  worker.onerror=e=>{worker.terminate();reject(Error(e.message||'Conversion failed. Use a current browser with OffscreenCanvas.'))}
  worker.onmessage=({data})=>{
   if(data.message){say(data.message);return}
   worker.terminate()
   if(data.error)reject(Error(data.error));else resolve(data)
  }
  worker.postMessage({buf,stock,cart},[buf,stock,cart])
 })
}
let busy=false,core
async function select(file){
 if(!file||busy)return
 busy=true;$('choose').disabled=true
 try{
  if(file.size<12||file.size>64*1024*1024||decode(await file.slice(0,4).arrayBuffer())!=='IWAD')throw Error('Choose the original doom.wad file, not a ZIP, mod or executable.')
  say('Loading C64 engine')
  const [stock,cart,shell]=await Promise.all(['stock.prg.template','hangar.crt.template','../web/shell.html'].map(p=>load(p)))
  const game=await compile(await file.arrayBuffer(),stock,cart)
  say('Loading VICE')
  core=await emulator()
  window.player={...core,...game}
  $('stockLink').href=url(game.prg,'application/octet-stream')
  $('flashLink').href=url(game.crt,'application/octet-stream')
  $('home').hidden=true;$('session').hidden=false
  let frame=$('game')
  const s=decode(shell)
   .replace('<script>@@JS@@</script>','<script src="'+core.runtime+'"></script>')
   .replace('@@LICENSE@@','').replace('data:image/png;base64,@@POSTER@@','../media/title.png')
   .replace(/const decode=.*?rom=ef\?/, 'const ef=parent.location.hash==="#easyflash",program=ef?parent.player.crt:parent.player.prg,rom=ef?')
   .replace(/stock.onclick=[^\n]*\n/,'stock.onclick=()=>parent.play(false);flash.onclick=()=>parent.play(true);\n')
   .replace('again.onclick=()=>location.reload()','again.onclick=()=>parent.play(ef)')
   .replace("decode('@@WASM@@')",'parent.player.wasm')
   .replace('</script></html>',"document.querySelector('pre').textContent=parent.player.license;window.stopSession=()=>{emu?.pauseMainLoop();for(const c of contexts)c.close()};start();</script></html>")

  window.play=ef=>setTimeout(()=>{
   history.replaceState(null,'',ef?'#easyflash':'#stock')
   if(frame.srcdoc)frame.contentWindow.stopSession?.()
   const next=frame.cloneNode(false)
   next.removeAttribute("srcdoc")
   frame.replaceWith(next)
   frame=next
   frame.hidden=false
   frame.onload=()=>frame.contentWindow.focus()
   frame.srcdoc=s
  },50)
  window.play(location.hash==='#easyflash')
 }catch(e){
  console.error(e);say(e.message||'Could not start. Please retry.')
 }finally{busy=false;$('choose').disabled=false;$('file').value=''}
}
$('choose').onclick=()=>$('file').click()
$('file').onchange=e=>select(e.target.files[0])
window.ondragover=e=>{e.preventDefault();$('drop').classList.add('over')}
window.ondragleave=()=>$('drop').classList.remove('over')
window.ondrop=e=>{e.preventDefault();$('drop').classList.remove('over');if(!window.player)select(e.dataTransfer.files[0])}
