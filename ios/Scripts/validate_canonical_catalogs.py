#!/usr/bin/env python3
"""Independent source-data checks (not a substitute for the native decoder test)."""
import argparse
import hashlib
import json
from pathlib import Path
from decimal import Decimal
from collections import Counter

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--source", type=Path, default=Path(__file__).resolve().parents[2])
args = p.parse_args()
names = ("techtrees_final.json", "buildings_final.json", "fates_final.json")
raw = [(args.source / name).read_bytes() for name in names]
t, b, f = [json.loads(data, parse_float=Decimal) for data in raw]
trees, buildings, fates = t["trees"], b["buildings"], f["fates"]
techs = [x for tree in trees for x in tree["techs"]]
tech_levels = [l for tech in techs for l in tech["levels"]]
building_levels = [l for building in buildings for l in building["levels"]]
fate_levels = [l for fate in fates for l in fate["levels"]]

def unique(items):
    items = list(items)
    assert len(items) == len(set(items)), "duplicate identifier"

unique(x["name_key"] for x in trees)
unique(x["index"] for x in trees)
unique(x["name_key"] for x in techs)
unique(l["id"] for l in tech_levels)
unique(x["name_key"] for x in buildings)
unique(x["build_type"] for x in buildings)
assert {x["group"] for x in fates} == set(range(4,40)) and all(not x["hidden"] for x in fates), "Expected exactly the 36 available achievements"
unique(x["group"] for x in fates)
unique(x["name"] for x in fates)
tech_by_key = {x["name_key"]: {l["level"] for l in x["levels"]} for x in techs}
building_by_key = {x["name_key"]: {l["level"] for l in x["levels"]} for x in buildings}
fate_by_name = {x["name"]: {l["stage"] for l in x["levels"]} for x in fates}
for tree in trees:
    assert tree["tech_count"] == len(tree["techs"])
    for q in tree["unlock_buildings_any_of"]:
        assert q["at_level"] in building_by_key[q["name_key"]]
for tech in techs:
    assert [l["level"] for l in tech["levels"]] == list(range(tech["max_level"] + 1))
    for l in tech["levels"]:
        assert all(q["at_level"] in tech_by_key[q["name_key"]] for q in l["prerequisite_techs"])
        for field, length in [("tech_buff", 2), ("queue_buff", 3)]:
            v = l[field]
            assert v == {} or isinstance(v, list) and all(len(row) == length and all(type(n) is int for n in row) for row in v)
for building in buildings:
    ls = building["levels"]
    unique(l["level"] for l in ls)
    unique(l["level_label"] for l in ls)
    assert ls == sorted(ls, key=lambda l: l["level"])
    assert ls[-1]["level"] == building["max_level"]
for l in tech_levels + building_levels:
    assert l["up_time_seconds"] >= 0 and l["power"] >= 0
    assert all(k and type(v) is int and 0 <= v < 2**63 for k, v in l["cost"].items())
    assert all(q["at_level"] in building_by_key[q["name_key"]] for q in l["prerequisite_buildings"])
for fate in fates:
    assert [l["quality"] for l in fate["levels"]] == list(range(1, 7))
    assert [l["stage"] for l in fate["levels"]] == ["I", "II", "III", "IV", "V", "VI"]
    for q in [fate["requires_fate"]] + [l["requires_fate"] for l in fate["levels"]]:
        if q:
            assert q["stage"] in fate_by_name[q["name"]]
    for l in fate["levels"]:
        assert l["power"] >= 0
        if l["upgrade_cost"]:
            assert l["upgrade_cost"]["item"] and l["upgrade_cost"]["count"] >= 0
excluded = {"Generator", "Brick Kiln", "Super Brick Kiln", "Holy Tower", "Mithril Workshop", "Super Mithril Workshop", "Storehouse", "Guild Hall"}
slots = {3: 4, 8: 7, 9: 4, 12: 4, 13: 4, 14: 4, 58: 4, 59: 4, 69: 4}
enabled = [x for x in buildings if x["display_name"] not in excluded]
result = dict(trees=len(trees), technologies=len(techs), technology_levels=len(tech_levels), building_types=len(buildings),
              building_levels=len(building_levels), enabled_building_types=len(enabled),
              building_instances=sum(slots.get(x["build_type"], 1) for x in enabled),
              fates=len(fates), visible_fates=sum(not x["hidden"] for x in fates), fate_levels=len(fate_levels),
              max_cost=max(v for l in tech_levels + building_levels for v in l["cost"].values()))
print(json.dumps({"summary":result,"sha256":{n:hashlib.sha256(d).hexdigest() for n,d in zip(names,raw)}}, indent=2))
