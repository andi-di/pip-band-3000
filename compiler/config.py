"""Single source of release metadata."""
import json
import re
from pathlib import Path


def load_config():
    cfg = json.loads(Path(__file__).resolve().parents[1].joinpath("config.json").read_text())
    version = cfg["version"]
    if not re.fullmatch(r"[0-9]+\.[0-9]+", version):
        raise ValueError("Expected a major.minor version")
    if not re.fullmatch(r"[0-9]{9}", cfg["id"]):
        raise ValueError("Expected a nine-digit watch face ID")
    return {
        **cfg,
        "title": f"PipBand {version}",
        "artifact": f"PipBand-{version}.bin",
    }
