"""One navigation layout for the five page images, installer and Lua touch map."""
from itertools import accumulate
import json

from PIL import Image, ImageDraw, ImageFilter

WIDTH = 336
HEIGHT = 31


class Navigation:
    def __init__(self, root, panels):
        config = json.loads((root / "navigation/layout.json").read_text())
        self.top = config["top"]
        self.touch_height = config["touchHeight"]
        tabs = config["tabs"]
        widths = [tab["width"] for tab in tabs]
        if len(widths) != 5 or any(type(w) is not int or w <= 0 for w in widths) or sum(widths) != WIDTH:
            raise ValueError("Five positive integer tab widths must span 336 pixels")
        if type(self.top) is not int or type(self.touch_height) is not int:
            raise ValueError("Navigation positions must be integer pixels")
        if not (0 <= self.top and self.top + HEIGHT <= self.touch_height <= 155):
            raise ValueError("Navigation must fit above the native shortcuts")
        self.edges = list(accumulate(widths, initial=0))
        self.pages = {tab["image"]: i for i, tab in enumerate(tabs)}
        self.preview = config["preview"]
        if len(self.pages) != 5 or self.preview in self.pages:
            raise ValueError("Each tab and the installer need a distinct image")
        self.origins = [(0, 0)] + [tuple(panels[str(i)][0][1:3]) for i in range(2, 6)]
        self.labels = {}
        sources = {p.relative_to(root).as_posix() for p in (root / "navigation").glob("*.png")}
        for i, tab in enumerate(tabs):
            name = f"navigation/{tab['label']}.png"
            if name not in sources or name in self.labels:
                raise ValueError(f"Unknown or repeated tab label: {name}")
            with Image.open(root / name) as image:
                if image.n_frames != 1:
                    raise ValueError(f"{name}: expected a single frame")
                mask = image.convert("RGB").getchannel("G")
            left, right = self.edges[i:i+2]
            x = (left + right) // 2 + tab["offset"] - mask.width // 2
            if mask.height != 17 or x <= max(10, left) or x + mask.width >= min(325, right):
                raise ValueError(f"{name} must be 17 px high and fit inside its tab")
            self.labels[name] = (mask, x)

    def theme(self, source):
        edges = ",".join(map(str, self.edges))
        return source.replace("NAV_EDGES", "{" + edges + "}").replace("NAV_HEIGHT", str(self.touch_height))

    def strip(self, index):
        tile = Image.new("L", (WIDTH, HEIGHT), 11)
        draw = ImageDraw.Draw(tile)
        left = max(10, self.edges[index])
        right = min(325, self.edges[index + 1])
        if index:
            draw.line((11, 28, left, 28), 202, 2)
        if index < 4:
            draw.line((right, 28, 324, 28), 202, 2)
        for x, dx in ((left, 5), (right, -5)):
            draw.line((x, 5, x, 29), 225, 2)
            draw.line((x, 5, x + dx, 5), 225, 2)
        tile = tile.filter(ImageFilter.GaussianBlur(0.55))
        for mask, x in self.labels.values():
            tile.paste(mask, (x, 8))
        return tile

    def apply(self, name, image):
        if name == self.preview:
            scale = image.width / WIDTH
            tile = self.strip(0).resize((image.width, round(HEIGHT * scale)))
            pos = (0, round(self.top * scale))
        elif name in self.pages:
            index = self.pages[name]
            x, y = self.origins[index]
            tile = self.strip(index)
            pos = (-x, self.top - y)
        else:
            return
        if pos[1] < 0 or pos[1] + tile.height > image.height:
            raise ValueError(f"Navigation outside {name}")
        if image.mode == "P":
            # Keep original palette indices, including the first match on ties.
            green = image.getpalette()[1::3]
            lut = [min(range(len(green)), key=lambda i: abs(green[i] - v)) for v in range(256)]
            tile = tile.point(lut)
        image.paste(tile, pos)
