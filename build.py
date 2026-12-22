from pathlib import Path
import argparse,json,os,hashlib
from compiler import lua54,pack
from compiler.colors import PALETTES,shade,color_lvgl
from tests.verify import verify

os.chdir(Path(__file__).resolve().parent)
parser=argparse.ArgumentParser(description='Build Pip-Band 3000 palette editions')
parser.add_argument('--palette',choices=['all',*PALETTES],default='all')
args=parser.parse_args()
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
for index,(name,color) in enumerate(PALETTES.items()):
    if args.palette not in ('all',name):
        continue
    stage=out/name
    stage.mkdir(exist_ok=True)
    files=[stage/'out.lua']
    for original in source_files:
        dst=stage/original.name
        dst.write_bytes(color_lvgl(original.read_bytes(),color))
        files.append(dst)
    themed=source
    for hexcolor,rgb in [('75ff94',(117,255,148)),('38a65d',(56,166,93)),('030b06',(3,11,6))]:
        themed=themed.replace('0x'+hexcolor,'0x%02x%02x%02x'%shade(rgb,color))
    (out/'main.lua').write_text(themed)
    lua54.run("""assert(_VERSION=='Lua 5.4')
local f=assert(loadfile('build/main.lua'))
local out=assert(io.open('%s','wb'))
out:write(string.dump(f,true))
out:close()"""%files[0].as_posix())
    (out/'out.lua').write_bytes(files[0].read_bytes())
    for mode in ('full','basic','unavailable'):
        lua54.run("mode='"+mode+"';dofile('tests/menu.lua')")
    edition=dict(cfg,id=str(int(cfg['id'])+index),title=cfg['title']+' '+name)
    data=pack.build(edition,files,color)
    verify(data,files)
    dst=out/('Pip-Band-3000-M3-'+name+'.bin')
    dst.write_bytes(data)
    print(dst,len(data),'bytes',hashlib.sha256(data).hexdigest())
