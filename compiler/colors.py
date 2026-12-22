"""Generate palette variants from source assets without changing geometry or alpha."""
from struct import pack, unpack_from

# Reference is the brightest solid text color in the existing native STAT.
REFERENCE = (117, 255, 148)
PALETTES = {
    'Green': REFERENCE,
    'Amber': (255, 194, 82),
    'Ice': (111, 219, 255),
    'White': (239, 248, 255),
}

def shade(rgb, target):
    return tuple(min(255, round(v * t / r)) for v, t, r in zip(rgb, target, REFERENCE))

def color_lvgl(raw, target):
    # LVGL uses BGRA, Xiaomi's native indexed palettes use RGBA.
    data = bytearray(raw)
    for i in range(4, len(data), 4):
        b, g, r = data[i:i+3]
        r, g, b = shade((r, g, b), target)
        data[i:i+3] = bytes((b, g, r))
    return bytes(data)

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

def color_native(raw, target):
    if target == REFERENCE:
        return raw
    n, mode = raw[1:3]
    pos = 12
    lengths = unpack_from('<'+'I'*n, raw, pos) if mode == 4 else (len(raw)-12,)
    if mode == 4:
        pos += 4*n
    frames = []
    for length in lengths:
        image = decode(raw[pos:pos+length])
        pos += length
        for i in range(0, 1024, 4):
            image[i:i+3] = bytes(shade(image[i:i+3], target))
        frames.append(encode(image))
    body = (b''.join(pack('<I', len(f)) for f in frames) if mode == 4 else b'') + b''.join(frames)
    return raw[:8] + pack('<I', len(body)) + body

def indexed_panel(raw, target):
    """LVGL v8 indexed 8-bit. Group opaque CRT pixels by green intensity."""
    header = unpack_from('<I', raw)[0]
    count = ((header >> 10) & 2047) * (header >> 21)
    if header & 1023 != 5 or len(raw) != 4+4*count or raw[7::4] != b'\xff'*count:
        raise ValueError('Expected opaque BGRA panel')
    indices = raw[5::4]
    sums = [[0,0,0] for _ in range(256)]
    for b,g,r in zip(raw[4::4],indices,raw[6::4]):
        row = sums[g]
        row[0] += r
        row[1] += b
        row[2] += 1
    palette = bytearray()
    for g,(red,blue,n) in enumerate(sums):
        rgb = (round(red/n),g,round(blue/n)) if n else (0,0,0)
        r,g,b = shade(rgb,target)
        palette.extend((b,g,r,255))
    return pack('<I',(header & ~1023) | 10) + palette + indices
