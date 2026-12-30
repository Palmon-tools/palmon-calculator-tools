// Evaluate the exact pinned web formulas, not an independently rewritten reference.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto');
const root=path.resolve(process.argv[2]||path.join(__dirname,'../..'));
const output=process.argv[3]||path.join(__dirname,'../Packages/PalmonCore/Tests/PalmonCoreTests/Fixtures/building_reference.json');
const sourceBytes=fs.readFileSync(path.join(root,'buildings_calculator.html'));
// The shared help loader is presentation-only; the pinned calculator bytes must otherwise match exactly.
const bytes = Buffer.from(sourceBytes.toString('utf8').replace("<script src='help_content.js' defer></script>",''),'utf8');
const blob=crypto.createHash('sha1').update('blob '+bytes.length+'\0').update(bytes).digest('hex');
if(blob!=='f3f1b53332e9d73156a44fa46fc290582d7e0a4a') throw Error('Review changed web source before updating fixtures');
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
if(keys.length!==65||new Set(keys).size!==65)throw Error('Tile count mismatch');
const defaults=vm.runInContext('loadModifiers()',ctx);
const devKeys=vm.runInContext('[DEV_PRECISION_ENGINEERING_KEY,...DEV_EFFICIENT_CONSTRUCTION_KEYS,DEV_MASTER_MASON_KEY]',ctx);
const dev=Object.fromEntries(devKeys.map(k=>[k,5]));
const peak=keys.find(k=>data[k].levels.some(l=>l.level===30.1));
const slot=keys.find(k=>k.endsWith('#2'));
const max=Object.fromEntries(keys.map(k=>[k,data[k].max_level]));
const boost={title:60,constructionAid:20,vip:50,lifetimePass:true,monthlyPass:true,builderClassPct:5,masterBuilderPct:25,builderPassionMin:36,palmonBuildMin:123.45,guildOfficialPct:2,sanctumPct:22,allianceTechPct:10,desertAdvEng:5,desertAdvEng2:4,desertAdvEng3:3,desertExpansion:5,desertExpansion2:4,desertExpansion3:3,desertSandcraft:5,desertProspect:4,desertOracle:3,desertColossus:2,desertBarracks:1,desertCalculus:2.5};
// Synthetic inputs only; no player-specific progress or modifiers.
const moderate={title:15,constructionAid:10,vip:20,lifetimePass:false,monthlyPass:true,builderClassPct:2,masterBuilderPct:10,builderPassionMin:36,palmonBuildMin:120,guildOfficialPct:2,sanctumPct:20,allianceTechPct:5,desertAdvEng:2,desertExpansion:2};
const scenarios=[
{name:'defaults',levels:{},targets:{},tech:{},overrides:{}},
{name:'all_boosts_and_development',levels:{},targets:{},tech:dev,overrides:boost},
{name:'peak_and_independent_slot',levels:{[peak]:30.1,[slot]:12},targets:{[peak]:30.4,[slot]:17},tech:{[devKeys[0]]:3,[devKeys[5]]:2},overrides:{builderClassPct:2,palmonBuildMin:0.01}},
{name:'all_maxed',levels:max,targets:max,tech:dev,overrides:{}},
{name:'zero_time_floor',levels:{},targets:{},tech:{},overrides:{palmonBuildMin:100000000}},
{name:'targets_below_current',levels:{[peak]:30.2,[slot]:20},targets:{[peak]:30.1,[slot]:0},tech:{},overrides:{}},
{name:'synthetic_moderate_targets',levels:{},targets:{},tech:dev,overrides:moderate},
{name:'synthetic_peak_and_desert',levels:{[peak]:30,[slot]:12,building71_name:15},targets:{[peak]:30.2,[slot]:16,building71_name:18},tech:dev,overrides:moderate},
{name:'synthetic_single_building',levels:{pgame_buildingname15:5},targets:{...Object.fromEntries(keys.map(k=>[k,0])),pgame_buildingname15:8},tech:{},overrides:{...moderate,builderPassionMin:0,palmonBuildMin:0}}

];
// Only compare identical, selectable input values. Injecting invalid select values into
// localStorage bypasses the website UI and can disagree with native normalization.
const selectFields = {
  'mod-title':'title', 'mod-construction-aid':'constructionAid', 'mod-vip':'vip',
  'mod-guild-official':'guildOfficialPct', 'mod-sanctum':'sanctumPct',
  'mod-alliance-tech':'allianceTechPct', 'mod-builder-class':'builderClassPct',
  'mod-master-builder':'masterBuilderPct', 'mod-builder-passion':'builderPassionMin',
  'mod-desert-adv-eng':'desertAdvEng', 'mod-desert-adv-eng2':'desertAdvEng2',
  'mod-desert-adv-eng3':'desertAdvEng3', 'mod-desert-expansion':'desertExpansion',
  'mod-desert-expansion2':'desertExpansion2', 'mod-desert-expansion3':'desertExpansion3',
  'mod-desert-sandcraft':'desertSandcraft', 'mod-desert-prospect':'desertProspect',
  'mod-desert-oracle':'desertOracle', 'mod-desert-colossus':'desertColossus',
  'mod-desert-barracks':'desertBarracks', 'mod-desert-calculus':'desertCalculus'
};
const selectOptions = new Map([...html.matchAll(/<select\b[^>]*\bid="(mod-[^"]+)"[^>]*>([\s\S]*?)<\/select>/g)]
  .map(([,id,body])=>[id,new Set([...body.matchAll(/<option\b[^>]*\bvalue="([^"]+)"/g)].map(([,v])=>Number(v)))]));
if(selectOptions.size!==Object.keys(selectFields).length ||
   Object.keys(selectFields).some(id=>!selectOptions.has(id)||!selectOptions.get(id).size)) throw Error('Modifier select mapping mismatch');
function validateModifiers(name,modifiers) {
  for(const [id,key] of Object.entries(selectFields)) {
    if(!selectOptions.get(id).has(modifiers[key])) throw Error(name+': '+key+'='+modifiers[key]+' is not a selectable web value');
  }
  for(const key of ['lifetimePass','monthlyPass']) if(typeof modifiers[key]!=='boolean') throw Error(name+': invalid '+key);
  if(!Number.isFinite(modifiers.palmonBuildMin)||modifiers.palmonBuildMin<0||modifiers.palmonBuildMin>100000000) throw Error(name+': invalid Palmon time');
}
const cases=scenarios.map(s=>{
 const modifiers={...defaults,...s.overrides};
 validateModifiers(s.name,modifiers);
 for (const [k,v] of Object.entries({palmon_building_levels_v1:s.levels,palmon_building_targets_v1:s.targets,palmon_current_levels_v1:s.tech,palmon_building_modifiers_v1:modifiers})) memory.set(k,JSON.stringify(v));
 const r=vm.runInContext('recalcAll()',ctx);
 const fmt=vm.runInContext('fmtTime',ctx);
 const displays=Object.fromEntries(Object.entries(r.perInstance).map(([k,v])=>[k,fmt(v.adjustedTimeSeconds)]));
 return {name:s.name,levels:s.levels,targets:s.targets,tech:s.tech,modifiers,grand:{rawResources:r.grand.totals,adjustedResources:r.grand.adjTotals,rawTimeSeconds:r.grand.rawTime,adjustedTimeSeconds:r.grand.adjTime,stages:Object.values(r.perInstance).reduce((a,b)=>a+b.stages,0)},instances:r.perInstance,display:{grand:fmt(r.grand.adjTime),instances:displays},factors:{developmentResourcePct:r.devResourcePct,developmentSpeedPct:r.devSpeedPct,masterMasonMinutes:r.masterMasonMin,speedBonusPct:r.speedBonusSum,materialFactor:r.fac.res,coinFactor:r.fac.coin,flatSeconds:r.flatSeconds}};
});
fs.writeFileSync(output,JSON.stringify({sourceBlob:blob,cases})+'\n');
console.log('Generated',cases.length,'web scenarios across',tiles.length,'building slots');
