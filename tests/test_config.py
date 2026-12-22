"""Release naming, compatibility and invalid metadata checks."""
import unittest
from compiler.config import release_metadata


class ReleaseMetadataTest(unittest.TestCase):
    watch_face_id = "894156965"

    def test_existing_release_is_reproducible(self):
        self.assertEqual(
            release_metadata("4.0", self.watch_face_id),
            {
                "version": "4.0",
                "id": self.watch_face_id,
                "title": "PipBand 4.0",
                "artifact": "PipBand-4.0.bin",
            },
        )

    def test_release(self):
        for version in ("4.0.1", "4.1.0", "5.0.0", "12.10.3"):
            with self.subTest(version=version):
                cfg = release_metadata(version, self.watch_face_id)
                self.assertEqual(cfg["title"], f"PipBand {version}")
                self.assertEqual(cfg["artifact"], f"PipBand-{version}.bin")
                self.assertEqual(cfg["id"], self.watch_face_id)

    def test_release_candidate(self):
        for base, version in (("4.0", "4.0.0-rc.2"), ("4.1.0", "4.1.0-rc.2")):
            with self.subTest(base=base):
                cfg = release_metadata(base, self.watch_face_id, rc=2)
                self.assertEqual(cfg["version"], version)
                self.assertEqual(cfg["title"], f"PipBand {version}")
                self.assertEqual(cfg["artifact"], f"PipBand-{version}.bin")
                self.assertEqual(cfg["id"], self.watch_face_id)

    def test_invalid_versions(self):
        for version in ("3.9", "4.1", "4.01.0", "v4.1.0", "4.1.0-rc.1", "4.1.0/../x", None):
            with self.subTest(version=version), self.assertRaises(ValueError):
                release_metadata(version, self.watch_face_id)

    def test_invalid_candidate_numbers(self):
        for rc in (0, -1, 1.5, True, "1"):
            with self.subTest(rc=rc), self.assertRaises(ValueError):
                release_metadata("4.1.0", self.watch_face_id, rc)

    def test_invalid_id_and_title(self):
        for invalid_id in ("12345678", "1234567890", "12345678x", 123456789):
            with self.subTest(watch_face_id=invalid_id), self.assertRaises(ValueError):
                release_metadata("4.1.0", invalid_id)
        with self.assertRaises(ValueError):
            release_metadata("1" * 60 + ".0.0", self.watch_face_id)


if __name__ == "__main__":
    unittest.main()
