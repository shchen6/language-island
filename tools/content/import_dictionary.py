"""Normalize pinned dictionary files into draft JSON Lines for review."""

import argparse
from collections import Counter
import csv
import gzip
import hashlib
import io
import json
from pathlib import Path
import re
import sys
import unicodedata
import xml.etree.ElementTree as ET

from build_pack import read_verified

JYUTPING = re.compile(r"[a-z]+[1-6](?: [a-z]+[1-6])*")
HAN_WORD = re.compile(r"[\u3400-\u9fff\U00020000-\U000323af]{2,}")


def entry(source, language, key, original, reading, chinese=""):
    return dict(
        id=f"{source}:{key}", language=language, kind="dictionary", level="unclassified",
        original=original, reading=reading, chinese=chinese, sense_key=key,
        source_id=source, review_status="draft",
    )


def import_rime(data, stats):
    header, separator, body = data.decode("utf-8").partition("\n...\n")
    if not separator or "name: jyut6ping3.words" not in header.splitlines():
        raise ValueError("Expected the Rime Cantonese words table")
    spellings = {}
    for line in body.splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        stats["raw_rows"] += 1
        fields = line.split("\t")
        if len(fields) < 2:
            stats["filtered"] += 1
            continue
        original, reading = fields[:2]
        original = unicodedata.normalize("NFC", original.strip())
        reading = " ".join(reading.lower().split())
        if not HAN_WORD.fullmatch(original) or not JYUTPING.fullmatch(reading):
            stats["filtered"] += 1
            continue
        readings = spellings.setdefault(original, set())
        if reading in readings:
            stats["duplicate_rows"] += 1
        readings.add(reading)
    for original, readings in sorted(spellings.items()):
        key = hashlib.sha256(original.encode()).hexdigest()[:24]
        yield entry("rime-cantonese-words", "yue", key, original, " · ".join(sorted(readings)))


def import_wordshk(data, stats):
    records = csv.reader(io.StringIO(data.decode("utf-8-sig")))
    if next(records, None) != ["Source", "https://words.hk/faiman/analysis/wordslist/"]:
        raise ValueError("Expected the public words.hk headword export")
    spellings = {}
    for fields in records:
        stats["raw_rows"] += 1
        if not fields:
            stats["filtered"] += 1
            continue
        original = unicodedata.normalize("NFC", fields[0].strip())
        alternatives = {" ".join(value.lower().split()) for value in fields[1:]}
        readings = {value for value in alternatives if JYUTPING.fullmatch(value)}
        if not HAN_WORD.fullmatch(original) or not readings:
            stats["filtered"] += 1
            continue
        existing = spellings.setdefault(original, set())
        if readings <= existing:
            stats["duplicate_rows"] += 1
        existing.update(readings)
    for original, readings in sorted(spellings.items()):
        key = hashlib.sha256(original.encode()).hexdigest()[:24]
        yield entry("wordshk-headwords", "yue", key, original, " · ".join(sorted(readings)))


def import_jmdict(data, stats):
    # The pinned official XML uses internal DTD entities for POS and annotations.
    # ElementTree does not retrieve external resources.
    with gzip.GzipFile(fileobj=io.BytesIO(data)) as source:
        events = ET.iterparse(source, events=("start", "end"))
        _, root = next(events)
        if root.tag != "JMdict":
            raise ValueError("Expected JMdict XML")
        for event, item in events:
            if event != "end" or item.tag != "entry":
                continue
            stats["raw_rows"] += 1
            key = item.findtext("ent_seq") or ""
            written = item.findtext("k_ele/keb")
            readings = [
                reading.findtext("reb")
                for reading in item.findall("r_ele")
                if not written or (
                    reading.find("re_nokanji") is None
                    and (not reading.findall("re_restr")
                         or written in [rule.text for rule in reading.findall("re_restr")])
                )
            ]
            readings = sorted({reading for reading in readings if reading})
            original = written or (readings[0] if readings else "")
            if not key.isdecimal() or not readings or not any(character.isalpha() for character in original):
                stats["filtered"] += 1
            else:
                # Do not promote translations from any edition to reviewed Chinese.
                yield entry("edrdg-jmdict", "ja", key, original, " · ".join(readings))
            root.remove(item)


def import_kaikki_korean(data, stats):
    parts_of_speech = {"noun", "name", "verb", "adj", "adv", "pron", "num", "det", "intj", "conj", "particle"}
    candidates = {}
    for raw in io.BytesIO(data):
        item = json.loads(raw)
        stats["raw_rows"] += 1
        original = unicodedata.normalize("NFC", item.get("word", "")).strip()
        pos = item.get("pos")
        if (
            item.get("lang_code") != "ko"
            or pos not in parts_of_speech
            or not re.fullmatch(r"[가-힣]+(?: [가-힣]+)*", original)
            or not any(
                sense.get("glosses") and not (
                    sense.get("form_of") or sense.get("alt_of")
                    or set(sense.get("tags", ())) & {"form-of", "alt-of", "obsolete", "misspelling"}
                )
                for sense in item.get("senses", [])
            )
        ):
            stats["filtered"] += 1
            continue
        key = (original, pos)
        if key in candidates:
            stats["duplicate_rows"] += 1
        readings = candidates.setdefault(key, set())
        readings.update(
            sound["ipa"] for sound in item.get("sounds", [])
            if sound.get("ipa") and {"Seoul", "SK-Standard"} & set(sound.get("tags", ()))
        )
    for (original, pos), readings in sorted(candidates.items()):
        identity = hashlib.sha256(f"{original}:{pos}".encode()).hexdigest()[:24]
        yield entry("kaikki-enwiktionary-ko", "ko", identity, original, " · ".join(sorted(readings)))


IMPORTERS = {
    "rime-words": import_rime, "wordshk": import_wordshk,
    "jmdict": import_jmdict, "kaikki-korean": import_kaikki_korean,
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("format", choices=IMPORTERS)
    parser.add_argument("input", type=Path)
    parser.add_argument("--sha256", required=True)
    args = parser.parse_args()
    stats = Counter()
    try:
        data = read_verified(args.input, args.sha256)
        for row in IMPORTERS[args.format](data, stats):
            stats["candidate_entries"] += 1
            print(json.dumps(row, ensure_ascii=False))
        print(json.dumps(dict(stats), sort_keys=True), file=sys.stderr)
    except (ValueError, OSError, ET.ParseError) as error:
        parser.exit(1, f"Dictionary import: {error}\n")


if __name__ == "__main__":
    main()
