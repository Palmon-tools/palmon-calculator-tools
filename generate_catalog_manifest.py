#!/usr/bin/env python3
"""Generate a reviewed release manifest from an immutable, published Git commit.

Run from a clean Git checkout. Publish only after web/app parity and catalog checks.
This script does not perform any network requests or publish anything.
"""
import argparse
import hashlib
import json
import re
import subprocess
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("release", type=int)
parser.add_argument("commit", help="Full 40-character source commit already published on GitHub")
parser.add_argument("--output", type=Path, default=Path("catalog_manifest.json"))
args = parser.parse_args()
if not 0 < args.release < 2**63 - 1 or not re.fullmatch(r"[0-9a-f]{40}", args.commit):
    parser.error("Use a positive release and full lowercase Git commit SHA")
if args.output.exists():
    old = json.loads(args.output.read_text())
    if args.release <= old["release"]:
        parser.error("Release must increase; never reassign an existing release")
files = []
for name in ("techtrees_final.json", "buildings_final.json", "fates_final.json"):
    data = subprocess.check_output(["git", "show", f"{args.commit}:{name}"])
    json.loads(data)
    files.append({"name": name, "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()})
if sum(f["bytes"] for f in files) > 16 * 1024 * 1024:
    parser.error("Release exceeds app limit; update app before publishing")
manifest = {"schema": 1, "release": args.release, "sourceCommit": args.commit, "files": files}
args.output.write_text(json.dumps(manifest, indent=2) + "\n")
print(f"Generated release {args.release}; review and commit to main after validation.")
