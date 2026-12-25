#!/usr/bin/env python3
"""Check M4.1 source-name coverage and icon references without Xcode."""
import argparse
import json
import re
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--source", type=Path, default=Path(__file__).resolve().parents[2])
parser.add_argument("--translations", type=Path, help="Override source translation table path")
parser.add_argument("--icon-list", type=Path, help="Optional verified Git tree path listing instead of local PNGs")
args = parser.parse_args()
source = args.source
app = Path(__file__).resolve().parents[1] / "App"
trees = json.loads((source / "techtrees_final.json").read_text())["trees"]
techs = [tech for tree in trees for tech in tree["techs"]]
buildings = json.loads((source / "buildings_final.json").read_text())["buildings"]
fates = json.loads((source / "fates_final.json").read_text())["fates"]
heroes = [hero for fate in fates for hero in fate["heroes"]]
expected = {entry["display_name"] for entry in trees + techs + buildings}
expected |= {fate["name"] for fate in fates}
expected |= {stat["name"] for fate in fates for level in fate["levels"] for stat in level["stats"]}
expected |= {key for entry in techs + buildings for level in entry["levels"] for key in level["cost"] if not key.startswith("resource_")}
expected |= {level["upgrade_cost"]["item"] for fate in fates for level in fate["levels"] if level["upgrade_cost"]}
expected.add("Pharaoh Coin")
pattern = re.compile(r'^("(?:[^"\\]|\\.)*")\s*=\s*("(?:[^"\\]|\\.)*");\s*$')
reference = None
tr = json.loads((args.translations or source / "translations.json").read_text())
official = {}
for section, items in (("tech_trees", trees), ("techs", techs), ("buildings", buildings)):
    for entry in items:
        official[entry["name_key"]] = tr[section][entry["name_key"]]
for f in fates:
    official["fate_group_" + str(f["group"])] = tr["achievements"][tr["achievement_groups"][str(f["group"])]]
for hero in heroes:
    official["hero_" + str(hero["id"])] = tr["palmons"]["hero_name_" + str(hero["id"] % 10000)]
official.update(tr["achievement_stages"])
source_lang = {"zh-Hans":"zh_CN", "zh-Hant":"zh_TW"}
stat_translations = {v["en"]:v for v in tr["achievement_stats"].values()}

for locale in ("en", "de", "ja", "ko", "zh-Hans", "zh-Hant", "th"):
    entries = {}
    for line in (app / "Resources" / (locale + ".lproj") / "Localizable.strings").read_text().splitlines():
        if not line.strip() or line.lstrip().startswith(("/*", "//")): continue
        match = pattern.fullmatch(line)
        assert match, (locale, line)
        key, value = map(json.loads, match.groups())
        assert key not in entries and value, (locale, key)
        entries[key] = value
    game_keys = {key[5:] for key in entries if key.startswith("game.") and not key.startswith("game.id.")}
    assert game_keys == expected, (locale, expected - game_keys, game_keys - expected)
    lang = source_lang.get(locale, locale)
    assert {key[8:] for key in entries if key.startswith("game.id.")} == set(official)
    for key, values in official.items():
        assert entries["game.id." + key] == values[lang], (locale, key)
    for key, values in stat_translations.items():
        if key in expected:
            assert entries["game." + key] == values[lang], (locale, key)
    if locale == "en":
        assert all(entries["game." + name] == name for name in expected)
        reference = set(entries)
    else:
        assert set(entries) == reference, locale
    print(f"PASS {locale}: {len(entries)} keys, {len(game_keys)} canonical game names, {len(official)} exact game IDs")
if args.icon_list:
    available = set(args.icon_list.read_text().splitlines())
else:
    available = {str(path.relative_to(source)) for folder in ("tech_icons", "building_icons", "palmon_icons") for path in (source / folder).glob("*.png")}
for label, refs in (
    ("research trees", [f"tech_icons/{Path(t['icon_sprite_path']).name}.png" for t in trees]),
    ("technologies", [f"tech_icons/{Path(t['icon_sprite_path']).name}.png" for t in techs]),
    ("buildings", [f"building_icons/{Path(b['icon_sprite_path']).name}.png" for b in buildings]),
    ("required Palmon", [f"palmon_icons/{h['id']}.png" for h in heroes]),
):
    assert set(refs) <= available, (label, set(refs) - available)
    print(f"PASS {label}: {len(refs)} references")
project = (app.parent / "PalmonTools.xcodeproj" / "project.pbxproj").read_text()
objects = set(re.findall(r"^\s*(A[0-9A-F]{23})\s*=", project, re.M))
assert set(re.findall(r"\bA[0-9A-F]{23}\b", project)) <= objects
for folder in ("tech_icons", "building_icons", "palmon_icons"):
    assert f'path = "../{folder}"; sourceTree = SOURCE_ROOT;' in project
assert "CatalogPresentation.swift" in project
print(f"PASS Xcode project references: {len(objects)} object IDs")
