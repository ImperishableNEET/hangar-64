from py65.devices.mpu6502 import MPU
import re,time
from pathlib import Path
sym={k:int(v,16) for k,v in re.findall(r'.label (\w+)=\$(\w+)',open('stock.sym').read())}
cpu=MPU()
r=cpu.memory
b=Path('stock.prg').read_bytes()
r[2049:2049+len(b)-2]=b[2:]
def until(*names):
 targets={sym[n] for n in names}
 start=cpu.processorCycles
 while cpu.pc not in targets:
  cpu.step()
  if cpu.processorCycles-start>500000:raise Exception(hex(cpu.pc))
 return cpu.processorCycles-start
r[0xdc01]=255
r[0xdc00]=255
cpu.pc=sym['restart']
until('frame')
r[0xd01a]=0 # The CPU-only harness does not generate raster IRQs.
frames=[]
def run(key):
 c=until('controls')
 r[24]=key;r[48]=key&12
 cpu.pc=cpu.stPopWord()+1
 c+=until('frame','stop')
 frames.append((key,c))
 if cpu.pc==sym['stop']:
  print('END',r[25],r[26],len(frames),sum(c for k,c in frames)/len(frames),flush=True)
  assert r[25] and r[21]==8
  Path('demo.bin').write_bytes(bytes(k for k,c in frames))
  cpu.pc=sym['restart']
  until('frame')
  assert r[25:28]==[100,0,0] and r[0x4000:0x4c00]==r[0x9400:0xa000]
  print('restart OK')
  quit()
def turn(d):
 while r[6]!=d:run(16+(8 if (d-r[6])%256<=128 else 4))
def go(x,y):
 print('to',x,y,'from',r[2:7],r[25:28],len(frames),flush=True)
 assert r[2]==x or r[3]==y
 turn(0 if x>r[2] else 128 if x<r[2] else 64 if y>r[3] else 192)
 for _ in range(90):
  if r[2:6]==[x,y,128,128]:return
  run(17)
 raise Exception(r[2:7])
for t in [(9,15),(13,15),(13,9),(14,9),(14,8),(15,8),(15,7),(23,7),(23,10),(37,10),(37,12),(38,12),(38,19),(40,19),(40,21),(42,21),(42,23),(40,23),(40,35),(40,43)]:go(*t)
turn(128)
run(16)

