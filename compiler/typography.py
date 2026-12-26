"""Variable-width bitmap faces with contextual variants for original CRT text."""
import json
from PIL import Image, ImageFilter


class BitmapFont:
    def __init__(self, directory, name):
        self.name = name
        spec = json.loads((directory / (name + ".json")).read_text())
        self.height = spec["height"]
        self.runs = spec["runs"]
        self.characters = spec["characters"]
        self.fallback = json.loads((directory / "fallback.json").read_text())
        cell = spec["cell"]
        self.glyphs = []
        with Image.open(directory / (name + ".png")) as atlas:
            for i, width in enumerate(spec["widths"]):
                x, y = (i % 12) * cell, (i // 12) * (self.height + 2)
                if not 0 < width <= cell or x + width > atlas.width or y + self.height > atlas.height:
                    raise ValueError(f"{name}: invalid glyph {i}")
                self.glyphs.append(atlas.crop((x, y, x + width, y + self.height)))
        if len(self.characters) != len(self.glyphs):
            raise ValueError(f"{name}: inconsistent character map")
        for text, run in self.runs.items():
            if any(not 0 <= i < len(self.glyphs) for i in run) or ''.join(self.characters[i] for i in run) != text:
                raise ValueError(f"{name}: invalid glyph sequence for {text}")

    def extra(self, char):
        rows = self.fallback.get(char.upper())
        if rows is None:
            raise ValueError(f"{self.name}: unsupported character {char!r}")
        top, size = {"tabs": (3, 11), "titles": (11, 16), "attributes": (6, 14),
                     "metrics": (2, 11), "stat": (3, 12), "installer": (2, 8)}[self.name]
        matrix = Image.new("L", (6, 7), 11)
        for y, row in enumerate(bytes.fromhex(rows)):
            for x in range(5):
                if row & (16 >> x):
                    matrix.putpixel((x, y), 235)
        block = Image.new("L", (round(size * (.44 if char == " " else .86)), self.height), 11)
        block.paste(matrix.resize((block.width, size), Image.Resampling.BILINEAR), (0, top))
        if char != " ":
            block = block.filter(ImageFilter.GaussianBlur(0.45))
            for y in range(top, top + size, 3):
                row = block.crop((0, y, block.width, y + 1)).point(lambda v: v * .83)
                block.paste(row, (0, y))
        return self.convert(block)

    def convert(self, mask):
        template = self.glyphs[0]
        if template.mode != "P":
            return mask.convert(template.mode)
        green = template.getpalette()[1::3]
        lut = [min(range(len(green)), key=lambda i: abs(green[i] - v)) for v in range(256)]
        result = mask.point(lut)
        result.putpalette(template.getpalette())
        return result

    def isolated(self, char):
        # The outer glyphs of legacy labels include extra background padding.
        # Trim it only for new combinations, keeping original runs lossless.
        if char == " " or char not in self.characters:
            return self.extra(char)
        choices = [glyph for c, glyph in zip(self.characters, self.glyphs) if c == char]
        piece = min(choices, key=lambda g: g.width)
        ink = piece.convert("RGBA").getchannel("G").point(lambda v: 255 if v >= 80 else 0)
        box = ink.getbbox()
        if not box:
            return piece
        return piece.crop((max(0, box[0] - 1), 0, min(piece.width, box[2] + 1), self.height))

    def render(self, text):
        if not text:
            raise ValueError("Empty bitmap label")
        if text in self.runs:
            pieces = [self.glyphs[i] for i in self.runs[text]]
        else:
            pieces = [self.isolated(c) for c in text]
        result = Image.new(pieces[0].mode, (sum(p.width for p in pieces), self.height))
        if result.mode == "P":
            result.putpalette(pieces[0].getpalette())
        x = 0
        for piece in pieces:
            result.paste(piece, (x, 0))
            x += piece.width
        return result
