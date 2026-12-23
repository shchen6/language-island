"""Rebuild searchable drafts and record counts for each pinned source."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import sqlite3

from build_pack import build_pack, read_verified
from fetch_source import fetch
from import_dictionary import IMPORTERS

PACK_NAMES = {
    "wordshk-headwords": "wordshk",
    "rime-cantonese-words": "rime",
    "edrdg-jmdict": "jmdict",
    "kaikki-enwiktionary-ko": "korean",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path)
    parser.add_argument("draft_dir", type=Path)
    args = parser.parse_args()
    if args.draft_dir.resolve().is_relative_to(
        Path(__file__).resolve().parents[2] / "ios" / "LanguageIsland"
    ):
        parser.error("Place the draft directory outside the App target")
    args.draft_dir.mkdir(parents=True, exist_ok=True)
    sources = json.loads(Path(__file__).with_name("sources.lock.json").read_text(encoding="utf-8"))
    reports = {}
    for source_id, prefix in PACK_NAMES.items():
        source = sources[source_id]
        raw = read_verified(fetch(source, args.cache), source["sha256"])
        stats = Counter()
        cleaned = args.draft_dir / f"{prefix}.draft.jsonl"
        with cleaned.open("w", encoding="utf-8") as stream:
            for row in IMPORTERS[source["format"]](raw, stats):
                stream.write(json.dumps(row, ensure_ascii=False) + "\n")
        with cleaned.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").hexdigest()
        database = args.draft_dir / f"{prefix}.draft.sqlite"
        build_pack(cleaned, digest, {"draftSources": sources}, database)
        with sqlite3.connect(database) as db:
            count, headwords, missing_gloss = db.execute(
                "SELECT count(*), count(DISTINCT lemma_key), sum(chinese = '') FROM entries"
            ).fetchone()
            indexed = db.execute("SELECT count(*) FROM entry_search").fetchone()[0]
            if indexed != count:
                raise ValueError("Search index count differs from entry count")
        reports[source_id] = {
            "language": source["language"], "raw": stats["raw_rows"],
            "filtered": stats["filtered"], "folded_or_duplicate": stats["raw_rows"] - stats["filtered"] - count,
            "distinct_headwords": headwords, "deduplicated_records": count,
            "reviewed": 0, "commercially_approved": 0, "original": 0,
            "pending_review": count, "excluded_from_release": count, "missing_chinese": missing_gloss,
            "source_sha256": source["sha256"], "export_sha256": digest,
        }
    with sqlite3.connect(args.draft_dir / "wordshk.draft.sqlite") as db:
        db.execute("ATTACH DATABASE ? AS rime", (str(args.draft_dir / "rime.draft.sqlite"),))
        overlap = db.execute(
            "SELECT count(*) FROM (SELECT lemma_key FROM main.entries INTERSECT SELECT lemma_key FROM rime.entries)"
        ).fetchone()[0]
    report = {"sources": reports, "yue_cross_source_headword_overlap": overlap}
    (args.draft_dir / "statistics.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


if __name__ == "__main__":
    main()
