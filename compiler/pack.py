"""Build the two-screen 9 Pro container from editable layouts and native resources."""
import json
from compiler.phosphor import native_image
from pathlib import Path
from struct import pack,pack_into


def require(test,reason):
    if not test:
        raise ValueError(reason)

def asset_record(name,body):
    encoded=('_lua/'+name).encode()
    require(len(encoded)<256 and len(body)<1<<24,'Lua asset too large')
    return pack('<I16x',len(body)|(len(encoded)<<24))+encoded+body

def hit_image(w,h):
    """Fully transparent indexed image matching the native action bounds."""
    count=1024+w*h
    runs,tail=divmod(count,127)
    body=pack('<II',0x5aa521e0,count*16+1)+bytes([127,0])*runs
    if tail:
        body+=bytes([tail,0])
    return pack('<BBBBHHI',16,4,0,0,w,h,len(body))+body

def native(name):
    tables=[[] for _ in range(10)]
    for item in json.loads(Path('native',name,'layout.json').read_text()):
        ident=int(item['id'],16)
        k=ident>>24
        require(ident==(k<<24)|len(tables[k]),'Invalid resource index')
        if k==0:
            raw=pack('<IhhII',int(item['ref'],16),item['x'],item['y'],0,0)
        elif k in (2,3):
            raw=native_image(Path(item['asset']).read_bytes()) if 'asset' in item else hit_image(item['width'],item['height'])
        elif k==4:
            raw=pack('<IHHI',int(item['ref'],16),item['frames'],item['interval'],item['repeat'])
        elif k==7:
            raw=bytes.fromhex(item['source']+item['flags'])+pack('<I',int(item['ref'],16))
            raw+=bytes.fromhex(item['options'])+b''.join(pack('<i',x) for x in item['thresholds'])
        elif k==9:
            name=item['name'].encode()
            require(len(name)<40,'Shortcut name too long')
            raw=pack('<40sIIIHH',name,int(item['action'],16),0,int(item['ref'],16),item['height'],item['width'])
        else:
            raise ValueError('Unknown native resource')
        tables[k].append(raw)
    return tables

def build(cfg,assets):
    data=bytearray(344)
    data[:8]=bytes.fromhex('5aa5341200000100')
    pack_into('<I',data,16,2048)
    data[28]=2
    data[30]=4
    for pos,key in [(40,'id'),(104,'title')]:
        s=cfg[key].encode()
        require(0<len(s)<64,'Invalid '+key)
        data[pos:pos+len(s)]=s
    for screen,name in enumerate(('stat','aod')):
        tables=native(name)
        if not screen:
            tables[5]=[asset_record(a.name,a.read_bytes()) for a in assets]
            # Let the full-screen detail panel intercept taps above the STAT buttons.
            anchors=tables[0]
            actions=[a for a in anchors if a[3]==9]
            tables[0]=[a for a in anchors if a[3]!=9]+actions+[pack('<IhhII',5<<24,0,0,0,0)]
        h=168+88*screen
        loc=[]
        for k,records in enumerate(tables):
            loc.append(len(data))
            pack_into('<II',data,h+8+8*k,len(records),len(data))
            data.extend(bytes(16*len(records)))
        for k in (0,7,4,9,5,2,3):
            if k==2 and not screen:
                for pos in (32,h+4):
                    pack_into('<I',data,pos,len(data))
                data.extend(native_image(Path('assets/native/preview.rle').read_bytes()))
            for i,raw in enumerate(tables[k]):
                pack_into('<IIII',data,loc[k]+16*i,k<<24|i,0,len(data),len(raw))
                data.extend(raw)
    return bytes(data)
