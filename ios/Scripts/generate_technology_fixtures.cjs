// Capture results from the checked-in generated web calculator. The original source
// formulas are evaluated unchanged; a return is inserted immediately before rendering.
const fs = require('node:fs'), path = require('node:path'), vm = require('node:vm'), crypto = require('node:crypto');
const root = path.resolve(process.argv[2] || path.join(__dirname, '../..'));
const output = process.argv[3] || path.join(__dirname, '../Packages/PalmonCore/Tests/PalmonCoreTests/Fixtures/technology_reference.json');
const sourceBytes = fs.readFileSync(path.join(root,'techtrees_calculator.html'));
// The shared help loader is presentation-only; the pinned calculator bytes must otherwise match exactly.
const bytes = Buffer.from(sourceBytes.toString('utf8').replace("<script src='help_content.js' defer></script>",''),'utf8');
const blob = crypto.createHash('sha1').update('blob '+bytes.length+'\0').update(bytes).digest('hex');
if(blob !== '6216c0b246ee64513576c70be23d4088633b5042') throw Error('Fixture source must match the pinned web calculator blob');
const html = bytes.toString('utf8');
let js = html.match(/<script>([\s\S]*?)<\/script>/)[1];
const marker = "  const grandEl = document.getElementById('grand-totals');";
if (!js.includes(marker)) throw Error('Web source changed: review fixture instrumentation');
js = js.replace(marker, "  return {grand, treeSubtotals, devResourcePct, devSpeedPct, guildDuelSpeedPct, adeptAcademicMin, speedBonusSum, materialFactor, electricityFactor, timeFactor, flatSeconds};\n" + marker);
const memory = new Map(), stub = {innerHTML:'',classList:{toggle(){}}};
let tiles = [];
const context = vm.createContext({localStorage:{getItem:k=>memory.get(k),setItem:(k,v)=>memory.set(k,v)}, document:{addEventListener(){},getElementById(){return null},querySelectorAll(){return tiles}}});
vm.runInContext(js,context);
const keys = vm.runInContext('DATA.treeTechs',context);
const unescape = s => s.replace(/&amp;/g,'&').replace(/&quot;/g,'"').replace(/&#x27;/g,"'").replace(/&lt;/g,'<').replace(/&gt;/g,'>');
tiles = [...html.matchAll(/<div class="tile" data-key="([^"]+)" data-tree="([^"]+)">/g)].map(m=>({dataset:{key:unescape(m[1]),tree:unescape(m[2])},querySelector:()=>stub,classList:{toggle(){}}}));
if(tiles.length !== Object.values(keys).flat().length) throw Error('Tile count mismatch');
const techs = vm.runInContext('DATA.techByKey',context);
const defaults = vm.runInContext('loadModifiers()',context);
const max = names => Object.fromEntries(names.map(k=>[k,techs[k].max_level]));
const dev = vm.runInContext('[DEV_EFFICIENT_RESEARCH_KEY, DEV_ADEPT_ACADEMIC_KEY, ...DEV_QUICK_MINDS_KEYS]',context);
const boost = {title:60, researchAid:20,vip:15,lifetimePass:true,fieldlabSpeedPct1:13.25,fieldlabSpeedPct2:36.5,builderClassPct:5,limudroidPct:12.34,limudroidMinuteBonus:22.33,scholarlyPassionMin:36,guildOfficialPct:2,sanctumPct:22,allianceTechPct:9,desertOfficialPct:40,squad4Active:true};
const scenarios = [
 {name:'zero_default',levels:{},overrides:{}},
 {name:'development_and_guild_queue1',levels:{...max(dev),...max(keys['Guild Duel'])},overrides:boost},
 {name:'development_and_guild_queue2',levels:{...max(dev),...max(keys['Guild Duel'])},overrides:{...boost,researchQueue:2}},
 {name:'partial_levels_squad4_off',levels:{[dev[0]]:3,[dev[1]]:2,[dev[2]]:1},overrides:{builderClassPct:2,limudroidMinuteBonus:0.01,fieldlabSpeedPct1:10}},
 {name:'all_maxed',allMaxed:true,levels:{},overrides:{}},
 {name:'zero_time_floor',levels:{},overrides:{limudroidMinuteBonus:100000000}},
];
const fixtures = scenarios.map(s=>{
 const levels=s.allMaxed?max(Object.keys(techs)):s.levels;
 const modifiers={...defaults,...s.overrides};
 memory.set('palmon_current_levels_v1',JSON.stringify(levels));
 memory.set('palmon_modifiers_v1',JSON.stringify(modifiers));
 const result=vm.runInContext('recalcAll()',context);
 const toTotals=(x)=>({rawResources:x.totals,adjustedResources:Object.fromEntries(Object.entries(x.totals).map(([k,v])=>[k,Math.round(v*vm.runInContext('factorForResource',context)(k,result.materialFactor,result.electricityFactor))])),rawTimeSeconds:x.rawTime,adjustedTimeSeconds:x.adjTime});
 return {name:s.name,allMaxed:!!s.allMaxed,levels:s.levels,modifiers,grand:toTotals(result.grand),trees:Object.fromEntries(Object.entries(result.treeSubtotals).map(([k,v])=>[k,toTotals(v)])),factors:{developmentResourcePct:result.devResourcePct,developmentSpeedPct:result.devSpeedPct,guildDuelSpeedPct:result.guildDuelSpeedPct,adeptAcademicMinutes:result.adeptAcademicMin,speedBonusPct:result.speedBonusSum,materialFactor:result.materialFactor,electricityFactor:result.electricityFactor,timeFactor:result.timeFactor,flatSeconds:result.flatSeconds}};
});
fs.writeFileSync(output,JSON.stringify({sourceCommit:'9f5875bd8f99fe1b595d5944b5989d973241b4f3',cases:fixtures},null,2)+'\n');
console.log('Generated',fixtures.length,'actual web reference scenarios;',output);
