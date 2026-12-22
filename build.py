from pathlib import Path
import json,os,hashlib
from compiler import lua54,pack
from compiler.colors import PALETTES,shade,indexed_panel
from tests.verify import verify

os.chdir(Path(__file__).resolve().parent)
out=Path('build')
out.mkdir(exist_ok=True)
panels=json.loads(Path('assets/panels.json').read_text())
backgrounds=[]
source_files=[]
for page in ('2','3','4','5'):
    lines=[]
    for name,x,y,w,h in panels[page]:
        source_files.append(Path('assets/panels',name))
        lines.append('{"%s",%d,%d}'%(name,x,y))
    backgrounds.append('[%s]={%s}'%(page,','.join(lines)))
source_files.extend(Path('assets/weather/w%d.bin'%n) for n in range(5))
sections=['theme','ui','datasource','pages/special','pages/data','pages/environment','pages/system','navigation','main']
source='local backgrounds={'+','.join(backgrounds)+'}\n'
for part in sections:
    source+='\n-- '+part+'\n'+Path('lua',part+'.lua').read_text()
cfg=json.loads(Path('config.json').read_text())
variants=[]
for name,color in PALETTES.items():
    stage=out/name
    stage.mkdir(exist_ok=True)
    prefix=name[0].lower()
    files=[stage/(prefix+'out.lua')]
    for original in source_files:
        dst=stage/(prefix+original.name)
        dst.write_bytes(indexed_panel(original.read_bytes(),color))
        files.append(dst)
    themed=f'local assetPrefix="{prefix}"\n'+source
    for hexcolor,rgb in [('75ff94',(117,255,148)),('38a65d',(56,166,93)),('030b06',(3,11,6))]:
        themed=themed.replace('0x'+hexcolor,'0x%02x%02x%02x'%shade(rgb,color))
    (out/'main.lua').write_text(themed)
    lua54.run("""assert(_VERSION=='Lua 5.4')
local f=assert(loadfile('build/main.lua'))
local out=assert(io.open('%s','wb'))
out:write(string.dump(f,true))
out:close()"""%files[0].as_posix())
    for mode in ('full','basic','unavailable'):
        rgb=int.from_bytes(bytes(color),'big')
        lua54.run(f"mode='{mode}'; prefix='{prefix}'; SCRIPT_PATH='{stage}/'; expectedColor={rgb}; dofile('tests/menu.lua')")
    variants.append((color,files))
data=pack.build(cfg,variants)
verify(data,variants)
dst=out/'PipBand33.bin'
dst.write_bytes(data)
print(dst,len(data),'bytes',hashlib.sha256(data).hexdigest())
