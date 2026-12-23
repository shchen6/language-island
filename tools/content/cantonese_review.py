"""Audit the pinned words.hk snapshot and build the Hong Kong teaching review batch."""
import argparse
from collections import Counter, defaultdict
import csv
import hashlib
import io
import json
from pathlib import Path
import re
import sqlite3
import tempfile
import unicodedata

from build_pack import read_verified
from import_dictionary import import_wordshk

ROOT = Path(__file__).resolve().parent
SOURCE_ID = "wordshk-headwords"
AUTHORING_ID = "language-island-hk-001"
CHAR_TABLES = {
    "TSCharacters.txt": "6b5a0a799bea2bb22c001f635eaa3fc2904310f0c08addbff275477a80ecf09a",
    "HKVariants.txt": "c3c93c35885902ba2b12a3235a7761b00fb2b027f36aa8314db2f6b6ad51d374",
}
ONSETS = ("gw", "kw", "ng", "b", "p", "m", "f", "d", "t", "n", "l", "g", "k", "h", "w", "z", "c", "s", "j", "")
FINALS = set("""
aa aai aau aam aan aang aap aat aak a ai au am an ang ap at ak
e ei eu em en eng ep et ek i iu im in ing ip it ik o oi ou on ong ot ok
u ui un ung ut uk oe oeng oet oek eoi eon eot yu yun yut
""".split())


def syllable_valid(syllable):
    match = re.fullmatch(r"([a-z]+)([1-6])", syllable)
    if not match:
        return False
    body, tone = match.groups()
    if body in {"m", "ng"}:
        return True
    if body.endswith(("p", "t", "k")) and tone not in "136":
        return False
    return any(body.startswith(onset) and body[len(onset):] in FINALS for onset in ONSETS)


def char_table(directory, name):
    data = read_verified(directory / name, CHAR_TABLES[name]).decode("utf-8")
    # Use the first candidate for grouping only. Never rewrite a display headword.
    return {key: values.split()[0] for key, values in (
        line.split("\t", 1) for line in data.splitlines() if line.strip() and not line.startswith("#")
    )}


def quality_rows(entries, simplified, variants):
    groups = defaultdict(list)
    for row in entries:
        head = row["original"]
        key = "".join(simplified.get(char, char) for char in unicodedata.normalize("NFKC", head))
        groups[key].append(head)
    for row in entries:
        head = row["original"]
        key = "".join(simplified.get(char, char) for char in unicodedata.normalize("NFKC", head))
        readings = row["reading"].split(" · ")
        invalid = [r for r in readings if not all(syllable_valid(s) for s in r.split())]
        flags = {
            "jyutping_needs_review": bool(invalid),
            "syllable_count_needs_review": any(len(r.split()) != len(head) for r in readings),
            "has_multiple_readings": len(readings) > 1,
            "traditional_simplified_change": key != head,
            "possible_hong_kong_variant": any(char in variants for char in head),
            "possible_duplicate_headword": len(groups[key]) > 1,
        }
        yield dict(id=row["id"], headword=head, readings=readings, folded_key=key,
                   invalid_readings=invalid, flags=flags, language_review="pending")


def build_teaching(raw, output, withdrawn):
    readings = defaultdict(set)
    for row in csv.reader(io.StringIO(raw.decode("utf-8-sig"))):
        if row:
            readings[unicodedata.normalize("NFC", row[0])].update(row[1:])
    content = ROOT / "teaching" / "yue-hk-001.tsv"
    source_bytes = content.read_bytes()
    rows = list(csv.DictReader(io.StringIO(source_bytes.decode("utf-8")), delimiter="\t"))
    batch_digest = hashlib.sha256(source_bytes).hexdigest()
    with tempfile.TemporaryDirectory(dir=output.parent) as temporary:
        staged = Path(temporary) / "teaching.sqlite"
        with sqlite3.connect(staged) as db:
            db.executescript("""
                CREATE TABLE pack_metadata (key TEXT PRIMARY KEY, value TEXT NOT NULL);
                CREATE TABLE entries (
                    id TEXT PRIMARY KEY, original TEXT NOT NULL, reading TEXT NOT NULL,
                    part_of_speech TEXT NOT NULL, chinese TEXT NOT NULL, scene TEXT NOT NULL,
                    register TEXT NOT NULL, region TEXT NOT NULL, frequency TEXT NOT NULL,
                    example TEXT NOT NULL, example_chinese TEXT NOT NULL,
                    creation_ref TEXT NOT NULL, professional_review TEXT NOT NULL,
                    rights_review TEXT NOT NULL
                );
                CREATE TABLE creation_records (
                    id TEXT PRIMARY KEY,
                    authoring_method TEXT NOT NULL,
                    batch_source TEXT NOT NULL,
                    batch_sha256 TEXT NOT NULL
                );
                CREATE TABLE provenance (
                    entry_id TEXT NOT NULL REFERENCES entries(id),
                    source_id TEXT NOT NULL, scope TEXT NOT NULL,
                    PRIMARY KEY(entry_id, source_id)
                );
                CREATE INDEX provenance_source ON provenance(source_id);
            """)
            db.executemany("INSERT INTO pack_metadata VALUES (?,?)",
                           [("distribution", "draft"), ("language", "yue"),
                            ("layer", "independent-lexicon")])
            if not withdrawn.intersection({SOURCE_ID, AUTHORING_ID}):
                for row in rows:
                    if any(not value.strip() for value in row.values()):
                        raise ValueError(f"Incomplete teaching entry: {row['id']}")
                    if row["reading"] not in readings[row["original"]]:
                        raise ValueError(f"Reading lacks exact words.hk match: {row['id']}")
                    if not all(syllable_valid(s) for s in row["reading"].split()):
                        raise ValueError(f"Unsupported Jyutping: {row['id']}")
                    ref = f"{AUTHORING_ID}/{row['id']}"
                    db.execute("INSERT INTO creation_records VALUES (?,?,?,?)", (
                        ref, "AI-assisted draft written for this project; professional review pending",
                        "tools/content/teaching/yue-hk-001.tsv", batch_digest,
                    ))
                    db.execute("INSERT INTO entries VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                               (*row.values(), ref, "pending", "pending"))
                    db.executemany("INSERT INTO provenance VALUES (?,?,?)", [
                        (row["id"], SOURCE_ID, "headword and reading cross-check only"),
                        (row["id"], AUTHORING_ID, "assisted authorship of teaching fields and example"),
                    ])
            count = db.execute("SELECT count(*) FROM entries").fetchone()[0]
            if db.execute("PRAGMA integrity_check").fetchone() != ("ok",):
                raise ValueError("Teaching database integrity check failed")
        staged.replace(output)
    return count, len(rows) - count


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("wordshk_csv", type=Path)
    parser.add_argument("character_tables", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--withdraw-source", action="append", default=[], choices=[SOURCE_ID, AUTHORING_ID])
    args = parser.parse_args()
    if args.output.resolve().is_relative_to(ROOT.parents[1] / "ios" / "LanguageIsland"):
        parser.error("Place audit output outside the App target")
    args.output.mkdir(parents=True, exist_ok=True)
    source = json.loads((ROOT / "sources.lock.json").read_text(encoding="utf-8"))[SOURCE_ID]
    withdrawn = set(args.withdraw_source)
    raw = b"" if SOURCE_ID in withdrawn else read_verified(args.wordshk_csv, source["sha256"])
    stats = Counter()
    entries = [] if SOURCE_ID in withdrawn else list(import_wordshk(raw, stats))
    simplified = char_table(args.character_tables, "TSCharacters.txt")
    variants = char_table(args.character_tables, "HKVariants.txt")
    flag_counts = Counter()
    with (args.output / "wordshk-quality.jsonl").open("w", encoding="utf-8") as stream:
        for row in quality_rows(entries, simplified, variants):
            flag_counts.update(key for key, value in row["flags"].items() if value)
            stream.write(json.dumps(row, ensure_ascii=False) + "\n")
    count, excluded = build_teaching(raw, args.output / "yue-teaching.draft.sqlite", withdrawn)
    report = {
        "source_sha256": source["sha256"], "headwords_automatically_checked": len(entries),
        "flags_can_overlap": dict(flag_counts), "professional_reviewed": 0,
        "teaching_drafts": count, "teaching_excluded_by_withdrawal": excluded,
        "teaching_pending_review": count, "commercially_approved": 0,
        "withdrawn_sources": sorted(withdrawn),
    }
    (args.output / "review-statistics.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False))


if __name__ == "__main__":
    main()
