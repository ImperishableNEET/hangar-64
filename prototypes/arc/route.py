from pathlib import Path
from py65.devices.mpu6502 import MPU
import re
for name in ('stock','cart'):
 s={k:int(v,16) for k,v in re.findall(r'.label (\w+)=\$(\w+)',Path(name+'.sym').read_text())}
 r=MPU();m=r.memory;data=Path(name+'.prg').read_bytes()[2:];m[2049:2049+len(data)]=data;r.pc=s['start']
 flash=Path('flash.bin').read_bytes()
 while r.pc!=s['input']:r.step()
 r.pc=r.stPopWord()+1;r.a=16
 def step(k):
  while r.pc!=s['input']:r.step()
  m[11]=k|16;m[21]=0;r.pc=r.stPopWord()+1
  while r.pc not in (s['wait'],s['end']):
   if name=='cart' and r.pc==s['draw']:
    i=m[0xde00]-1;m[32768:40960]=flash[i*8192:i*8192+8192]
   r.step()
  if r.pc==s['end']:return True
  r.pc=s['frame']
 for d,n in [(96,21),(0,16),(32,11),(0,11),(96,11),(0,16),(32,11),(0,10),(96,11),(0,16)]:
  for _ in range(32):
   if m[4]%128==d:break
   step(8 if (d-m[4])%128<65 else 4)
  for _ in range(n):
   if step(1):break
  print(name,m[2:5],m[13])
  if r.pc==s['end']:break
 assert r.pc==s['end'] and m[13]>0

