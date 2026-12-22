"""Fetch an exact dictionary snapshot from sources.lock.json."""

import argparse
import hashlib
import json
from pathlib import Path
import tempfile
from urllib.parse import urlsplit
from urllib.request import Request, urlopen


def matches(path, source):
    if not path.is_file() or path.stat().st_size != source["bytes"]:
        return False
    with path.open("rb") as payload:
        return hashlib.file_digest(payload, "sha256").hexdigest() == source["sha256"]


def fetch(source, cache):
    cache.mkdir(parents=True, exist_ok=True)
    target = cache / source["filename"]
    if matches(target, source):
        return target

    request = Request(source["url"], headers={"User-Agent": "LanguageIsland-source-audit/2.0"})
    with tempfile.TemporaryDirectory(dir=cache) as staging:
        incoming = Path(staging) / "source"
        with urlopen(request, timeout=30) as response, incoming.open("wb") as output:
            if urlsplit(response.url).scheme != "https":
                raise ValueError("Source must be served over HTTPS")
            received = 0
            for chunk in iter(lambda: response.read(256 * 1024), b""):
                received += len(chunk)
                if received > source["bytes"]:
                    raise ValueError("Source exceeds the locked byte count")
                output.write(chunk)
        if not matches(incoming, source):
            raise ValueError("Source does not match the locked size and SHA-256")
        incoming.replace(target)
    return target


if __name__ == "__main__":
    sources = json.loads(Path(__file__).with_name("sources.lock.json").read_text(encoding="utf-8"))
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", choices=sources)
    parser.add_argument("cache", type=Path)
    args = parser.parse_args()
    try:
        print(fetch(sources[args.source], args.cache))
    except (OSError, ValueError) as error:
        parser.exit(1, f"Fetch failed: {error}\n")
