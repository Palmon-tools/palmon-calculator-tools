const fs = require('node:fs'), vm = require('node:vm');
const assert = require('node:assert/strict');
let pass=0;
function run(file, checks, trimRender=false) {
  let js = fs.readFileSync(file,'utf8').match(/<script>([\s\S]*?)<\/script>/)[1];
  if(trimRender) js=js.replace(/render\(\);\s*$/,'');
  const storage=new Map();
  const context=vm.createContext({document:{addEventListener(){},getElementById(){return {addEventListener(){}}}},localStorage:{getItem:k=>storage.get(k),setItem:(k,v)=>storage.set(k,v)},check:(name,fn)=>{fn();console.log('PASS',name);pass++},assert});
  vm.runInContext(js+'\n'+checks,context);
}
run('techtrees_calculator.html',`
const first = Object.keys(DATA.techByKey)[0], tech=DATA.techByKey[first];
check('tech: max level has no remaining costs',()=>assert.equal(remainingCost(tech,tech.max_level).time,0));
check('tech: import clamps and drops unknown keys',()=>{let x=sanitizeLevels({[first]:999999,unknown:1});assert.equal(x[first],tech.max_level);assert.equal(x.unknown,undefined)});
check('tech: level 0 ignored',()=>assert.equal(remainingCost({levels:[{level:0,cost:{Gold:99},up_time_seconds:9},{level:1,cost:{Gold:10},up_time_seconds:11}]},0).totals.Gold,10));
check('tech: time floor + flat per level',()=>assert.equal(adjustedTimeFromLevels([11,9,2],0.5,2),5));
check('tech: separate material/electricity/badge factors',()=>{assert.equal(factorForResource('Gold',0.9,0.8),0.9);assert.equal(factorForResource('Electricity',0.9,0.8),0.8);assert.equal(factorForResource('TriumphBadge',0.9,0.8),1)});
`);
run('buildings_calculator.html',`
const first=Object.keys(DATA.buildingByKey)[0];
const synthetic={levels:[{level:1,cost:{Gold:11},up_time_seconds:100},{level:2,cost:{Gold:11},up_time_seconds:100}]};
check('building: one tomato and pumpkin farm, no storehouse or guild hall',()=>{const keys=Object.keys(DATA.buildingByKey);assert.equal(keys.length,65);assert.equal(keys.filter(k=>k==='pgame_buildingname3'||k.startsWith('pgame_buildingname3#')).length,1);assert.equal(keys.filter(k=>k==='pgame_buildingname24'||k.startsWith('pgame_buildingname24#')).length,1);assert.ok(!keys.some(k=>k==='pgame_buildingname5'||k.startsWith('pgame_buildingname5#')||k==='pgame_buildingname59'||k.startsWith('pgame_buildingname59#')));});
check('building: obsolete slots ignored without touching retained slots',()=>{const old={pgame_buildingname3:10,'pgame_buildingname3#2':12,pgame_buildingname24:8,'pgame_buildingname24#2':9,pgame_buildingname5:14,pgame_buildingname59:15};assert.equal(JSON.stringify(sanitizeLevels(old)),JSON.stringify({pgame_buildingname3:10,pgame_buildingname24:8}));assert.equal(JSON.stringify(sanitizeTargets(old)),JSON.stringify({pgame_buildingname3:10,pgame_buildingname24:8}));});
check('building: target below current is zero',()=>assert.equal(remainingCost(synthetic,2,1,{res:0.9,coin:1}).time,0));
check('building: round per level',()=>assert.equal(remainingCost(synthetic,0,2,{res:0.9,coin:1}).adjTotals.Gold,20));
check('building: target only includes requested levels',()=>assert.equal(remainingCost(synthetic,0,1,{res:0.9,coin:1}).totals.Gold,11));
check('building: later slot uses same catalog but independent saved key',()=>{let [slot,base]=Object.entries(DATA.instanceOf)[0];assert.notEqual(slot,base);assert.equal(DATA.buildingByKey[slot],DATA.buildingByKey[base]);let clean=sanitizeLevels({[slot]:1,[base]:0});assert.notEqual(clean[slot],clean[base])});
check('building: default target does not exceed cap',()=>assert.ok(defaultTarget(first)<=DATA.buildingByKey[first].max_level));
`);
run('fates_calculator.html',`
check('fates: stage 0 to I is free',()=>{let f=DATA.fates[0];assert.equal(JSON.stringify(remainingCost(f,0)),JSON.stringify(remainingCost(f,1)))});
check('fates: stage VI has no remaining upgrade cost',()=>assert.equal(Object.keys(remainingCost(DATA.fates[0],6)).length,0));
check('fates: only 36 supported IDs',()=>{assert.equal(DATA.fates.length,36);assert.ok(DATA.fates.every(f=>f.group>=4 && f.group<=39 && !f.hidden))});
check('fates: removed progress ignored, retained progress preserved',()=>{const clean=normalizeState({1:6,2:5,3:4,4:3,39:6});assert.equal(JSON.stringify(clean),JSON.stringify({4:3,39:6}))});
check('fates: percent basis conversion',()=>assert.equal(fmtStat({pct:true,value:125}),'1.25%'));
`,true);
console.log('PASS total',pass);
