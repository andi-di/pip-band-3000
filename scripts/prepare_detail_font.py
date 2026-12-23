"""One-time raster preparation; normal builds need only the Python stdlib.

Usage: python scripts/prepare_detail_font.py /path/to/DejaVuSans-Bold.ttf
Requires Pillow. Commit the resulting compact, uncoloured glyph masks.
"""
import json
import sys
import hashlib
import base64
import zlib
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

font_path = Path(sys.argv[1])
groups = {
    15: '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz []/.-:%_°!?,"\'&+',
    20: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 []/.-:%_°',
    26: '0123456789. MHz-%',
    38: '0123456789-°C',
}
result = {"source_sha256": hashlib.sha256(font_path.read_bytes()).hexdigest(), "faces": {}}
for size, chars in groups.items():
    # Match the original baked captions: proportional bold, no pixel distortion.
    font = ImageFont.truetype(str(font_path), size)
    cap = -font.getbbox('H', anchor='ls')[1]
    ascent, descent = font.getmetrics()
    top = max(-font.getbbox(c, anchor='ls')[1] for c in chars)
    h = top + descent
    glyphs = {}
    for c in sorted(set(chars)):
        left, _, right, _ = font.getbbox(c, anchor='ls')
        w = max(1, round(font.getlength(c)), right) - min(0, left)
        image = Image.new('L', (w, h))
        ImageDraw.Draw(image).text((-min(0, left), top), c, font=font, anchor='ls', fill=255)
        glyphs[str(ord(c))] = [w, base64.b64encode(zlib.compress(image.tobytes(),9)).decode("ascii")]
    result["faces"][str(size)] = {"height": h, "cap_offset": top-cap, "glyphs": glyphs}
Path('compiler/detail_font_masks.json').write_text(json.dumps(result, separators=(',', ':'), sort_keys=True)+'\n')
