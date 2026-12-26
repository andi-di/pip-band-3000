from pathlib import Path
import argparse
import json,os,hashlib
from struct import unpack_from
from compiler import lua54,pack,phosphor,graphics
from compiler.config import load_config
from compiler.navigation import Navigation
from tests.verify import verify
from tests.test_phosphor import test_phosphor
from tests.test_terminal import verify_puzzles

parser=argparse.ArgumentParser(description='Build and validate Pip-Band 3000.')
parser.add_argument('--rc',type=int,metavar='N',help='Build release candidate N instead of the release')
parser.add_argument('--preview',action='store_true',help='Refresh the README gallery and build/overview.png')
args=parser.parse_args()
try:
    cfg=load_config(args.rc)
except ValueError as exc:
    parser.error(str(exc))

os.chdir(Path(__file__).resolve().parent)
out=Path('build')
out.mkdir(exist_ok=True)
verify_puzzles()
panels=json.loads(Path('graphics/panels.json').read_text())
navigation=Navigation(Path("graphics"),panels)
source_assets=graphics.compile_graphics(Path("graphics"), out / "assets", navigation)
pack.require(set(panels)=={'2','3','4','5'},'detail page manifest')
backgrounds=[]
source_files=[]
for page in ('2','3','4','5'):
    lines=[]
    for name,x,y,w,h in panels[page]:
        asset=Path('build/assets/panels',name)
        header=unpack_from('<I',asset.read_bytes())[0]
        pack.require(header&1023==5 and ((header>>10)&2047,header>>21)==(w,h),'panel dimensions: '+name)
        pack.require(0<=x and 0<=y and x+w<=336 and y+h<=480,'panel bounds: '+name)
        source_files.append(asset)
        lines.append('{"%s",%d,%d,%d,%d}'%(name,x,y,w,h))
    backgrounds.append('[%s]={%s}'%(page,','.join(lines)))
for name in [f"rank{i}" for i in range(1,7)]+["locked"]:
    asset=Path("build/assets/panels",name+".bin")
    raw=asset.read_bytes()
    pack.require(len(raw)==4+76*96*4 and unpack_from("<I",raw)[0]==5|(76<<10)|(96<<21),"rank geometry: "+name)
    source_files.append(asset)
for n in range(12):
    asset=Path(f"build/assets/weather/w{n}.bin")
    w,h={9:(24,24),10:(160,50)}.get(n,(106,106))  # Sun, night overlay or portrait.
    raw=asset.read_bytes()
    pack.require(len(raw)==4+w*h*4 and unpack_from("<I",raw)[0]==5|(w<<10)|(h<<21),"weather geometry: "+asset.name)
    source_files.append(asset)
native_files={Path('build/assets/native/preview.rle')}
for screen in ('stat','aod'):
    native_files.update(out / item['asset'] for item in
                        json.loads(Path('native',screen,'layout.json').read_text())
                        if 'asset' in item)
pack.require(len({p.name for p in source_files})==len(source_files),'duplicate Lua asset name')
pack.require(set(source_files)|native_files==source_assets,'missing or unreferenced asset')
sections=['theme','ui','datasource','preview','pages/special','pages/data','pages/environment','pages/system','navigation','radio','puzzles','terminal','main']
version=load_config()["version"]
source=phosphor.lua_colors()+pack.lua_shortcuts()+f'local osVersion="{version}"\n'+'local backgrounds={'+','.join(backgrounds)+'}\n'
for part in sections:
    section=Path('lua',part+'.lua').read_text()
    if part=='theme': section=navigation.theme(section)
    section=navigation.layout.lua(section)
    source+='\n-- '+part+'\n'+section
(out/'main.lua').write_text(source)
lua54.run("""assert(_VERSION=='Lua 5.4')
local f=assert(loadfile('build/main.lua'))
local out=assert(io.open('build/out.lua','wb'))
out:write(string.dump(f,true))
out:close()""")
for mode in ('full','basic','unavailable'):
    lua54.run("expectedVersion='"+version+"';mode='"+mode+"';dofile('tests/menu.lua')")
files=[out/'out.lua']
for original in source_files:
    dst=out/original.name
    dst.write_bytes(phosphor.panel(original.read_bytes(),original.name))
    files.append(dst)
tile=out/'crt.bin'
tile.write_bytes(phosphor.scanlines())
files.append(tile)
data=pack.build(cfg,files)
verify(data,files,cfg)
test_phosphor(data)
dst=out/cfg['artifact']
dst.write_bytes(data)
print(dst,len(data),'bytes',hashlib.sha256(data).hexdigest())
if args.preview:
    from compiler.preview import generate
    generate()
