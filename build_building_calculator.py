#!/usr/bin/env python3
"""
Build an interactive HTML calculator for BUILDING upgrades: enter your CURRENT
level for every building, it sums up how much Gold/Lumber/Steel/Electricity and
how much time is still needed to bring everything to max level.

Reads buildings_final.json (display names merged in) if present, else falls
back to buildings_v2.json (raw name_keys). Data is embedded directly into the
HTML so it works by double-click, no server needed.

Output: buildings_calculator.html
"""
from __future__ import annotations
import json, html
from pathlib import Path

ROOT = Path(__file__).parent
SRC = ROOT / "buildings_final.json"
if not SRC.exists():
    SRC = ROOT / "buildings_v2.json"
BD = json.loads(SRC.read_text(encoding="utf-8"))
ICON_DIR = "building_icons"
EXCLUDED_BUILDINGS = {"Generator", "Brick Kiln", "Super Brick Kiln", "Holy Tower", "Mithril Workshop", "Super Mithril Workshop", "Storehouse", "Guild Hall"}
BD["buildings"] = [b for b in BD["buildings"] if b.get("display_name") not in EXCLUDED_BUILDINGS]
# Number of build slots per build_type (game data: home_building rows per build_type_id); every slot is
# its own building with its own level, so each gets its own tile. Types not listed have exactly one slot.
SLOT_COUNTS = {3: 4, 8: 7, 9: 4, 12: 4, 13: 4, 14: 4, 58: 4, 59: 4, 69: 4}


def slot_key(name_key: str, idx: int) -> str:
    # Slot 1 keeps the plain key so levels saved before multi-slot support still load.
    return name_key if idx == 1 else f"{name_key}#{idx}"

CSS = """
* { box-sizing: border-box; margin: 0; padding: 0; font-family: system-ui, sans-serif; }
body { background: #1a1a1e; color: #ddd; padding: 24px; }
.site-header { display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 4px; }
.back-btn { display: inline-block; padding: 8px 14px; background: #2a2a30; color: #ddd; border: 1px solid #444; border-radius: 4px; text-decoration: none; font-size: 13px; font-weight: 600; }
.back-btn:hover { background: #3a3a42; color: #fff; }
.site-brand { text-align: center; }
.site-logo { width: 56px; height: 56px; object-fit: contain; display: block; margin: 0 auto 4px; opacity: 0.9; }
.site-credit { font-size: 11px; color: #888; }
h1 { color: #fff; margin-bottom: 6px; }
.meta { color: #888; font-size: 13px; margin-bottom: 20px; }
.grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(220px, 1fr)); gap: 12px; margin-top: 12px; }
.tile { background: #2a2a30; border: 1px solid #3a3a42; border-radius: 8px; padding: 10px; }
.tile.done { border-color: #34d399; }
.tile img { width: 56px; height: 56px; object-fit: contain; background: #16161a; border-radius: 4px; float: left; margin-right: 8px; }
.tile img.missing { display: flex; align-items: center; justify-content: center; color: #666; font-size: 9px; text-align: center; }
.tile .name { font-size: 13px; font-weight: 600; color: #fff; }
.tile .meta-line { font-size: 10px; color: #888; }
.tile .lvl-row { clear: both; padding-top: 8px; display: flex; align-items: center; gap: 6px; }
.tile .lvl-row label { font-size: 11px; color: #999; }
.tile .lvl-row.target-row { padding-top: 4px; }
.tile .lvl-row input, .tile .tgt-input { width: 55px; padding: 4px 6px; background: #16161a; border: 1px solid #444; border-radius: 4px; color: #fff; font-size: 13px; }
.tile .tgt-step, .tile .lvl-step { width: 26px; height: 26px; padding: 0; background: #16161a; border: 1px solid #444; border-radius: 4px; color: #fff; font-size: 15px; line-height: 1; cursor: pointer; }
.tile .lvl-step:hover, .tile .tgt-step:hover { background: #2a2a32; }
.tile .remaining { margin-top: 6px; font-size: 11px; line-height: 1.5; }
.tile .remaining .row0 { color: #6ee7b7; }
.res-gold { color: #fbbf24; } .res-lumber { color: #a78bfa; } .res-steel { color: #94a3b8; }
.res-elec { color: #38bdf8; } .res-badge { color: #f472b6; } .res-time { color: #6ee7b7; }
.tile .details-toggle { margin-top: 8px; background: none; border: 1px solid #444; color: #9ca3af; font-size: 10px; padding: 3px 8px; width: auto; border-radius: 4px; }
.tile .details-toggle:hover { background: #333; }
.tile .level-breakdown { margin-top: 8px; border-top: 1px solid #3a3a42; padding-top: 6px; display: none; max-height: 260px; overflow-y: auto; }
.tile .level-breakdown.open { display: block; }
.level-row { font-size: 10.5px; padding: 4px 0; border-bottom: 1px solid #303038; }
.level-row .lvl-num { color: #fff; font-weight: 700; }
.level-row .req { color: #f59e0b; font-size: 10px; margin-top: 2px; }
.level-row .res-line { display: inline-block; margin-right: 8px; }
.controls { background: #1a1a1e; padding: 10px 0; margin-bottom: 12px; border-bottom: 1px solid #333; }
button { padding: 8px 16px; background: #6ee7b7; color: #111; border: none; border-radius: 4px; cursor: pointer; font-weight: 600; margin-right: 8px; margin-top: 6px; }
button:hover { background: #34d399; }
button.secondary { background: #444; color: #ddd; }
.totals { display: flex; flex-wrap: wrap; gap: 18px; font-size: 20px; font-weight: 700; margin: 10px 0; }
.totals div span.label { display: block; font-size: 11px; font-weight: 400; color: #888; }
.totals div span.raw { display: block; font-size: 10px; font-weight: 400; color: #666; }
.modifiers { background: #24242a; border: 1px solid #3a3a42; border-radius: 6px; padding: 10px 14px; margin: 10px 0; font-size: 13px; }
.modifiers h3 { color: #fbbf24; font-size: 13px; margin-bottom: 8px; }
.modifiers label { display: inline-flex; align-items: center; gap: 6px; margin-right: 18px; margin-bottom: 6px; color: #ccc; }
.modifiers select, .modifiers input[type=number] { background: #16161a; border: 1px solid #444; border-radius: 4px; color: #fff; padding: 3px 6px; }
.modifiers .note { color: #888; font-size: 11px; margin-top: 4px; }

@media (max-width: 640px) {
  body { padding: 10px; }
  h1 { font-size: 18px; }
  .grid { grid-template-columns: repeat(auto-fill, minmax(140px, 1fr)); gap: 8px; }
  .tile { padding: 8px; }
  .tile img { width: 40px; height: 40px; margin-right: 6px; }
  .tile .name { font-size: 12px; }
  .tile .lvl-row input, .tile .tgt-input { width: 44px; font-size: 16px; }
  .tile .lvl-step, .tile .tgt-step { width: 32px; height: 32px; font-size: 18px; }
  .totals { font-size: 15px; gap: 10px; }
  .modifiers label { display: flex; margin-right: 0; width: 100%; }
  .modifiers select, .modifiers input[type=number], .modifiers input[type=text] { flex: 1; min-width: 0; font-size: 16px; }
  button { padding: 10px 14px; font-size: 14px; margin-bottom: 6px; width: 100%; }
  .tile .details-toggle { width: 100%; padding: 6px; }
  .tile .level-breakdown { max-height: 200px; }
  .site-header { margin-bottom: 8px; }
  .site-logo { width: 40px; height: 40px; }
}
"""

JS_TEMPLATE = """
const LS_KEY = 'palmon_building_levels_v1';
const LS_KEY_MOD = 'palmon_building_modifiers_v1';
const LS_KEY_TARGETS = 'palmon_building_targets_v1';
const DATA = __DATA__;
// Extra build slots (e.g. Armigo Hut 2-4) share the level data of slot 1 but keep their own saved level.
for (const [slotKey, baseKey] of Object.entries(DATA.instanceOf || {})) DATA.buildingByKey[slotKey] = DATA.buildingByKey[baseKey];

// Snaps a level to the highest level that really exists for this building (e.g. 30.1 on a building
// without sub-stages becomes 30), so bad input or imports cannot produce phantom levels.
function snapLevel(key, value) {
  const building = DATA.buildingByKey[key];
  let v = parseFloat(value);
  if (!building || isNaN(v) || v <= 0) return 0;
  let best = 0;
  for (const l of building.levels) if (l.level !== 0 && l.level <= v + 1e-9 && l.level > best) best = l.level;
  return best;
}
function sanitizeLevels(raw) {
  const clean = {};
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return clean;
  for (const [key, val] of Object.entries(raw)) {
    if (!DATA.buildingByKey[key]) continue;
    clean[key] = snapLevel(key, val);
  }
  return clean;
}
function loadLevels() {
  try { return sanitizeLevels(JSON.parse(localStorage.getItem(LS_KEY) || '{}')); }
  catch(e) { return {}; }
}
function saveLevels(store) {
  localStorage.setItem(LS_KEY, JSON.stringify(store));
}
// Per-building target level (default 35, capped at the building's max level) so intermediate goals can be calculated.
const DEFAULT_TARGET = 35;
function defaultTarget(key) {
  const building = DATA.buildingByKey[key];
  return building ? snapLevel(key, Math.min(DEFAULT_TARGET, building.max_level)) : 0;
}
function sanitizeTargets(raw) {
  const clean = {};
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return clean;
  for (const [key, val] of Object.entries(raw)) {
    if (!DATA.buildingByKey[key]) continue;
    clean[key] = snapLevel(key, Math.min(parseFloat(val), DATA.buildingByKey[key].max_level));
  }
  return clean;
}
function loadTargets() {
  try { return sanitizeTargets(JSON.parse(localStorage.getItem(LS_KEY_TARGETS) || '{}')); }
  catch(e) { return {}; }
}
function saveTargets(store) {
  localStorage.setItem(LS_KEY_TARGETS, JSON.stringify(store));
}
function targetFor(targets, key) {
  return key in targets ? targets[key] : defaultTarget(key);
}
function loadModifiers() {
  const defaults = { title: 0, constructionAid: 0, vip: 0, lifetimePass: false, monthlyPass: false, builderClassPct: 0, masterBuilderPct: 0, builderPassionMin: 0, palmonBuildMin: 0, guildOfficialPct: 0, sanctumPct: 0, allianceTechPct: 0, desertAdvEng: 0, desertAdvEng2: 0, desertAdvEng3: 0, desertExpansion: 0, desertExpansion2: 0, desertExpansion3: 0, desertSandcraft: 0, desertProspect: 0, desertOracle: 0, desertColossus: 0, desertBarracks: 0, desertCalculus: 0 };
  try { return { ...defaults, ...JSON.parse(localStorage.getItem(LS_KEY_MOD) || '{}') }; }
  catch(e) { return defaults; }
}
function saveModifiers(mod) {
  localStorage.setItem(LS_KEY_MOD, JSON.stringify(mod));
}

// The Tech calculator (same origin) stores current tech levels under this key — read it here to
// auto-detect the Development bonus from Precision Engineering / Efficient Construction I-IV
// instead of a manual "Development maxed" checkbox.
const TECH_LS_KEY = 'palmon_current_levels_v1';
const DEV_PRECISION_ENGINEERING_KEY = 'tech_name_new_100900_9_title';
const DEV_EFFICIENT_CONSTRUCTION_KEYS = ['tech_name_new_100100_1_title', 'tech_name_new_101600_16_title', 'tech_name_new_102300_23_title', 'tech_name_new_103000_30_title'];
const DEV_MASTER_MASON_KEY = 'new_tech_name_000014_name';
function loadTechLevels() {
  try { return JSON.parse(localStorage.getItem(TECH_LS_KEY) || '{}'); }
  catch(e) { return {}; }
}
// Development techs have 5 levels; coerce saved values so strings/null cannot concatenate or NaN.
function techLevel(techLevels, key) {
  const v = parseInt(techLevels[key], 10);
  return isNaN(v) ? 0 : Math.min(Math.max(v, 0), 5);
}
function fmtNum(n) { return n ? Math.round(n).toLocaleString('en-US') : '0'; }
function fmtTime(totalSeconds) {
  if (!totalSeconds) return '0s';
  let s = totalSeconds;
  const d = Math.floor(s / 86400); s -= d * 86400;
  const h = Math.floor(s / 3600); s -= h * 3600;
  const m = Math.floor(s / 60); s -= m * 60;
  const parts = [];
  if (d) parts.push(d + 'd');
  if (h) parts.push(h + 'h');
  if (m && !d) parts.push(m + 'm');
  if (!d && !h && !m) parts.push(Math.round(s) + 's');
  return parts.join(' ');
}

const RESOURCE_CLASS = { Gold: 'res-gold', Lumber: 'res-lumber', Steel: 'res-steel', Electricity: 'res-elec' };
function resClass(key) { return RESOURCE_CLASS[key.split('(')[0]] || 'res-badge'; }
const EXCLUDED_OVERVIEW_RESOURCES = [];
const RESOURCE_NAMES = { resource_42: 'Pharaoh Coin' };
function resLabel(key) { return RESOURCE_NAMES[key] || key; }

// remaining cost from (currentLevel+1) to targetLevel, inclusive
function remainingCost(building, currentLevel, targetLevel, fac) {
  const totals = {};
  const adjTotals = {};
  let time = 0;
  const levelTimes = [];
  for (const lvl of building.levels) {
    if (lvl.level <= currentLevel + 1e-9 || lvl.level > targetLevel + 1e-9 || lvl.level === 0) continue;
    for (const [k, v] of Object.entries(lvl.cost || {})) {
      totals[k] = (totals[k] || 0) + v;
      adjTotals[k] = (adjTotals[k] || 0) + adjustedCost(k, v, fac);
    }
    time += lvl.up_time_seconds || 0;
    levelTimes.push(lvl.up_time_seconds || 0);
  }
  return { totals, adjTotals, time, levelTimes };
}

// Desert tech "Advanced Engineering" (3 nodes) and "Building Expansion" (3 nodes) give buff 5301
// (tech_desert, +1% per level each, described as "Desert Building" speed). The client upgrade window (UIBuildUp)
// adds 5301 for EVERY building, but the server only applies it to desert buildings: verified in-game on Electric
// Totem 30-1 (window 1d22h31m36s at +264%, real timer after start matches +234%) and Armigo Hut 30-3.
const DESERT_GENERAL_KEYS = ['desertAdvEng', 'desertAdvEng2', 'desertAdvEng3', 'desertExpansion', 'desertExpansion2', 'desertExpansion3'];
function desertGeneralPct(mod) {
  return DESERT_GENERAL_KEYS.reduce((sum, k) => sum + (mod[k] || 0), 0);
}
// Each desert building (types 71..75) also has its own desert tech (buffs 5303/5313/5304/5305/5302,
// tech_desert desc: "Increases <building> upgrade speed").
const DESERT_SPECIFIC_MOD = { 71: 'desertSandcraft', 72: 'desertProspect', 73: 'desertOracle', 74: 'desertColossus', 75: 'desertBarracks' };
function desertSpecificPct(buildType, mod) {
  return DESERT_SPECIFIC_MOD[buildType] ? (mod[DESERT_SPECIFIC_MOD[buildType]] || 0) : 0;
}

// Game code (UIBuildUp.RushNeedOrBtn): max(0, floor(up_time / (1 + speed%)) - flat reduction), per level.
function levelTime(t, timeFactor, flatSeconds) {
  return Math.max(0, Math.floor(t * timeFactor) - flatSeconds);
}
function adjustedTimeFromLevels(levelTimes, timeFactor, flatSeconds) {
  return levelTimes.reduce((sum, t) => sum + levelTime(t, timeFactor, flatSeconds), 0);
}

// Game code (BuildData.GetResReduceByDrop): ceil(raw * (1 - discount/10000)) per level. Gold/Lumber/Steel
// use buffs 644/645/646; Pharaoh Coin (resource_42) only uses buff 5306 (desert tech "Build Calculus").
// Never applied to Electricity or pink materials (Mastery Sigil, Totem Essence, ...).
const isReducible = (k) => k.startsWith('Gold') || k.startsWith('Lumber') || k.startsWith('Steel');
function factorForResource(k, fac) {
  if (isReducible(k)) return fac.res;
  if (k === 'resource_42') return fac.coin;
  return 1;
}
function adjustedCost(k, v, fac) {
  const factor = factorForResource(k, fac);
  return factor === 1 ? v : Math.ceil(v * factor);
}

function fmtAdjustedResource(k, raw, adj) {
  const suffix = adj !== raw ? ` <span class="raw">(raw ${fmtNum(raw)})</span>` : '';
  return `<div class="${resClass(k)}">${resLabel(k)}: ${fmtNum(adj)}${suffix}</div>`;
}
function fmtAdjustedTime(raw, adj) {
  const suffix = adj !== raw ? ` <span class="raw">(raw ${fmtTime(raw)})</span>` : '';
  return `<div class="res-time">Time: ${fmtTime(adj)}${suffix}</div>`;
}

function renderTileRemaining(remaining, timeFactor, flatSeconds) {
  const entries = Object.entries(remaining.totals);
  if (!entries.length && !remaining.time) return   '<div class="row0">target level reached</div>';
  let html = entries.map(([k, v]) => fmtAdjustedResource(k, v, remaining.adjTotals[k])).join('');
  const adjTime = adjustedTimeFromLevels(remaining.levelTimes, timeFactor, flatSeconds);
  html += fmtAdjustedTime(remaining.time, adjTime);
  return html;
}

function renderLevelBreakdown(building, currentLevel, targetLevel, fac, timeFactor, flatSeconds) {
  const upcoming = building.levels.filter(lvl => lvl.level > currentLevel + 1e-9 && lvl.level <= targetLevel + 1e-9 && lvl.level !== 0);
  if (!upcoming.length) return '<div class="level-row">target level reached</div>';
  return upcoming.map(lvl => {
    const resLine = Object.entries(lvl.cost || {}).map(([k, v]) => {
      const adj = adjustedCost(k, v, fac);
      return `<span class="res-line ${resClass(k)}">${resLabel(k)}: ${fmtNum(adj)}</span>`;
    }).join('');
    const time = levelTime(lvl.up_time_seconds || 0, timeFactor, flatSeconds);
    const reqs = (lvl.prerequisite_buildings || []);
    const reqLine = reqs.length
      ? `<div class="req">Requires: ${reqs.map(r => `${r.display_name || r.name_key || ('build_type ' + r.build_type)} Lv.${r.at_level}`).join(', ')}</div>`
      : '';
    return `<div class="level-row"><span class="lvl-num">Lv.${lvl.level_label}</span> — ${resLine}<span class="res-time">Time: ${fmtTime(time)}</span>${reqLine}</div>`;
  }).join('');
}

function toggleDetails(btn) {
  const tile = btn.closest('.tile');
  const panel = tile.querySelector('.level-breakdown');
  const open = panel.classList.toggle('open');
  btn.textContent = open ? 'Hide level-by-level details \u25b2' : 'Show level-by-level details \u25bc';
}

function recalcAll() {
  const levels = loadLevels();
  const targets = loadTargets();
  const mod = loadModifiers();
  // Development's bonus is auto-detected from the Tech calculator's saved levels for Precision
  // Engineering (-0.5% resource cost per level, max 2.5% at level 5) and Efficient Construction I-IV
  // (+1% Building Speed per level each, max 20% total once all 4 are at level 5) instead of a manual
  // "Development maxed" checkbox.
  const techLevels = loadTechLevels();
  const devResourcePct = techLevel(techLevels, DEV_PRECISION_ENGINEERING_KEY) * 0.5;
  const devSpeedPct = DEV_EFFICIENT_CONSTRUCTION_KEYS.reduce((sum, k) => sum + techLevel(techLevels, k), 0) * 1;
  const resourceDiscountPct = devResourcePct + (mod.builderClassPct || 0);
  // Game: integer buff values (1/10000) summed, then 1 - sum/10000 — mirror that to get identical ceil results.
  const fac = {
    res: 1 - Math.round(resourceDiscountPct * 100) / 10000,
    coin: 1 - Math.round((mod.desertCalculus || 0) * 100) / 10000,
  };
  // Game code (UIBuildUp): addPer = buff 537 + Construction Aid (689) + Master Builder (715), summed
  // ADDITIVELY; time = up_time / (1 + addPer). Master Builder is a speed buff, not a time cut.
  const speedBonusSum = devSpeedPct + (mod.title || 0) + (mod.constructionAid || 0) + (mod.vip || 0)
    + (mod.lifetimePass ? 30 : 0) + (mod.monthlyPass ? 10 : 0) + (mod.guildOfficialPct || 0)
    + (mod.sanctumPct || 0) + (mod.allianceTechPct || 0) + (mod.masterBuilderPct || 0);
  const timeFactor = 1 / (1 + speedBonusSum / 100);
  const speedBonusPct = Math.round(speedBonusSum * 10) / 10;
  // Flat per-level reductions: Builder Class "Builder's Passion" (buff 708 BuildingTimeReduce, already in the
  // upgrade window) plus the Palmon bonuses and Development "Master Mason" (buff 557 ReduceBuildingTime,
  // 120 s per level), which the game subtracts on top (BuildData.GetBuffReduceTime).
  const masterMasonMin = techLevel(techLevels, DEV_MASTER_MASON_KEY) * 2;
  const flatSeconds = Math.round(((mod.builderPassionMin || 0) + (mod.palmonBuildMin || 0) + masterMasonMin) * 60);
  const grand = { totals: {}, adjTotals: {}, rawTime: 0, adjTime: 0 };

  const infoEl = document.getElementById('dev-computed');
  if (infoEl) {
    infoEl.textContent = `Auto-detected (from Tech calculator levels): Development bonus \u2192 -${devResourcePct.toFixed(1)}% Resource Cost, +${devSpeedPct.toFixed(1)}% Building Speed, Master Mason -${masterMasonMin} min per level`;
  }

  document.querySelectorAll('.tile[data-key]').forEach(tile => {
    const key = tile.dataset.key;
    const building = DATA.buildingByKey[key];
    const cur = levels[key] ?? 0;
    const target = targetFor(targets, key);
    const rem = remainingCost(building, cur, target, fac);
    const desertPct = DESERT_SPECIFIC_MOD[building.build_type]
      ? desertSpecificPct(building.build_type, mod) + desertGeneralPct(mod) : 0;
    const tf = desertPct ? 1 / (1 + (speedBonusSum + desertPct) / 100) : timeFactor;
    const adjTime = adjustedTimeFromLevels(rem.levelTimes, tf, flatSeconds);
    tile.querySelector('.remaining-slot').innerHTML = renderTileRemaining(rem, tf, flatSeconds);
    tile.classList.toggle('done', cur >= target);
    tile.querySelector('.level-breakdown').innerHTML = renderLevelBreakdown(building, cur, target, fac, tf, flatSeconds);

    for (const [k, v] of Object.entries(rem.totals)) {
      grand.totals[k] = (grand.totals[k] || 0) + v;
      grand.adjTotals[k] = (grand.adjTotals[k] || 0) + rem.adjTotals[k];
    }
    grand.rawTime += rem.time;
    grand.adjTime += adjTime;
  });

  const grandEl = document.getElementById('grand-totals');
  const order = ['Gold', 'Lumber', 'Steel', 'Electricity'];
  const otherKeys = Object.keys(grand.totals).filter(k => !order.includes(k) && !EXCLUDED_OVERVIEW_RESOURCES.includes(k));
  const allKeys = [...order.filter(k => k in grand.totals), ...otherKeys];
  grandEl.innerHTML = allKeys.map(k => {
    const raw = grand.totals[k];
    const adj = grand.adjTotals[k];
    const rawNote = (adj !== raw) ? `<span class="raw">raw: ${fmtNum(raw)}</span>` : '';
    return `<div><span class="${resClass(k)}">${fmtNum(adj)}</span><span class="label">${resLabel(k)}</span>${rawNote}</div>`;
  }).join('') + (() => {
    const rawTime = grand.rawTime;
    const adjTime = grand.adjTime;
    const rawNote = adjTime !== rawTime ? `<span class="raw">raw: ${fmtTime(rawTime)}</span>` : '';
    const flatNote = flatSeconds ? `, \u2212${fmtNum(flatSeconds / 60)} min per level` : '';
    return `<div><span class="res-time">${fmtTime(adjTime)}</span><span class="label">Total time (+${speedBonusPct}% building speed${flatNote})</span>${rawNote}</div>`;
  })();
}

function setLevel(key, value, max) {
  const levels = loadLevels();
  const v = snapLevel(key, Math.min(parseFloat(value), max));
  levels[key] = v;
  saveLevels(levels);
  return v;
}

// Step to the next/prev level that actually exists in this building's real level sequence
// (handles the 29 -> 30 -> 30.1..30.4 -> 31 stepping correctly across sub-stage boundaries).
function stepValue(store, key, dir, load, save) {
  const building = DATA.buildingByKey[key];
  const sequence = building.levels.map(l => l.level).filter(l => l !== 0).sort((a, b) => a - b);
  const levels = load();
  const current = store === 'target' ? targetFor(levels, key) : (levels[key] ?? 0);
  let next = current;
  if (dir > 0) {
    next = sequence.find(l => l > current + 1e-9);
    if (next === undefined) next = current;
  } else {
    const below = sequence.filter(l => l < current - 1e-9);
    next = below.length ? below[below.length - 1] : 0;
  }
  levels[key] = next;
  save(levels);
  return next;
}
function stepLevel(key, dir) { return stepValue('level', key, dir, loadLevels, saveLevels); }
function stepTarget(key, dir) { return stepValue('target', key, dir, loadTargets, saveTargets); }
function setTarget(key, value, max) {
  const targets = loadTargets();
  const v = snapLevel(key, Math.min(parseFloat(value), max));
  targets[key] = v;
  saveTargets(targets);
  return v;
}

function resetAll() {
  if (!confirm('Reset ALL current levels to 0 and all targets to the default?')) return;
  localStorage.removeItem(LS_KEY);
  localStorage.removeItem(LS_KEY_TARGETS);
  location.reload();
}
function maxAll() {
  if (!confirm('Set ALL buildings to their max level (nothing left to calculate)?')) return;
  const levels = {};
  for (const key in DATA.buildingByKey) levels[key] = DATA.buildingByKey[key].max_level;
  saveLevels(levels);
  location.reload();
}
function exportLevels() {
  const data = JSON.stringify({ ...loadLevels(), _targets: loadTargets() }, null, 2);
  const blob = new Blob([data], {type:'application/json'});
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url; a.download = 'current_building_levels.json';
  a.click();
  URL.revokeObjectURL(url);
}
function importLevels() {
  const inp = document.createElement('input');
  inp.type = 'file'; inp.accept = 'application/json';
  inp.onchange = (e) => {
    const f = e.target.files[0];
    if (!f) return;
    const rd = new FileReader();
    rd.onload = () => {
      try {
        const parsed = JSON.parse(rd.result);
        if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) throw new Error('expected an object of {building key: level}');
        const clean = sanitizeLevels(parsed);
        const cleanTargets = sanitizeTargets(parsed._targets);
        if (!Object.keys(clean).length && !Object.keys(cleanTargets).length && Object.keys(parsed).length) throw new Error('no known building levels found');
        saveLevels(clean);
        saveTargets(cleanTargets);
        location.reload();
      } catch(e) { alert('Bad file: ' + e); }
    };
    rd.readAsText(f);
  };
  inp.click();
}

document.addEventListener('DOMContentLoaded', () => {
  const levels = loadLevels();
  const targets = loadTargets();
  const mod = loadModifiers();
  document.getElementById('mod-title').value = mod.title;
  document.getElementById('mod-construction-aid').value = mod.constructionAid;
  document.getElementById('mod-vip').value = mod.vip;
  document.getElementById('mod-lifetime-pass').checked = mod.lifetimePass;
  document.getElementById('mod-monthly-pass').checked = mod.monthlyPass;
  document.getElementById('mod-builder-class').value = mod.builderClassPct;
  document.getElementById('mod-master-builder').value = mod.masterBuilderPct;
  document.getElementById('mod-builder-passion').value = mod.builderPassionMin;
  document.getElementById('mod-palmon-build').value = mod.palmonBuildMin;
  document.getElementById('mod-guild-official').value = mod.guildOfficialPct;
  document.getElementById('mod-sanctum').value = mod.sanctumPct;
  document.getElementById('mod-alliance-tech').value = mod.allianceTechPct;
  const DESERT_SELECTS = { 'mod-desert-adv-eng': 'desertAdvEng', 'mod-desert-adv-eng2': 'desertAdvEng2', 'mod-desert-adv-eng3': 'desertAdvEng3', 'mod-desert-expansion': 'desertExpansion', 'mod-desert-expansion2': 'desertExpansion2', 'mod-desert-expansion3': 'desertExpansion3', 'mod-desert-sandcraft': 'desertSandcraft', 'mod-desert-prospect': 'desertProspect', 'mod-desert-oracle': 'desertOracle', 'mod-desert-colossus': 'desertColossus', 'mod-desert-barracks': 'desertBarracks', 'mod-desert-calculus': 'desertCalculus' };
  for (const [id, key] of Object.entries(DESERT_SELECTS)) document.getElementById(id).value = mod[key];
  document.querySelectorAll('.mod-input').forEach(el => {
    el.addEventListener('input', () => {
      const m = loadModifiers();
      m.title = parseInt(document.getElementById('mod-title').value, 10) || 0;
      m.constructionAid = parseInt(document.getElementById('mod-construction-aid').value, 10) || 0;
      m.vip = parseInt(document.getElementById('mod-vip').value, 10) || 0;
      m.lifetimePass = document.getElementById('mod-lifetime-pass').checked;
      m.monthlyPass = document.getElementById('mod-monthly-pass').checked;
      m.builderClassPct = parseInt(document.getElementById('mod-builder-class').value, 10) || 0;
      m.masterBuilderPct = parseInt(document.getElementById('mod-master-builder').value, 10) || 0;
      m.builderPassionMin = parseInt(document.getElementById('mod-builder-passion').value, 10) || 0;
      m.palmonBuildMin = Math.max(0, parseFloat(document.getElementById('mod-palmon-build').value) || 0);
      m.guildOfficialPct = parseInt(document.getElementById('mod-guild-official').value, 10) || 0;
      m.sanctumPct = parseInt(document.getElementById('mod-sanctum').value, 10) || 0;
      m.allianceTechPct = parseInt(document.getElementById('mod-alliance-tech').value, 10) || 0;
      for (const [id, key] of Object.entries(DESERT_SELECTS)) m[key] = parseFloat(document.getElementById(id).value) || 0;
      saveModifiers(m);
      recalcAll();
    });
  });

  document.querySelectorAll('.lvl-input').forEach(el => {
    const key = el.dataset.key;
    const max = parseInt(el.dataset.max, 10);
    el.value = levels[key] ?? 0;
    el.addEventListener('input', () => {
      el.value = setLevel(key, el.value, max);
      recalcAll();
    });
  });

  document.querySelectorAll('.lvl-step').forEach(el => {
    el.addEventListener('click', () => {
      const key = el.dataset.key;
      const dir = parseInt(el.dataset.dir, 10);
      const v = stepLevel(key, dir);
      const input = document.querySelector(`.lvl-input[data-key="${key}"]`);
      if (input) input.value = v;
      recalcAll();
    });
  });

  document.querySelectorAll('.tgt-input').forEach(el => {
    const key = el.dataset.key;
    const max = parseInt(el.dataset.max, 10);
    el.value = targetFor(targets, key);
    el.addEventListener('input', () => {
      el.value = setTarget(key, el.value, max);
      recalcAll();
    });
  });

  document.querySelectorAll('.tgt-step').forEach(el => {
    el.addEventListener('click', () => {
      const key = el.dataset.key;
      const v = stepTarget(key, parseInt(el.dataset.dir, 10));
      const input = document.querySelector(`.tgt-input[data-key="${key}"]`);
      if (input) input.value = v;
      recalcAll();
    });
  });
  recalcAll();
});
"""


def render_tile(b: dict, idx: int = 1, count: int = 1) -> str:
    name_key = slot_key(b.get("name_key") or f"build_type_{b['build_type']}", idx)
    display = b.get("display_name") or name_key
    if count > 1:
        display = f"{display} {idx}"
    icon_path = b.get("icon_sprite_path") or ""
    icon_file = icon_path.split("/")[-1] if icon_path else ""
    img_url = f"{ICON_DIR}/{icon_file}.png" if icon_file else ""
    max_lv = b.get("max_level", 0)
    has_sub_levels = any(isinstance(lvl.get("level"), float) and not lvl["level"].is_integer() for lvl in b.get("levels", []))
    step = "0.1" if has_sub_levels else "1"
    hint = ('<div class="meta-line">Lv.30+ has sub-stages: use 30.1/30.2/30.3/30.4 for 30-1..30-4</div>'
            if has_sub_levels else "")

    img_html = (f'<img src="{html.escape(img_url)}" onerror="this.classList.add(&quot;missing&quot;);this.replaceWith(document.createTextNode(&quot;(no icon)&quot;));" alt="{html.escape(display)}">'
                if img_url else '<div class="missing">(no icon)</div>')

    return f"""
    <div class="tile" data-key="{html.escape(name_key)}">
      {img_html}
      <div class="name">{html.escape(display)}</div>
      {hint}
      <div class="lvl-row">
        <label>Level:</label>
        <button type="button" class="lvl-step" data-key="{html.escape(name_key)}" data-dir="-1">−</button>
        <input class="lvl-input" type="number" min="0" max="{max_lv}" step="{step}" data-key="{html.escape(name_key)}" data-max="{max_lv}" />
        <button type="button" class="lvl-step" data-key="{html.escape(name_key)}" data-dir="1">+</button>
        <label>/ {max_lv}</label>
      </div>
      <div class="lvl-row target-row">
        <label>Target:</label>
        <button type="button" class="tgt-step" data-key="{html.escape(name_key)}" data-dir="-1">−</button>
        <input class="tgt-input" type="number" min="0" max="{max_lv}" step="{step}" data-key="{html.escape(name_key)}" data-max="{max_lv}" />
        <button type="button" class="tgt-step" data-key="{html.escape(name_key)}" data-dir="1">+</button>
      </div>
      <div class="remaining remaining-slot"></div>
      <button class="details-toggle" onclick="toggleDetails(this)">Show level-by-level details ▼</button>
      <div class="level-breakdown"></div>
    </div>
    """


def main():
    building_by_key = {}
    for b in BD["buildings"]:
        nk = b.get("name_key") or f"build_type_{b['build_type']}"
        building_by_key[nk] = {
            "build_type": b["build_type"],
            "max_level": b.get("max_level", 0),
            "levels": [
                {
                    "level": lvl.get("level"),
                    "level_label": lvl.get("level_label") or str(lvl.get("level")),
                    "cost": lvl.get("cost") or {},
                    "up_time_seconds": lvl.get("up_time_seconds", 0),
                    "prerequisite_buildings": [
                        {
                            "build_type": p.get("build_type"),
                            "name_key": p.get("name_key"),
                            "display_name": p.get("display_name"),
                            "at_level": p.get("at_level"),
                        }
                        for p in (lvl.get("prerequisite_buildings") or [])
                    ],
                }
                for lvl in b.get("levels", [])
            ],
        }

    parts = []
    parts.append('<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1"><title>Palmon Building Upgrade Calculator</title>')
    parts.append(f"<style>{CSS}</style></head><body>")
    parts.append('<div class="site-header"><a class="back-btn" href="index.html">&larr; Main menu</a><div class="site-brand">'
                 '<img class="site-logo" src="Logo.png" alt="Logo" onerror="this.style.display=&quot;none&quot;">'
                 '<div class="site-credit">By MewLuy @S35</div>'
                 '</div></div>')
    parts.append('<div class="controls">')
    parts.append('<h1>Palmon Survival — Building Upgrade Calculator</h1>')
    parts.append('<div class="meta">Enter your CURRENT level and a TARGET level (default 35, capped at max) for each building. Totals show what\'s still needed to reach the targets. Saved automatically in your browser.</div>')
    parts.append('<div id="grand-totals" class="totals"></div>')
    parts.append('<div class="modifiers">')
    parts.append('<h3>Global Modifiers</h3>')
    parts.append('<div id="dev-computed" class="note" style="margin-bottom:10px;"></div>')
    parts.append('<label>Title: <select id="mod-title" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="60">Architect / Warden — cross-server win (+60% Building Speed)</option>'
                 '<option value="50">Architect (+50% Building Speed)</option>'
                 '<option value="40">Architect — S3 defence lost (+40% Building Speed)</option>'
                 '<option value="30">Scientist — cross-server win (+30% Building Speed)</option>'
                 '<option value="25">Scientist (+25%) / Consort — cross-server win (+25%)</option>'
                 '<option value="20">Consort (+20%) / Scientist — S3 defence lost (+20%)</option>'
                 '<option value="15">Consort — S3 defence lost (+15% Building Speed)</option>'
                 '</select></label>')
    parts.append('<label>Construction Aid: <select id="mod-construction-aid" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="10">+10% Building Speed</option>'
                 '<option value="20">+20% Building Speed</option>'
                 '</select></label>')
    parts.append('<label>VIP Level: <select id="mod-vip" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="5">VIP 3-4 (+5% Building Speed)</option>'
                 '<option value="10">VIP 5 (+10% Building Speed)</option>'
                 '<option value="20">VIP 6-7 (+20% Building Speed)</option>'
                 '<option value="30">VIP 8 (+30% Building Speed)</option>'
                 '<option value="50">VIP 9+ (+50% Building Speed)</option>'
                 '</select></label>')
    parts.append('<label><input type="checkbox" id="mod-lifetime-pass" class="mod-input"> Lifetime Pass (+30% Building Speed)</label>')
    parts.append('<label><input type="checkbox" id="mod-monthly-pass" class="mod-input"> Monthly Pass (+10% Building Speed)</label>')
    parts.append('<label>Guild Official (R4 title): <select id="mod-guild-official" class="mod-input">'
                 '<option value="0">None / other title</option>'
                 '<option value="2">Artisan (+2% Building Speed)</option>'
                 '</select></label>')
    parts.append('<label>Sanctum Buff (Craftsman Chancel): <select id="mod-sanctum" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="20">Guild member (+20% Building Speed)</option>'
                 '<option value="21">Governor (+21% Building Speed)</option>'
                 '<option value="22">Guardian (+22% Building Speed)</option>'
                 '</select></label>')
    parts.append('<label>Guild Tech "Team Building I-IV" (total Building Speed): <select id="mod-alliance-tech" class="mod-input">'
                 + ''.join(f'<option value="{v}">+{v}%</option>' for v in range(0, 11))
                 + '</select></label>')
    parts.append('<label>Builder Class "Cost Cutter": <select id="mod-builder-class" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="1">Lv.1 (-1% Gold/Lumber/Steel)</option>'
                 '<option value="2">Lv.2 (-2% Gold/Lumber/Steel)</option>'
                 '<option value="3">Lv.3 (-3% Gold/Lumber/Steel)</option>'
                 '<option value="4">Lv.4 (-4% Gold/Lumber/Steel)</option>'
                 '<option value="5">Lv.5 (-5% Gold/Lumber/Steel)</option>'
                 '</select></label>')
    parts.append('<label>Builder Class "Master Builder": <select id="mod-master-builder" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="5">Lv.1 (+5% Building Speed)</option>'
                 '<option value="10">Lv.2 (+10% Building Speed)</option>'
                 '<option value="15">Lv.3 (+15% Building Speed)</option>'
                 '<option value="20">Lv.4 (+20% Building Speed)</option>'
                 '<option value="25">Lv.5 (+25% Building Speed)</option>'
                 '</select></label>')
    parts.append('<label>Builder Class "Builder\'s Passion": <select id="mod-builder-passion" class="mod-input">'
                 '<option value="0">None</option>'
                 + ''.join(f'<option value="{36 * i}">Lv.{i} (-{36 * i} min per level)</option>' for i in range(1, 6))
                 + '</select></label>')
    parts.append('<label>Palmon time bonus per upgrade, in minutes (HQ → Palmon assignment for building: "Job bonus" + "Global Palmon Bonuses",     converted to minutes, e.g. 5:57:20 = 357.33; do NOT add "Tech Bonus", it is auto-detected from Master Mason): '
                     '<input type="number" id="mod-palmon-build" class="mod-input" min="0" step="any" style="width:70px"></label>')
    parts.append('<h3>Desert Tech</h3>')

    def desert_sel(el_id, label, step=1.0, unit='% Speed'):
        opts = ''.join(f'<option value="{step * i:g}">Lv.{i} (+{step * i:g}{unit})</option>' if i else '<option value="0">Lv.0</option>'
                       for i in range(0, 6))
        return f'<label>Desert Tech "{label}": <select id="{el_id}" class="mod-input">{opts}</select></label>'
    for suffix, roman in (('', 'I'), ('2', 'II'), ('3', 'III')):
        parts.append(desert_sel(f'mod-desert-adv-eng{suffix}', f'Advanced Engineering {roman}',                 unit='% Desert Building Speed'))
    for suffix, roman in (('', 'I'), ('2', 'II'), ('3', 'III')):
                parts.append(desert_sel(f'mod-desert-expansion{suffix}', f'Building Expansion {roman}', unit='% Desert Building Speed'))
    parts.append(desert_sel('mod-desert-sandcraft', 'Sandcraft', unit='% Minting Center Speed'))
    parts.append(desert_sel('mod-desert-prospect', 'Prospect Tech', unit='% Archaeological Camp Speed'))
    parts.append(desert_sel('mod-desert-oracle', 'Oracle Craftsmanship', unit='% Guardian Altar Speed'))
    parts.append(desert_sel('mod-desert-colossus', 'Colossus Build', unit='% War Colossus Speed'))
    parts.append(desert_sel('mod-desert-barracks', 'Barracks Fort', unit='% Desert Armigo Hut Speed'))
    parts.append(desert_sel('mod-desert-calculus', 'Build Calculus', step=0.5, unit='% less Pharaoh Coin'))
    parts.append('<div class="note">Flat time bonuses are subtracted from EVERY level after the speed factor (floored at 0): Builder\'s Passion is already in the in-game upgrade window, while the Palmon bonuses and Development "Master Mason" (2 min per level, buff 557) are subtracted on top (game code BuildData.GetBuffReduceTime) — so the calculator shows the real duration. All building-speed sources (Development, Title, Construction Aid, VIP, Lifetime Pass, Monthly Pass, Guild Official, Sanctum Buff, Guild Tech, Master Builder) are summed additively into one total %, then time = raw / (1 + total%) — this is the formula in the game code (UIBuildUp). Builder Class skills (season_job_skill): "Master Builder" (Lv.65 node, S2/S3, buff 715) is a +5..25% Building Speed buff in that same sum; "Builder\'s Passion" (Lv.10 node, buff 708 BuildingTimeReduce) then subtracts a flat 36-180 min from EVERY building level (game code: max(0, floor(raw / (1 + total%)) - reduction); per-level times are rounded down to whole seconds like in-game); "Cost Cutter" (Lv.35 node, buffs 644/645/646) discounts Gold/Lumber/Steel by 1-5% and stacks additively with Development\'s Precision Engineering (same buffs). Building cost discounts never apply to Electricity or pink materials (game code BuildData.GetResReduceByDrop). "Instant Build" (one-off skill with cooldown) and "Aid Boost" (extra seconds per guild help) are not included. Guild Tech "Team Building I-IV" gives up to +10% in total (2% + 2% + 3% + 3%, game data: alliance_tech). Title values come from federal_officials: normal / cross-server win / S3 defence lost. Development\'s bonus (Precision Engineering -0.5%/level Resource Cost + Efficient Construction I-IV +1%/level Building Speed each) is auto-detected from the levels you entered in the Tech calculator (same browser, saved automatically there) — no manual checkbox needed; open the Tech calculator once and enter those levels if the computed value above reads 0%. Note: The desert techs "Advanced Engineering" (3 nodes, tree layers 1/7/13) and "Building Expansion" (3 nodes, layers 5/11/17) each give +1% per level (buff 5301, game data: tech_desert, described in-game as Desert Building speed). The in-game upgrade window of EVERY building includes buff 5301, but the server only applies it to desert buildings when the upgrade starts (confirmed in-game: Electric Totem and Armigo Hut timers after start match the speed without the desert techs) — so the calculator only uses them for desert buildings, and the upgrade window of normal buildings shows less time than you really get. The season desert weekly pass lists buff 5301 with value 0, so it adds no speed. Desert buildings additionally add their own desert tech (Sandcraft, Prospect Tech, …) into the same additive sum; the overview "+X% building speed" label does not include those building-specific techs. Build Calculus reduces Pharaoh Coin cost by 0.5% per level (buff 5306, game code BuildData.GetResReduceByDrop). Resource discounts are rounded UP per level like in-game. Guild Official: the R4 title Artisan grants +2% Building Speed (game data: alliance_officials). Sanctum Buff: while your guild holds a Craftsman Chancel (Lvl 6 Sanctum), every member gets +20% Building Speed; its Governors get +21% and its Guardian +22% (game data: city_function). Sanctum buffs do NOT stack — max 22%.</div>')
    parts.append('</div>')
    parts.append('<button onclick="exportLevels()">Export levels → JSON</button>')
    parts.append('<button class="secondary" onclick="importLevels()">Import JSON</button>')
    parts.append('<button class="secondary" onclick="resetAll()">Reset all to 0</button>')
    parts.append('<button class="secondary" onclick="maxAll()">Set all to max</button>')
    parts.append('</div>')

    parts.append('<div class="grid">')
    for b in sorted(BD["buildings"], key=lambda x: x["build_type"]):
        count = SLOT_COUNTS.get(b["build_type"], 1)
        for idx in range(1, count + 1):
            parts.append(render_tile(b, idx, count))
    parts.append('</div>')

    instance_of = {}
    for b in BD["buildings"]:
        nk = b.get("name_key") or f"build_type_{b['build_type']}"
        for idx in range(2, SLOT_COUNTS.get(b["build_type"], 1) + 1):
            instance_of[slot_key(nk, idx)] = nk

    data_json = json.dumps({"buildingByKey": building_by_key, "instanceOf": instance_of}, ensure_ascii=False)
    js = JS_TEMPLATE.replace("__DATA__", data_json)
    parts.append(f"<script>{js}</script>")
    parts.append("<script src='help_content.js' defer></script></body></html>")

    out_path = ROOT / "buildings_calculator.html"
    out_path.write_text("".join(parts), encoding="utf-8")
    print(f"source data: {SRC.name}")
    print(f"wrote {out_path.name}  ({out_path.stat().st_size:,} bytes)")
    print("open it directly in a browser — no server needed.")


if __name__ == "__main__":
    main()
