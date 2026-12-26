"""One navigation layout for the five page images, installer and Lua touch map."""
from itertools import accumulate
import json

from PIL import Image, ImageDraw, ImageFilter

from compiler.layout import Layout

WIDTH = 336
HEIGHT = 31


class Navigation:
    def __init__(self, root, panels):
        config = json.loads((root / "navigation/layout.json").read_text())
        self.layout = Layout(root)
        self.frame = config["frame"]
        self.top = config["top"]
        self.touch_height = config["touchHeight"]
        tabs = config["tabs"]
        widths = [tab["width"] for tab in tabs]
        if len(widths) != 5 or any(type(w) is not int or w <= 0 for w in widths) or sum(widths) != WIDTH:
            raise ValueError("Five positive integer tab widths must span 336 pixels")
        f = self.frame
        if not (0 < f["inset"] < WIDTH // 2 and 0 < f["top"] < f["baseline"]
                and 0 < f["stroke"] <= HEIGHT - f["baseline"]
                and 0 < f["corner"] < min(widths) // 2
                and 0 <= f["blur"] <= 2):
            raise ValueError("Invalid tab frame geometry")
        if type(self.top) is not int or type(self.touch_height) is not int:
            raise ValueError("Navigation positions must be integer pixels")
        if not (0 <= self.top and self.top + HEIGHT <= self.touch_height <= 155):
            raise ValueError("Navigation must fit above the native shortcuts")
        divider = self.layout.config["lines"]["data"]["y"]
        if not self.touch_height < divider < 480:
            raise ValueError("DATA divider must leave room for preview holds")
        self.edges = list(accumulate(widths, initial=0))
        self.pages = {tab["image"]: i for i, tab in enumerate(tabs)}
        self.preview = config["preview"]
        if len(self.pages) != 5 or self.preview in self.pages:
            raise ValueError("Each tab and the installer need a distinct image")
        self.origins = [(0, 0)] + [tuple(panels[str(i)][0][1:3]) for i in range(2, 6)]
        self.labels = []
        inset = self.frame["inset"]
        for i, tab in enumerate(tabs):
            name = tab["label"]
            mask = self.layout.fonts["tabs"].render(name)
            left, right = self.edges[i:i+2]
            x = (left + right) // 2 + tab["offset"] - mask.width // 2
            if mask.height != 17 or x <= max(inset, left) or x + mask.width >= min(WIDTH - inset - 1, right):
                raise ValueError(f"{name} must be 17 px high and fit inside its tab")
            self.labels.append((mask, x))

    def theme(self, source):
        edges = ",".join(map(str, self.edges))
        return source.replace("NAV_EDGES", "{" + edges + "}").replace("NAV_HEIGHT", str(self.touch_height))

    def strip(self, index):
        tile = Image.new("L", (WIDTH, HEIGHT), 11)
        draw = ImageDraw.Draw(tile)
        style = self.frame
        inset, top, base = style["inset"], style["top"], style["baseline"]
        stroke, corner = style["stroke"], style["corner"]
        end = WIDTH - inset - 1
        left = max(inset, self.edges[index])
        right = min(end, self.edges[index + 1])
        if index:
            draw.line((inset + 1, base, left, base), 202, stroke)
        if index < 4:
            draw.line((right, base, end - 1, base), 202, stroke)
        for x, dx in ((left, corner), (right, -corner)):
            draw.line((x, top, x, base + stroke - 1), 225, stroke)
            draw.line((x, top, x + dx, top), 225, stroke)
        tile = tile.filter(ImageFilter.GaussianBlur(style["blur"]))
        for mask, x in self.labels:
            tile.paste(mask, (x, 8))
        return tile

    def apply(self, name, image):
        if name == self.preview:
            self.layout.draw_stat(image, preview=True)
            scale = image.width / WIDTH
            tile = self.strip(0).resize((image.width, round(HEIGHT * scale)))
            pos = (0, round(self.top * scale))
        elif name in self.pages:
            index = self.pages[name]
            x, y = self.origins[index]
            self.layout.draw(image, index, (x, y))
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
