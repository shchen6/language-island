"""Reject a native release until its exact bundled source tree has been audited."""

import hashlib
import json
from pathlib import Path
import sys

from build_pack import release_check

NATIVE = Path(__file__).resolve().parents[2] / "ios" / "LanguageIsland"
MANIFEST = NATIVE / "Resources" / "commercial-content-manifest.json"


def check_native_release():
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    release_check(manifest)
    root_files = [path for path in NATIVE.rglob("*") if path.is_file() and path != MANIFEST]
    if any(path.is_symlink() for path in NATIVE.rglob("*")):
        raise ValueError("Symlinks are not allowed in the audited native tree")
    excluded = {Path(item["path"]).name for item in manifest["excludedAssets"]}
    if any(path.name in excluded for path in root_files):
        raise ValueError("An excluded asset is present in the native tree")
    actual = {
        path.relative_to(NATIVE).as_posix(): hashlib.sha256(path.read_bytes()).hexdigest()
        for path in sorted(root_files)
    }
    if actual != manifest.get("approvedNativeFiles"):
        raise ValueError("Native file set or hashes differ from the audited manifest")


if __name__ == "__main__":
    try:
        check_native_release()
    except (ValueError, OSError, KeyError, TypeError) as error:
        sys.exit(f"Release blocked: {error}")
