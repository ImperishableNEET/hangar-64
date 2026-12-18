"""Build Hangar 64 locally. All generated content stays under build/."""
import argparse
import base64
import hashlib
import html
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request

ROOT = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('wad', nargs='?', type=Path, help='Original PC Doom IWAD')
parser.add_argument('--kickass', type=Path, default=Path('KickAss.jar'))
parser.add_argument('--target', choices=['hangar','v01','arc','all'], default='hangar')
parser.add_argument('--font', type=Path, help='Bold monospace TrueType font')
parser.add_argument('--web', action='store_true', help='Build offline HTML for Hangar, fetching the VICE core from npm')
parser.add_argument('--test', action='store_true', help='Run 6502 route checks and build replays')
args = parser.parse_args()
jar = args.kickass.resolve()
if not jar.is_file() or not shutil.which('java'):
    parser.error('Install Java and pass --kickass /path/to/KickAss.jar')
if args.target != 'arc':
    if not args.wad or not args.wad.is_file():
        parser.error('Supply your own doom.wad')
    wad = args.wad.resolve()
    data = wad.read_bytes()
    if data[:4] != b'IWAD' or any(k not in data for k in (b'E1M1', b'D_E1M1', b'PISGA0')):
        parser.error('Expected a PC Doom IWAD containing E1M1')
if args.web and args.target not in ('hangar','all'):
    parser.error('--web applies to hangar or all')
fonts = [Path(os.getenv('WINDIR','C:/Windows'))/'Fonts/consolab.ttf',
         Path('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf'),
         Path('/System/Library/Fonts/Supplemental/Courier New Bold.ttf')]
font = args.font or next((f for f in fonts if f.is_file()), None)
if not font or not font.is_file():
    parser.error('Supply --font /path/to/monospace-bold.ttf')
os.environ['HANGAR_FONT'] = str(font.resolve())
out = ROOT/'build'
out.mkdir(exist_ok=True)

def browser(folder):
    seven = shutil.which('7z') or shutil.which('7zz')
    if not seven:
        parser.error('Put 7z or 7zz on PATH to build the offline player')
    url = 'https://registry.npmjs.org/@emulatorjs/core-vice_x64sc/-/core-vice_x64sc-4.2.3.tgz'
    package = out/'vice-4.2.3.tgz'
    if not package.exists():
        with urllib.request.urlopen(url, timeout=60) as response:
            package.write_bytes(response.read())
    digest = 'gNnVRa/aXmzMXp1+7WXdlW7nIx21O2lS2j4eFt5dun8U6XnSKsqSpsyguJiotlKxzEGtzuE0BZRdSnh/YJQdFA=='
    if hashlib.sha512(package.read_bytes()).digest() != base64.b64decode(digest):
        raise RuntimeError('VICE package checksum mismatch. Remove the build cache and retry.')
    with tarfile.open(package) as archive:
        core = archive.extractfile('package/vice_x64sc-wasm.data').read()
    (folder/'core.7z').write_bytes(core)
    subprocess.run([seven,'x','-y','core.7z'],cwd=folder,check=True)
    page = (ROOT/'web/shell.html').read_text(encoding='utf8')
    for tag, path in [('WASM',folder/'vice_x64sc_libretro.wasm'),('JS',folder/'vice_x64sc_libretro.js'),
                      ('PRG',folder/'stock.prg'),('CRT',folder/'hangar.crt'),
                      ('POSTER',ROOT/'media/title.png'),('LICENSE',folder/'license.txt')]:
        raw = path.read_bytes()
        if tag == 'JS':
            value = raw.decode().replace('</script','<\\/script')
        elif tag == 'LICENSE':
            value = html.escape(raw.decode())
        else:
            value = base64.b64encode(raw).decode()
        page = page.replace('@@'+tag+'@@',value)
    (folder/'Hangar64.html').write_text(page,encoding='utf8')

def build(name):
    src = ROOT/('src' if name=='hangar' else 'prototypes/'+name)
    dest = out/name
    dest.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out) as tmp:
        folder = Path(tmp)
        for f in src.iterdir():
            if f.suffix in ('.asm','.py'):
                shutil.copyfile(f,folder/f.name)
        def run(*cmd):
            subprocess.run(cmd,cwd=folder,check=True,timeout=180)
        def asm(stem):
            run('java','-jar',jar,stem+'.asm','-symbolfile')
        if name=='arc':
            run(sys.executable,'generate.py')
        else:
            run(sys.executable,'build.py',wad)
        if name=='v01':
            asm('hangar')
            products=['hangar.prg']
            if args.test:
                run(sys.executable,'test.py')
                run(sys.executable,'demo.py')
                asm('demo')
                products.append('demo.prg')
        else:
            for stem in ('stock','cart','boot'):
                asm(stem)
            run(sys.executable,'crt.py')
            products=['stock.prg','relay.crt' if name=='arc' else 'hangar.crt']
            if args.test:
                run(sys.executable,'route.py')
                if name=='hangar':
                    run(sys.executable,'demos.py')
                    asm('stockdemo')
                    asm('cartdemo')
                    run(sys.executable,'demos.py')
                    products.extend(['stockdemo.prg','demo.crt'])
            if args.web and name=='hangar':
                browser(folder)
                products.append('Hangar64.html')
        for product in products:
            shutil.copyfile(folder/product,dest/product)
            print('Built',dest/product)

for target in (['hangar','v01','arc'] if args.target=='all' else [args.target]):
    build(target)
