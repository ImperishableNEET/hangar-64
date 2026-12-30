import os
from pathlib import Path
import struct as s,sys
from PIL import Image,ImageDraw,ImageOps
import numpy as np
b=Path(sys.argv[1]).read_bytes()
n,o=s.unpack_from('<ii',b,4)
w=[(k.rstrip(b'\0').decode('latin1'),b[i:i+l]) for i,l,k in s.iter_unpack('<ii8s',b[o:o+n*16])]
d=dict(w)
m=dict(w[[k for k,v in w].index('E1M1'):][:11])
def rec(f,k):return list(s.iter_unpack('<'+f,m[k]))
v=rec('hh','VERTEXES')
l=rec('7H','LINEDEFS')
sec=rec('hh8s8shhh','SECTORS')
sd=rec('hh8s8s8sH','SIDEDEFS')
things=rec('hhhhh','THINGS')
def sector(i):return sec[sd[i][-1]]
def pos(x,y):return (x-448)//64,(-y-1984)//64
def cell(x,y):
 p=complex(480+64*x,-2016-64*y)
 best=1e10
 for a,c,f,t,tag,r,h in l:
  u=complex(*v[a]); z=complex(*v[c])-u
  if not z:continue
  q=(p-u)/z
  dist=abs(q-min(1,max(0,q.real)))*abs(z)
  if dist<best:
   best=dist;i=r if q.imag<0 else h
 if i==65535:return '#'
 fl,ce,tex,*_=sector(i)
 if ce-fl<48:return '#'
 return '~' if tex.startswith(b'NUK') else '.'
grid=[[cell(x,y) for x in range(54)] for y in range(46)]
for x,y,a,t,f in things:
 i,j=pos(x,y)
 if t in (1,3004,3001,2001) and f&4 and i>=0:grid[j][i]={1:'@',3004:'Z',3001:'I',2001:'S'}[t]
# Restore blocking windows, shallow pillars and doorways lost at 64 unit sampling.
for y,row in enumerate(grid):
 for x in range(54):
  if x<3 or x==53 or (14<=x<36 and y>=14) or (x>=46 and y>=25) or (x>=48 and y>=14) or (x in (37,38) and 26<=y<=32): row[x]='#'
for x,y in [(7,17),(11,17),(7,21),(11,21)]:grid[y][x]='P'
for y in range(41,45):
 for x in (39,40):grid[y][x]='.'
for y in (7,8):grid[y][17]='D'
for x in (39,40):grid[32][x]=grid[41][x]='D'
grid[43][38]='E'
grid[44][40]='I'
grid[23][45]='.'
grid[36][35]=grid[36][44]='.'
grid[25][40]='.'
grid[35][36]='Z'
grid[17][9]='Z'
grid[15][5]='S'
grid[18][11]='.'
grid[24][39]='Z'
grid[15][4]='M'
grid[11][21]='M'
grid[31][39]='M'
grid[35][40]='S'
grid[19][4]='P'
for y in range(14,24):grid[y][14]='#'
for y in range(17,22):
 for x in range(8,11):grid[y][x]='B' if grid[y][x]=='.' else grid[y][x]
for y,row in enumerate(grid):
 for x,ch in enumerate(row):
  if ch=='#':
   if 17<=x<=33 and y<=13:row[x]='C'
   elif 35<=x<=47 and y<32:row[x]='P'
Path('map.txt').write_text('\n'.join(''.join(r) for r in grid))
world=bytearray([1]*3072)
foes=[]
for y,row in enumerate(grid):
 for x,ch in enumerate(row):
  if ch in 'ZI':
   world[y*64+x]=16+len(foes);foes.append((x,y,int(ch=='I')))
  else:world[y*64+x]={'#':1,'P':2,'C':3,'D':7,'E':8,'~':9,'M':10,'S':11,'B':12}.get(ch,0)
print(foes)
Path('map.bin').write_bytes(world)
pal=np.frombuffer(d['PLAYPAL'][:768],np.uint8).reshape(-1,3)
def patch(k):
 a=d[k];w,h=s.unpack_from('<HH',a)
 rgb=np.zeros((h,w,4),np.uint8)
 for x in range(w):
  i=s.unpack_from('<I',a,8+4*x)[0]
  while a[i]!=255:
   y,n=a[i:i+2];rgb[y:y+n,x,:3]=pal[list(a[i+3:i+3+n])];rgb[y:y+n,x,3]=255;i+=n+4
 return Image.fromarray(rgb)
colors=np.array([[0,0,0],[255,255,255],[150,53,47],[117,206,200],[154,76,177],[87,172,77],[49,44,151],[226,232,117],[174,92,36],[102,64,0],[211,107,101],[68,68,68],[112,112,112],[163,244,153],[112,103,222],[175,175,175]])
def pack(arr):return bytes((np.array(arr).reshape(-1,4)@[64,16,4,1]).astype('uint8'))
# Multicolor title bitmap with local palettes
im=patch('TITLEPIC').convert('RGB').resize((160,200))
from PIL import ImageFont
draw=ImageDraw.Draw(im)
draw.rectangle((0,168,159,199),fill='black')
for y,t in [(169,'FOR THE ANGRY VIDEO GAME NERD'),(179,'C64   /   E1M1   HANGAR'),(189,'FIRE  OR  SPACE')]:
 draw.text((80,y),t,anchor='mt',font=ImageFont.truetype(os.environ['HANGAR_FONT'],9 if y==169 else 10),fill=(255,200,90) if y!=189 else 'white')
a=np.array(im)*1.14
bitmap=bytearray();scr=bytearray();col=bytearray()
for y in range(0,200,8):
 for x in range(0,160,4):
  err=((a[y:y+8,x:x+4,None,:]-colors)**2).sum(-1)
  ids=[0]
  for _ in range(3):
   ids.append(np.minimum(err,err[:,:,ids].min(2,keepdims=True)).sum((0,1)).argmin())
  scr.append(ids[1]*16+ids[2]);col.append(ids[3]);bitmap+=pack(err[:,:,ids].argmin(2))
for k,z in zip(('title','screen','color'),(bitmap,scr,col)):Path(k+'.bin').write_bytes(z)
# shared sprite colors charcoal and silver, individual accent
sprites=bytearray()
def sprite(k,w,accent):
 im=patch(k);im=im.crop(im.getbbox()).resize((w,21))
 a=np.array(im);g=np.array(im.convert('L'))
 pix=np.where(a[:,:,3]<90,0,np.where(g<46,1,np.where(g>125,3,2)))
 if w==24:
  pix=np.where(a[:,:,3]<100,0,np.where(g<68,1,np.where((g<126)&(a[:,:,0]>a[:,:,2].astype(float)*1.45),2,3)))
 if w==12:
  pix=np.where((a[:,:,0].astype(int)>a[:,:,1]*1.35)&(a[:,:,3]>90),2,np.where(g>90,3,pix))
  pix[3,5:7]=2
  if k.startswith('STF'):
   pix=np.where(a[:,:,3]<95,0,np.where(g<65,1,np.where(g<155,2,3)))
 for i in range(0,w,12):sprites.extend(pack(pix[:,i:i+12])+b'\0')
for k in ('PISGA0','SHTGA0'):sprite(k,24,8)
for k in ('POSSA1','TROOA1','POSSF1','TROOF1'):sprite(k,12,2)
sprite('STFST00',12,8)
for k in ('PISGA0','SHTGA0'):
 sprite(k,24,8)
 flash=patch('PISFA0').resize((14,9))
 for y in range(9):
  for x in range(14):
   if flash.getpixel((x,y))[3]>90:
    u=x+5;offset=len(sprites)-128+(u//12)*64+3*y+(u%12)//4
    sprites[offset]|=3<<(6-2*(u%4))
Path('sprites.bin').write_bytes(sprites)
sprites.clear()
for k in ('POSSB1','TROOB1'):
 sprite(k,12,2)
Path('walk.bin').write_bytes(sprites)
sprites.clear()
for k in ('POSSC1','TROOC1','POSSE1','TROOE1'):
 sprite(k,12,2)
Path('motion.bin').write_bytes(sprites)
# Keep the original face slot. The VIC sees character ROM over the frame
# library, so the CPU copies the selected expression to that slot.
sprites.clear()
for k in ('STFST00','STFST01','STFST02','STFKILL0','STFOUCH0',
          'STFEVL0','STFST20','STFST40','STFDEAD0'):
 sprite(k,12,10)
Path('faces.bin').write_bytes(sprites)
# Choose a common dictionary for all scaled wall patches.
from scipy.cluster.vq import kmeans2,vq
tiles=[];strips=[]
for k in ('WALL02_2','WALL01_1','COMP03_1','DOOR2_1','DOOR3_4','WALL00_1'):
 im=ImageOps.autocontrast(patch(k).convert('L'),cutoff=2)
 for u in range(8):
  for h in range(1,17):
   ht=[4,6,8,10,12,14,16,20,24,30,36,44,56,76,104,160][h-1]
   wall=np.array(im.resize((32,ht),Image.Resampling.BILINEAR))[:,u*4:u*4+4]
   pat=np.digitize(wall,[50,122,199])
   pat[0]=3;pat[-1]=0
   if ht>=16:pat[-3:-1]=1;pat[1]=0
   if u==0:pat[:,0]=0
   if k=='DOOR3_4':pat[ht//4:ht*3//4,:]=3 if 2<=u<=5 else 0
   strip=[]
   for j in range(20):
    start=j*8-80+ht//2
    if start>=ht:strip.append(-2 if j<17 else -3)
    elif start<=-8:strip.append(-254 if j in (1,5,7) else -1)
    else:
     tile=np.full((8,4),int(start>=0),int)
     tile[max(0,-start):min(8,ht-start)]=pat[max(0,start):min(ht,start+8)]
     strip.append(len(tiles));tiles.append(tile.flatten())
   strips.append(strip)
a=np.array(tiles,float)
centers,_=kmeans2(a,190,8,minit='++',seed=64)
ids=vq(a,centers)[0]
chars=bytearray([0]*8+[85]*8+[85,85,85,85,85,85,85,85]+[85,85,85,85,85,85,85,85])
chars[8:32]=bytes([0,0,0,0,0,0,0,0,85,85,85,85,85,85,85,85,85,85,85,85,85,85,85,85])
for c in centers:chars+=pack(c.round())
# monochrome custom HUD
font=ImageFont.truetype(os.environ['HANGAR_FONT'],10)
for ch in ' ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/.-!%':
 im=Image.new('1',(8,8));ImageDraw.Draw(im).text((1,-2),ch,font=font,fill=1)
 chars+=np.packbits(np.array(im)).tobytes()
Path('chars.bin').write_bytes(chars)
Path('strips.bin').write_bytes(bytes(int(ids[i])+4 if i>=0 else -i for strip in strips for i in strip))
def table(name,data):return name+': .byte '+','.join(str(int(t)&255) for t in data)+'\n'
import math
inc=table('foex',[t[0] for t in foes])+table('foey',[t[1] for t in foes])+table('kind',[t[2] for t in foes])+'.label count = %d\n'%len(foes)
for name,fn in [('walkx',math.cos),('walkyinc',math.sin)]:
 inc+=table(name,[round(fn(i*math.pi/128)*64) for i in range(256)])
for name,fn in [('dx',math.cos),('dy',math.sin)]:
 inc+=table(name,[round(fn(i*math.pi/128)*124) for i in range(256)])
inc+=table('angle',[round(math.atan((i-19.5)/24)*128/math.pi) for i in range(40)])
inc+=table('height',[min(range(16),key=lambda j:abs([4,6,8,10,12,14,16,20,24,30,36,44,56,76,104,160][j]-810/max(1,i))) for i in range(256)])
for name,t in [('status','  HEALTH     %%           KILLS     /%02d  '%len(foes)),('win','E1M1 FINISHED   FIRE TO REPLAY'),('dead','YOU DIED   FIRE TO RESTART'),('door','DOOR'),('exitmsg','EXIT'),('gunmsg','SHOTGUN'),('medmsg','MEDKIT')]:
 inc+=table(name,[194+' ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/.-!%'.index(c) for c in t]+[0])
inc+=table('originalkind',[t[2] for t in foes])
inc+=table('ammotext',[195,207,207,209])
Path('tables.asm').write_text(inc)

# Automap, two by two world cells in each high resolution character.
glyphs=bytearray()
for bits in range(16):
 for y in range(8):
  nib=(bits>>(2*(y//4)))&3
  glyphs.append((240 if nib&1 else 0)|(15 if nib&2 else 0))
Path('glyphs.bin').write_bytes(glyphs)
screen=bytearray(1024);colors=bytearray(1024)
for y in range(23):
 for x in range(27):
  cells=[world[(2*y+j//2)*64+2*x+j%2] for j in range(4)]
  i=46+y*40+x
  screen[i]=238+sum((int(c==0 or c>=7)<<j) for j,c in enumerate(cells))
  colors[i]=7 if 8 in cells else 2 if 7 in cells else 5 if 9 in cells else 3 if 11 in cells else 1
Path('automap.bin').write_bytes(screen+colors)
# Banked texture strips. Each material has its own 16K bank.
heights=[round(6*28**(i/47)) for i in range(48)]
Path('efheight.bin').write_bytes(bytes(min(range(48),key=lambda j:abs(heights[j]-810/max(i,1))) for i in range(256)))
banks=bytearray()
for k in ('WALL02_2','WALL01_1','COMP03_1','DOOR2_1','DOOR3_4'):
 im=ImageOps.autocontrast(patch(k).convert('L'),cutoff=2)
 arr=[];out=[]
 for u in range(16):
  for ht in heights:
   w=np.array(im.resize((64,ht),Image.Resampling.BILINEAR))[:,u*4:u*4+4]
   pat=np.digitize(w,[50,122,199]);pat[0]=3;pat[-1]=0
   if ht>=16:pat[-3:-1]=1;pat[1]=0
   if u==0:pat[:,0]=0
   if k=='DOOR3_4':pat[ht//4:ht*3//4,:]=3 if 4<=u<=11 else 0
   for j in range(20):
    t=j*8-80+ht//2
    if t>=ht:out.append(-2)
    elif t<=-8:out.append(-254 if j in (1,5,7) else -1)
    else:
     tile=np.full((8,4),int(t>=0),int)
     tile[max(0,-t):min(8,ht-t)]=pat[max(0,t):min(ht,t+8)]
     out.append(len(arr));arr.append(tile.flatten())
 ids=vq(np.array(arr,float),centers)[0]
 banks+=bytes(int(ids[i])+4 if i>=0 else -i for i in out).ljust(16384,b'\xff')
Path('banks.bin').write_bytes(banks)
# Convert MUS note events to two monophonic PAL SID lines
mus=d['D_E1M1'];i=s.unpack_from('<H',mus,6)[0];events=[];t=0
while i<len(mus):
 v=mus[i];i+=1;ch=v&15;typ=(v>>4)&7
 if typ==6:break
 q=mus[i];i+=1
 if typ==4 or (typ==1 and q&128):i+=1
 if typ in (0,1) and ch!=15:events.append((t,ch,typ,q&127))
 if v&128:
  dt=0
  while True:
   n=mus[i];i+=1;dt=dt*128+(n&127)
   if n<128:break
  t+=dt
from collections import Counter
print(Counter(c for t,c,k,q in events if k),events[:12])

# One token per note. Each dictionary describes pitch, inter-onset time
# and gate length in PAL raster frames. Index zero rewinds the stream.
frames=round(t*50.124542/140)
for voice,c in enumerate((1,0),1):
 on=[(round(x*frames/t),n) for x,m,k,n in events if k and m==c]
 off=[(round(x*frames/t),n) for x,m,k,n in events if not k and m==c]
 seq=[];dictionary=[(0,0,0)]
 def emit(entry):
  if entry not in dictionary:dictionary.append(entry)
  seq.append(dictionary.index(entry))
 rest=on[0][0]
 while rest:
  dt=min(rest,255);emit((0,dt,0));rest-=dt
 for (x,n),(y,_) in zip(on,on[1:]+[(frames,0)]):
  length=y-x
  gate=min(length-1,max(1,next(z for z,h in off if h==n and z>x)-x))
  emit((n-39,length,gate))
 assert sum(dictionary[i][1] for i in seq)==frames
 print(voice,frames,len(seq),len(dictionary))
 assert len(dictionary)<=102 and len(seq)<718
 blob=bytes(seq).ljust(718,b'\0')
 for j in range(3):blob+=bytes(item[j] for item in dictionary).ljust(102,b'\0')
 Path('track%d.bin'%voice).write_bytes(blob)
freq=[0]+[round(440*2**((n-69)/12)*16777216/985248) for n in range(40,84)]
Path('pitch.bin').write_bytes(bytes((v>>shift)&255 for shift in (0,8) for v in freq))
