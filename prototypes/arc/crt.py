from pathlib import Path
import struct
p=Path('cart.prg').read_bytes()
bank=(b'\0'+p[2:]).ljust(16384,b'\xff')
rom=Path('flash.bin').read_bytes()
b=bytearray(b'C64 CARTRIDGE   '+struct.pack('>IHHBB',64,256,32,1,0)+bytes(6)+b'ARC RELAY'.ljust(32,b'\0'))
def chip(i,a,data):
 assert len(data)==8192
 b.extend(b'CHIP'+struct.pack('>IHHHH',8208,2,i,a,8192)+data)
chip(0,32768,bank[:8192]);chip(0,40960,bank[8192:])
for i in range(59):chip(i+1,32768,rom[i*8192:i*8192+8192])
chip(63,32768,bank[:8192]);chip(63,40960,bank[8192:])
# Ultimax needs high ROM in bank zero. Free the bank-zero high half for startup.
b[64+8208+16:64+16416]=Path('boot.prg').read_bytes()[2:]
Path('relay.crt').write_bytes(b)

