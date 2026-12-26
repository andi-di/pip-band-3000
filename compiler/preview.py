"""Render documentation from a verified build. No preview inputs enter the BIN."""
from bisect import bisect_right
from datetime import date
from io import BytesIO
import json
import re
from pathlib import Path
from struct import unpack_from

from PIL import Image, ImageDraw

from compiler import lua54, phosphor
from tests.test_phosphor import frames

BUILD = Path("build")
PAGES = ("STAT", "SPEC", "DATA", "ENV", "SYS", "AOD")


def native(screen, sample):
    layout = json.loads(Path("native", screen, "layout.json").read_text())
    objects = {item["id"]: item for item in layout}
    calendar = date(sample["year"], sample["month"], sample["day"])
    values = {
        "0811": sample["timeHour"], "1011": sample["timeMinute"],
        "0841": sample["systemStatusBattery"], "0823": sample["healthCalorie"],
        "0822": sample["bpm"], "0828": sample["healthSleepDuration"],
        "0826": sample["healthPressureIndex"], "1023": sample["healthCalorieProgress"],
        "0821": sample["healthStepCount"], "2012": (calendar.weekday()+1) % 7,
        "1812": calendar.day, "1012": calendar.month, "0812": calendar.year,
    }
    canvas = Image.new("RGB", (336, 480))
    for item in layout:
        if "x" not in item:
            continue
        widget = objects[item["ref"]]
        source = widget if "asset" in widget else objects[widget["ref"]]
        raw = phosphor.native_image((BUILD / source["asset"]).read_bytes())
        w, h = unpack_from("<HH", raw, 4)
        images = list(frames(raw))
        x, y = item["x"], item["y"]
        indices = [0]
        if "source" in widget:
            value = values[widget["source"]]
            flags = bytes.fromhex(widget["flags"])
            if not flags[0]:
                indices = [max(0, bisect_right(widget["thresholds"], value)-1)]
            else:
                digits = str(value)
                if flags[1] in (0x15, 0x16):
                    digits = digits.zfill(flags[0])
                indices = [int(c) for c in digits]
                if flags[1] in (0x12, 0x16):
                    x -= len(indices)*w//2
        for index in indices:
            frame = images[index]
            pixels = Image.frombytes("P", (w, h), bytes(frame[1024:]))
            pixels.putpalette(bytes(frame[:1024]), "RGBA")
            layer = pixels.convert("RGBA")
            canvas.paste(layer, (x, y), layer)
            x += w
    return canvas


def lettering(text, size, width, alphabet):
    # A portable bitmap substitute for the device's MiSans. No system font lookup.
    mask = Image.new("L", (len(text)*6-1, 7))
    for n, char in enumerate(text):
        if char not in alphabet:
            raise ValueError(f"Missing preview glyph {char!r} in {text!r}")
        for row, bits in enumerate(bytes.fromhex(alphabet[char])):
            for col in range(5):
                if bits & (16 >> col):
                    mask.putpixel((n*6+col, row), 255)
    return mask.resize((min(width, round(mask.width*size*.1)), round(size*.76)),
                       Image.Resampling.BILINEAR)


def detail(page, sample):
    if any(not re.fullmatch(r"[a-zA-Z0-9]+", key) for key in sample):
        raise ValueError("Invalid sample key")
    fixture = ",".join(f'["{k}"]={float(v)}' for k,v in sample.items())
    lua54.run(f'page={page}; sample={{{fixture}}}; dofile("tests/preview.lua")')
    alphabet = json.loads(Path("graphics/fonts/fallback.json").read_text())
    alphabet.update(json.loads(Path("tests/preview-glyphs.json").read_text()))
    canvas = Image.new("RGB", (336, 480))
    draw = ImageDraw.Draw(canvas, "RGBA")
    for line in (BUILD / "preview.tsv").read_text().splitlines():
        kind, x, y, *args = line.split("\t")
        x, y = int(x), int(y)
        if kind == "image":
            raw = (BUILD / args[0]).read_bytes()
            header, = unpack_from("<I", raw)
            size = ((header >> 10) & 2047, header >> 21)
            layer = Image.frombytes("RGBA", size, raw[4:], "raw", "BGRA")
            canvas.paste(layer, (x,y), layer)
        elif kind == "box":
            w,h,color,alpha = map(int,args)
            draw.rectangle((x,y,x+w-1,y+h-1), tuple(color.to_bytes(3,"big"))+(alpha,))
        elif kind == "text":
            width,size,align,color = map(int,args[:4])
            mask = lettering(args[4],size,width,alphabet)
            x += {0:0, 1:(width-mask.width)//2, 2:width-mask.width, 3:width-mask.width}[align]
            y += size//5
            canvas.paste(tuple(color.to_bytes(3,"big")), (x,y,x+mask.width,y+mask.height), mask)
        else:
            raise ValueError(f"Unknown preview command: {kind}")
    if canvas.getextrema()[1][1] < 100:
        raise ValueError(f"Empty preview for tab {page}")
    return canvas


def save_changed(image, path):
    output = BytesIO()
    image.save(output, "PNG", compress_level=9)
    data = output.getvalue()
    if path.exists():
        if path.read_bytes() == data:
            return False
        # A different zlib version may encode the same pixels differently.
        with Image.open(path) as old:
            if old.size == image.size and old.convert("RGBA").tobytes() == image.convert("RGBA").tobytes():
                return False
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return True


def generate():
    sample = json.loads(Path("tests/preview.json").read_text())
    overview = Image.new("RGB", (3*336+4*16, 2*480+3*16), "#161c19")
    for i, name in enumerate(PAGES):
        screen = native(name.lower(), sample) if name in ("STAT","AOD") else detail(i+1, sample)
        path = Path("docs/previews", name + ".png")
        print("Updated" if save_changed(screen, path) else "Unchanged", path)
        overview.paste(screen, (16+i%3*352, 16+i//3*496))
    save_changed(overview, BUILD / "overview.png")


def compare(before, after, path):
    """Show old, new and absolute pixel differences for a single screen."""
    from PIL import ImageChops
    difference = ImageChops.difference(before, after)
    if not difference.getbbox():
        return False
    sheet = Image.new("RGB", (before.width*3+16, before.height), "#202820")
    for i, layer in enumerate((before, after, difference)):
        sheet.paste(layer, (i*(before.width+8), 0))
    return save_changed(sheet, path)


def compare_parent():
    """Compare the freshly rendered gallery with the first parent of a CI checkout."""
    import subprocess
    for name in PAGES:
        relative = f"docs/previews/{name}.png"
        previous = subprocess.run(["git", "show", "HEAD^:" + relative], capture_output=True)
        if previous.returncode:
            continue  # First publication of this screen.
        with Image.open(BytesIO(previous.stdout)) as old, Image.open(relative) as new:
            compare(old.convert("RGB"), new.convert("RGB"), BUILD / "changes" / (name + ".png"))


if __name__ == "__main__":
    compare_parent()
