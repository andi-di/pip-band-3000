from pathlib import Path
import json,os,hashlib
from compiler import lua54,pack,phosphor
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
source=phosphor.lua_colors()+'local backgrounds={'+','.join(backgrounds)+'}\n'
for part in sections:
    source+='\n-- '+part+'\n'+Path('lua',part+'.lua').read_text()
cfg=json.loads(Path('config.json').read_text())
(out/'main.lua').write_text(source)
lua54.run("""assert(_VERSION=='Lua 5.4')
local f=assert(loadfile('build/main.lua'))
local out=assert(io.open('build/out.lua','wb'))
out:write(string.dump(f,true))
out:close()""")
for mode in ('full','basic','unavailable'):
    lua54.run("mode='"+mode+"';dofile('tests/menu.lua')")
files=[out/'out.lua']
for original in source_files:
    dst=out/original.name
    dst.write_bytes(phosphor.panel(original.read_bytes()))
    files.append(dst)
data=pack.build(cfg,files)
verify(data,files)
dst=out/'PipBand39.bin'
dst.write_bytes(data)
print(dst,len(data),'bytes',hashlib.sha256(data).hexdigest())
