from pathlib import Path
import argparse
import json,os,hashlib
from struct import unpack_from
from compiler import lua54,pack,phosphor,bitmap_font,typography
from compiler.config import load_config
from tests.verify import verify
from tests.test_phosphor import test_phosphor
from tests.test_terminal import verify_puzzles

parser=argparse.ArgumentParser(description='Build and validate Pip-Band 3000.')
parser.add_argument('--rc',type=int,metavar='N',help='Build release candidate N instead of the release')
args=parser.parse_args()
try:
    cfg=load_config(args.rc)
except ValueError as exc:
    parser.error(str(exc))

os.chdir(Path(__file__).resolve().parent)
out=Path('build')
out.mkdir(exist_ok=True)
verify_puzzles()
panels=json.loads(Path('assets/panels.json').read_text())
pack.require(set(panels)=={'2','3','4','5'},'detail page manifest')
backgrounds=[]
source_files=[]
for page in ('2','3','4','5'):
    lines=[]
    for name,x,y,w,h in panels[page]:
        asset=Path('assets/panels',name)
        header=unpack_from('<I',asset.read_bytes())[0]
        pack.require(header&1023==5 and ((header>>10)&2047,header>>21)==(w,h),'panel dimensions: '+name)
        pack.require(0<=x and 0<=y and x+w<=336 and y+h<=480,'panel bounds: '+name)
        source_files.append(asset)
        lines.append('{"%s",%d,%d}'%(name,x,y))
    backgrounds.append('[%s]={%s}'%(page,','.join(lines)))
source_files.extend(Path('assets/weather/w%d.bin'%n) for n in range(5))
native_files={Path('assets/native/preview.rle')}
for screen in ('stat','aod'):
    native_files.update(Path(item['asset']) for item in
                        json.loads(Path('native',screen,'layout.json').read_text())
                        if 'asset' in item)
source_assets={p for p in Path('assets').rglob('*') if p.is_file()}-{Path('assets/panels.json')}
pack.require(len({p.name for p in source_files})==len(source_files),'duplicate Lua asset name')
pack.require(set(source_files)|native_files==source_assets,'missing or unreferenced asset')
sections=['theme','ui','datasource','pages/special','pages/data','pages/environment','pages/system','navigation','radio','puzzles','terminal','main']
source=phosphor.lua_colors()+bitmap_font.lua_static()+'local backgrounds={'+','.join(backgrounds)+'}\n'
for part in sections:
    source+='\n-- '+part+'\n'+Path('lua',part+'.lua').read_text()
(out/'main.lua').write_text(source)
lua54.run("""assert(_VERSION=='Lua 5.4')
local f=assert(loadfile('build/main.lua'))
local out=assert(io.open('build/out.lua','wb'))
out:write(string.dump(f,true))
out:close()""")
(out/'static_glyphs.lua').write_text(bitmap_font.lua_static().replace('local staticGlyphs=','return '))
generated=bitmap_font.glyph_assets()
(out/'glyph_inventory.lua').write_text('return {'+','.join('["'+name+'"]=true' for name in generated)+'}')
for mode in ('full','basic','unavailable'):
    lua54.run("mode='"+mode+"';dofile('tests/menu.lua')")
files=[out/'out.lua']
for original in source_files:
    dst=out/original.name
    dst.write_bytes(phosphor.panel(typography.panel(original.name,original.read_bytes())))
    files.append(dst)
# Generate reusable pixel glyphs and static text from editable source.
for name,raw in generated.items():
    pack.require(name not in {f.name for f in files},'duplicate generated asset')
    dst=out/name
    dst.write_bytes(phosphor.panel(raw))
    files.append(dst)
data=pack.build(cfg,files)
verify(data,files,cfg)
test_phosphor(data)
dst=out/cfg['artifact']
dst.write_bytes(data)
print(dst,len(data),'bytes',hashlib.sha256(data).hexdigest())
