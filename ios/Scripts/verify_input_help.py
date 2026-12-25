#!/usr/bin/env python3
"""Check all help topics, seven translations and optional screenshot names."""
import re
import json
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
ios = root / "ios"
langs = ("en", "de", "ja", "ko", "zh-Hans", "zh-Hant", "th")
core = (ios / "Packages/PalmonCore/Sources/PalmonCore/AppLanguage.swift").read_text()
section = core.split("public enum InputHelpTopic")[1].split("public var localizationKey")[0]
topics = {name.strip() for line in section.splitlines() if line.strip().startswith("case ")
          for name in line.strip()[5:].split(",")}
assert topics
expected = {"help." + name for name in topics}
all_keys = None
for lang in langs:
    text = (ios / f"App/Resources/{lang}.lproj/Localizable.strings").read_text()
    keys = re.findall(r'^"((?:[^"\\]|\\.)*)"\s*=', text, re.M)
    assert len(keys) == len(set(keys)), f"duplicate keys in {lang}"
    values = dict(re.findall(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";', text, re.M))
    actual = {name for name in keys if name.startswith("help.")}
    assert actual == expected, f"{lang}: missing {expected-actual}, extra {actual-expected}"
    assert all(values.get(key, "").strip() for key in expected), f"{lang}: empty help text"
    if all_keys is None:
        all_keys = set(keys)
    assert set(keys) == all_keys, f"{lang}: localized key mismatch"
    print(f"{lang}: {len(actual)} nonempty help topics, {len(keys)} total keys")
app = "\n".join(p.read_text() for p in (ios / "App").glob("*.swift"))
assert all(re.search(r"\." + topic + r"\b", app) for topic in topics), "Unused help topic"
folder = root / "help_screenshots"
mapping = json.loads((folder / "topics.json").read_text())
assert set(mapping) <= topics
assert set(topics)-set(mapping) == {"sanctumResearch", "sanctumBuilding", "squad4", "developmentResearchCost", "developmentResearchSpeed", "guildDuel", "adeptAcademic", "developmentBuildingCost", "developmentBuildingSpeed", "masterMason", "totalSpeed", "flatTime"}
expected_images = {f"S{i}.jpg" for i in range(1,18) if i not in (9,15)} | {"S4-2.jpg","S5-2.jpg"}
assert {name for names in mapping.values() for name in names} == expected_images
assert {p.name for p in folder.glob("*.jpg")} == expected_images
for name in expected_images:
    data = (folder / name).read_bytes()
    assert data.startswith(b"\xff\xd8") and data.endswith(b"\xff\xd9"), f"Invalid JPEG: {name}"
    assert len(data) < 200_000, f"Unexpectedly large screenshot: {name}"
assert all(1 <= len(names) <= 3 and len(set(names)) == len(names) for names in mapping.values())
subprocess.run([sys.executable, str(ios / "Scripts/generate_web_help.py"), "--check"], check=True)
for page in ("techtrees_calculator.html", "buildings_calculator.html", "fates_calculator.html"):
    assert (root / page).read_text().count("<script src='help_content.js' defer></script>") == 1
print(f"Verified {len(topics)} topics, {len(langs)} languages, {len(expected_images)} shared screenshots, {len(topics)-len(mapping)} text-only topics.")
