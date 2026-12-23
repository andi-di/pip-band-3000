"""Check the packed graphics against their original geometry and intensity."""
from pathlib import Path
from struct import unpack_from
from compiler.phosphor import RAMP,decode
from compiler.config import load_config
from tests.verify import tables

def frames(raw):
    n,mode=raw[1:3]
    lengths=unpack_from('<'+'I'*n,raw,12) if mode==4 else (len(raw)-12,)
    pos=12+4*n if mode==4 else 12
    for size in lengths:
        yield decode(raw[pos:pos+size])
        pos+=size

def check_pixels(a,b):
    assert a[1::4]==b[1::4] and a[3::4]==b[3::4]
    assert b[0::4]==b[2::4]==b[1::4].translate(bytes(c[0] for c in RAMP))

def test_phosphor(data=None):
    import json
    if data is None:
        data=Path('build',load_config()['artifact']).read_bytes()
    preview=unpack_from('<I',data,32)[0]
    images={'assets/native/preview.rle':data[preview:preview+12+unpack_from('<I',data,preview+8)[0]]}
    for screen,h in [('stat',168),('aod',256)]:
        records=tables(data,h,[])
        for item in json.loads(Path('native',screen,'layout.json').read_text()):
            if 'asset' in item:
                images[item['asset']]=records[int(item['id'],16)]
        for key,r in records.items():
            if key>>24!=5 or key==5<<24:
                continue
            name=r[25:20+r[3]].decode()
            if name=='crt.bin':
                tile=r[20+r[3]:]
                assert unpack_from('<I',tile)[0]==5 | (168<<10) | (60<<21)
                assert tile[7::4]==(bytes([56])*168+bytes(336))*20
                check_pixels(tile[4:],tile[4:])
                continue
            original=Path('assets','weather' if name.startswith('w') else 'panels',name).read_bytes()
            raw=r[20+r[3]:]
            assert raw[:4]==original[:4]
            if name in ('p4_2.bin','p4_3.bin','p4_4.bin','p5_1.bin',
                        'p5_2.bin','p5_3.bin','p5_4.bin','p5_5.bin'):
                width=(unpack_from('<I',raw)[0]>>10)&2047
                before,after=original[5::4],raw[5::4]
                assert raw[7::4]==original[7::4] and max(after)==255
                for i,(a,b) in enumerate(zip(before,after,strict=True)):
                    if (a<=24 or i%width in (0,width-1) or i<width or
                        i>=len(before)-width or (name=='p5_1.bin' and i>=38*width)):
                        assert a==b, (name,i)
                    elif a>=64:
                        assert b==min(255,round(a*1.3)), (name,i)
                    else:
                        assert a<=b<=round(a*1.3)
                check_pixels(raw[4:],raw[4:])
            else:
                check_pixels(original[4:],raw[4:])
    for name,raw in images.items():
        src=Path(name).read_bytes()
        assert src[:8]==raw[:8]
        for a,b in zip(frames(src),frames(raw),strict=True):
            assert a[1024:]==b[1024:]
            check_pixels(a[:1024],b[:1024])
    print('Packed palette, alpha and geometry checks passed')

if __name__=='__main__':
    test_phosphor()
