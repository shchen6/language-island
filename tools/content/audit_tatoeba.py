"""Count attributed candidate sentences in a pinned Tatoeba text export."""

import argparse
import bz2
from collections import Counter
import csv
import io
import json
from pathlib import Path
import unicodedata

from build_pack import read_verified

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("language", choices=("yue", "jpn", "kor"))
    parser.add_argument("input", type=Path)
    parser.add_argument("--sha256", required=True)
    args = parser.parse_args()
    data = read_verified(args.input, args.sha256)
    counts = Counter()
    seen = set()
    authors = set()
    with bz2.BZ2File(io.BytesIO(data)) as archive:
        for row in csv.reader(io.TextIOWrapper(archive, encoding="utf-8"), delimiter="\t", quoting=csv.QUOTE_NONE):
            counts["raw_rows"] += 1
            if len(row) != 6 or not row[0].isdecimal() or row[1] != args.language:
                counts["filtered"] += 1
                continue
            original = unicodedata.normalize("NFC", row[2]).strip()
            author = row[3].strip()
            if not original or author in {"", "\\N"}:
                counts["filtered"] += 1
            elif original in seen:
                counts["duplicate_text"] += 1
            else:
                seen.add(original)
                authors.add(author)
    print(json.dumps(dict(counts, attributed_candidates=len(seen), authors=len(authors)), sort_keys=True))
