"""Build a local SQLite search pack from a pinned, reviewed JSON Lines export."""

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import sqlite3
import tempfile
import unicodedata

RELEASE_LICENSES = {"PUBLIC-DOMAIN", "CC0-1.0", "CC-BY-4.0", "ORIGINAL-RIGHTS-CLEARED"}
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
        for field in ("author", "url", "version", "license", "licenseEvidence", "distribution", "sha256"):
            if not isinstance(source.get(field), str) or not source[field].strip():
                raise ValueError(f"Missing {field} for {source_id}")
        if not re.fullmatch(r"[a-f0-9]{64}", source["sha256"]):
            raise ValueError(f"Invalid source SHA-256 for {source_id}")
        if source.get("commercialUseApproved") is not True:
            raise ValueError(f"Source approval missing for {source_id}")
        if source.get("licenseId") not in RELEASE_LICENSES:
            raise ValueError(f"License is excluded or needs separate review for {source_id}")
        for right in ("commercialUse", "modification", "offlineRedistribution"):
            if source.get("verifiedRights", {}).get(right) is not True:
                raise ValueError(f"Unverified {right} for {source_id}")
        if not isinstance(source.get("rightsReview"), str) or not source["rightsReview"].strip():
            raise ValueError(f"Missing rights review reference for {source_id}")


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
                PRAGMA user_version = 2;
                CREATE TABLE pack_metadata (key TEXT PRIMARY KEY, value TEXT NOT NULL);
                CREATE TABLE entries (
                    id TEXT PRIMARY KEY NOT NULL, language TEXT NOT NULL, kind TEXT NOT NULL,
                    level TEXT NOT NULL, original TEXT NOT NULL, reading TEXT NOT NULL,
                    chinese TEXT NOT NULL, sense_key TEXT NOT NULL, source_id TEXT NOT NULL,
                    review_status TEXT NOT NULL, lemma_key TEXT NOT NULL,
                    layer TEXT NOT NULL, review_ref TEXT NOT NULL, creation_ref TEXT NOT NULL,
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
                        "INSERT INTO entries VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                        (*[row[field] for field in FIELDS], text_key(row["original"]),
                         row["layer"], row["review_ref"], row["creation_ref"]),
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
        if args.command == "check-release":
            release_check(manifest)
        else:
            report = build_pack(args.input, args.sha256, manifest, args.output, args.release)
            print(json.dumps(report, ensure_ascii=False, indent=2))
    except (ValueError, OSError, sqlite3.Error) as error:
        parser.exit(1, f"Content pack: {error}\n")


if __name__ == "__main__":
    main()
