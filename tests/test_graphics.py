"""Small editor and build regressions independent of the current artwork."""
import json
from pathlib import Path
from struct import unpack_from
from tempfile import TemporaryDirectory
import unittest

from PIL import Image

from compiler.graphics import compile_graphics
from compiler.navigation import Navigation
from tests.test_phosphor import frames


class GraphicsTests(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.output = self.root / "build"

    def compile(self, names, size=(2, 1), target="native/sample.rle"):
        manifest = {target: {"size": size, "frames": names}}
        (self.root / "manifest.json").write_text(json.dumps(manifest))
        compile_graphics(self.root, self.output)
        return (self.output / target).read_bytes()

    def test_indexed_alpha_and_manifest_order(self):
        for name, pixels in [("a.png", [1, 0]), ("b.png", [0, 1])]:
            im = Image.new("P", (2, 1))
            im.putpalette([10, 20, 30, 10, 20, 30])
            im.putdata(pixels)
            im.save(self.root / name, transparency=bytes([0, 125]))
        raw = self.compile(["b.png", "a.png"])
        first, second = frames(raw)
        self.assertEqual(first[:8], bytes([10, 20, 30, 0, 10, 20, 30, 125]))
        self.assertEqual(first[1024:], bytes([0, 1]))
        self.assertEqual(second[1024:], bytes([1, 0]))

    def test_single_transparent_index(self):
        im = Image.new("P", (2, 1))
        im.putpalette([10, 20, 30, 40, 50, 60])
        im.save(self.root / "a.png", transparency=1)
        frame, = frames(self.compile(["a.png"]))
        self.assertEqual(frame[:8], bytes([10, 20, 30, 255, 40, 50, 60, 0]))

    def test_rgba_native_and_lvgl(self):
        Image.new("RGBA", (2, 1), (12, 34, 56, 78)).save(self.root / "a.png")
        frame, = frames(self.compile(["a.png"]))
        self.assertEqual(frame[:4], bytes([12, 34, 56, 78]))
        self.assertEqual(frame[1024:], bytes(2))
        panel = self.compile(["a.png"], target="panels/sample.bin")
        self.assertEqual(unpack_from("<I", panel)[0], 5 | 2 << 10 | 1 << 21)
        self.assertEqual(panel[4:], bytes([56, 34, 12, 78]) * 2)

    def test_reject_lossy_conversion(self):
        im = Image.new("RGBA", (257, 1))
        im.putdata([(i % 256, i // 256, 0, 255) for i in range(257)])
        im.save(self.root / "a.png")
        with self.assertRaisesRegex(ValueError, "256 colors"):
            self.compile(["a.png"], (257, 1))

    def test_inventory_and_size(self):
        Image.new("RGBA", (1, 1)).save(self.root / "a.png")
        for names in [[], ["missing.png"], ["a.png", "a.png"], ["a.png"]]:
            with self.subTest(names=names), self.assertRaises(ValueError):
                self.compile(names)

    def test_reject_invalid_target(self):
        Image.new("RGB", (2, 1)).save(self.root / "a.png")
        with self.assertRaisesRegex(ValueError, "Invalid graphics target"):
            self.compile(["a.png"], target="../oops.bin")


class NavigationTests(unittest.TestCase):
    def setUp(self):
        import shutil
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        source = Path(__file__).resolve().parents[1] / "graphics"
        shutil.copytree(source / "navigation", self.root / "navigation")
        shutil.copytree(source / "fonts", self.root / "fonts")
        (self.root / "stat").mkdir()
        (self.root / "installer").mkdir()
        for asset in ("installer/notched-rule.png", "layout.json", "header-rules.png", "stat/notched-rule.png"):
            shutil.copyfile(source / asset, self.root / asset)
        self.panels = json.loads((source / "panels.json").read_text())
        self.layout = self.root / "navigation/layout.json"
        self.config = json.loads(self.layout.read_text())

    def load(self):
        self.layout.write_text(json.dumps(self.config))
        return Navigation(self.root, self.panels)

    def test_move_shared_edge(self):
        before = self.load()
        self.assertEqual(before.edges, [0, 67, 134, 202, 269, 336])
        self.config["tabs"][0]["width"] += 2
        self.config["tabs"][1]["width"] -= 2
        after = self.load()
        self.assertEqual(after.theme("NAV_EDGES NAV_HEIGHT"), "{0,69,134,202,269,336} 107")
        for i in (0, 1):
            self.assertGreater(before.strip(i).getpixel((67, 14)), 100)
            self.assertLess(after.strip(i).getpixel((67, 14)), 100)
            self.assertGreater(after.strip(i).getpixel((69, 14)), 100)

    def test_reject_shortcut_overlap(self):
        self.config["touchHeight"] = 156
        with self.assertRaisesRegex(ValueError, "shortcuts"):
            self.load()

    def test_reject_uncovered_column(self):
        self.config["tabs"][0]["width"] -= 1
        with self.assertRaisesRegex(ValueError, "336"):
            self.load()

    def test_reject_label_over_border(self):
        self.config["tabs"][1]["offset"] = 16
        with self.assertRaisesRegex(ValueError, "fit inside"):
            self.load()

    def test_titles_are_editable_and_clear_of_clock(self):
        layout = self.load().layout
        blank = Image.new("RGBA", (334, 100))
        original = blank.copy()
        layout.draw(original, 2, (1, 17))
        layout.config["header"]["titles"][1] = "QUEST 42"
        changed = blank.copy()
        layout.draw(changed, 2, (1, 17))
        self.assertNotEqual(original.tobytes(), changed.tobytes())
        self.assertEqual(original.crop((0, 78, 334, 99)), changed.crop((0, 78, 334, 99)))
        layout.config["header"]["titles"][1] = "ACTIVITY" * 4
        with self.assertRaisesRegex(ValueError, "outside"):
            layout.draw(blank, 2, (1, 17))

    def test_new_tab_label_and_frame(self):
        original = self.load()
        self.config["tabs"][1]["label"] = "XP"
        updated = self.load()
        for i in range(5):
            self.assertNotEqual(original.strip(i), updated.strip(i))
        self.assertEqual(original.edges, updated.edges)
        self.config["frame"]["baseline"] = 31
        with self.assertRaisesRegex(ValueError, "frame"):
            self.load()

    def test_character_coverage_and_invalid_glyph(self):
        fonts = self.load().layout.fonts
        for font in fonts.values():
            with self.subTest(font=font.name):
                line = font.render("ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789")
                self.assertEqual(line.height, font.height)
                self.assertGreater(line.width, 0)
                with self.assertRaisesRegex(ValueError, "unsupported"):
                    font.render("@")

    def test_stat_text_reaches_both_native_sizes(self):
        layout = self.load().layout
        root = Path(__file__).resolve().parents[1] / "graphics"
        for preview, path in [(False, "stat/background.png"), (True, "installer/preview.png")]:
            with Image.open(root / path) as base:
                old, new = base.copy(), base.copy()
            layout.config["stat"]["labels"][0][0] = "KCAL"
            layout.draw_stat(old, preview)
            layout.config["stat"]["labels"][0][0] = "XP"
            layout.draw_stat(new, preview)
            self.assertNotEqual(old.tobytes(), new.tobytes())

    def test_shared_runtime_constants(self):
        layout = self.load().layout
        layout.config["lines"]["data"]["y"] = 227
        layout.config["attributes"]["pitch"] = 48
        self.assertEqual(layout.lua("DATA_DIVIDER RULE_DATA SPEC_PITCH"),
                         "227 20,theme.previewEnd,296,1,1 48")
        layout.config["lines"]["terminal"]["width"] = 336
        with self.assertRaisesRegex(ValueError, "separator"):
            layout.lua("RULE_TERMINAL")

    def test_tampered_font_map(self):
        path = self.root / "fonts/titles.json"
        data = json.loads(path.read_text())
        data["runs"]["SYSTEM"][0] = -1
        path.write_text(json.dumps(data))
        with self.assertRaisesRegex(ValueError, "glyph sequence"):
            self.load()
