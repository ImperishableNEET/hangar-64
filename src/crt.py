from pathlib import Path
import struct
b=bytearray(b'C64 CARTRIDGE   '+struct.pack('>IHHBB',64,256,32,1,0)+bytes(6)+b'HANGAR 64 V02'.ljust(32,b'\0'))
def chip(i,a,data):
 assert len(data)==8192
 b.extend(b'CHIP'+struct.pack('>IHHHH',8208,2,i,a,8192)+data)
chip(0,40960,Path('boot.prg').read_bytes()[2:])
data=(bytes(2049)+Path('cart.prg').read_bytes()[2:]).ljust(49152,b'\0')+Path('banks.bin').read_bytes()
for i in range(8):
 for j in range(2):
  t=i*16384+j*8192
  chip(i+1,32768+j*8192,data[t:t+8192])
Path('hangar.crt').write_bytes(b)
