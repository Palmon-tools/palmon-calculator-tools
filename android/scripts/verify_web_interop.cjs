// Exercise original file import/export handlers with browser I/O stubs.
// Fates has no file UI; its original localStorage normalization is tested instead.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const [root,dir]=process.argv.slice(2);
for(const [kind,file] of [['technology','techtrees_calculator.html'],['buildings','buildings_calculator.html'],['achievements','fates_calculator.html']]){
 const input=fs.readFileSync(path.join(dir,kind+'-android.json'),'utf8'),memory=new Map();
 let returned,alerts=[];
 const js=fs.readFileSync(path.join(root,file),'utf8').match(/<script>([\s\S]*?)<\/script>/)[1];
 if(kind==='achievements')memory.set('palmon_fates_v1',input);
 const ctx=vm.createContext({
  localStorage:{getItem:k=>memory.get(k)||null,setItem:(k,v)=>memory.set(k,v)},
  document:{addEventListener(){},getElementById(){return {addEventListener(){}}},querySelectorAll(){return []},createElement(tag){
   return tag==='input'?{click(){this.onchange({target:{files:[input]}})}}:{click(){}};
  }},
  FileReader:class{readAsText(s){this.result=s;this.onload();}},
  Blob:class{constructor(parts){returned=parts.join('');}},
  URL:{createObjectURL(){return 'fixture'},revokeObjectURL(){}},
  location:{reload(){}},alert:x=>alerts.push(x),
 });
 // The fate page directly renders at the end; omit only the initial render call.
 const source=kind==='achievements'?js.replace(/\brender\(\);\s*$/,''):js;
 vm.runInContext(source,ctx);
 if(kind==='achievements'){returned=vm.runInContext('JSON.stringify(normalizeState(state))',ctx);}
 else {vm.runInContext('importLevels(); exportLevels();',ctx);assert.deepEqual(alerts,[]);}
 assert.deepEqual(JSON.parse(returned),JSON.parse(input),kind);
 fs.writeFileSync(path.join(dir,kind+'-web.json'),returned);
}
console.log('PASS: original website research/building file handlers and fate state normalization.');
