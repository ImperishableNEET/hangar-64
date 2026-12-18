import os
import math,struct
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
grid=[
'################',
'#....#....#...X#',
'#.#..#.#..#.#..#',
'#.#....#....#..#',
'#.#####..####..#',
'#....##..#.....#',
'#..#.....#..#..#',
'################']
cells=[(x,y) for y,r in enumerate(grid) for x,c in enumerate(r) if c!='#']
print(len(cells));assert len(cells)<=60
def save(k,a):Path(k+'.bin').write_bytes(bytes(a))
def tile(lines):return bytes(int(x,4) for x in lines.split())
chars=bytearray(2048)
for i,t in enumerate(['0000 0000 0000 0000 0000 0000 0000 0000','1111 1111 1111 1111 1111 1111 1111 0000','3333 2222 1111 1111 1111 1111 1111 0000','1221 1221 1221 1221 1221 1221 1221 1221','1100 1100 1100 1100 1100 1100 1100 1100','3333 3333 3333 3333 3333 3333 3333 3333','0000 0000 0000 0000 0000 0000 0000 1111','1111 1111 1111 1111 1111 1111 1111 1111','3330 3300 3003 0033 0333 3330 3300 3003','0000 1111 2222 3333 3333 2222 1111 0000','1111 1221 1221 1331 1331 1221 1221 1111']):
 chars[8*i:8*i+8]=tile(t)
font=ImageFont.truetype(os.environ['HANGAR_FONT'],10)
for n in range(32,96):
 im=Image.new('1',(8,8));ImageDraw.Draw(im).text((1,-2),chr(n),font=font,fill=1)
 chars[n*8:n*8+8]=im.tobytes()
save('chars',chars)
def sprite(lines):
 p=lines.split();return b''.join(bytes(int(r[i:i+4],4) for i in (0,4,8)) for r in p).ljust(64,b'\0')
save('sprites',sprite('''000011110000 000133331000 000132231000 001113311100 001313313100 001311113100 011311113110 013133331310 113111111311 131122221131 131122221131 131111111131 131333333131 111311113111 211311113112 221333333122 222111111222 222211112222 122222222221 112222222211 111222222111''')+sprite('''020000000020 032000000230 013333333310 011111111110 311322223113 231122221132 231111111132 211333333112 011111111110 001233332100 000122221000 000011110000 000020020000''')+sprite('000002200000 000022220000 000233332000 000233332000 000022220000 000002200000'))
world=bytearray(256)
for i,(x,y) in enumerate(cells):world[y*16+x]=i+1
save('world',world)
foes=[(4,5),(3,1),(8,3),(11,2),(13,5)]
def wall(x,y):return grid[int(y)][int(x)]=='#'
def ray(x,y,a):
 dx,dy=math.cos(a),math.sin(a)
 sx=1 if dx>0 else -1;sy=1 if dy>0 else -1
 ix,iy=int(x),int(y)
 while True:
  u=(ix+(sx>0)-x)/(dx or 1e-10);v=(iy+(sy>0)-y)/(dy or 1e-10)
  if u<v:ix+=sx
  else:iy+=sy
  if grid[iy][ix]=='#':break
 d=min(u,v);tex=int(((y+d*dy) if u<v else (x+d*dx))*8)%8
 mat=3 if ix==15 and iy==1 else 2 if ix>=10 else 1 if ix>=5 else 0
 return min(15,max(0,round(13/max(.1,d))-1))+16*((tex%4 if u<v else (tex+1)%4)+mat*4)
strips=bytearray();tints=[]
for i in range(256):
 h=i%16+1;u=i//16%4;m=i//64
 tints.append([15,11,10,13][m])
 for j in range(20):
  if j<10-h:strips.append(6 if j in [2,5,7] else 0)
  elif j>=10+h:strips.append(1 if j in (12,14,17) else 7)
  elif j in (10-h,9+h):strips.append(2)
  elif m==3:strips.append(8 if u%2 else 5)
  elif u==0:strips.append(4)
  elif j==9:strips.append(9)
  elif j in (7,11):strips.append(8 if m==2 else 2)
  elif m==1:strips.append(10)
  else:strips.append(3 if u==2 else 1)
save('strips',strips);save('tint',tints)
angles=[i*math.pi/64 for i in range(128)]
save('delta',[round(fn(a)*3)%256 for fn in (math.cos,math.sin) for a in angles])
for n in (2,8):
 data=bytearray();targets=bytearray()
 for i,(cx,cy) in enumerate(cells):
  for sy in range(n):
   for sx in range(n):
    x=cx+(sx+.5)/n;y=cy+(sy+.5)/n
    data.extend(ray(x,y,a) for a in angles)
    if n==2:
     for ex,ey in foes:
      dx=ex+.5-x;dy=ey+.5-y
      vis=all(not wall(x+dx*j/64,y+dy*j/64) for j in range(1,64))
      targets.append(round(math.atan2(dy,dx)*64/math.pi)%128 if vis and math.hypot(dx,dy)<6 else 255)
 if n==2:save('target',targets);save('stock',data)
 else:save('flash',data)
