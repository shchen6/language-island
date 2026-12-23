"""Cache pinned primary evidence, report exclusions, and generate Release notices."""
import argparse
import json
from pathlib import Path

from fetch_source import fetch
from rights_policy import notices, validate_source

ROOT = Path(__file__).resolve().parent


def audit(manifest, sources, statistics):
    decisions = {}
    for source_id, source in sources.items():
        approved = manifest.get("approvedSources", {}).get(source_id)
        scope = statistics.get(source_id, {}).get("deduplicated_records", 0)
        try:
            if not approved:
                raise ValueError(source["releaseExclusionReason"])
            validate_source(source_id, approved)
            if any(approved.get(key) != source.get(key) for key in ("url", "version", "sha256", "licenseEvidence", "licenseEvidenceSHA256")):
                raise ValueError("Approval does not cover the locked source and evidence snapshots")
        except ValueError as error:
            decisions[source_id] = {"status": "excluded", "candidate_records": scope, "reason": str(error)}
        else:
            decisions[source_id] = {"status": "source-approved", "candidate_records": scope}
    return decisions


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--evidence-dir", type=Path)
    parser.add_argument("--statistics", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--notices", type=Path, required=True)
    args = parser.parse_args()
    records = json.loads((ROOT / "sources.lock.json").read_text(encoding="utf-8"))
    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    statistics = json.loads(args.statistics.read_text(encoding="utf-8"))["sources"]
    approved = manifest.get("approvedSources", {})
    for source_id, source in approved.items():
        validate_source(source_id, source)
        if source["licenseId"] != "ORIGINAL-RIGHTS-CLEARED" and source_id not in records:
            parser.error(f"Third-party source is not in the pinned ledger: {source_id}")
    decisions = audit(manifest, records, statistics)
    if any(decisions.get(key, {}).get("status") == "excluded" for key in approved):
        parser.error("An approved source does not match its locked snapshot")
    if args.evidence_dir:
        for source_id, source in records.items():
            fetch({
                "filename": source["licenseEvidenceSHA256"],
                "url": source.get("licenseEvidenceFetchURL", source["licenseEvidence"]),
                "sha256": source["licenseEvidenceSHA256"],
                "bytes": source["licenseEvidenceBytes"],
            }, args.evidence_dir)
    args.report.write_text(json.dumps(decisions, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    args.notices.write_text(json.dumps(notices(approved), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
