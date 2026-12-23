"""Original 5x7 pixel glyphs with baked phosphor wear for the watch face.

All shapes are project-authored; no external font or runtime filter is needed.
Each cell has a one-unit right margin and a one-unit bottom margin.
"""
from struct import pack

# Five-bit rows, top to bottom.
GLYPHS = {
    " ": (0,0,0,0,0,0,0),
    "A": (14,17,17,31,17,17,17), "B": (30,17,17,30,17,17,30),
    "C": (14,17,16,16,16,17,14), "D": (30,17,17,17,17,17,30),
    "E": (31,16,16,30,16,16,31), "F": (31,16,16,30,16,16,16),
    "G": (14,17,16,23,17,17,15), "H": (17,17,17,31,17,17,17),
    "I": (31,4,4,4,4,4,31), "J": (7,2,2,2,18,18,12),
    "K": (17,18,20,24,20,18,17), "L": (16,16,16,16,16,16,31),
    "M": (17,27,21,21,17,17,17), "N": (17,25,21,19,17,17,17),
    "O": (14,17,17,17,17,17,14), "P": (30,17,17,30,16,16,16),
    "Q": (14,17,17,17,21,18,13), "R": (30,17,17,30,20,18,17),
    "S": (15,16,16,14,1,1,30), "T": (31,4,4,4,4,4,4),
    "U": (17,17,17,17,17,17,14), "V": (17,17,17,17,17,10,4),
    "W": (17,17,17,21,21,27,17), "X": (17,17,10,4,10,17,17),
    "Y": (17,17,10,4,4,4,4), "Z": (31,1,2,4,8,16,31),
    "a": (0,0,14,1,15,17,15), "z": (0,0,31,2,4,8,31),
    "0": (14,17,19,21,25,17,14), "1": (4,12,4,4,4,4,14),
    "2": (14,17,1,2,4,8,31), "3": (30,1,1,14,1,1,30),
    "4": (2,6,10,18,31,2,2), "5": (31,16,16,30,1,1,30),
    "6": (14,16,16,30,17,17,14), "7": (31,1,2,4,8,8,8),
    "8": (14,17,17,14,17,17,14), "9": (14,17,17,15,1,1,14),
    "-": (0,0,0,31,0,0,0), "[": (14,8,8,8,8,8,14),
    "]": (14,2,2,2,2,2,14), ":": (0,4,4,0,4,4,0),
    "°": (12,18,18,12,0,0,0),
    "b": (16,16,30,17,17,17,30), "c": (0,0,14,17,16,17,14),
    "d": (1,1,15,17,17,17,15), "e": (0,0,14,17,31,16,14),
    "f": (6,9,8,28,8,8,8), "g": (0,0,15,17,15,1,14),
    "h": (16,16,30,17,17,17,17), "i": (4,0,12,4,4,4,14),
    "j": (2,0,6,2,2,18,12), "k": (16,16,18,20,24,20,18),
    "l": (12,4,4,4,4,4,14), "m": (0,0,26,21,21,21,21),
    "n": (0,0,30,17,17,17,17), "o": (0,0,14,17,17,17,14),
    "p": (0,0,30,17,30,16,16), "q": (0,0,15,17,15,1,1),
    "r": (0,0,22,25,16,16,16), "s": (0,0,15,16,14,1,30),
    "t": (8,8,30,8,8,9,6), "u": (0,0,17,17,17,19,13),
    "v": (0,0,17,17,17,10,4), "w": (0,0,17,17,21,21,10),
    "x": (0,0,17,10,4,10,17), "y": (0,0,17,17,15,1,14),
    ".": (0,0,0,0,0,12,12), ",": (0,0,0,0,0,12,8),
    "'": (4,4,8,0,0,0,0), "!": (4,4,4,4,4,0,4),
    "?": (14,17,1,2,4,0,4), "/": (1,1,2,4,8,16,16),
    "%": (24,25,2,4,8,19,3), "+": (0,4,4,31,4,4,0),
    "_": (0,0,0,0,0,0,31),
}


def weight_line(line, target):
    """Widen thin runs by one pixel without closing internal counters.

    Two blank pixels are retained between strokes when thickening. At tiny
    sizes a narrow counter takes priority over heavier weight.
    """
    out=list(line)
    x=0
    while x<len(line):
        if not line[x]:
            x+=1
            continue
        start=x
        while x<len(line) and line[x]:
            x+=1
        if x-start>=target:
            continue
        for direction,pos in ((1,x),(-1,start-1)):
            if not 0<=pos<len(out) or out[pos]:
                continue
            end=pos+direction
            while 0<=end<len(out) and not out[end]:
                end+=direction
            gap=abs(end-pos)
            if not 0<=end<len(out) or gap>=3:
                out[pos]=True
                break
    return out


def glyph_pixels(char,cw,ch):
    """Shared size-aware raster for Lua, native and panel fonts.

    Small glyphs use reinforced strokes and solid phosphor. Mid-size glyphs
    keep subtle scanlines; only large ones retain sparse dim pixels.
    """
    gw,gh=cw*5//6,ch*7//8
    if char==":":
        # Square dots at optically balanced positions; centre within the cell.
        # Large clock colons use a narrower cell than the digits.
        dot=max(1,min(cw//2,ch//8))
        x0=(cw-dot)//2
        for cy in (gh*3//10,gh*7//10):
            for y in range(cy-dot//2,cy-dot//2+dot):
                for x in range(x0,x0+dot):
                    yield x,y,255
        return
    grid=[[bool(GLYPHS[char][y*7//gh] & (16 >> (x*5//gw)))
           for x in range(gw)] for y in range(gh)]
    if ch<=24:
        # A compact 8px-wide glyph gets at least two-pixel stems where there
        # is room. At 10px, reinforce 2px stems without fusing neighbours.
        grid=[weight_line(row,3 if gw>=10 else 2) for row in grid]
        cols=[weight_line(col,2) for col in zip(*grid)]
        grid=list(zip(*cols))
    for y,row in enumerate(grid):
        for x,on in enumerate(row):
            if not on:
                continue
            if ch<=18:
                intensity=255
            elif ch<=24:
                intensity=238 if (y+1)*7//gh!=y*7//gh else 255
            else:
                intensity=212 if (y+1)*7//gh!=y*7//gh else 255
                if (ord(char)*13+x*17+y*19)%37==0:
                    intensity=min(intensity,174)
            yield x,y,intensity


def cell_bitmap(text,cw,ch):
    w,h=len(text)*cw,ch
    if not text or w>336:
        raise ValueError("Invalid bitmap text or size")
    pixels=bytearray(w*h*4)
    for i,char in enumerate(text):
        for x,y,g in glyph_pixels(char,cw,ch):
            p=4*(y*w+i*cw+x)
            pixels[p:p+4]=bytes((g,g,g,255))
    return pack("<I",5 | w<<10 | h<<21)+pixels


def bitmap(text, scale):
    """LVGL v8 true-color-alpha bitmap (same format as panel assets)."""
    if scale not in (2,3,4,5):
        raise ValueError("Invalid bitmap size")
    return cell_bitmap(text,6*scale,8*scale)


def glyph_name(char, scale):
    return f"crt_g{scale*8}_{ord(char):02x}.bin"


# Fold frequently used static labels into one bitmap on the boot and DATA pages.
STATIC = (
    "STEPS", "DAILY QUESTS", "STEP GOAL", "STAY ACTIVE", "EXPLORE",
    "DISTANCE", "CALORIES", "ACTIVE TIME",
    "PIP-BAND INDUSTRIES", "PERSONAL COMPUTING SYSTEM",
    "MEMORY CHECK....... OK", "RADIO MODULE....... OK", "SECURITY MODULE.... OK",
    "UNAUTHORIZED ACCESS", "BYPASSING SECURITY...", "SECURITY BYPASSED",
    "WARRANTY VOIDED", "ACCESS GRANTED_",
)
def static_assets():
    return {f"crt_s{i:02d}.bin": bitmap(s, 2) for i,s in enumerate(STATIC)}

def compact(char):
    """Native 9x12 cell, reinforced instead of downsampling a larger glyph."""
    return cell_bitmap(char,9,12)


def glyph_assets():
    assets = {}
    groups = {2: "".join(GLYPHS), 3: "0123456789-%", 4: "0123456789. MHz-", 5: "0123456789-°C"}
    for scale,chars in groups.items():
        for char in chars:
            assets[glyph_name(char,scale)] = bitmap(char,scale)
    for char in "0123456789 /.-%KM IN":
        assets[f"crt_g12_{ord(char):02x}.bin"]=compact(char)
    assets.update(static_assets())
    return assets


def lua_static():
    return "local staticGlyphs={" + ",".join(
        f'[{chr(34)}{s}{chr(34)}{chr(93)}="{name}"'
        for s,name in zip(STATIC,static_assets())
    ) + "}\n"
