"""Collect raw model outputs for each language without assigning quality scores."""
import argparse
import json
from pathlib import Path
import re
import subprocess

INSTRUCTIONS = {
    "yue": "請用香港口語粵語簡潔回答。",
    "ja": "自然な日本語で簡潔に答えてください。",
    "ko": "자연스러운 한국어로 간결하게 답해 주세요.",
}
RESULT = re.compile(
    r"^sample=(\d+)\n(.*?)\nresult=(\d+) pieces=(\d+) "
    r"first_piece_seconds=([\d.]+) total_seconds=([\d.]+)$",
    re.MULTILINE | re.DOTALL,
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runner", type=Path, help="Compiled tools/inference/smoke.c binary")
    parser.add_argument("model", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--runtime-directory", type=Path, required=True)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for language, instruction in INSTRUCTIONS.items():
        dataset = Path(__file__).with_name(f"{language}.jsonl")
        cases = [json.loads(line) for line in dataset.read_text(encoding="utf-8").splitlines()]
        with (args.output / f"{language}.runtime.log").open("wb") as log:
            process = subprocess.run(
                [str(args.runner.resolve()), str(args.model.resolve()),
                 *(instruction + case["prompt"] for case in cases)],
                cwd=args.runtime_directory, stdout=subprocess.PIPE, stderr=log, check=False,
            )
        matches = list(RESULT.finditer(process.stdout.decode("utf-8", errors="replace")))
        indices = [int(match[1]) for match in matches]
        if indices != list(range(1, len(cases) + 1)):
            raise SystemExit(f"{language}: unexpected output indices: {indices}")
        with (args.output / f"{language}.jsonl").open("w", encoding="utf-8") as output:
            for case, match in zip(cases, matches):
                _, response, status, pieces, first, total = match.groups()
                record = dict(case, output=response, result=int(status), pieces=int(pieces),
                              first_seconds=float(first), total_seconds=float(total),
                              human_review="pending")
                output.write(json.dumps(record, ensure_ascii=False) + "\n")
        print(f"{language}: {len(matches)} outputs, runner exit {process.returncode}")
        if process.returncode:
            raise SystemExit(process.returncode)


if __name__ == "__main__":
    main()
