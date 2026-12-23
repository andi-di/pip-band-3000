"""Proportional bold text sprites, matching the existing panel artwork.

Normal builds consume checked-in grayscale masks. Only the optional authoring
script uses Pillow or a system font. All images use the existing LVGL format.
"""
import json
import base64
import zlib
from pathlib import Path
from struct import pack

DATA = json.loads(Path(__file__).with_name('detail_font_masks.json').read_text())
FACES = {int(k): v for k, v in DATA['faces'].items()}
# Common fixed text is a single image, not one LVGL object per letter.
STATIC = {
    # These are repeated on the most object-heavy regular page and boot screen.
    15: ('STEPS','STEP GOAL','STAY ACTIVE','EXPLORE','DISTANCE','CALORIES','ACTIVE TIME',
         'INITIALIZING SYSTEM','INITIALIZING SYSTEM_','PERSONAL COMPUTING SYSTEM'),
    20: ('DAILY QUESTS',),
}
def name(size, code):
    return f'df{size}_{code:02x}.bin'

def mask(size, s):
    face=FACES[size]
    glyphs=[face['glyphs'][str(ord(c))] for c in s]
    w=sum(v[0] for v in glyphs)
    h=face['height']
    result=bytearray(w*h*4)
    start=0
    peak=220 if size<=15 else 255
    for advance, raw in glyphs:
        alpha=zlib.decompress(base64.b64decode(raw))
        assert len(alpha)==advance*h
        for y in range(h):
            # Subtle static scanlines; no black wear or runtime effects.
            g=peak if y%3!=2 else round(peak*.90)
            for x in range(advance):
                a=alpha[y*advance+x]
                if a:
                    i=4*(y*w+start+x)
                    result[i:i+4]=bytes((g,g,g,a))
        start+=advance
    assert 0<w<=336 and 0<h<=480
    return pack('<I',5|w<<10|h<<21)+result

def resources():
    out={}
    static={}
    for size, face in FACES.items():
        for code in sorted(map(int,face['glyphs'])):
            out[name(size,code)]=mask(size,chr(code))
    for size, labels in STATIC.items():
        for i,s in enumerate(labels):
            filename=f'dfs{size}_{i:02x}.bin'
            out[filename]=mask(size,s)
            static[(size,s)]=filename
    return out,static

def lua_data():
    _,static=resources()
    lines=[]
    for size,face in FACES.items():
        widths=','.join(f'[{c}]={v[0]}' for c,v in face['glyphs'].items())
        entries=','.join(f'[{json.dumps(s)}]="{f}"' for (k,s),f in static.items() if k==size)
        lines.append(f'[{size}]={{h={face["height"]},offset={face["cap_offset"]},w={{{widths}}},static={{{entries}}}}}')
    return 'local detailFaces={'+','.join(lines)+'}\n'

def inventory(assets,static):
    lookup={f:s for (_,s),f in static.items()}
    for size, face in FACES.items():
        for c in map(int,face['glyphs']):
            lookup[name(size,c)]=chr(c)
    lines=[]
    for f, raw in assets.items():
        v=int.from_bytes(raw[:4],'little')
        lines.append(f'["{f}"]={{w={(v>>10)&2047},h={v>>21},s={json.dumps(lookup[f],ensure_ascii=False)}}}')
    return 'return {'+','.join(lines)+'}\n'
