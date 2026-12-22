"""Reassemble the original full-screen LVGL resources from lossless crops."""
from pathlib import Path
from struct import pack

def panel(pieces):
    width, height = 336, 480
    light = bytes.fromhex('070c03ff') * width
    dark = bytes.fromhex('050a02ff') * width
    data = bytearray(pack('<I', 5 | width << 10 | height << 21))
    data.extend((light + light + dark) * (height // 3))
    for name, x, y, w, h in pieces:
        src = Path('assets/panels', name).read_bytes()
        if not (0 <= x <= width-w and 0 <= y <= height-h and
                len(src) == 4+4*w*h and src[:4] == pack('<I',5 | w << 10 | h << 21)):
            raise ValueError(name)
        for row in range(h):
            start = 4+4*((y+row)*width+x)
            data[start:start+4*w] = src[4+4*w*row:4+4*w*(row+1)]
    return bytes(data)
