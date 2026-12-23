"""Repaint only text regions of existing panel/native art at build time.

The source art, native geometry, frame order, widget sources and animations
stay unchanged. Original artwork outside the declared text rectangles is
retained. No image library is needed by the build.
"""
from collections import Counter
from struct import pack, unpack_from
from compiler.bitmap_font import GLYPHS
from compiler.phosphor import decode, encode


def mask(text, cw, ch):
    """Yield lit pixels in a cell grid with fixed phosphor imperfections."""
    gw, gh = cw*5//6, ch*7//8
    for i, char in enumerate(text):
        for y in range(gh):
            gy = y*7//gh
            for x in range(gw):
                gx = x*5//gw
                if GLYPHS[char][gy] & (16 >> gx):
                    intensity = 212 if (y+1)*7//gh != gy else 255
                    if (ord(char)*13+x*17+y*19)%37 == 0:
                        intensity = min(intensity,174)
                    yield i*cw+x,y,intensity


# Rectangles in local bitmap coordinates: (left, top, right, bottom),
# text, cell width, cell height, horizontal alignment. Background fill is
# sampled per row, retaining the existing scanline texture.
def field(rect, text, cw=12, ch=16, align="left"):
    return rect,text,cw,ch,align


TAB_NAMES=("STAT","SPECIAL","DATA","ENV","SYS")
TAB_RECTS=((18,29,64,45),(74,29,150,45),(160,29,213,45),
           (225,29,266,45),(278,29,318,45))


def tabs(ox=0,oy=0):
    return [field((a-ox,b-oy,c-ox,d-oy),s,10,14,"center")
            for (a,b,c,d),s in zip(TAB_RECTS,TAB_NAMES)]


PANEL_FIELDS = {
    "p2_0.bin":tabs(1,17)+[field((19,56,200,79),"S.P.E.C.I.A.L.",12,18)],
    "p3_0.bin":tabs(1,17)+[field((19,56,180,79),"ACTIVITY",12,18)],
    "p4_0.bin":tabs(1,17)+[field((19,56,180,79),"WEATHER",12,18)],
    "p5_0.bin":tabs(1,17)+[field((19,56,180,79),"SYSTEM",12,18)],
    "p4_2.bin":[field((8,8,121,30),"HIGH / LOW",10,16)],
    "p4_3.bin":[field((8,7,95,28),"SUNRISE",10,16)],
    "p4_4.bin":[field((8,6,89,27),"SUNSET",10,16)],
    "p5_1.bin":[field((9,5,157,29),"FUSION CORE",12,18)],
    "p5_2.bin":[field((8,7,126,28),"BLUETOOTH",11,16)],
    "p5_3.bin":[field((8,8,134,29),"NEXT ALARM",11,16)],
    "p5_4.bin":[field((7,6,113,27),"CHARGING",11,16)],
    "p5_5.bin":[field((8,7,172,28),"DO NOT DISTURB",11,16)],
}
for i,(name,desc) in enumerate((
    ("Strength","CALORIES"),("Perception","SpO2"),("Endurance","DISTANCE"),
    ("Charisma","SLEEP SCORE"),("Intelligence","STRESS"),("Agility","ACTIVE TIME"),
    ("Luck","DAILY GOAL"),
)):
    y=101+i*49
    PANEL_FIELDS["p2_0.bin"] += [
        field((19,y,158,y+23),name,11,18),
        field((19,y+23,151,y+42),desc,10,14),
    ]

STAT_FIELDS=tabs()+[
    field((24,216,72,235),"KCAL",10,14),
    field((267,216,312,235),"BPM",10,14),
    field((24,340,72,359),"REST",10,14),
    field((264,340,315,359),"RADS",10,14),
    field((279,434,305,455),"%",12,16,"center"),
]

# The installer preview has a different resolution and fixed sample data.
PREVIEW_FIELDS=[
    *[field(r,s,6,10,"center") for r,s in zip(
      ((13,18,44,31),(49,18,102,31),(109,18,145,31),(153,18,182,31),(191,18,218,31)),TAB_NAMES)],
    field((43,42,187,86),"21:53",28,40,"center"),
    field((12,129,53,149),"318",13,19,"center"),
    field((181,129,215,149),"73",13,19,"center"),
    field((17,149,50,160),"KCAL",7,10,"center"),
    field((182,149,213,160),"BPM",7,10,"center"),
    field((12,213,53,233),"86",13,19,"center"),
    field((181,213,215,233),"28",13,19,"center"),
    field((17,233,50,245),"REST",7,10,"center"),
    field((178,233,216,245),"RADS",7,10,"center"),
    field((101,259,148,280),"6842",11,17,"center"),
    field((21,294,115,312),"MON 21 DEC",9,14,"center"),
    field((172,294,212,312),"78 %",9,14,"center"),
]


def layout(fields,w,h):
    for (x0,y0,x1,y1),text,cw,ch,align in fields:
        assert 0<=x0<x1<=w and 0<=y0<y1<=h
        assert len(text)*cw<=x1-x0 and ch<=y1-y0,(text,x1-x0,y1-y0)
        x=x0+(x1-x0-len(text)*cw)//2 if align=="center" else x0+3
        assert x+len(text)*cw<=x1,(text,x1-x0)
        y=y0+(y1-y0-ch)//2
        yield (x0,y0,x1,y1),text,cw,ch,x,y


def panel(name,raw):
    fields=PANEL_FIELDS.get(name)
    if not fields:
        return raw
    v=unpack_from("<I",raw)[0]
    w,h=(v>>10)&2047,v>>21
    data=bytearray(raw[4:])
    background=Counter((data[i+1],data[i+3]) for i in range(0,len(data),4) if data[i+1]<=24).most_common(1)[0][0]
    for (x0,y0,x1,y1),text,cw,ch,x,y in layout(fields,w,h):
        for yy in range(y0,y1):
            start=4*(yy*w+x0);end=4*(yy*w+x1)
            row=[(data[i+1],data[i+3]) for i in range(start,end,4)]
            dark=[p for p in row if p[0]<=24]
            g,a=Counter(dark).most_common(1)[0][0] if dark else background
            data[start:end]=bytes((g,g,g,a))*(x1-x0)
        for dx,dy,g in mask(text,cw,ch):
            p=4*((y+dy)*w+x+dx)
            data[p:p+4]=bytes((g,g,g,255))
    return raw[:4]+data


DIGIT_FILES={
    **{f"stat-3-{i:02d}.rle": "0123456789" for i in (0,1,2,4,5,6,7,11,13)},
    "stat-3-12.rle":("SUN","MON","TUE","WED","THU","FRI","SAT"),
    "stat-3-14.rle":("JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"),
    "aod-3-00.rle":"0123456789","aod-3-01.rle":"0123456789",
}


def closest(palette,g,a=255,effective=False):
    if effective:
        return min(range(256),key=lambda i: abs(palette[4*i+1]*palette[4*i+3]-g*255))
    return min(range(256),key=lambda i: abs(palette[4*i+1]-g)+2*abs(palette[4*i+3]-a))


def native(name,raw):
    fields=STAT_FIELDS if name=="stat-2-00.rle" else PREVIEW_FIELDS if name=="preview.rle" else None
    values=DIGIT_FILES.get(name)
    if fields is None and values is None:
        return raw
    _,n,mode,_,w,h,_=unpack_from("<BBBBHHI",raw)
    sizes=unpack_from("<"+"I"*n,raw,12) if mode==4 else (len(raw)-12,)
    if values is not None:
        assert n==len(values) and mode==4
    pos=12+(4*n if mode==4 else 0)
    encoded=[]
    for i,sz in enumerate(sizes):
        decoded=decode(raw[pos:pos+sz]);pos+=sz
        palette=decoded[:1024];pixels=bytearray(decoded[1024:])
        if fields is not None:
            regions=layout(fields,w,h)
        else:
            text=values[i]
            cw=(w-2)//len(text)
            ch=h-4
            if name.startswith("aod"):
                cw=min(cw,36 if w>20 else 11)
                ch=min(ch,56 if h>30 else 19)
            regions=layout([field((0,0,w,h),text,cw,ch,"center")],w,h)
        aod=name.startswith("aod")
        dark_frame=[j for j in pixels if palette[4*j+1]<=24 and palette[4*j+3]>=240]
        background=Counter(dark_frame).most_common(1)[0][0] if dark_frame else closest(palette,0,0)
        for (x0,y0,x1,y1),text,cw,ch,x,y in regions:
            old_energy=sum(palette[4*pixels[yy*w+xx]+1]*palette[4*pixels[yy*w+xx]+3]
                           for yy in range(y0,y1) for xx in range(x0,x1)) if aod else 0
            points=list(mask(text,cw,ch))
            # Keep AOD luminance constrained to the old glyph's integrated
            # brightness (and never use a brighter pixel than before).
            level=min(123,old_energy//max(1,sum(g for _,_,g in points))) if aod else 255
            for yy in range(y0,y1):
                start=yy*w+x0;end=yy*w+x1
                row=pixels[start:end]
                dark=[j for j in row if palette[4*j+1]<=24 and palette[4*j+3]>=240]
                fill=closest(palette,0,0) if aod else (Counter(dark).most_common(1)[0][0] if dark else background)
                pixels[start:end]=bytes((fill,))*(x1-x0)
            for dx,dy,g in points:
                pixels[(y+dy)*w+x+dx]=closest(palette,g*level//255,effective=aod)
            if aod:
                # Quantization can round upwards; dim further if needed.
                energy=sum(palette[4*j+1]*palette[4*j+3] for j in pixels)
                while energy>old_energy and level>0:
                    level-=1
                    for dx,dy,g in points:
                        pixels[(y+dy)*w+x+dx]=closest(palette,g*level//255,effective=True)
                    energy=sum(palette[4*j+1]*palette[4*j+3] for j in pixels)
                assert energy<=old_energy
        encoded.append(encode(palette+pixels))
    body=(b"".join(pack("<I",len(f)) for f in encoded) if mode==4 else b"")+b"".join(encoded)
    return raw[:8]+pack("<I",len(body))+body
