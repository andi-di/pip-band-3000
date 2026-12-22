"""Verify the target palettes change colors without changing native image geometry."""
from pathlib import Path
from struct import unpack_from
from compiler.colors import PALETTES, REFERENCE, color_native, color_lvgl, decode, shade

def frames(raw):
    n, mode = raw[1:3]
    lengths = unpack_from('<'+'I'*n, raw, 12) if mode == 4 else (len(raw)-12,)
    offset = 12+4*n if mode == 4 else 12
    for length in lengths:
        yield decode(raw[offset:offset+length])
        offset += length

def test_colors():
    for target in PALETTES.values():
        assert shade(REFERENCE,target)==target
        for path in Path('assets/native').glob('*.rle'):
            raw=path.read_bytes()
            tinted=color_native(raw,target)
            assert raw[:8]==tinted[:8]
            for a,b in zip(frames(raw),frames(tinted),strict=True):
                assert a[1024:]==b[1024:]
                assert a[3:1024:4]==b[3:1024:4]
        for path in [*Path('assets/panels').glob('*.bin'),*Path('assets/weather').glob('*.bin')]:
            raw=path.read_bytes()
            tinted=color_lvgl(raw,target)
            assert raw[:4]==tinted[:4] and raw[7::4]==tinted[7::4]
    print('Palette geometry and alpha checks passed')

if __name__=='__main__':
    test_colors()
