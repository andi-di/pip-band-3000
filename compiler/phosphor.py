"""One phosphor ramp for native palettes, LVGL bitmaps and Lua widgets."""
from struct import pack, unpack_from

# Equal red and blue make the ramp independent of RGB/BGR channel order.
def rgb(g):
    side=round(g*(0.41+0.049*g/255))
    return bytes((side,g,side))

RAMP=tuple(rgb(g) for g in range(256))

def lua_colors():
    return "local phosphor={"+",".join(
        name+"=0x"+RAMP[level].hex()
        for name,level in (("primary",255),("text",230),("secondary",166),("background",12))
    )+"}\n"

def pixels(raw):
    result=bytearray(raw)
    sides=raw[1::4].translate(bytes(c[0] for c in RAMP))
    result[0::4]=sides
    result[2::4]=sides
    return bytes(result)

def scanlines():
    """One half-width LVGL tile, repeated without seams every 60 pixels."""
    header = pack('<I', 5 | (168 << 10) | (60 << 21))
    dark = RAMP[12] + bytes([56])
    return header + (dark * 168 + bytes(168 * 4 * 2)) * 20

# Keep the dark CRT texture intact. Ramp up to 30% gain only on lettering.
LABEL_GAIN = bytes(min(255, round(g * (1 + 0.30 * max(0, min(1, (g-24)/40)))))
                   for g in range(256))
LABEL_PANELS = {'p4_2.bin', 'p4_3.bin', 'p4_4.bin', 'p5_1.bin',
                'p5_2.bin', 'p5_3.bin', 'p5_4.bin', 'p5_5.bin'}

def panel(raw, name):
    body = bytearray(raw[4:])
    if name in LABEL_PANELS:
        # FUSION CORE shares its bitmap with the battery meter.
        width = (unpack_from('<I', raw)[0] >> 10) & 2047
        end = 38 * width * 4 if name == 'p5_1.bin' else len(body)
        body[1:end:4] = body[1:end:4].translate(LABEL_GAIN)
    return raw[:4]+pixels(body)

def decode(raw):
    pos = 8
    out = bytearray()
    while pos < len(raw):
        tag = raw[pos]
        pos += 1
        n = tag & 127
        if tag & 128:
            out.extend(raw[pos:pos+n])
            pos += n
        else:
            out.extend(raw[pos:pos+1] * n)
            pos += 1
    return out

def encode(raw):
    # RLE literal and repeat packets are limited to 127 bytes.
    out = bytearray(b'\xe0\x21\xa5\x5a' + pack('<I', len(raw)*16+1))
    i = 0
    while i < len(raw):
        j = i+1
        while j < len(raw) and j-i < 127 and raw[j] == raw[i]:
            j += 1
        if j-i >= 3:
            out.extend((j-i, raw[i]))
            i = j
        else:
            start = i
            i += 1
            while i < len(raw) and i-start < 127:
                if i+2 < len(raw) and raw[i] == raw[i+1] == raw[i+2]:
                    break
                i += 1
            out.append(128+(i-start))
            out.extend(raw[start:i])
    return bytes(out)

def native_image(raw):
    n, mode = raw[1:3]
    pos = 12
    lengths = unpack_from('<'+'I'*n, raw, pos) if mode == 4 else (len(raw)-12,)
    if mode == 4:
        pos += 4*n
    frames = []
    for length in lengths:
        image = decode(raw[pos:pos+length])
        pos += length
        image[:1024]=pixels(image[:1024])
        frames.append(encode(image))
    body = (b''.join(pack('<I', len(f)) for f in frames) if mode == 4 else b'') + b''.join(frames)
    return raw[:8] + pack('<I', len(body)) + body

