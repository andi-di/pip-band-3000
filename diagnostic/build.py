from pathlib import Path
from compiler import lua54,pack
from tests.verify import verify

out=Path('build/diag')
out.mkdir(exist_ok=True,parents=True)
lua54.run("""local f=assert(loadfile('diagnostic/probe.lua'))
local out=assert(io.open('build/diag/out.lua','wb'))
out:write(string.dump(f,true))
out:close()
dofile('diagnostic/test.lua')""")
files=[out/'out.lua']
data=pack.build({'title':'PipBand D1','id':'894156971'},files)
verify(data,files)
(out/'PipBandD1.bin').write_bytes(data)
print(len(data))
