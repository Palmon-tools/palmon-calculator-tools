// Exercise original website cost/time helpers against every authored level.
// The main fixture generators pin and verify the HTML before this script runs.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const [root,dir]=process.argv.slice(2);
const out=[];
for(const [kind,file,ref] of [['technology','techtrees_calculator.html','technology_reference.json'],['buildings','buildings_calculator.html','building_reference.json']]){
 const ctx=vm.createContext({localStorage:{getItem(){return null},setItem(){}},document:{addEventListener(){},getElementById(){return null},querySelectorAll(){return []}}});
 vm.runInContext(fs.readFileSync(path.join(root,file),'utf8').match(/<script>([\s\S]*?)<\/script>/)[1],ctx);
 const data=vm.runInContext(kind==='technology'?'DATA.techByKey':'DATA.buildingByKey',ctx);
 const levelTime=vm.runInContext('levelTime',ctx);
 const factor=vm.runInContext('factorForResource',ctx);
 const adjusted=kind==='buildings'?vm.runInContext('adjustedCost',ctx):null;
 const general=kind==='buildings'?vm.runInContext('desertGeneralPct',ctx):null;
 const specific=kind==='buildings'?vm.runInContext('desertSpecificPct',ctx):null;
 for(const c of JSON.parse(fs.readFileSync(path.join(dir,ref))).cases){
  const f=c.factors;
  for(const [key,item] of Object.entries(data)){
   const type=item.build_type;
   const speed=kind==='buildings'?f.speedBonusPct+(type>=71&&type<=75?general(c.modifiers)+specific(type,c.modifiers):0):0;
   const tf=kind==='buildings'?1/(1+speed/100):f.timeFactor;
   const factors={res:f.materialFactor,coin:f.coinFactor};
   for(const l of item.levels){
    if(l.level<=0)continue;
    const cost=l.cost||{};
    const net=Object.fromEntries(Object.entries(cost).map(([k,v])=>[k,kind==='buildings'?adjusted(k,v,factors):Math.round(v*factor(k,f.materialFactor,f.electricityFactor))]));
    out.push({kind,scenario:c.name,key,level:l.level,rawResources:cost,adjustedResources:net,rawTimeSeconds:l.up_time_seconds||0,adjustedTimeSeconds:levelTime(l.up_time_seconds||0,tf,f.flatSeconds),stages:1});
   }
  }
 }
}
fs.writeFileSync(path.join(dir,'details.json'),JSON.stringify({cases:out}));
console.log('Generated',out.length,'website level detail references');
