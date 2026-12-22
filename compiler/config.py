"""Single source of release and release-candidate metadata."""
import json
import re
from pathlib import Path


def release_metadata(version, watch_face_id, rc=None):
    """Derive the artifact and on-device title without changing the watch face ID."""
    # The published 4.0 binary predates semantic versioning. Keep it reproducible.
    if not isinstance(version, str) or (
        version != "4.0" and not re.fullmatch(r"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)", version)
    ):
        raise ValueError("Expected a major.minor.patch version (legacy 4.0 is supported)")
    if not isinstance(watch_face_id, str) or not re.fullmatch(r"[0-9]{9}", watch_face_id):
        raise ValueError("Expected a nine-digit watch face ID")

    if rc is not None:
        if type(rc) is not int or rc < 1:
            raise ValueError("Expected a positive release candidate number")
        version = f"{'4.0.0' if version == '4.0' else version}-rc.{rc}"

    title = f"PipBand {version}"
    if len(title.encode("ascii")) >= 64:
        raise ValueError("Watch face title exceeds its header field")
    return {
        "version": version,
        "id": watch_face_id,
        "title": title,
        "artifact": f"PipBand-{version}.bin",
    }


def load_config(rc=None):
    cfg = json.loads(Path(__file__).resolve().parents[1].joinpath("config.json").read_text())
    return release_metadata(cfg["version"], cfg["id"], rc)
