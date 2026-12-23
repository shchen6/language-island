"""Build a local SQLite search pack from a pinned, reviewed JSON Lines export."""

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import sqlite3
import tempfile
import unicodedata

from rights_policy import check_ledger, validate_source, verify_evidence_files
CONTENT_LAYERS = {"open-base", "independent-lexicon", "original-teaching"}

LANGUAGES = ("yue", "ja", "ko")
KINDS = ("word", "phrase", "example", "grammar", "scene", "dictionary", "idiom")
FIELDS = ("id", "language", "kind", "level", "original", "reading", "chinese", "sense_key", "source_id", "review_status")


def text_key(value):
    return " ".join(unicodedata.normalize("NFKC", value).casefold().split())


def read_verified(path, digest):
    content = path.read_bytes()
    if hashlib.sha256(content).hexdigest() != digest:
        raise ValueError(f"SHA-256 mismatch: {path}")
    return content


def release_check(manifest):
    if manifest.get("releaseGate") != "APPROVED":
        raise ValueError("Commercial content audit is pending")
    sources = manifest.get("approvedSources", {})
    if not isinstance(sources, dict) or not sources:
        raise ValueError("Approved source records are required")
    for source_id, source in sources.items():
        validate_source(source_id, source)


def validate_row(row, line, sources, release):
    if not isinstance(row, dict) or any(not isinstance(row.get(field), str) for field in FIELDS):
        raise ValueError(f"Line {line}: invalid record fields")
    evidence = row
    row = {field: unicodedata.normalize("NFC", row[field].strip()) for field in FIELDS}
    if row["language"] not in LANGUAGES or row["kind"] not in KINDS:
        raise ValueError(f"Line {line}: invalid language or content kind")
    if row["review_status"] not in {"draft", "reviewed"}:
        raise ValueError(f"Line {line}: invalid review status")
    if not all(row[field] for field in ("id", "level", "original", "sense_key", "source_id")):
        raise ValueError(f"Line {line}: missing identity or provenance")
    if row["kind"] != "dictionary" and not (row["reading"] and row["chinese"]):
        raise ValueError(f"Line {line}: incomplete learning content")
    if release and (row["review_status"] != "reviewed" or row["source_id"] not in sources):
        raise ValueError(f"Line {line}: content review or source approval missing")
    is_free = evidence.get("is_free", False)
    if type(is_free) is not bool:
        raise ValueError(f"Line {line}: is_free must be true or false")
    row["is_free"] = int(is_free)
    teaching_fields = ("partOfSpeech", "scene", "region", "register", "frequency", "example", "exampleChinese")
    teaching = evidence.get("teaching", {})
    if not isinstance(teaching, dict) or not all(
        field in teaching_fields and isinstance(value, str) and value.strip()
        for field, value in teaching.items()
    ):
        raise ValueError(f"Line {line}: invalid teaching fields")
    if ("example" in teaching) != ("exampleChinese" in teaching):
        raise ValueError(f"Line {line}: example and translation must be paired")
    row["teaching_json"] = json.dumps(teaching, ensure_ascii=False, sort_keys=True)
    row["layer"] = evidence.get("layer", "open-base")
    if not isinstance(row["layer"], str) or row["layer"] not in CONTENT_LAYERS:
        raise ValueError(f"Line {line}: invalid content layer")
    for key in ("review_ref", "creation_ref"):
        value = evidence.get(key, "")
        if not isinstance(value, str):
            raise ValueError(f"Line {line}: invalid {key}")
        row[key] = value.strip()
    if release:
        if not row["review_ref"]:
            raise ValueError(f"Line {line}: missing review reference")
        if row["layer"] != "open-base":
            if not row["creation_ref"] or sources[row["source_id"]]["licenseId"] != "ORIGINAL-RIGHTS-CLEARED":
                raise ValueError(f"Line {line}: missing creation record or rights clearance")
        elif sources[row["source_id"]]["licenseId"] == "ORIGINAL-RIGHTS-CLEARED":
            raise ValueError(f"Line {line}: open base requires a verified open license")
    return row


def build_pack(input_path, digest, manifest, output, release=False):
    if release:
        release_check(manifest)
    if input_path.resolve() == output.resolve():
        raise ValueError("Input and output must be different files")
    if release and digest not in manifest.get("approvedPackInputs", []):
        raise ValueError("This exact input export has not passed the content audit")
    content = read_verified(input_path, digest).decode("utf-8")
    sources = manifest.get("approvedSources" if release else "draftSources", {})
    languages = set()
    layers = set()
    counts = Counter()
    with tempfile.TemporaryDirectory(dir=output.parent) as staging:
        database = Path(staging) / "pack.sqlite"
        connection = sqlite3.connect(database)
        try:
            connection.executescript("""
                PRAGMA user_version = 3;
                CREATE TABLE pack_metadata (key TEXT PRIMARY KEY, value TEXT NOT NULL);
                CREATE TABLE entries (
                    id TEXT PRIMARY KEY NOT NULL, language TEXT NOT NULL, kind TEXT NOT NULL,
                    level TEXT NOT NULL, original TEXT NOT NULL, reading TEXT NOT NULL,
                    chinese TEXT NOT NULL, sense_key TEXT NOT NULL, source_id TEXT NOT NULL,
                    review_status TEXT NOT NULL, lemma_key TEXT NOT NULL,
                    layer TEXT NOT NULL, review_ref TEXT NOT NULL, creation_ref TEXT NOT NULL,
                    is_free INTEGER NOT NULL CHECK(is_free IN (0, 1)), teaching_json TEXT NOT NULL,
                    UNIQUE(language, kind, lemma_key, sense_key)
                );
                CREATE INDEX entries_language_kind ON entries(language, kind, level);
                CREATE VIRTUAL TABLE entry_search USING fts5(
                    entry_id UNINDEXED, language UNINDEXED, original, reading, chinese,
                    tokenize='trigram'
                );
                CREATE TABLE content_sources (id TEXT PRIMARY KEY, evidence_json TEXT NOT NULL);
            """)
            connection.executemany("INSERT INTO pack_metadata VALUES (?, ?)", [
                ("input_sha256", digest), ("distribution", "release" if release else "draft"),
            ])
            for line, raw in enumerate(content.splitlines(), 1):
                row = validate_row(json.loads(raw), line, sources, release)
                languages.add(row["language"])
                layers.add(row["layer"])
                if len(languages) > 1 or len(layers) > 1:
                    raise ValueError("A pack must contain one language and one content layer")
                try:
                    connection.execute(
                        "INSERT INTO entries VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                        (*[row[field] for field in FIELDS], text_key(row["original"]),
                         row["layer"], row["review_ref"], row["creation_ref"], row["is_free"], row["teaching_json"]),
                    )
                except sqlite3.IntegrityError as error:
                    raise ValueError(f"Line {line}: duplicate ID or lemma and sense") from error
                connection.execute("INSERT INTO entry_search VALUES (?, ?, ?, ?, ?)", (
                    row["id"], row["language"], text_key(row["original"]),
                    text_key(row["reading"]), text_key(row["chinese"]),
                ))
                counts[tuple(row[field] for field in ("language", "kind", "level", "source_id", "review_status"))] += 1
            if not counts:
                raise ValueError("Empty content pack")
            connection.executemany("INSERT INTO content_sources VALUES (?, ?)", (
                (source_id, json.dumps(sources.get(source_id, {}), ensure_ascii=False, sort_keys=True))
                for source_id in sorted({key[3] for key in counts})
            ))
            connection.executemany("INSERT INTO pack_metadata VALUES (?, ?)", [
                ("language", next(iter(languages))), ("layer", next(iter(layers))),
            ])
            connection.commit()
            if connection.execute("PRAGMA integrity_check").fetchone() != ("ok",):
                raise ValueError("SQLite integrity check failed")
        finally:
            connection.close()
        database.replace(output)
    return [
        dict(zip(("language", "kind", "level", "source_id", "review_status", "count"), (*key, count)))
        for key, count in sorted(counts.items())
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, required=True)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("check-release")
    build = commands.add_parser("build")
    build.add_argument("input", type=Path)
    build.add_argument("output", type=Path)
    build.add_argument("--sha256", required=True)
    build.add_argument("--release", action="store_true")
    args = parser.parse_args()
    try:
        manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
        if args.command == "check-release" or args.release:
            release_check(manifest)
            check_ledger(manifest["approvedSources"])
            verify_evidence_files(manifest["approvedSources"])
        if args.command == "build":
            report = build_pack(args.input, args.sha256, manifest, args.output, args.release)
            print(json.dumps(report, ensure_ascii=False, indent=2))
    except (ValueError, OSError, sqlite3.Error) as error:
        parser.exit(1, f"Content pack: {error}\n")


if __name__ == "__main__":
    main()
