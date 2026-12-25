// Evaluate the exact pinned web formulas, not an independently rewritten reference.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto');
const root=path.resolve(process.argv[2]||path.join(__dirname,'../..'));
const output=process.argv[3]||path.join(__dirname,'../Packages/PalmonCore/Tests/PalmonCoreTests/Fixtures/building_reference.json');
const bytes=fs.readFileSync(path.join(root,'buildings_calculator.html'));
const blob=crypto.createHash('sha1').update('blob '+bytes.length+'\0').update(bytes).digest('hex');
if(blob!=='d0a1608e7379db38bc9e9af8fa398b44e65ef707') throw Error('Review changed web source before updating fixtures');
const html=bytes.toString('utf8');
let js=html.match(/<script>([\s\S]*?)<\/script>/)[1];
const marker="  const grandEl = document.getElementById('grand-totals');";
const tileMarker="    grand.rawTime += rem.time;";
if(!js.includes(marker)||!js.includes(tileMarker)) throw Error('Source instrumentation mismatch');
js=js.replace('  const grand = { totals: {}, adjTotals: {}, rawTime: 0, adjTime: 0 };','  const perInstance = {}; const grand = { totals: {}, adjTotals: {}, rawTime: 0, adjTime: 0 };')
.replace(tileMarker,'    perInstance[key] = {rawResources:rem.totals,adjustedResources:rem.adjTotals,rawTimeSeconds:rem.time,adjustedTimeSeconds:adjTime,stages:rem.levelTimes.length};\n'+tileMarker)
.replace(marker,'  return {grand,perInstance,devResourcePct,devSpeedPct,masterMasonMin,speedBonusSum,fac,flatSeconds};\n'+marker);
const memory=new Map(), stub={innerHTML:'',classList:{toggle(){}}};
const unescape=s=>s.replace(/&amp;/g,'&').replace(/&quot;/g,'"').replace(/&#x27;/g,"'").replace(/&lt;/g,'<').replace(/&gt;/g,'>');
const tiles=[...html.matchAll(/<div class="tile" data-key="([^"]+)">/g)].map(m=>({dataset:{key:unescape(m[1])},querySelector:()=>stub,classList:{toggle(){}}}));
const ctx=vm.createContext({localStorage:{getItem:k=>memory.get(k),setItem:(k,v)=>memory.set(k,v)},document:{addEventListener(){},getElementById(){return null},querySelectorAll(){return tiles}}});
vm.runInContext(js,ctx);
const data=vm.runInContext('DATA.buildingByKey',ctx), keys=tiles.map(t=>t.dataset.key);
if(keys.length!==73||new Set(keys).size!==73)throw Error('Tile count mismatch');
const defaults=vm.runInContext('loadModifiers()',ctx);
const devKeys=vm.runInContext('[DEV_PRECISION_ENGINEERING_KEY,...DEV_EFFICIENT_CONSTRUCTION_KEYS,DEV_MASTER_MASON_KEY]',ctx);
const dev=Object.fromEntries(devKeys.map(k=>[k,5]));
const peak=keys.find(k=>data[k].levels.some(l=>l.level===30.1));
const slot=keys.find(k=>k.endsWith('#2'));
const max=Object.fromEntries(keys.map(k=>[k,data[k].max_level]));
const boost={title:60,constructionAid:20,vip:50,lifetimePass:true,monthlyPass:true,builderClassPct:5,masterBuilderPct:25,builderPassionMin:36,palmonBuildMin:357.33,guildOfficialPct:2,sanctumPct:22,allianceTechPct:10,desertAdvEng:5,desertAdvEng2:4,desertAdvEng3:3,desertExpansion:5,desertExpansion2:4,desertExpansion3:3,desertSandcraft:5,desertProspect:4,desertOracle:3,desertColossus:2,desertBarracks:1,desertCalculus:2.5};
// Exact modifiers in Marcel's 2026-12-25 screenshots. Levels not supplied:
 // default 0→35 and a separate explicit mixed target case.
const screenshot={title:0,constructionAid:0,vip:50,lifetimePass:true,monthlyPass:true,builderClassPct:5,masterBuilderPct:25,builderPassionMin:180,palmonBuildMin:357,guildOfficialPct:0,sanctumPct:20,allianceTechPct:10,desertAdvEng:5,desertAdvEng2:5,desertAdvEng3:5,desertExpansion:5,desertExpansion2:5,desertExpansion3:5,desertSandcraft:0,desertProspect:0,desertOracle:0,desertColossus:0,desertBarracks:0,desertCalculus:0};
const scenarios=[
{name:'defaults',levels:{},targets:{},tech:{},overrides:{}},
{name:'all_boosts_and_development',levels:{},targets:{},tech:dev,overrides:boost},
{name:'peak_and_independent_slot',levels:{[peak]:30.1,[slot]:12},targets:{[peak]:30.4,[slot]:17},tech:{[devKeys[0]]:3,[devKeys[5]]:2},overrides:{builderClassPct:2,palmonBuildMin:0.01}},
{name:'all_maxed',levels:max,targets:max,tech:dev,overrides:{}},
{name:'zero_time_floor',levels:{},targets:{},tech:{},overrides:{palmonBuildMin:100000000}},
{name:'targets_below_current',levels:{[peak]:30.2,[slot]:20},targets:{[peak]:30.1,[slot]:0},tech:{},overrides:{}},
{name:'marcel_screenshot_default_targets',levels:{},targets:{},tech:dev,overrides:screenshot},
{name:'marcel_screenshot_peak_and_desert',levels:{[peak]:30,[slot]:30.1,building71_name:30,building72_name:0},targets:{[peak]:30.1,[slot]:30.2,building71_name:31,building72_name:35},tech:dev,overrides:screenshot},
{name:'marcel_armigo_hut_31_1_to_35',levels:{pgame_buildingname15:31.1},targets:{...Object.fromEntries(keys.map(k=>[k,0])),pgame_buildingname15:35},tech:dev,overrides:screenshot}
];
const cases=scenarios.map(s=>{
 const modifiers={...defaults,...s.overrides};
 for (const [k,v] of Object.entries({palmon_building_levels_v1:s.levels,palmon_building_targets_v1:s.targets,palmon_current_levels_v1:s.tech,palmon_building_modifiers_v1:modifiers})) memory.set(k,JSON.stringify(v));
 const r=vm.runInContext('recalcAll()',ctx);
 const fmt=vm.runInContext('fmtTime',ctx);
 const displays=Object.fromEntries(Object.entries(r.perInstance).map(([k,v])=>[k,fmt(v.adjustedTimeSeconds)]));
 return {name:s.name,levels:s.levels,targets:s.targets,tech:s.tech,modifiers,grand:{rawResources:r.grand.totals,adjustedResources:r.grand.adjTotals,rawTimeSeconds:r.grand.rawTime,adjustedTimeSeconds:r.grand.adjTime,stages:Object.values(r.perInstance).reduce((a,b)=>a+b.stages,0)},instances:r.perInstance,display:{grand:fmt(r.grand.adjTime),instances:displays},factors:{developmentResourcePct:r.devResourcePct,developmentSpeedPct:r.devSpeedPct,masterMasonMinutes:r.masterMasonMin,speedBonusPct:r.speedBonusSum,materialFactor:r.fac.res,coinFactor:r.fac.coin,flatSeconds:r.flatSeconds}};
});
fs.writeFileSync(output,JSON.stringify({sourceCommit:'9f5875bd8f99fe1b595d5944b5989d973241b4f3',cases})+'\n');
console.log('Generated',cases.length,'web scenarios across',tiles.length,'building slots');
