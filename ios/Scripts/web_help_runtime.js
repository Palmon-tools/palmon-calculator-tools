(() => {
  'use strict';
  const content = /*__CONTENT__*/;
  const langs = {en:'English',de:'Deutsch',ja:'日本語',ko:'한국어','zh-Hans':'简体中文','zh-Hant':'繁體中文',th:'ไทย'};
  const key = 'palmon_help_language_v1';
  const browser = navigator.language || 'en';
  const fallback = /^zh/i.test(browser) ? (/TW|HK|MO|Hant/i.test(browser) ? 'zh-Hant' : 'zh-Hans') : browser.split('-')[0];
  let lang = langs[fallback] ? fallback : 'en';
  try { const saved = localStorage.getItem(key); if (langs[saved]) lang = saved; } catch (_) {}
  const tech = !!document.getElementById('mod-research-queue');
  const building = !!document.getElementById('mod-construction-aid');
  const common = {'mod-title':'title','mod-vip':'vip','mod-lifetime-pass':'lifetimePass','mod-guild-official':tech?'guildResearch':'guildBuilding','mod-sanctum':tech?'sanctumResearch':'sanctumBuilding','mod-alliance-tech':tech?'guildTechResearch':'guildTechBuilding','mod-builder-class':tech?'thriftyScience':'costCutter'};
  const inputs = tech ? {...common,'mod-desert-official':'desertOfficial','mod-research-aid':'aid','mod-limudroid':'limudroidSpeed','mod-limudroid-minutes':'palmonResearch','mod-research-queue':'queue','mod-fieldlab-speed1':'fieldLab','mod-fieldlab-speed2':'fieldLab','mod-scholarly-passion':'scholarlyPassion','tree-squad4-active':'squad4'} : building ? {...common,'mod-construction-aid':'aid','mod-monthly-pass':'monthlyPass','mod-master-builder':'masterBuilder','mod-builder-passion':'buildersPassion','mod-palmon-build':'palmonBuilding','mod-desert-sandcraft':'sandcraft','mod-desert-prospect':'prospect','mod-desert-oracle':'oracle','mod-desert-colossus':'colossus','mod-desert-barracks':'barracks','mod-desert-calculus':'buildCalculus'} : {};
  if (building) for (const prefix of ['mod-desert-adv-eng','mod-desert-expansion']) for (const suffix of ['', '2','3']) inputs[prefix+suffix]='desertGeneral';
  function el(tag, cls, txt) { const e=document.createElement(tag); if(cls)e.className=cls; if(txt)e.textContent=txt; return e; }
  const dict=()=>content.languages[lang];
  const ui=k=>dict().ui[k]||k;
  const topicTitle=(topic,override)=> override ? ui(override) : dict().topics[topic].title;
  const style=el('style');
  style.textContent=`
    .palmon-help-field{display:inline-flex;align-items:center;gap:4px;margin:0 12px 6px 0;max-width:100%;vertical-align:middle}
    .palmon-help-field>label{margin:0;min-width:0}
    .palmon-help-btn{box-sizing:border-box;cursor:pointer;background:#272b34;color:#fbbf24;border:1px solid #75602d;border-radius:8px;font-size:13px;font-weight:600;line-height:1.2;padding:7px 10px;text-transform:none;white-space:normal;margin:0}
    .palmon-help-field>.palmon-help-btn{width:30px;height:30px;padding:0;flex:0 0 30px;border-radius:50%;font-size:16px}
    .palmon-help-bar{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin:10px 0}
    .palmon-help-bar select,.palmon-help-dialog select{background:#24242a;color:#fff;border:1px solid #555;border-radius:6px;padding:6px;font-size:14px}
    .palmon-help-dialog{box-sizing:border-box;background:#24242a;color:#f7f7f7;border:1px solid #666;border-radius:14px;width:min(680px,calc(100% - 24px));max-height:88vh;overflow:auto;padding:20px;line-height:1.55}
    .palmon-help-dialog::backdrop{background:#000a}
    .palmon-help-dialog h2{color:#fbbf24;font-size:1.35rem;margin:0 0 12px}
    .palmon-help-dialog p{font-size:1rem;margin:12px 0}
    .palmon-help-dialog img{display:block;width:auto;max-width:100%;height:auto;margin:12px auto;border-radius:8px}
    .palmon-help-dialog .palmon-help-caption{font-size:.85rem;color:#c7c7c7}
    .palmon-help-close{position:sticky;top:0;display:flex;justify-content:space-between;align-items:center;gap:8px;background:#24242a;padding:0 0 8px;z-index:1}
    .palmon-help-details{color:#aaa;font-size:12px;margin:8px 0}
    .palmon-help-details summary{cursor:pointer;color:#fbbf24}
    @media(max-width:600px){.palmon-help-field{display:flex;width:100%;margin-right:0}.palmon-help-field>label{flex:1;width:auto}.palmon-help-dialog{padding:14px}}
    `;
  document.head.append(style);
  const dialog=el('dialog','palmon-help-dialog');
  const head=el('div','palmon-help-close');
  const picker=el('select'); picker.setAttribute('aria-label','Help language');
  for(const [code,name] of Object.entries(langs)){const opt=el('option','',name);opt.value=code;picker.append(opt);}
  picker.value=lang;
  const close=el('button','palmon-help-btn');close.type='button';close.addEventListener('click',()=>dialog.close());
  head.append(picker,close);
  const title=el('h2');title.id='palmon-help-title';dialog.setAttribute('aria-labelledby',title.id);
  const body=el('div');dialog.append(head,title,body);document.body.append(dialog);
  let current=null, previous=null;
  const buttons=[];
  function render(){
    if(!current)return;
    const [topic,override]=current;
    title.textContent=topicTitle(topic,override);close.textContent=ui('Done');picker.value=lang;
    body.replaceChildren(el('p','',dict().topics[topic].text));
    const shots=content.screenshots[topic]||[];
    if(shots.length){
      body.append(el('div','palmon-help-caption',ui('Screenshot language may differ from the app.')));
      for(const path of shots){const img=el('img');img.src='help_screenshots/'+path;img.alt=ui('Game screenshot');img.loading='lazy';img.addEventListener('error',()=>img.remove());body.append(img);}
    }
  }
  const disclaimer=el('div','palmon-help-caption');
  const home=el('a');home.href='index.html';
  const support=el('a');support.href='support.html';
  const privacy=el('a');privacy.href='privacy.html';
  const imprint=el('a');imprint.href='impressum.html';
  const legalLanguage=el('span','palmon-help-caption');
  for(const item of [home,support,privacy,imprint])item.style.color='#fbbf24';
  const notice=el('div','palmon-help-bar');notice.append(disclaimer,home,support,privacy,imprint,legalLanguage);
  function refresh(){disclaimer.textContent=ui("Independent, noncommercial community project. Not affiliated with or endorsed by the game publisher.");home.textContent=ui('Home');support.textContent=ui('Support');privacy.textContent=ui('Privacy');imprint.textContent=ui('Legal notice');privacy.href='privacy.html#'+(lang==='de'?'de':'en');imprint.href='impressum.html#'+(lang==='de'?'de':'en');legalLanguage.textContent=ui('Legal texts are available in German and English. Internet connection required.');for(const [btn,topic,compact,override] of buttons){const name=topicTitle(topic,override);btn.textContent=compact?'?':name;btn.title=ui('Input help')+': '+name;btn.setAttribute('aria-label',btn.title);}}
  picker.addEventListener('change',()=>{lang=picker.value;try{localStorage.setItem(key,lang);}catch(_){}refresh();render();});
  dialog.addEventListener('close',()=>{if(previous)previous.focus();});
  function help(topic,compact=false,override){
    const btn=el('button','palmon-help-btn');btn.type='button';buttons.push([btn,topic,compact,override]);
    btn.addEventListener('click',e=>{e.preventDefault();e.stopPropagation();previous=btn;current=[topic,override];render();if(!dialog.open)dialog.showModal();close.focus();});
    return btn;
  }
  for(const [id,topic] of Object.entries(inputs)){
    const input=document.getElementById(id);if(!input)continue;
    const label=input.closest('label');if(!label)continue;
    const override=id==='mod-construction-aid'?'Construction aid':id==='mod-fieldlab-speed2'?'Field Lab 2 speed (%)':undefined;
    const shortLabels={'mod-limudroid-minutes':'Palmon time bonus per research (min): ','mod-palmon-build':'Palmon time bonus per upgrade (min): ','mod-limudroid':'Limudroid Whiz Kid research speed (%): '};
    if(shortLabels[id])for(const node of label.childNodes)if(node.nodeType===3){node.textContent=shortLabels[id];break;}
    const field=el('span','palmon-help-field');label.before(field);field.append(label,help(topic,true,override));
  }
  const levels=el('div','palmon-help-bar');
  for(const topic of tech?['currentResearch']:building?['currentBuilding','targetBuilding']:['currentFate'])levels.append(help(topic));
  document.querySelector('h1')?.after(notice,levels);
  const auto=document.getElementById(tech?'dev-guild-computed':'dev-computed');
  if(auto){
    const bar=el('div','palmon-help-bar');
    const topics=tech?['developmentResearchCost','developmentResearchSpeed','guildDuel','adeptAcademic','totalSpeed','flatTime']:['developmentBuildingCost','developmentBuildingSpeed','masterMason','totalSpeed','flatTime'];
    for(const topic of topics)bar.append(help(topic,false,tech&&topic==='totalSpeed'?'Research speed':undefined));
    auto.after(bar);
  }
  for(const note of document.querySelectorAll('.modifiers > .note:not([id])')){
    if(note.textContent.length<180)continue;
    const details=el('details','palmon-help-details');details.append(el('summary','','Technical calculation details (English)'));note.before(details);details.append(note);
  }
  refresh();
})();
