"""Regression tests for the documentation gallery. Run before the build."""
from pathlib import Path
from tempfile import TemporaryDirectory
import os
import unittest

from PIL import Image
from compiler.preview import PAGES, compare, save_changed


class PreviewTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.path = self.directory / "screen.png"
        self.image = Image.new("RGB", (336, 480), "#132113")

    def test_unchanged_files_are_not_touched(self):
        for compression in (0, 9):
            self.image.save(self.path, compress_level=compression)
            os.utime(self.path, (1000000000, 1000000000))
            before = self.path.read_bytes()
            self.assertFalse(save_changed(self.image, self.path))
            self.assertEqual(self.path.stat().st_mtime, 1000000000)
            self.assertEqual(self.path.read_bytes(), before)

    def test_one_changed_screen(self):
        gallery = {name: self.image.copy() for name in PAGES}
        for name, image in gallery.items():
            save_changed(image, self.directory / (name + ".png"))
        gallery["ENV"].putpixel((3, 5), (10, 255, 10))
        changed = [name for name, image in gallery.items()
                   if save_changed(image, self.directory / (name + ".png"))]
        self.assertEqual(changed, ["ENV"])

    def test_visual_comparison(self):
        updated = self.image.copy()
        self.assertFalse(compare(self.image, updated, self.path))
        self.assertFalse(self.path.exists())
        updated.putpixel((0, 0), (0, 0, 0))
        self.assertTrue(compare(self.image, updated, self.path))
        with Image.open(self.path) as sheet:
            self.assertEqual(sheet.size, (1024, 480))
            self.assertEqual(sheet.getpixel((344, 0)), (0, 0, 0))
            self.assertEqual(sheet.getpixel((688, 0)), self.image.getpixel((0, 0)))

    def test_readme_gallery(self):
        readme = Path("README.md").read_text()
        for name in PAGES:
            path = Path("docs/previews", name + ".png")
            self.assertIn(f"({path.as_posix()})", readme)
            with Image.open(path) as image:
                self.assertEqual(image.size, (336, 480))
                self.assertEqual(image.format, "PNG")
                image.verify()
