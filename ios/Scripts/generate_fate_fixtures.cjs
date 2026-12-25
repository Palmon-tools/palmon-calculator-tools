// Execute the actual pinned web calculator. Capture values before UI rendering.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto');
const root=path.resolve(process.argv[2]||path.join(__dirname,'../..'));
const output=process.argv[3]||path.join(__dirname,'../Packages/PalmonCore/Tests/PalmonCoreTests/Fixtures/fate_reference.json');
const bytes=fs.readFileSync(path.join(root,'fates_calculator.html'));
const blob=crypto.createHash('sha1').update('blob '+bytes.length+'\0').update(bytes).digest('hex');
if(blob!=='38e73359da2f05777efe09d864f6e8d4f3d2ee3c') throw Error('Review changed web source before updating fixtures');
let js=bytes.toString('utf8').match(/<script>([\s\S]*?)<\/script>/)[1];
const marker='  let html = `<div><span class="label">Activated</span>';
if(!js.includes(marker))throw Error('Missing capture point');
js=js.replace(marker,'  return {count:fates.length,active,maxed,remaining:rem,stats,power};\n'+marker)
.replace(/\nrender\(\);\s*$/,'');
const controls={'show-hidden':{checked:false},'hide-done':{checked:false},'search':{value:'',addEventListener(){}}};
const ctx=vm.createContext({localStorage:{getItem(){return '{}'},setItem(){}},document:{getElementById:k=>controls[k],addEventListener(){}}});
vm.runInContext(js,ctx);
const data=vm.runInContext('DATA.fates',ctx);
if(data.length!==39)throw Error('Catalog mismatch');
const ids=data.map(f=>f.group), all=n=>Object.fromEntries(ids.map(k=>[k,n]));
const mixed=Object.fromEntries(ids.map(k=>[k,k%7]));
const cases=[
 {name:'nothing_visible',stages:{},showHidden:false,hideDone:false,query:''},
 {name:'nothing_all',stages:{},showHidden:true,hideDone:false,query:''},
 {name:'activated_visible',stages:all(1),showHidden:false,hideDone:false,query:''},
 {name:'all_maxed',stages:all(6),showHidden:true,hideDone:true,query:''},
 {name:'mixed_visible',stages:mixed,showHidden:false,hideDone:false,query:''},
 {name:'mixed_all',stages:mixed,showHidden:true,hideDone:false,query:''},
 {name:'search_stat_hide_done',stages:mixed,showHidden:true,hideDone:true,query:'attack'},
 {name:'search_hero',stages:mixed,showHidden:false,hideDone:false,query:data.find(f=>!f.hidden).heroes[0].name},
 {name:'clamp',stages:{1:99,4:-8,5:4,39:6,999:6},showHidden:true,hideDone:false,query:''}
].map(s=>{
 controls['show-hidden'].checked=s.showHidden;controls['hide-done'].checked=s.hideDone;controls.search.value=s.query;
 ctx.input=s.stages;vm.runInContext('state=input',ctx);
 const totals=vm.runInContext('renderTotals()',ctx);
 const visible=vm.runInContext('visibleFates().map(f=>f.group)',ctx);
 // Per-fate snapshot uses web's stage/remainingCost functions; current bonuses come directly from the selected absolute row.
 const perFate=vm.runInContext(`Object.fromEntries(DATA.fates.map(f=>{const stage=stageOf(f),l=stage>0?f.levels[stage-1]:null;return [f.group,{stage,remaining:remainingCost(f,stage),stats:Object.fromEntries((l?.stats||[]).map(s=>[s.name+(s.pct?'|%':''),s.value])),power:l?.power||0}]}))`,ctx);
 return {...s,totals,visible,perFate};
});
fs.writeFileSync(output,JSON.stringify({sourceCommit:'9f5875bd8f99fe1b595d5944b5989d973241b4f3',cases})+'\n');
console.log('Generated',cases.length,'web scenarios across',ids.length,'achievements');
