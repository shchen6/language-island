"""Reject a native release until its exact bundled source tree has been audited."""

import hashlib
import json
from pathlib import Path
import sqlite3
import sys

from build_pack import release_check
from rights_policy import check_ledger, notices, verify_evidence_files

NATIVE = Path(__file__).resolve().parents[2] / "ios" / "LanguageIsland"
MANIFEST = NATIVE / "Resources" / "commercial-content-manifest.json"


def check_database(path, manifest):
    with sqlite3.connect(path.as_uri() + "?mode=ro&immutable=1", uri=True) as db:
        metadata = dict(db.execute("SELECT key, value FROM pack_metadata"))
        if metadata.get("distribution") == "release":
            invalid_rows = db.execute("""
                SELECT 1 FROM entries e LEFT JOIN content_sources s ON s.id = e.source_id
                WHERE e.review_status != 'reviewed' OR trim(e.review_ref) = ''
                    OR (e.layer != 'open-base' AND trim(e.creation_ref) = '') OR s.id IS NULL
                LIMIT 1
            """).fetchone()
            approved = manifest.get("approvedSources", {})
            source_rows = list(db.execute("SELECT id, evidence_json FROM content_sources"))
            if invalid_rows or not source_rows or any(
                source_id not in approved or json.loads(evidence) != approved[source_id]
                for source_id, evidence in source_rows
            ):
                raise ValueError(f"Unapproved reviews or source evidence in {path.name}")
    if metadata.get("distribution") != "release":
        raise ValueError(f"Draft database bundled: {path.name}")
    if metadata.get("input_sha256") not in manifest.get("approvedPackInputs", ()):
        raise ValueError(f"Unapproved database export: {path.name}")


def check_native_release():
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    release_check(manifest)
    check_ledger(manifest["approvedSources"])
    catalog = MANIFEST.with_name("dictionary-license-notices.json")
    if json.loads(catalog.read_text(encoding="utf-8")) != notices(manifest["approvedSources"]):
        raise ValueError("Bundled license notices do not match the commercial whitelist")
    verify_evidence_files(manifest["approvedSources"])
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
    for path in root_files:
        with path.open("rb") as stream:
            if stream.read(16) == b"SQLite format 3\x00":
                check_database(path, manifest)
    if actual != manifest.get("approvedNativeFiles"):
        raise ValueError("Native file set or hashes differ from the audited manifest")


if __name__ == "__main__":
    try:
        check_native_release()
    except (ValueError, OSError, KeyError, TypeError, sqlite3.Error) as error:
        sys.exit(f"Release blocked: {error}")
