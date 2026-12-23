"""Check the packed graphics against their original geometry and intensity."""
from pathlib import Path
from struct import unpack_from
from compiler.phosphor import RAMP,decode
from compiler.config import load_config
from compiler.bitmap_font import GLYPHS, glyph_assets, glyph_pixels
from compiler import typography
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

def outside_rectangles(before,after,w,h,stride,fields):
    """Independently verify that pixels outside declared text boxes stay put."""
    assert len(before)==len(after)==w*h*stride
    for y in range(h):
        spans=sorted((r[0],r[2]) for r,*_ in fields if r[1]<=y<r[3])
        pos=0
        for left,right in spans+[(w,w)]:
            if pos<left:
                a=(y*w+pos)*stride;b=(y*w+left)*stride
                assert before[a:b]==after[a:b],(y,pos,left)
            pos=max(pos,right)


def check_glyph_legibility():
    for cw,ch in ((9,12),(12,16),(18,24)):
        gw,gh=cw*5//6,ch*7//8
        for char in "B8R0":
            pixels={(x,y):g for x,y,g in glyph_pixels(char,cw,ch)}
            original={(x,y) for y in range(gh) for x in range(gw)
                      if GLYPHS[char][y*7//gh] & (16 >> (x*5//gw))}
            assert original <= pixels.keys()
            assert len(pixels)>=len(original),(char,cw,ch)
            if ch<=18:
                assert len(pixels)>len(original),(char,cw,ch)
            assert min(pixels.values()) >= (255 if ch<=18 else 238)
            assert len(pixels)<gw*gh
    for cw,ch in ((9,12),(12,16),(18,64),(14,56)):
        dots={(x,y) for x,y,g in glyph_pixels(":",cw,ch) if g==255}
        rows=sorted({y for x,y in dots})
        dot=max(1,min(cw//2,ch//8))
        assert len(rows)==2*dot and len(dots)==2*dot*dot
        assert rows[dot]>rows[dot-1]+1
        assert all(sum(y==r for x,y in dots)==dot for r in rows)


def test_phosphor(data=None):
    check_glyph_legibility()
    import json
    if data is None:
        data=Path('build',load_config()['artifact']).read_bytes()
    preview=unpack_from('<I',data,32)[0]
    images={'assets/native/preview.rle':data[preview:preview+12+unpack_from('<I',data,preview+8)[0]]}
    glyphs=glyph_assets()
    seen=set()
    for screen,h in [('stat',168),('aod',256)]:
        records=tables(data,h,[])
        for item in json.loads(Path('native',screen,'layout.json').read_text()):
            if 'asset' in item:
                images[item['asset']]=records[int(item['id'],16)]
        for key,r in records.items():
            if key>>24!=5 or key==5<<24:
                continue
            name=r[25:20+r[3]].decode()
            if name in glyphs:
                original=glyphs[name]
                seen.add(name)
            else:
                source=Path('assets','weather' if name.startswith('w') else 'panels',name).read_bytes()
                original=typography.panel(name,source)
                v=unpack_from('<I',source)[0]
                outside_rectangles(source[4:],original[4:],(v>>10)&2047,v>>21,4,
                                   typography.PANEL_FIELDS.get(name,()))
            raw=r[20+r[3]:]
            assert raw[:4]==original[:4]
            check_pixels(original[4:],raw[4:])
    assert seen==set(glyphs), "Missing generated bitmap resources"
    for name,raw in images.items():
        source=Path(name).read_bytes()
        filename=Path(name).name
        src=typography.native(filename,source)
        fields={'stat-2-00.rle':typography.STAT_FIELDS,'aod-2-00.rle':typography.AOD_FIELDS,'preview.rle':typography.PREVIEW_FIELDS}.get(filename,())
        _,_,_,_,w,h,_=unpack_from('<BBBBHHI',source)
        for old,new in zip(frames(source),frames(src),strict=True):
            assert old[:1024]==new[:1024]
            if filename not in typography.DIGIT_FILES:
                outside_rectangles(old[1024:],new[1024:],w,h,1,fields)
            if filename.startswith('aod'):
                def energy(f):
                    return sum(f[4*j+1]*f[4*j+3] for j in f[1024:])
                assert energy(new)<=energy(old)
        assert src[:8]==raw[:8]
        for a,b in zip(frames(src),frames(raw),strict=True):
            assert a[1024:]==b[1024:]
            check_pixels(a[:1024],b[:1024])
    print('Packed palette, alpha and geometry checks passed')

if __name__=='__main__':
    test_phosphor()
