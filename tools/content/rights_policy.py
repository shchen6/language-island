"""Shared fail-closed policy for commercial dictionary sources."""
import hashlib
import json
import os
from pathlib import Path
import re
from urllib.parse import urlsplit

REQUIRED_RIGHTS = (
    "freeAccess", "commercialUse", "modification", "offlineRedistribution", "obligationsFulfillable",
)
RELEASE_LICENSES = {"PUBLIC-DOMAIN", "CC0-1.0", "CC-BY-4.0", "ORIGINAL-RIGHTS-CLEARED"}
TEXT_FIELDS = (
    "upstreamProject", "author", "url", "version", "license", "licenseEvidence",
    "distribution", "dataScope", "rightsReview", "rightsChainReview", "legalReview",
    "attribution", "obligations", "modifications", "trademarkReview", "privacyReview", "territoriesReview",
)


def validate_source(source_id, source):
    if source.get("commercialUseApproved") is not True:
        raise ValueError(f"Source approval missing for {source_id}")
    if source.get("licenseId") not in RELEASE_LICENSES:
        raise ValueError(f"License is excluded or needs separate review for {source_id}")
    for field in TEXT_FIELDS:
        if not isinstance(source.get(field), str) or not source[field].strip():
            raise ValueError(f"Missing {field} for {source_id}")
    if source["license"] != source["licenseId"]:
        raise ValueError(f"License text identifier differs from the approved license for {source_id}")
    for field in ("url", "licenseEvidence"):
        url = urlsplit(source[field])
        if url.scheme != "https" or not url.hostname or url.username or url.password:
            raise ValueError(f"Invalid HTTPS {field} for {source_id}")
    for field in ("sha256", "licenseEvidenceSHA256"):
        if not re.fullmatch(r"[a-f0-9]{64}", str(source.get(field))):
            raise ValueError(f"Invalid {field} for {source_id}")
    verified = source.get("verifiedRights", {})
    for right in REQUIRED_RIGHTS:
        if verified.get(right) is not True:
            raise ValueError(f"Unverified {right} for {source_id}")


def check_ledger(sources):
    ledger = json.loads(Path(__file__).with_name("sources.lock.json").read_text(encoding="utf-8"))
    snapshot_fields = ("url", "version", "sha256", "licenseEvidence", "licenseEvidenceSHA256")
    for source_id, source in sources.items():
        if source["licenseId"] == "ORIGINAL-RIGHTS-CLEARED" and source_id not in ledger:
            continue
        locked = ledger.get(source_id)
        if not locked or any(source[field] != locked[field] for field in snapshot_fields):
            raise ValueError(f"Approval does not match the pinned source and evidence: {source_id}")


def verify_evidence_files(sources):
    directory = os.environ.get("CONTENT_RIGHTS_EVIDENCE_DIR")
    if not directory:
        raise ValueError("CONTENT_RIGHTS_EVIDENCE_DIR is required for Release")
    for source in sources.values():
        digest = source["licenseEvidenceSHA256"]
        path = Path(directory) / digest
        with path.open("rb") as stream:
            if hashlib.sha256(stream.read()).hexdigest() != digest:
                raise ValueError(f"License evidence SHA-256 mismatch: {path.name}")


def notices(sources):
    return [
        {
            "id": source_id, "project": source["upstreamProject"], "author": source["author"],
            "version": source["version"], "url": source["url"], "license": source["licenseId"],
            "licenseEvidence": source["licenseEvidence"], "attribution": source["attribution"],
            "obligations": source["obligations"], "modifications": source["modifications"],
            "distribution": source["distribution"], "scope": source["dataScope"],
        }
        for source_id, source in sorted(sources.items())
        if source["licenseId"] != "ORIGINAL-RIGHTS-CLEARED"
    ]
