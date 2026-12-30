// Execute the actual pinned web calculator. Capture values before UI rendering.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto');
const root=path.resolve(process.argv[2]||path.join(__dirname,'../..'));
const output=process.argv[3]||path.join(__dirname,'../Packages/PalmonCore/Tests/PalmonCoreTests/Fixtures/fate_reference.json');
const sourceBytes=fs.readFileSync(path.join(root,'fates_calculator.html'));
// The shared help loader is presentation-only; the pinned calculator bytes must otherwise match exactly.
const bytes = Buffer.from(sourceBytes.toString('utf8').replace("<script src='help_content.js' defer></script>",''),'utf8');
const blob=crypto.createHash('sha1').update('blob '+bytes.length+'\0').update(bytes).digest('hex');
if(blob!=='6b6bb63982cfac2dd691ac5d6c6abcb3d92171a7') throw Error('Review changed web source before updating fixtures');
let js=bytes.toString('utf8').match(/<script>([\s\S]*?)<\/script>/)[1];
const marker='  let html = `<div><span class="label">Activated</span>';
if(!js.includes(marker))throw Error('Missing capture point');
js=js.replace(marker,'  return {count:fates.length,active,maxed,remaining:rem,stats,power};\n'+marker)
.replace(/\nrender\(\);\s*$/,'');
const controls={'hide-done':{checked:false},'search':{value:'',addEventListener(){}}};
const ctx=vm.createContext({localStorage:{getItem(){return '{}'},setItem(){}},document:{getElementById:k=>controls[k],addEventListener(){}}});
vm.runInContext(js,ctx);
const data=vm.runInContext('DATA.fates',ctx);
if(data.length!==36 || data.some(f=>f.hidden || f.group<4))throw Error('Catalog mismatch');
const ids=data.map(f=>f.group), all=n=>Object.fromEntries(ids.map(k=>[k,n]));
const mixed=Object.fromEntries(ids.map(k=>[k,k%7]));
const cases=[
 {name:'nothing',stages:{},hideDone:false,query:''},
 {name:'removed_only',stages:{1:6,2:6,3:6},hideDone:false,query:''},
 {name:'activated',stages:all(1),hideDone:false,query:''},
 {name:'all_maxed',stages:all(6),hideDone:true,query:''},
 {name:'mixed',stages:mixed,hideDone:false,query:''},
 {name:'mixed_with_removed',stages:{...mixed,1:6,2:6,3:6},hideDone:false,query:''},
 {name:'search_stat_hide_done',stages:mixed,hideDone:true,query:'attack'},
 {name:'search_hero',stages:mixed,hideDone:false,query:data.find(f=>!f.hidden).heroes[0].name},
 {name:'clamp',stages:{1:99,4:-8,5:4,39:6,999:6},hideDone:false,query:''}
].map(s=>{
 controls['hide-done'].checked=s.hideDone;controls.search.value=s.query;
 ctx.input=s.stages;vm.runInContext('state=input',ctx);
 const totals=vm.runInContext('renderTotals()',ctx);
 const visible=vm.runInContext('visibleFates().map(f=>f.group)',ctx);
 // Per-fate snapshot uses web's stage/remainingCost functions; current bonuses come directly from the selected absolute row.
 const perFate=vm.runInContext(`Object.fromEntries(DATA.fates.map(f=>{const stage=stageOf(f),l=stage>0?f.levels[stage-1]:null;return [f.group,{stage,remaining:remainingCost(f,stage),stats:Object.fromEntries((l?.stats||[]).map(s=>[s.name+(s.pct?'|%':''),s.value])),power:l?.power||0}]}))`,ctx);
 return {...s,totals,visible,perFate};
});
fs.writeFileSync(output,JSON.stringify({sourceBlob:blob,cases})+'\n');
console.log('Generated',cases.length,'web scenarios across',ids.length,'achievements');
