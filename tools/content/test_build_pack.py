import hashlib
import json
from pathlib import Path
import sqlite3
import tempfile
import unittest

from build_pack import build_pack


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


if __name__ == "__main__":
    unittest.main()
