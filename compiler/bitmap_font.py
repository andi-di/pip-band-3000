"""Original 5x7 pixel glyphs with baked phosphor wear for the CRT probe.

All shapes are project-authored; no external font or runtime filter is needed.
Each cell has a one-unit right margin and a one-unit bottom margin.
"""
from struct import pack

# Five-bit rows, top to bottom. The probe includes uppercase, digits, a few
# lower-case examples and the symbols needed by its sample.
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
}


def bitmap(text, scale):
    """LVGL v8 true-color-alpha bitmap (same format as panel assets)."""
    if not text or scale not in (2, 3, 4):
        raise ValueError("Invalid bitmap text or size")
    w, h = len(text)*6*scale, 8*scale
    if w > 336:
        raise ValueError("Bitmap text exceeds screen width")
    pixels = bytearray(w*h*4)
    for i, char in enumerate(text):
        for gy, row in enumerate(GLYPHS[char]):
            for gx in range(5):
                if not row & (16 >> gx):
                    continue
                for dy in range(scale):
                    for dx in range(scale):
                        # Scanline and sparse dim phosphor spots are part of
                        # the bitmap, never computed on the device.
                        intensity = 212 if dy == scale-1 else 255
                        if (ord(char)*13 + (gx*scale+dx)*17 + (gy*scale+dy)*19) % 37 == 0:
                            intensity = min(intensity, 174)
                        x = (i*6+gx)*scale+dx
                        y = gy*scale+dy
                        p = 4*(y*w+x)
                        pixels[p:p+4] = bytes((intensity, intensity, intensity, 255))
    return pack("<I", 5 | w << 10 | h << 21) + pixels


def glyph_name(char, scale):
    return f"crt_g{scale*8}_{ord(char):02x}.bin"


def probe_assets():
    """Only images referenced by the temporary comparison page."""
    assets = {
        "crt_title.bin": bitmap("PIP-BAND 3000", 3),
        "crt_sample.bin": bitmap("AaZz 0123456789 []:°", 2),
    }
    for char in "0123456789":
        assets[glyph_name(char, 4)] = bitmap(char, 4)
    for char in "DE NOV":
        assets[glyph_name(char, 2)] = bitmap(char, 2)
    return assets
