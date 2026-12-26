#!/usr/bin/env python3
"""
Build an interactive HTML calculator: enter your CURRENT level for every tech,
it sums up how much Gold/Lumber/Steel/Electricity/TriumphBadge and how much
time is still needed to bring everything to max level.

Reads techtrees_final.json (display names merged in) if present, else falls
back to techtrees_v2.json (raw name_keys). Tech level data is embedded
directly into the HTML so it works by double-click, no server needed.

Output: techtrees_calculator.html
"""
from __future__ import annotations
import json, html
from pathlib import Path

ROOT = Path(__file__).parent
SRC = ROOT / "techtrees_final.json"
if not SRC.exists():
    SRC = ROOT / "techtrees_v2.json"
TT = json.loads(SRC.read_text(encoding="utf-8"))
ICON_DIR = "tech_icons"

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
h2 { color: #6ee7b7; margin-top: 32px; margin-bottom: 8px; padding-bottom: 6px; border-bottom: 1px solid #333; }
.meta { color: #888; font-size: 13px; margin-bottom: 20px; }
.layer-heading { color: #fbbf24; font-size: 13px; font-weight: 600; margin-top: 18px; margin-bottom: 2px; }
.grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(220px, 1fr)); gap: 12px; margin-top: 12px; }
.tile { background: #2a2a30; border: 1px solid #3a3a42; border-radius: 8px; padding: 10px; }
.tile.done { border-color: #34d399; }
.tile img { width: 56px; height: 56px; object-fit: contain; background: #16161a; border-radius: 4px; float: left; margin-right: 8px; }
.tile img.missing { display: flex; align-items: center; justify-content: center; color: #666; font-size: 9px; text-align: center; }
.tile .name { font-size: 13px; font-weight: 600; color: #fff; }
.tile .meta-line { font-size: 10px; color: #888; }
.tile .lvl-row { clear: both; padding-top: 8px; display: flex; align-items: center; gap: 6px; }
.tile .lvl-row label { font-size: 11px; color: #999; }
.tile .lvl-row input { width: 55px; padding: 4px 6px; background: #16161a; border: 1px solid #444; border-radius: 4px; color: #fff; font-size: 13px; }
.tile .lvl-step { width: 26px; height: 26px; padding: 0; background: #16161a; border: 1px solid #444; border-radius: 4px; color: #fff; font-size: 15px; line-height: 1; cursor: pointer; }
.tile .lvl-step:hover { background: #2a2a32; }
.tile .remaining { margin-top: 6px; font-size: 11px; line-height: 1.5; }
.tile .remaining .row0 { color: #6ee7b7; }
.tile .details-toggle { margin-top: 8px; background: none; border: 1px solid #444; color: #9ca3af; font-size: 10px; padding: 3px 8px; width: auto; border-radius: 4px; }
.tile .details-toggle:hover { background: #333; }
.tile .level-breakdown { margin-top: 8px; border-top: 1px solid #3a3a42; padding-top: 6px; display: none; max-height: 260px; overflow-y: auto; }
.tile .level-breakdown.open { display: block; }
.level-row { font-size: 10.5px; padding: 4px 0; border-bottom: 1px solid #303038; }
.level-row .lvl-num { color: #fff; font-weight: 700; }
.level-row .req { color: #f59e0b; font-size: 10px; margin-top: 2px; }
.level-row .res-line { display: inline-block; margin-right: 8px; }
.res-gold { color: #fbbf24; } .res-lumber { color: #a78bfa; } .res-steel { color: #94a3b8; }
.res-elec { color: #38bdf8; } .res-badge { color: #f472b6; } .res-time { color: #6ee7b7; }
.controls { position: sticky; top: 0; background: #1a1a1e; padding: 10px 0; z-index: 10; margin-bottom: 12px; border-bottom: 1px solid #333; }
button { padding: 8px 16px; background: #6ee7b7; color: #111; border: none; border-radius: 4px; cursor: pointer; font-weight: 600; margin-right: 8px; margin-top: 6px; }
button:hover { background: #34d399; }
button.secondary { background: #444; color: #ddd; }
.tree-max-btn { font-size: 12px; padding: 4px 10px; margin-left: 12px; vertical-align: middle; }
.toc a { color: #8ff0d5; text-decoration: none; margin-right: 12px; }
.toc a:hover { text-decoration: underline; }
.totals { display: flex; flex-wrap: wrap; gap: 18px; font-size: 20px; font-weight: 700; margin: 10px 0; }
.totals div span.label { display: block; font-size: 11px; font-weight: 400; color: #888; }
.totals div span.raw { display: block; font-size: 10px; font-weight: 400; color: #666; }
.tree-subtotal { font-size: 12px; color: #999; margin-bottom: 8px; }
.modifiers { background: #24242a; border: 1px solid #3a3a42; border-radius: 6px; padding: 10px 14px; margin: 10px 0; font-size: 13px; }
.modifiers h3 { color: #fbbf24; font-size: 13px; margin-bottom: 8px; }
.modifiers label { display: inline-flex; align-items: center; gap: 6px; margin-right: 18px; margin-bottom: 6px; color: #ccc; }
.modifiers select, .modifiers input[type=number] { background: #16161a; border: 1px solid #444; border-radius: 4px; color: #fff; padding: 3px 6px; }
.modifiers .note { color: #888; font-size: 11px; margin-top: 4px; }
.tree-toggle { cursor: pointer; user-select: none; display: inline-block; width: 16px; color: #6ee7b7; }
.tree-body.collapsed { display: none; }

@media (max-width: 640px) {
  .controls { position: static; }
  body { padding: 10px; }
  h1 { font-size: 18px; }
  h2 { font-size: 15px; margin-top: 22px; }
  .grid { grid-template-columns: repeat(auto-fill, minmax(140px, 1fr)); gap: 8px; }
  .tile { padding: 8px; }
  .tile img { width: 40px; height: 40px; margin-right: 6px; }
  .tile .name { font-size: 12px; }
  .tile .lvl-row input { width: 44px; font-size: 16px; }
  .tile .lvl-step { width: 32px; height: 32px; font-size: 18px; }
  .tile .details-toggle { width: 100%; padding: 6px; }
  .tile .level-breakdown { max-height: 200px; }
  .totals { font-size: 15px; gap: 10px; }
  .modifiers label { display: flex; margin-right: 0; width: 100%; }
  .modifiers select, .modifiers input[type=number], .modifiers input[type=text] { flex: 1; min-width: 0; font-size: 16px; }
  button { padding: 10px 14px; font-size: 14px; margin-bottom: 6px; width: 100%; }
  .tree-max-btn { width: auto; margin-top: 6px; display: block; }
  .toc a { display: inline-block; margin-bottom: 6px; }
  .site-header { margin-bottom: 8px; }
  .site-logo { width: 40px; height: 40px; }
}
"""

JS_TEMPLATE = """
const LS_KEY = 'palmon_current_levels_v1';
const LS_KEY_MOD = 'palmon_modifiers_v1';
const DATA = __DATA__;

// Keeps only known tech keys with integer levels clamped to [0, max_level], so bad imports or
// stale saves (null, strings, out-of-range values) cannot break the recalculation.
function sanitizeLevels(raw) {
  const clean = {};
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return clean;
  for (const [key, val] of Object.entries(raw)) {
    const tech = DATA.techByKey[key];
    if (!tech) continue;
    const v = parseInt(val, 10);
    if (isNaN(v)) continue;
    clean[key] = Math.min(Math.max(v, 0), tech.max_level || 0);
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
function loadModifiers() {
  const defaults = { title: 0, researchAid: 0, vip: 0, lifetimePass: false, fieldlabSpeedPct1: 0, fieldlabSpeedPct2: 0, builderClassPct: 0, limudroidPct: 0, limudroidMinuteBonus: 0, scholarlyPassionMin: 0, guildOfficialPct: 0, sanctumPct: 0, allianceTechPct: 0, desertOfficialPct: 0, researchQueue: 1, squad4Active: false };
  try { return { ...defaults, ...JSON.parse(localStorage.getItem(LS_KEY_MOD) || '{}') }; }
  catch(e) { return defaults; }
}
function saveModifiers(mod) {
  localStorage.setItem(LS_KEY_MOD, JSON.stringify(mod));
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
const OPT_IN_TREES = __OPT_IN_TREES__;
const nonNeg = (v) => Math.max(0, parseFloat(v) || 0);
function resClass(key) { return RESOURCE_CLASS[key.split('(')[0]] || 'res-badge'; }

// Development-tree techs whose level determines the auto-detected Development bonus.
const DEV_EFFICIENT_RESEARCH_KEY = 'tech_name_new_101200_12_title';
const DEV_ADEPT_ACADEMIC_KEY = 'new_tech_name_000015_name';
const DEV_QUICK_MINDS_KEYS = ['tech_name_new_100400_4_title', 'tech_name_new_101900_19_title', 'tech_name_new_102600_26_title', 'tech_name_new_103300_33_title'];

function isTreeMaxed(treeLabel, levels) {
  const keys = DATA.treeTechs[treeLabel] || [];
  if (!keys.length) return false;
  return keys.every(k => (levels[k] || 0) >= (DATA.techByKey[k].max_level || 0));
}

// remaining cost from (currentLevel+1) to max_level, inclusive
function remainingCost(tech, currentLevel) {
  const totals = {};
  const levelTimes = [];
  for (const lvl of tech.levels) {
    if (lvl.level <= currentLevel || lvl.level === 0) continue;
    for (const [k, v] of Object.entries(lvl.cost || {})) totals[k] = (totals[k] || 0) + v;
    levelTimes.push(lvl.up_time_seconds || 0);
  }
  const time = levelTimes.reduce((a, b) => a + b, 0);
  return { totals, time, levelTimes };
}

// Game code (UITechUp.ReduiceTimeByItemBuff): max(0, floor(up_time / (1 + speed%)) - flat reduction), per level.
function levelTime(t, timeFactor, flatSeconds) {
  return Math.max(0, Math.floor(t * timeFactor) - flatSeconds);
}
function adjustedTimeFromLevels(levelTimes, timeFactor, flatSeconds) {
  return levelTimes.reduce((sum, t) => sum + levelTime(t, timeFactor, flatSeconds), 0);
}

// TriumphBadge is not a reducible "resource" — the -2.5% buff never applies to it.
const isReducible = (k) => !k.startsWith('TriumphBadge');

// Gold/Lumber/Steel and Electricity have been observed to receive different discount rates in-game,
// so each resource group gets its own combined factor instead of one shared resFactor.
function factorForResource(k, materialFactor, electricityFactor) {
  if (!isReducible(k)) return 1;
  return k.startsWith('Electricity') ? electricityFactor : materialFactor;
}

function fmtAdjustedResource(k, raw, materialFactor, electricityFactor) {
  const factor = factorForResource(k, materialFactor, electricityFactor);
  const adj = raw * factor;
  const suffix = factor !== 1 ? ` <span class="raw">(raw ${fmtNum(raw)})</span>` : '';
  return `<div class="${resClass(k)}">${k}: ${fmtNum(adj)}${suffix}</div>`;
}
function fmtAdjustedTime(raw, adj) {
  const suffix = adj !== raw ? ` <span class="raw">(raw ${fmtTime(raw)})</span>` : '';
  return `<div class="res-time">Time: ${fmtTime(adj)}${suffix}</div>`;
}

function renderTileRemaining(remaining, materialFactor, electricityFactor, timeFactor, flatSeconds) {
  const entries = Object.entries(remaining.totals);
  if (!entries.length && !remaining.time) return '<div class="row0">max level reached</div>';
  let html = entries.map(([k, v]) => fmtAdjustedResource(k, v, materialFactor, electricityFactor)).join('');
  const adjTime = adjustedTimeFromLevels(remaining.levelTimes, timeFactor, flatSeconds);
  html += fmtAdjustedTime(remaining.time, adjTime);
  return html;
}

function renderLevelBreakdown(tech, currentLevel, materialFactor, electricityFactor, timeFactor, flatSeconds) {
  const upcoming = tech.levels.filter(lvl => lvl.level > currentLevel && lvl.level !== 0);
  if (!upcoming.length) return '<div class="level-row">max level reached</div>';
  return upcoming.map(lvl => {
    const resLine = Object.entries(lvl.cost || {}).map(([k, v]) => {
      const adj = v * factorForResource(k, materialFactor, electricityFactor);
      return `<span class="res-line ${resClass(k)}">${k}: ${fmtNum(adj)}</span>`;
    }).join('');
    const time = levelTime(lvl.up_time_seconds || 0, timeFactor, flatSeconds);
    const reqs = [
      ...(lvl.prerequisite_buildings || []).map(b => `${b.display_name || b.name_key} Lv.${b.at_level}`),
      ...(lvl.prerequisite_techs || []).map(r => `${r.display_name || r.name_key} Lv.${r.at_level}`),
    ];
    const reqLine = reqs.length
      ? `<div class="req">Requires: ${reqs.join(', ')}</div>`
      : '';
    return `<div class="level-row"><span class="lvl-num">Lv.${lvl.level}</span> — ${resLine}<span class="res-time">Time: ${fmtTime(time)}</span>${reqLine}</div>`;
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
  const mod = loadModifiers();
  // Development bonus is auto-detected from the current level of its Research Speed / resource-cost
  // techs, instead of a manual "maxed" checkbox: Efficient Research gives -0.5% resource cost per
  // level (max 2.5% at level 5), Quick Minds I-IV each give +1% Research Speed per level (max 20%
  // total once all 4 are at level 5).
  const devResourcePct = (levels[DEV_EFFICIENT_RESEARCH_KEY] || 0) * 0.5;
  const devSpeedPct = DEV_QUICK_MINDS_KEYS.reduce((sum, k) => sum + (levels[k] || 0), 0) * 1;
  // Guild Duel techs only boost Guild Duel points, but completing the whole tree grants
  // "Tech research speed +10%" (tech_reward ID 109: tech type 8, buff 538 = 1000).
  const guildDuelSpeedPct = isTreeMaxed('Guild Duel', levels) ? 10 : 0;
  const resourceReductionPct = devResourcePct + (mod.builderClassPct || 0);
  // Research-speed sources sum ADDITIVELY into one total % (game code: UITechUp ReduiceTimeByItemBuff,
  // time = base / (1 + sum/10000)). Guild Tech Brainstorm I-IV (alliance_tech, buff 538) adds up to +10%.
  const speedBonusSum = devSpeedPct
    + guildDuelSpeedPct
    + (mod.vip || 0)
    + (mod.title || 0)
    + (mod.researchAid || 0)
    + (mod.lifetimePass ? 30 : 0)
    + (mod.researchQueue === 2 ? (mod.fieldlabSpeedPct2 || 0) : (mod.fieldlabSpeedPct1 || 0))
    + (mod.limudroidPct || 0)
    + (mod.guildOfficialPct || 0)
    + (mod.sanctumPct || 0)
    + (mod.allianceTechPct || 0)
    + (mod.desertOfficialPct || 0);
  const baseResFactor = 1 - resourceReductionPct / 100;
  // Electricity is confirmed NOT covered by the Development-maxed reduction, but IS covered
  // by the Builder Class skill "Thrifty Science" (buff 705 TechElectricResRate).
  const materialFactor = baseResFactor;
  const electricityFactor = 1 - (mod.builderClassPct || 0) / 100;
  const timeFactor = 1 / (1 + speedBonusSum / 100);
  const speedBonusPct = Math.round(speedBonusSum * 10) / 10;
  // Flat per-level time reductions, subtracted after the speed factor:
  // - Builder Class "Scholarly Passion" (buff 709 TechTimeReduce) is already in the upgrade window's time;
  // - Palmon bonuses (Job bonus + Global Palmon Bonuses) and Development "Adept Academic" (buff 558
  //   ReduceTechTime, 120 s per level) are only subtracted once the research is started
  //   (game code BuildData.GetBuffReduceTime).
  const adeptAcademicMin = (levels[DEV_ADEPT_ACADEMIC_KEY] || 0) * 2;
  const flatSeconds = ((mod.limudroidMinuteBonus || 0) + (mod.scholarlyPassionMin || 0) + adeptAcademicMin) * 60;
  const grand = { totals: {}, rawTime: 0, adjTime: 0 };
  const treeSubtotals = {};

  const infoEl = document.getElementById('dev-guild-computed');
  if (infoEl) {
    infoEl.textContent = `Auto-detected: Development bonus \u2192 -${devResourcePct.toFixed(1)}% Resource Cost, +${devSpeedPct.toFixed(1)}% Research Speed, Adept Academic -${adeptAcademicMin} min per level; Guild Duel tree 100% \u2192 +${guildDuelSpeedPct}% Research Speed`;
  }

  document.querySelectorAll('.tile[data-key]').forEach(tile => {
    const key = tile.dataset.key;
    const tech = DATA.techByKey[key];
    const cur = levels[key] ?? 0;
    const rem = remainingCost(tech, cur);
    const adjTime = adjustedTimeFromLevels(rem.levelTimes, timeFactor, flatSeconds);
    tile.querySelector('.remaining-slot').innerHTML = renderTileRemaining(rem, materialFactor, electricityFactor, timeFactor, flatSeconds);
    tile.classList.toggle('done', cur >= tech.max_level);
    tile.querySelector('.level-breakdown').innerHTML = renderLevelBreakdown(tech, cur, materialFactor, electricityFactor, timeFactor, flatSeconds);

    const tl = tile.dataset.tree;
    if (!treeSubtotals[tl]) treeSubtotals[tl] = { totals: {}, rawTime: 0, adjTime: 0 };
    for (const [k, v] of Object.entries(rem.totals)) treeSubtotals[tl].totals[k] = (treeSubtotals[tl].totals[k] || 0) + v;
    treeSubtotals[tl].rawTime += rem.time;
    treeSubtotals[tl].adjTime += adjTime;

    // Opt-in trees (Squad 4 must be purchased in-game) are excluded from the grand totals until their checkbox is ticked.
    const optInMod = OPT_IN_TREES[tl];
    if (optInMod && !mod[optInMod]) return;
    for (const [k, v] of Object.entries(rem.totals)) grand.totals[k] = (grand.totals[k] || 0) + v;
    grand.rawTime += rem.time;
    grand.adjTime += adjTime;
  });

  const grandEl = document.getElementById('grand-totals');
  const order = ['Gold', 'Lumber', 'Steel', 'Electricity'];
  const otherKeys = Object.keys(grand.totals).filter(k => !order.includes(k));
  const allKeys = [...order.filter(k => k in grand.totals), ...otherKeys];
  grandEl.innerHTML = allKeys.map(k => {
    const raw = grand.totals[k];
    const factor = factorForResource(k, materialFactor, electricityFactor);
    const adj = raw * factor;
    const rawNote = (factor !== 1) ? `<span class="raw">raw: ${fmtNum(raw)}</span>` : '';
    return `<div><span class="${resClass(k)}">${fmtNum(adj)}</span><span class="label">${k}</span>${rawNote}</div>`;
  }).join('') + (() => {
    const rawTime = grand.rawTime;
    const adjTime = grand.adjTime;
    const rawNote = adjTime !== rawTime ? `<span class="raw">raw: ${fmtTime(rawTime)}</span>` : '';
    const flatNote = flatSeconds ? `, \u2212${fmtNum(flatSeconds / 60)} min per level` : '';
    return `<div><span class="res-time">${fmtTime(adjTime)}</span><span class="label">Total time (+${speedBonusPct}% research speed${flatNote})</span>${rawNote}</div>`;
  })();

  document.querySelectorAll('.tree-subtotal[data-tree]').forEach(el => {
    const tl = el.dataset.tree;
    const st = treeSubtotals[tl] || { totals: {}, rawTime: 0, adjTime: 0 };
    const parts = Object.entries(st.totals).map(([k, v]) => {
      const factor = factorForResource(k, materialFactor, electricityFactor);
      return `${k}: ${fmtNum(v * factor)}`;
    }).join(' · ');
    el.textContent = (parts ? parts + ' · ' : '') + 'Time: ' + fmtTime(st.adjTime);
  });
}

function setLevel(key, value, max) {
  const levels = loadLevels();
  let v = parseInt(value, 10);
  if (isNaN(v) || v < 0) v = 0;
  if (v > max) v = max;
  levels[key] = v;
  saveLevels(levels);
  return v;
}

function stepLevel(key, dir, max) {
  const levels = loadLevels();
  let v = (parseInt(levels[key], 10) || 0) + dir;
  if (v < 0) v = 0;
  if (v > max) v = max;
  levels[key] = v;
  saveLevels(levels);
  return v;
}

function resetAll() {
  if (!confirm('Reset ALL current levels to 0?')) return;
  localStorage.removeItem(LS_KEY);
  location.reload();
}
function maxAll() {
  if (!confirm('Set ALL techs to their max level (nothing left to calculate)?')) return;
  const levels = {};
  for (const key in DATA.techByKey) levels[key] = DATA.techByKey[key].max_level;
  saveLevels(levels);
  location.reload();
}
function maxTree(treeLabel) {
  if (!confirm('Set ALL techs in this tree to their max level?')) return;
  const levels = loadLevels();
  document.querySelectorAll(`.tile[data-tree="${treeLabel}"]`).forEach(tile => {
    const key = tile.dataset.key;
    levels[key] = DATA.techByKey[key].max_level;
  });
  saveLevels(levels);
  location.reload();
}

const LS_KEY_COLLAPSED = 'palmon_collapsed_trees_v1';
function loadCollapsed() {
  try { return JSON.parse(localStorage.getItem(LS_KEY_COLLAPSED) || '{}'); }
  catch(e) { return {}; }
}
function saveCollapsed(state) {
  localStorage.setItem(LS_KEY_COLLAPSED, JSON.stringify(state));
}
function setTreeCollapsed(treeLabel, collapsed) {
  document.querySelector(`.tree-body[data-tree-body="${treeLabel}"]`).classList.toggle('collapsed', collapsed);
  document.querySelector(`.tree-toggle[data-tree-toggle="${treeLabel}"]`).textContent = collapsed ? '\u25b6' : '\u25bc';
  const state = loadCollapsed();
  state[treeLabel] = collapsed;
  saveCollapsed(state);
}
function toggleTree(treeLabel) {
  const body = document.querySelector(`.tree-body[data-tree-body="${treeLabel}"]`);
  setTreeCollapsed(treeLabel, !body.classList.contains('collapsed'));
}
function collapseAllTrees() {
  document.querySelectorAll('.tree-body[data-tree-body]').forEach(body => setTreeCollapsed(body.dataset.treeBody, true));
}
function expandAllTrees() {
  document.querySelectorAll('.tree-body[data-tree-body]').forEach(body => setTreeCollapsed(body.dataset.treeBody, false));
}
function exportLevels() {
  const data = JSON.stringify(loadLevels(), null, 2);
  const blob = new Blob([data], {type:'application/json'});
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url; a.download = 'current_levels.json';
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
        if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) throw new Error('expected an object of {tech key: level}');
        const clean = sanitizeLevels(parsed);
        if (!Object.keys(clean).length && Object.keys(parsed).length) throw new Error('no known tech levels found');
        saveLevels(clean);
        location.reload();
      } catch(e) { alert('Bad file: ' + e); }
    };
    rd.readAsText(f);
  };
  inp.click();
}

document.addEventListener('DOMContentLoaded', () => {
  const levels = loadLevels();
  const mod = loadModifiers();
  document.getElementById('mod-title').value = mod.title;
  document.getElementById('mod-research-aid').value = mod.researchAid;
  document.getElementById('mod-vip').value = mod.vip;
  document.getElementById('mod-lifetime-pass').checked = mod.lifetimePass;
  document.getElementById('mod-fieldlab-speed1').value = mod.fieldlabSpeedPct1;
  document.getElementById('mod-fieldlab-speed2').value = mod.fieldlabSpeedPct2;
  document.getElementById('mod-builder-class').value = mod.builderClassPct;
  document.getElementById('mod-limudroid').value = mod.limudroidPct;
  document.getElementById('mod-limudroid-minutes').value = mod.limudroidMinuteBonus;
  document.getElementById('mod-scholarly-passion').value = mod.scholarlyPassionMin;
  document.getElementById('mod-guild-official').value = mod.guildOfficialPct;
  document.getElementById('mod-sanctum').value = mod.sanctumPct;
  document.getElementById('mod-alliance-tech').value = mod.allianceTechPct;
  document.getElementById('mod-desert-official').value = mod.desertOfficialPct;
  document.getElementById('mod-research-queue').value = mod.researchQueue;
  const squad4El = document.getElementById('tree-squad4-active');
  if (squad4El) squad4El.checked = mod.squad4Active;
  document.querySelectorAll('.mod-input').forEach(el => {
    el.addEventListener('input', () => {
      const m = loadModifiers();
      m.title = parseInt(document.getElementById('mod-title').value, 10) || 0;
      m.researchAid = parseInt(document.getElementById('mod-research-aid').value, 10) || 0;
      m.vip = parseInt(document.getElementById('mod-vip').value, 10) || 0;
      m.lifetimePass = document.getElementById('mod-lifetime-pass').checked;
      m.fieldlabSpeedPct1 = nonNeg(document.getElementById('mod-fieldlab-speed1').value);
      m.fieldlabSpeedPct2 = nonNeg(document.getElementById('mod-fieldlab-speed2').value);
      m.builderClassPct = parseInt(document.getElementById('mod-builder-class').value, 10) || 0;
      m.limudroidPct = nonNeg(document.getElementById('mod-limudroid').value);
      m.limudroidMinuteBonus = nonNeg(document.getElementById('mod-limudroid-minutes').value);
      m.scholarlyPassionMin = parseInt(document.getElementById('mod-scholarly-passion').value, 10) || 0;
      m.guildOfficialPct = parseInt(document.getElementById('mod-guild-official').value, 10) || 0;
      m.sanctumPct = parseInt(document.getElementById('mod-sanctum').value, 10) || 0;
      m.allianceTechPct = parseInt(document.getElementById('mod-alliance-tech').value, 10) || 0;
      m.desertOfficialPct = parseInt(document.getElementById('mod-desert-official').value, 10) || 0;
      m.researchQueue = parseInt(document.getElementById('mod-research-queue').value, 10) === 2 ? 2 : 1;
      const s4 = document.getElementById('tree-squad4-active');
      m.squad4Active = s4 ? s4.checked : false;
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
      const max = parseInt(el.dataset.max, 10);
      const v = stepLevel(key, dir, max);
      const input = document.querySelector(`.lvl-input[data-key="${key}"]`);
      if (input) input.value = v;
      recalcAll();
    });
  });
  const collapsed = loadCollapsed();
  document.querySelectorAll('.tree-body[data-tree-body]').forEach(body => {
    if (collapsed[body.dataset.treeBody]) setTreeCollapsed(body.dataset.treeBody, true);
  });
  recalcAll();
});
"""


def render_tile(tech: dict, tree_label: str) -> str:
    name_key = tech.get("name_key") or "—"
    display = tech.get("display_name") or name_key
    icon_path = tech.get("icon_sprite_path") or ""
    icon_file = icon_path.split("/")[-1] if icon_path else ""
    img_url = f"{ICON_DIR}/{icon_file}.png" if icon_file else ""
    max_lv = tech.get("max_level", 0)

    img_html = (f'<img src="{html.escape(img_url)}" onerror="this.classList.add(&quot;missing&quot;);this.replaceWith(document.createTextNode(&quot;(no icon)&quot;));" alt="{html.escape(display)}">'
                if img_url else '<div class="missing">(no icon)</div>')

    return f"""
    <div class="tile" data-key="{html.escape(name_key)}" data-tree="{html.escape(tree_label)}">
      {img_html}
      <div class="name">{html.escape(display)}</div>
      <div class="lvl-row">
        <label>Level:</label>
        <button type="button" class="lvl-step" data-key="{html.escape(name_key)}" data-dir="-1" data-max="{max_lv}">−</button>
        <input class="lvl-input" type="number" min="0" max="{max_lv}" data-key="{html.escape(name_key)}" data-max="{max_lv}" />
        <button type="button" class="lvl-step" data-key="{html.escape(name_key)}" data-dir="1" data-max="{max_lv}">+</button>
        <label>/ {max_lv}</label>
      </div>
      <div class="remaining remaining-slot"></div>
      <button class="details-toggle" onclick="toggleDetails(this)">Show level-by-level details ▼</button>
      <div class="level-breakdown"></div>
    </div>
    """


def main():
    tech_by_key = {}
    tree_techs = {}
    for tree in TT["trees"]:
        for tech in tree["techs"]:
            nk = tech.get("name_key")
            if not nk:
                continue
            tech_by_key[nk] = {
                "max_level": tech.get("max_level", 0),
                "levels": [
                    {
                        "level": lvl.get("level"),
                        "cost": lvl.get("cost") or {},
                        "up_time_seconds": lvl.get("up_time_seconds", 0),
                        "prerequisite_techs": lvl.get("prerequisite_techs") or [],
                        "prerequisite_buildings": [
                            {"display_name": b.get("display_name"), "name_key": b.get("name_key"), "at_level": b.get("at_level")}
                            for b in (lvl.get("prerequisite_buildings") or [])
                        ],
                    }
                    for lvl in tech.get("levels", [])
                ],
            }
            tree_techs.setdefault(tree["label"], []).append(nk)

    parts = []
    parts.append('<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1"><title>Palmon Tech Upgrade Calculator</title>')
    parts.append(f"<style>{CSS}</style></head><body>")
    parts.append('<div class="site-header"><a class="back-btn" href="index.html">&larr; Main menu</a><div class="site-brand">'
                 '<img class="site-logo" src="Logo.png" alt="Logo" onerror="this.style.display=&quot;none&quot;">'
                 '<div class="site-credit">By MewLuy @S35</div>'
                 '</div></div>')
    parts.append('<div class="controls">')
    parts.append('<h1>Palmon Survival — Tech Upgrade Calculator</h1>')
    parts.append('<div class="meta">Enter your CURRENT level for each tech. Totals show what\'s still needed to reach max level. Saved automatically in your browser.</div>')
    parts.append('<div id="grand-totals" class="totals"></div>')
    parts.append('<div class="modifiers">')
    parts.append('<h3>Global Modifiers</h3>')
    parts.append('<div id="dev-guild-computed" class="note" style="margin-bottom:10px;"></div>')
    parts.append('<label>Title: <select id="mod-title" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="60">Scientist / Warden — cross-server win (+60% Research Speed)</option>'
                 '<option value="50">Scientist (+50% Research Speed)</option>'
                 '<option value="40">Scientist — S3 defence lost (+40% Research Speed)</option>'
                 '<option value="30">Architect — cross-server win (+30% Research Speed)</option>'
                 '<option value="25">Architect (+25%) / Consort — cross-server win (+25%)</option>'
                 '<option value="20">Consort (+20%) / Architect — S3 defence lost (+20%)</option>'
                 '<option value="15">Consort — S3 defence lost (+15% Research Speed)</option>'
                 '</select></label>')
    parts.append('<label>Desert Official (S3): <select id="mod-desert-official" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="40">Sage of Oasis (+40% Research Speed)</option>'
                 '</select></label>')
    parts.append('<label>Research Aid: <select id="mod-research-aid" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="10">+10% Research Speed</option>'
                 '<option value="20">+20% Research Speed</option>'
                 '</select></label>')
    parts.append('<label>VIP Level: <select id="mod-vip" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="5">VIP 7 (+5% Research Speed)</option>'
                 '<option value="10">VIP 10 (+10% Research Speed)</option>'
                 '<option value="15">VIP 11 (+15% Research Speed)</option>'
                 '<option value="20">VIP 12 (+20% Research Speed)</option>'
                 '</select></label>')
    parts.append('<label>Guild Official (R4 title): <select id="mod-guild-official" class="mod-input">'
                 '<option value="0">None / other title</option>'
                 '<option value="2">Polymath (+2% Research Speed)</option>'
                 '</select></label>')
    parts.append('<label>Sanctum Buff (Scholar Sacrarium): <select id="mod-sanctum" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="20">Guild member (+20% Research Speed)</option>'
                 '<option value="21">Governor (+21% Research Speed)</option>'
                 '<option value="22">Guardian (+22% Research Speed)</option>'
                 '</select></label>')
    parts.append('<label>Guild Tech "Brainstorm I-IV" (total Research Speed): <select id="mod-alliance-tech" class="mod-input">'
                 + ''.join(f'<option value="{v}">+{v}%</option>' for v in range(0, 11))
                 + '</select></label>')
    parts.append('<label>Limudroid "Whiz Kid" Research Speed % (3rd skill, counts globally — check its skill tooltip in-game): '
                 '<input type="number" id="mod-limudroid" class="mod-input" min="0" max="100" step="0.01" style="width:70px"></label>')
    parts.append('<label>Palmon time bonus per research, in minutes (in-game Palmon assignment: "Job bonus" + "Global Palmon Bonuses", e.g. 2:54 + 1:30 = 264; do NOT add "Tech Bonus", it is auto-detected from Adept Academic): '
                 '<input type="number" id="mod-limudroid-minutes" class="mod-input" min="0" step="0.01" style="width:70px"></label>')
    parts.append('<label><input type="checkbox" id="mod-lifetime-pass" class="mod-input"> Lifetime Pass (+30% Research Speed)</label>')
    parts.append('<label>Research queue: <select id="mod-research-queue" class="mod-input">'
                 '<option value="1">Queue 1 (Fieldlab 1)</option>'
                 '<option value="2">Queue 2 (Fieldlab 2)</option>'
                 '</select></label>')
    parts.append('<label>Fieldlab 1 speed bonus %: '
                 '<input type="number" id="mod-fieldlab-speed1" class="mod-input" min="0" max="100" step="0.01" style="width:70px"></label>')
    parts.append('<label>Fieldlab 2 speed bonus %: '
                 '<input type="number" id="mod-fieldlab-speed2" class="mod-input" min="0" max="100" step="0.01" style="width:70px"></label>')
    parts.append('<label>Builder Class "Thrifty Science": <select id="mod-builder-class" class="mod-input">'
                 '<option value="0">None</option>'
                 '<option value="1">Lv.1 (-1% resource cost)</option>'
                 '<option value="2">Lv.2 (-2% resource cost)</option>'
                 '<option value="3">Lv.3 (-3% resource cost)</option>'
                 '<option value="4">Lv.4 (-4% resource cost)</option>'
                 '<option value="5">Lv.5 (-5% resource cost)</option>'
                 '</select></label>')
    parts.append('<label>Builder Class "Scholarly Passion": <select id="mod-scholarly-passion" class="mod-input">'
                 '<option value="0">None</option>'
                 + ''.join(f'<option value="{36 * i}">Lv.{i} (-{36 * i} min per level)</option>' for i in range(1, 6))
                 + '</select></label>')
    parts.append('<div class="note">Research-speed sources sum additively into one total %, then a single time factor is applied (game code: time = base / (1 + total%)). Guild Tech "Brainstorm I-IV" gives up to +10% Research Speed in total (2% + 2% + 3% + 3%, game data: alliance_tech) — pick the sum your guild has researched. The Guild Duel techs themselves only increase Guild Duel points, but completing the whole Guild Duel tree (100%) grants +10% Research Speed (game data: tech_reward ID 109) — auto-detected once all Guild Duel techs are at max level. Electricity is confirmed NOT covered by the Development resource-cost reduction, but IS covered by the Builder Class skill "Thrifty Science" (buff 705). Each research queue only gets the speed bonus of its OWN Fieldlab (queue 1 = Fieldlab 1, queue 2 = Fieldlab 2) — pick the queue you research in; the two Fieldlab values are never added together. The in-game upgrade window does NOT include the Fieldlab bonus (game code UITechUp: the Fieldlab has no self_buff_show); it is applied by the server once the research is started (verified in-game), so the calculator shows the real duration. Limudroid\'s "Whiz Kid" skill (3rd skill, "Research Speed": Lv.1 5% ... Lv.30 30%) counts globally for every queue — it does NOT need to be assigned to a Fieldlab (verified in-game). Title values come from federal_officials (normal / cross-server win / S3 defence lost). Desert Official "Sage of Oasis" (+40%, desert_officials) only applies to the few S3 desert title holders. Builder Class "Thrifty Science" (Lv.35 node, buffs 650/651/652/705) is an additional Gold/Lumber/Steel/Electricity cost discount (-1% to -5%) that stacks additively with the Development resource-cost reduction (Efficient Research, buffs 650-652: Gold/Lumber/Steel only). Builder Class "Scholarly Passion" (Lv.10 node, buff 709 TechTimeReduce) subtracts a flat 36-180 min from EVERY research level after the speed bonus (game code UITechUp: max(0, floor(time / (1 + speed%)) - reduction)); per-level times are rounded down to whole seconds like in-game. Builder Class "Instant Research" (one-off skill with cooldown) is not included. Development\'s bonus (Efficient Research + Quick Minds I-IV) is auto-detected from the levels you enter for those techs — see the computed values above. Flat time bonuses are subtracted from EVERY level after the speed factor (floored at 0): the in-game upgrade window already includes Scholarly Passion, while the Palmon bonuses ("Job bonus" of the Palmons assigned to that Fieldlab + "Global Palmon Bonuses", e.g. Limudroid\'s Whiz Kid 90-92 min at 5 stars) and Development "Adept Academic" (2 min per level, buff 558) are only applied once the research is started (game code BuildData.GetBuffReduceTime) — so the calculator shows the real duration, which is that much shorter than the upgrade window. Squad 4 must be unlocked/purchased in-game first — tick its "Include in totals" checkbox once active to have it count toward the grand totals; it always shows its own tree subtotal regardless. Rally Tech has no official English text in the 0.5.541 game data yet (#N/A), so its tech names are provisional translations of the Chinese originals. Guild Official: the R4 title Polymath grants +2% Research Speed (game data: alliance_officials). Sanctum Buff: while your guild holds a Scholar Sacrarium (Lvl 6 Sanctum), every member gets +20% Research Speed; its Governors get +21% and its Guardian +22% (game data: city_function). Sanctum buffs do NOT stack — max 22%. Both are added to the same additive research-speed sum.</div>')
    parts.append('</div>')
    parts.append('<button onclick="exportLevels()">Export levels → JSON</button>')
    parts.append('<button class="secondary" onclick="importLevels()">Import JSON</button>')
    parts.append('<button class="secondary" onclick="resetAll()">Reset all to 0</button>')
    parts.append('<button class="secondary" onclick="maxAll()">Set all to max</button>')
    parts.append('<button class="secondary" onclick="collapseAllTrees()">Collapse all</button>')
    parts.append('<button class="secondary" onclick="expandAllTrees()">Expand all</button>')
    parts.append('<div class="toc" style="margin-top:10px;">')
    for tree in TT["trees"]:
        parts.append(f'<a href="#tree_{tree["index"]}">{html.escape(tree.get("display_name") or tree["label"])} ({tree["tech_count"]})</a>')
    parts.append('</div></div>')

    for tree in TT["trees"]:
        label = tree.get("display_name") or tree["label"]
        tree_label_esc = html.escape(tree["label"])
        squad4_toggle = (
            ' <label class="squad4-toggle" style="font-size:12px;font-weight:normal;margin-left:12px;">'
            '<input type="checkbox" id="tree-squad4-active" class="mod-input"> Include in totals (must be unlocked in-game)</label>'
        ) if tree["label"] == "Squad 4" else ""
        parts.append(f'<h2 id="tree_{tree["index"]}">'
                     f'<span class="tree-toggle" onclick="toggleTree(\'{tree_label_esc}\')" data-tree-toggle="{tree_label_esc}">\u25bc</span> '
                     f'{tree["index"]}. {html.escape(label)} '
                     f'<button class="secondary tree-max-btn" onclick="maxTree(\'{tree_label_esc}\')">Set tree to max</button>{squad4_toggle}</h2>')
        parts.append(f'<div class="tree-subtotal" data-tree="{tree_label_esc}"></div>')
        parts.append(f'<div class="tree-body" data-tree-body="{tree_label_esc}">')

        techs_sorted = sorted(tree["techs"], key=lambda t: (t.get("layers") if t.get("layers") is not None else 999, t.get("tech_type", 0)))
        current_layer = None
        for tech in techs_sorted:
            layer = tech.get("layers")
            if layer != current_layer:
                if current_layer is not None:
                    parts.append('</div>')
                parts.append(f'<div class="layer-heading">Layer {layer}</div>' if layer is not None else '<div class="layer-heading">(no layer)</div>')
                parts.append('<div class="grid">')
                current_layer = layer
            parts.append(render_tile(tech, tree["label"]))
        parts.append('</div>')
        parts.append('</div>')

    js = (JS_TEMPLATE
          .replace("__OPT_IN_TREES__", json.dumps({"Squad 4": "squad4Active"}))
          .replace("__DATA__", json.dumps({"techByKey": tech_by_key, "treeTechs": tree_techs}, ensure_ascii=False)))
    parts.append(f"<script>{js}</script><script src='help_content.js' defer></script></body></html>")

    out_path = ROOT / "techtrees_calculator.html"
    out_path.write_text("".join(parts), encoding="utf-8")
    print(f"source data: {SRC.name}")
    print(f"wrote {out_path.name}  ({out_path.stat().st_size:,} bytes)")
    print(f"open it directly in a browser — no server needed.")


if __name__ == "__main__":
    main()
