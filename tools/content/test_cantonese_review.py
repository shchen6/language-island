from pathlib import Path
import sqlite3
import tempfile
import unittest

from cantonese_review import AUTHORING_ID, SOURCE_ID, build_teaching, quality_rows, syllable_valid
from check_native_release import check_database


class CantoneseReviewTests(unittest.TestCase):
    def test_tones_and_jyutping_inventory(self):
        for syllable in ("m4", "ng5", "sik6", "jat1", "eoi3", "gwong2"):
            self.assertTrue(syllable_valid(syllable), syllable)
        for syllable in ("sik2", "hou0", "fiction3", "ai7", "nei"):
            self.assertFalse(syllable_valid(syllable), syllable)

    def test_folded_variants_are_flagged_without_replacing_original(self):
        inputs = [
            {"id": "t", "original": "銀行", "reading": "ngan4 hong4"},
            {"id": "s", "original": "银行", "reading": "ngan4 hong4"},
        ]
        rows = list(quality_rows(inputs, {"銀": "银"}, {}))
        self.assertEqual([r["headword"] for r in rows], ["銀行", "银行"])
        self.assertTrue(all(r["flags"]["possible_duplicate_headword"] for r in rows))

    def test_withdrawal_replaces_pack_with_empty_lineage(self):
        for source in (SOURCE_ID, AUTHORING_ID):
            with self.subTest(source=source), tempfile.TemporaryDirectory() as directory:
                pack = Path(directory) / "teaching.sqlite"
                count, withheld = build_teaching(b"", pack, {source})
                self.assertEqual((count, withheld), (0, 12))
                with sqlite3.connect(pack) as db:
                    for table in ("entries", "provenance", "creation_records"):
                        self.assertEqual(db.execute(f"SELECT count(*) FROM {table}").fetchone(), (0,))
                with self.assertRaisesRegex(ValueError, "Draft database"):
                    check_database(pack, {})
