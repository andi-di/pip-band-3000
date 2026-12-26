"""Shared screen coordinates and bitmap text, applied before native packing."""
import json
import re
from PIL import Image
from compiler.typography import BitmapFont


def paste(canvas, tile, x, y, right=None):
    if x < 0 or y < 0 or x + tile.width > min(right or canvas.width, canvas.width) or y + tile.height > canvas.height:
        raise ValueError(f"Layout element outside its area at {x},{y}")
    if canvas.mode == "P" and tile.getpalette() != canvas.getpalette():
        raise ValueError("Keep the original indexed palette for STAT and installer overlays")
    canvas.paste(tile, (x, y))


class Layout:
    def __init__(self, root):
        self.config = json.loads((root / "layout.json").read_text())
        self.fonts = {name: BitmapFont(root / "fonts", name)
                      for name in ("tabs", "titles", "attributes", "metrics", "stat", "installer")}
        self.sources = [f"fonts/{name}.png" for name in self.fonts]
        self.sources.extend(["header-rules.png", "stat/notched-rule.png", "installer/notched-rule.png"])
        with Image.open(root / "header-rules.png") as rules:
            self.rules = rules.copy()
        self.notches = {}
        for face in ("stat", "installer"):
            with Image.open(root / face / "notched-rule.png") as rule:
                self.notches[face] = rule.copy()
        if self.rules.height % 4:
            raise ValueError("Header rules need four equal-height strips")
        if len(self.config["header"]["titles"]) != 4 or len(self.config["attributes"]["rows"]) != 7:
            raise ValueError("Expected four titles and seven attribute rows")

    def draw_stat(self, image, preview=False):
        face = "installer" if preview else "stat"
        scale = image.width / 336
        stat = self.config["stat"]
        for text, x, y in stat["labels"]:
            paste(image, self.fonts[face].render(text), round(x * scale), int(y * scale))
        rule = stat["rule"]
        size = round(rule["width"] * scale), round(rule["height"] * scale)
        # Match the installer's original vertical sampling of the recessed line.
        top = round(rule["y"] * scale) - int(preview)
        paste(image, self.notches[face].resize(size), round(rule["x"] * scale), top)

    def draw(self, image, page, origin):
        if page == 0:
            self.draw_stat(image)
            return
        ox, oy = origin
        head = self.config["header"]
        title = self.fonts["titles"].render(head["titles"][page - 1])
        paste(image, title, head["x"] - ox, head["y"] - oy, head["right"] - ox)
        rule = head["rule"]
        h = self.rules.height // 4
        tile = self.rules.crop((0, (page - 1) * h, self.rules.width, page * h))
        paste(image, tile.resize((rule["width"], rule["height"])), rule["x"] - ox, rule["y"] - oy)
        if page == 1:
            group = self.config["attributes"]
            for i, (name, caption) in enumerate(group["rows"]):
                y = group["y"] + i * group["pitch"] - oy
                x, right = group["x"] - ox, group["right"] - ox
                paste(image, self.fonts["attributes"].render(name), x, y, right)
                paste(image, self.fonts["metrics"].render(caption), x, y + group["captionOffset"], right)

    def lua(self, source):
        lines = self.config["lines"]
        if set(lines) != {"data", "environment", "system", "terminal"}:
            raise ValueError("Missing or unknown runtime separator")
        for name, line in lines.items():
            if (any(type(n) is not int or n < 0 for n in line.values())
                    or min(line["width"], line["height"]) < 1
                    or line["x"] + line["width"] > 336
                    or line.get("y", 0) + line["height"] > 480):
                raise ValueError(f"Invalid separator: {name}")
            y = line.get("y")
            if name == "data":
                y = "theme.previewEnd"
            elif name == "system":
                y = f"y-{line['offset']}"
            args = f'{line["x"]},{y},{line["width"]},{line["height"]},1'
            source = source.replace("RULE_" + name.upper(), args)
        font = self.config["liveFont"]
        if not re.fullmatch(r"[A-Za-z0-9_-]+", font):
            raise ValueError("Invalid live font name")
        group = self.config["attributes"]
        source = source.replace("LIVE_FONT", json.dumps(font))
        source = source.replace("SPEC_VALUE_Y", str(group["y"] + group["valueOffset"]))
        source = source.replace("SPEC_PITCH", str(group["pitch"]))
        return source.replace("DATA_DIVIDER", str(lines["data"]["y"]))
