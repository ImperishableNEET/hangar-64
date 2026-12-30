"""Assemble only engine code, lookup tables and zero-filled slots. Never reads a WAD."""
import contextlib, math, sys, shutil, subprocess, tempfile, re, os
from pathlib import Path
root=Path(__file__).resolve().parents[1]
src=root/'src'
out=root/'pages'
jar=Path(sys.argv[1]).resolve()
with tempfile.TemporaryDirectory() as td, contextlib.chdir(td):

 for file in src.glob('*.asm'):
  shutil.copy(file,'.')
 for name,size in dict(automap=2048,chars=1888,sprites=832,faces=576,walk=128,motion=256,track1=1024,track2=1024,
                       strips=15360,screen=1000,color=1000,map=3072,title=8000,banks=81920).items():
  Path(name+'.bin').write_bytes(bytes(size))
 # Share the fixed logic tables in the native builder.
 code=(src/'build.py').read_text()
 foes=[(0,0,0)]*11
 exec(code[code.index('def table('):code.index('# Automap')])
 exec(code[code.index('glyphs='):code.index('screen=bytearray(1024)')])
 exec(code[code.index('heights=['):code.index('banks=bytearray')])
 exec(code[code.index('freq=[0]'):])
 engine=Path('engine.asm')
 engine.write_text(re.sub(r'firstx: .*','firstx: .fill 11,0',engine.read_text()))
 for name in ('boot','stock','cart'):
  subprocess.run(['java','-jar',jar,name+'.asm','-symbolfile'],check=True)
 exec((src/'crt.py').read_text())
 for name in ('stock.prg','hangar.crt'):
  shutil.copy(name,out/(name+'.template'))
 print('WAD-free templates built')
