from collections import Counter
import gzip
import json
import unittest

from import_dictionary import import_jmdict, import_kaikki_korean, import_rime, import_wordshk


class DictionaryImportTests(unittest.TestCase):
    def test_rime_groups_readings_and_excludes_non_han_noise(self):
        rows = list(import_rime(
            "name: jyut6ping3.words\n...\n唔該\tm4 goi1\n唔該\tm4 goi1\nXY\tei1".encode(),
            stats := Counter(),
        ))
        self.assertEqual([(row["original"], row["reading"]) for row in rows], [("唔該", "m4 goi1")])
        self.assertEqual((stats["duplicate_rows"], stats["filtered"]), (1, 1))

    def test_wordshk_groups_multiple_readings(self):
        rows = list(import_wordshk(
            "Source,https://words.hk/faiman/analysis/wordslist/\n而家,ji4 gaa1,ji4 ga1\n".encode(),
            Counter(),
        ))
        self.assertEqual(rows[0]["review_status"], "draft")
        self.assertEqual(rows[0]["reading"], "ji4 ga1 · ji4 gaa1")

    def test_jmdict_applies_reading_restriction_from_the_source(self):
        xml = """<JMdict><entry><ent_seq>1</ent_seq>
          <k_ele><keb>今日</keb></k_ele><r_ele><reb>きょう</reb></r_ele>
          <r_ele><reb>けふ</reb><re_restr>Other</re_restr></r_ele>
          </entry></JMdict>"""
        rows = list(import_jmdict(gzip.compress(xml.encode()), Counter()))
        self.assertEqual(rows[0]["reading"], "きょう")
        self.assertEqual(rows[0]["chinese"], "")

    def test_kaikki_excludes_inflection(self):
        term = {"word": "가다", "pos": "verb", "lang_code": "ko", "senses": [{"glosses": ["to go"]}]}
        form = {**term, "word": "가요", "senses": [{"glosses": ["inflection"], "form_of": [{"word": "가다"}]}]}
        rows = list(import_kaikki_korean(
            "\n".join(map(json.dumps, [term, form])).encode(), Counter(),
        ))
        self.assertEqual([row["original"] for row in rows], ["가다"])


if __name__ == "__main__":
    unittest.main()
