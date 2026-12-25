#!/usr/bin/env python3
"""Check all help topics, seven translations and optional screenshot names."""
import re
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
allowed = {f"{topic}-{i}.png" for topic in topics for i in range(1, 4)}
allowed |= {f"{topic}-{lang}-{i}.png" for topic in topics for lang in langs for i in range(1, 4)}
folder = root / "help_screenshots"
images = list(folder.glob("*.png"))
assert all(p.name in allowed for p in images), "Unexpected screenshot filename"
assert all(p.read_bytes()[:8] == b"\x89PNG\r\n\x1a\n" for p in images), "Invalid PNG signature"
print(f"Verified {len(topics)} topics, {len(langs)} languages, {len(images)} optional screenshots.")
