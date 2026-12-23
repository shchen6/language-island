import hashlib
import json
from pathlib import Path
import sqlite3
import tempfile
import unittest

from build_pack import build_pack
from check_native_release import check_database


class ContentPackTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.input = Path(temporary.name) / "entries.jsonl"
        self.output = Path(temporary.name) / "entries.sqlite"
        self.row = dict(
            id="yue-fixture", language="yue", kind="word", level="beginner",
            original="唔該晒", reading="m4 goi1 saai3", chinese="非常感谢",
            sense_key="thanks", source_id="fixture", review_status="draft",
        )

    def write(self, *rows):
        data = "\n".join(map(json.dumps, rows)).encode()
        self.input.write_bytes(data)
        return hashlib.sha256(data).hexdigest()

    def test_build_indexes_language_and_marks_draft(self):
        counts = build_pack(self.input, self.write(self.row), {}, self.output)
        self.assertEqual(counts[0]["count"], 1)
        with sqlite3.connect(self.output) as connection:
            self.assertEqual(connection.execute(
                "SELECT entry_id FROM entry_search WHERE entry_search MATCH ? AND language = ?",
                ("goi1", "yue"),
            ).fetchall(), [("yue-fixture",)])
            self.assertEqual(connection.execute(
                "SELECT value FROM pack_metadata WHERE key = 'distribution'"
            ).fetchone(), ("draft",))

    def test_bad_hash_does_not_replace_pack(self):
        self.write(self.row)
        self.output.write_bytes(b"previous")
        with self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
            build_pack(self.input, "0" * 64, {}, self.output)
        self.assertEqual(self.output.read_bytes(), b"previous")

    def test_duplicate_lemma_and_sense_is_rejected(self):
        digest = self.write(self.row, {**self.row, "id": "duplicate"})
        with self.assertRaisesRegex(ValueError, "duplicate"):
            build_pack(self.input, digest, {}, self.output)
        self.assertFalse(self.output.exists())

    def test_draft_release_is_blocked(self):
        with self.assertRaisesRegex(ValueError, "audit is pending"):
            build_pack(self.input, self.write(self.row), {}, self.output, release=True)
        self.assertFalse(self.output.exists())

    def release_manifest(self, digest, license_id="CC0-1.0"):
        return {
            "releaseGate": "APPROVED", "approvedPackInputs": [digest],
            "approvedSources": {"fixture": {
                "author": "Test author", "url": "https://example.org/source",
                "version": "1", "license": license_id, "licenseId": license_id,
                "licenseEvidence": "https://example.org/rights", "distribution": "standalone",
                "sha256": "0" * 64, "commercialUseApproved": True, "rightsReview": "test-review",
                "verifiedRights": dict(commercialUse=True, modification=True, offlineRedistribution=True),
            }},
        }

    def test_special_review_licenses_cannot_be_published(self):
        digest = self.write(self.row)
        for license_id in ("CC-BY-SA-4.0", "ODbL-1.0", "GPL-3.0", "CC-BY-NC-4.0", "unknown"):
            with self.subTest(license_id=license_id):
                with self.assertRaisesRegex(ValueError, "excluded or needs separate review"):
                    build_pack(self.input, digest, self.release_manifest(digest, license_id), self.output, True)

    def test_reviewed_open_entry_with_complete_evidence_can_be_built(self):
        digest = self.write({**self.row, "review_status": "reviewed", "review_ref": "review-1"})
        build_pack(self.input, digest, self.release_manifest(digest), self.output, True)
        with sqlite3.connect(self.output) as db:
            self.assertEqual(db.execute("SELECT layer, review_ref FROM entries").fetchone(),
                             ("open-base", "review-1"))

    def test_independent_layer_requires_creation_and_rights_records(self):
        digest = self.write({**self.row, "layer": "independent-lexicon",
                             "review_status": "reviewed", "review_ref": "review-1"})
        with self.assertRaisesRegex(ValueError, "creation record"):
            build_pack(self.input, digest, self.release_manifest(digest), self.output, True)

    def test_native_gate_rejects_renamed_draft_database(self):
        digest = self.write(self.row)
        build_pack(self.input, digest, {}, self.output)
        disguised = self.output.with_suffix(".bin")
        self.output.rename(disguised)
        with self.assertRaisesRegex(ValueError, "Draft database"):
            check_database(disguised, self.release_manifest(digest))

    def test_pack_rejects_mixing_languages(self):
        digest = self.write(self.row, {**self.row, "id": "other", "language": "ja"})
        with self.assertRaisesRegex(ValueError, "one language"):
            build_pack(self.input, digest, {}, self.output)


if __name__ == "__main__":
    unittest.main()
