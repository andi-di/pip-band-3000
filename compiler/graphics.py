"""Compile editable PNG sources into the native and LVGL intermediate formats."""
import json
from pathlib import Path
from struct import pack

from PIL import Image

from compiler.phosphor import encode


def indexed(image):
    """Preserve native indices, duplicate palette entries and per-index alpha."""
    if image.mode == "P":
        rgb = bytes(image.getpalette())
        alpha = image.info.get("transparency", b"")
        if isinstance(alpha, int):
            alpha = bytes([255]) * alpha + b"\0"
        palette = bytearray(1024)
        for channel in range(3):
            palette[channel::4] = rgb[channel::3].ljust(256, b"\0")
        palette[3::4] = alpha.ljust(256, b"\xff")
        return palette + image.tobytes()

    # Some editors expand indexed images to RGBA. Avoid lossy quantization.
    pixels = image.convert("RGBA").tobytes()
    indices = bytearray()
    colors = {}
    for offset in range(0, len(pixels), 4):
        color = pixels[offset:offset+4]
        index = colors.setdefault(color, len(colors))
        if index >= 256:
            raise ValueError(f"{image.filename}: reduce to 256 colors including alpha")
        indices.append(index)
    return b"".join(colors).ljust(1024, b"\0") + indices


def compile_asset(root, target, spec, navigation=None):
    width, height = spec["size"]
    frames = spec["frames"]
    native = target.suffix == ".rle"
    if not (0 < width <= 336 and 0 < height <= 480):
        raise ValueError(f"{target}: invalid dimensions")
    if not 1 <= len(frames) <= (255 if native else 1):
        raise ValueError(f"{target}: invalid frame count")

    packets = []
    for name in frames:
        with Image.open(root / name, formats=["PNG"]) as image:
            if image.size != (width, height) or image.n_frames != 1:
                raise ValueError(f"{name}: expected one {width} x {height} PNG")
            if navigation:
                navigation.apply(name, image)
            if not native:
                header = pack("<I", 5 | width << 10 | height << 21)
                return header + image.convert("RGBA").tobytes("raw", "BGRA")
            packets.append(encode(indexed(image)))

    multiple = len(packets) > 1
    lengths = b"".join(pack("<I", len(p)) for p in packets) if multiple else b""
    body = lengths + b"".join(packets)
    count, mode = (len(packets), 4) if multiple else (4, 0)
    return pack("<BBBBHHI", 16, count, mode, 0, width, height, len(body)) + body


def compile_graphics(root, output, navigation=None):
    specs = json.loads((root / "manifest.json").read_text())
    names = [name for spec in specs.values() for name in spec["frames"]]
    if navigation:
        if not (set(navigation.pages) | {navigation.preview}) <= set(names):
            raise ValueError("Missing navigation background")
        names.extend(navigation.layout.sources)
    available = {p.relative_to(root).as_posix() for p in root.rglob("*.png")}
    if len(set(names)) != len(names):
        raise ValueError("Duplicate PNG reference in graphics manifest")
    if available != set(names):
        raise ValueError(f"Missing or unreferenced PNGs: {sorted(available ^ set(names))}")

    generated = set()
    for name, spec in specs.items():
        target = Path(name)
        if (len(target.parts) != 2 or target.parent.name not in ("native", "panels", "weather")
                or target.suffix != (".rle" if target.parent.name == "native" else ".bin")):
            raise ValueError(f"Invalid graphics target: {name}")
        path = output / target
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(compile_asset(root, target, spec, navigation))
        generated.add(path)
    return generated
