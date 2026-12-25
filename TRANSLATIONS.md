# Translations (names of buildings, techs and achievements)

Files: [`translations.json`](translations.json) (for apps) and [`translations.csv`](translations.csv) (for Excel, `;`-separated, UTF-8).
Source: game version 0.5.541, `language_*.lua` of the game package. Names only (no descriptions).

## Languages

`en` English, `de` Deutsch, `fr` Français, `es` Español (España), `esla` Español (Latinoamérica), `it` Italiano,
`pt_BR` Português (Brasil), `pl` Polski, `ru` Русский, `tr` Türkçe, `id` Bahasa Indonesia, `vi` Tiếng Việt, `th` ไทย,
`ar` العربية, `ja` 日本語, `ko` 한국어, `zh_CN` 简体中文, `zh_TW` 繁體中文.

## Structure

Every section maps a text key to `{language code: text}`:

| Section | Key | Used by |
|---|---|---|
| `buildings` | `name_key` | `buildings_final.json` |
| `tech_trees` | `name_key` of the tree | `techtrees_final.json` |
| `techs` | `name_key` of the tech | `techtrees_final.json` |
| `achievements` | fate name key (`achievement_groups` maps `group` → key) | `fates_final.json` |
| `achievement_stages` | `common_stage_<quality>_title` | stage of a fate level |
| `achievement_stats` | stat name key | stats of a fate level |
| `palmons` | Palmon name key | Palmon of a fate |

```js
const tr = await (await fetch('translations.json')).json();
tr.buildings['pgame_buildingname5'].de;   // "Lagerhaus"
```

## Missing texts

If the game has no text for a language (empty or `#N/A`), the fallback order is: English → provisional English name of the
calculator → Simplified Chinese. `meta.fallbacks` lists every `section/key` that was filled this way per language.
Known cases: the Rally Tech tree (no official text yet), `esla` (only partly translated, falls back to `es` first) and
`ja` (many texts are still English in the game).

`language_po.lua` is not included (untranslated copy of German).
