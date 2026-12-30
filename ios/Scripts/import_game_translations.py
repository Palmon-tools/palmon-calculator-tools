#!/usr/bin/env python3
"""Import the repository's game-provided translation table into native strings.

Only game display labels change; canonical calculation/progress data is untouched.
Run after changing translations.json. Existing manually translated named resources
are retained because the source file contains no resource section.
"""
import argparse
import json
import re
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--source", type=Path, default=Path(__file__).resolve().parents[2])
parser.add_argument("--translations", type=Path)
args = parser.parse_args()
source = args.source
tr = json.loads((args.translations or source / "translations.json").read_text())
app = Path(__file__).resolve().parents[1] / "App" / "Resources"
trees = json.loads((source / "techtrees_final.json").read_text())["trees"]
techs = [x for t in trees for x in t["techs"]]
buildings = json.loads((source / "buildings_final.json").read_text())["buildings"]
fates = json.loads((source / "fates_final.json").read_text())["fates"]
locales = {"en":"en","de":"de","ja":"ja","ko":"ko","zh-Hans":"zh_CN","zh-Hant":"zh_TW","th":"th"}
# Source names as aliases for prereqs/stats; exact source IDs for entities.
aliases = {}
ids = {}
for section, items in [("tech_trees",trees),("techs",techs),("buildings",buildings)]:
    for item in items:
        key = item["name_key"]
        values = tr[section][key]
        assert values["en"] == item["display_name"], (section, key)
        ids[key] = values
        # Alias is retained for legacy callers; all entity UI uses exact IDs.
        aliases.setdefault(item["display_name"], values)
for f in fates:
    key = tr["achievement_groups"][str(f["group"])]
    values = tr["achievements"][key]
    assert values["en"] == f["name"]
    ids["fate_group_" + str(f["group"])] = values
    aliases[f["name"]] = values
    for hero in f["heroes"]:
        key = "hero_name_" + str(hero["id"] % 10000)
        vals = tr["palmons"][key]
        assert vals["en"] == hero["name"], (key, hero["name"])
        ids["hero_" + str(hero["id"])] = vals
for key, values in tr["achievement_stages"].items():
    ids[key] = values
for values in tr["achievement_stats"].values():
    # The canonical calculator groups by English stat name; duplicate source
    # keys must have identical localized texts in all supported languages.
    old = aliases.get(values["en"])
    assert old is None or all(old[l] == values[l] for l in locales.values()), values["en"]
    aliases[values["en"]] = values
for f in fates:
    for l in f["levels"]:
        assert all(s["name"] in aliases for s in l["stats"])
pattern = re.compile(r'^("(?:[^"\\]|\\.)*")\s*=\s*("(?:[^"\\]|\\.)*");\s*$')
for locale, lang in locales.items():
    p = app / (locale + ".lproj") / "Localizable.strings"
    text = p.read_text()
    lines = []
    for line in text.splitlines():
        match = pattern.fullmatch(line)
        if match:
            key, value = map(json.loads, match.groups())
            if key.startswith("game.id."):
                continue
            if key.startswith("game.") and key[5:] in aliases:
                value = aliases[key[5:]][lang]
                line = json.dumps(key,ensure_ascii=False)+" = "+json.dumps(value,ensure_ascii=False)+";"
        if line.startswith("/* Game-provided identifiers"):
            continue
        lines.append(line)
    out = "\n".join(lines).rstrip() + "\n\n/* Game-provided identifiers, generated from translations.json. */\n"
    for key, values in sorted(ids.items()):
        out += json.dumps("game.id."+key,ensure_ascii=False)+" = "+json.dumps(values[lang],ensure_ascii=False)+";\n"
    p.write_text(out)
    print(f"{locale}: {len(ids)} stable game identifiers, {len(aliases)} source-name aliases; source fallback entries {len(tr['meta']['fallbacks'].get(lang, []))}")
