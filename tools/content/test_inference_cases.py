import json
from pathlib import Path
import unittest


class InferenceCasesTests(unittest.TestCase):
    def test_independent_language_cases(self):
        directory = Path(__file__).resolve().parents[1] / "inference" / "evaluation"
        for language in ("yue", "ja", "ko"):
            with self.subTest(language=language):
                cases = [
                    json.loads(line)
                    for line in (directory / f"{language}.jsonl").read_text(encoding="utf-8").splitlines()
                ]
                self.assertGreaterEqual(len(cases), 30)
                self.assertEqual(len(cases), len({case["id"] for case in cases}))
                self.assertEqual(len(cases), len({case["prompt"] for case in cases}))
                for case in cases:
                    self.assertEqual(case["language"], language)
                    self.assertTrue(case["id"].startswith(f"{language}-"))
                    self.assertTrue(case["prompt"].strip())
                    self.assertTrue(case["review"].strip())
