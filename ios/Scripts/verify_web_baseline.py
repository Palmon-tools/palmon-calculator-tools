#!/usr/bin/env python3
"""Regenerate the current checkout's calculators in isolation and run JS smoke tests."""
import argparse
import pathlib
import shutil
import subprocess
import sys
import tempfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--source", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parents[2])
args = parser.parse_args()
source = args.source.resolve()
scripts = pathlib.Path(__file__).resolve().parent
items = [
    ("build_calculator.py", "techtrees_final.json", "techtrees_calculator.html"),
    ("build_building_calculator.py", "buildings_final.json", "buildings_calculator.html"),
    ("build_fates_calculator.py", "fates_final.json", "fates_calculator.html"),
]
with tempfile.TemporaryDirectory(prefix="palmon-web-baseline-") as workdir:
    work = pathlib.Path(workdir)
    for generator, catalog, html in items:
        for name in (generator, catalog):
            shutil.copyfile(source / name, work / name)
        subprocess.run([sys.executable, generator], cwd=work, check=True)
        if (work / html).read_bytes() != (source / html).read_bytes():
            raise SystemExit(f"Generated output differs from checked-in {html}")
        print(f"PASS byte-identical: {html}", flush=True)
    subprocess.run(["node", str(scripts / "web_smoke.cjs")], cwd=work, check=True)
