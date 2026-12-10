import assert from 'node:assert/strict';
export function patchPortfolioQO10(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'QO10 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 const boot=';window.irlQO10=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {portfolioPreferences,normalizePortfolio,rememberAdventure,portfolioOrder,reviewCandidates}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 const bridge=`
function qo10Remember(id){
 const p=qo2Snapshot();if(!p.ok||!p.active.some(r=>r.id===id))return;
 qo4Prefs=window.irlQO10.rememberAdventure(qo4State(),id,new Date().toISOString(),p.active.map(r=>r.id));qo4Persist();
}
function qo10Settings(){
 const owner=qo3Owner(),p=qo4State();
 showDialog('<section id="qo10-settings" class="mc4-dialog" aria-label="Journal preferences"></section>');
 const host=el('qo10-settings'),live=()=>host.isConnected&&el('modal').open&&owner===qo3Owner();
 const draft=window.irlQO10.portfolioPreferences(p);
 host.append(qo4Node('h2','Journal preferences'),qo4Node('p','Saved for this account on this device. These settings never change your quest status or rewards.'));
 function select(label,key,options){
  const wrap=qo4Node('label',label),field=qo4Node('select');field.id='qo10-'+key;
  for(const [value,title] of options){const o=qo4Node('option',title);o.value=value;field.append(o)}
  field.value=draft[key];field.onchange=()=>{draft[key]=field.value};wrap.append(field);host.append(wrap)
 }
 select('Card layout','layout',[['compact','Compact'],['detailed','Detailed']]);
 select('Adventure order','sort',[['manual','Manual order'],['recent','Recently opened']]);
 const label=qo4Node('label',undefined,'qo8-check'),check=qo4Node('input');check.type='checkbox';check.id='qo10-review';check.checked=draft.review;check.onchange=()=>{draft.review=check.checked};label.append(check,qo4Node('span','Suggest reviewing unpinned adventures last opened at least 21 days ago'));host.append(label);
 host.append(qo4Node('small','Suggestions use recorded opens on this device, not guessed inactivity. No adventure is paused automatically.'));
 const save=qo4Button('Save preferences',()=>{if(!live())return;qo4Prefs={...qo4State(),layout:draft.layout,sort:draft.sort,review:draft.review};qo4Persist();closeDialog();qo4Repaint()},'mc6-primary');save.id='qo10-save';host.append(save,qo4Button('Cancel',closeDialog));
 const bulk=qo4Button('Select adventures for bulk changes',()=>{if(live())qo8Bulk()});bulk.id='qo10-bulk';bulk.disabled=!qf3Ready();host.append(bulk);
 const reset=qo4Button('Reset filters and ordering',()=>{if(!live()||!confirm('Reset journal filters, pins and manual order? Quest progress is unchanged.'))return;const old=qo4State();qo4Prefs=window.irlQO10.portfolioPreferences({recent:old.recent,layout:old.layout,review:old.review});qo4Persist();closeDialog();qo4Repaint()});host.append(reset);
}
function qo10Review(host,p,prefs){
 const rows=window.irlQO10.reviewCandidates(p.active,prefs,new Date().toISOString());if(!rows.length)return;
 const box=qo4Node('details',undefined,'qo10-review');box.append(qo4Node('summary','Review older adventures · '+rows.length),qo4Node('p','Last opened on this device. These are suggestions only.'));
 for(const r of rows){const row=qo4Node('div',undefined,'qo10-review-row');row.append(qo4Node('b',r.title),qo4Node('small','Last opened '+historyTime(r.lastOpened)),qo5Link(r.id,'Review adventure'));box.append(row)}
 host.append(box);
}
window.addEventListener('irl-profile-change',()=>{if(el('qo10-settings'))closeDialog()});
`;
 replace('function renderMobileQuestsMC6(){',bridge+'\nfunction renderMobileQuestsMC6(){');
 replace('qo4Prefs=window.irlQO4.journalPreferences(raw);return qo4Prefs;','qo4Prefs=window.irlQO10.portfolioPreferences(raw);return qo4Prefs;');
 replace('JSON.stringify({pins:qo4Prefs.pins,order:qo4Prefs.order})','JSON.stringify(window.irlQO10.portfolioPreferences(qo4Prefs))');
 replace('prefs[key]=select.value;qo4Repaint()','prefs[key]=select.value;qo4Persist();qo4Repaint()');
 replace('const prefs=qo4State(),M=window.irlQO4,p=qo2Snapshot(),view=M.activeJournalView(p,prefs);','const stored=qo4State(),M=window.irlQO4,p=qo2Snapshot();const normalized=window.irlQO10.normalizePortfolio(stored,p.active||[]);Object.assign(stored,normalized);const prefs=window.irlQO10.portfolioOrder(p.active||[],stored),view=M.activeJournalView(p,prefs);');
 // Filter controls must mutate the actual preference object, not the derived order.
 replace("],prefs),qo4Filter('Skill'","],stored),qo4Filter('Skill'");
 replace("],prefs),qo4Filter('Progress'","],stored),qo4Filter('Progress'");
 replace("],prefs),qo4Filter('Group by'","],stored),qo4Filter('Group by'");
 replace("['skill','Skill']],prefs));","['skill','Skill']],stored));");
 replace("const manage=qo4Button('Journal options',()=>qo8Bulk());manage.id='qf3-open';manage.disabled=!qf3Ready();","const manage=qo4Button('Journal options',qo10Settings);manage.id='qf3-open';");
 replace("if(view.hero)host.append(qo4Hero(view.hero));","host.dataset.qo10Layout=prefs.layout;host.dataset.qo10Sort=prefs.sort;if(view.hero)host.append(qo4Hero(view.hero));");
 replace("filter.append(controls);host.append(filter);","filter.append(controls);host.append(filter);qo10Review(host,p,prefs);");
 replace("summary.append(main);details.append(summary);","if(prefs.layout==='detailed'){const meta=qo4Node('div',undefined,'qo10-meta');if(r.skills.length)meta.append(qo4Node('small','Skills: '+r.skills.join(' · ')));if(r.next?.minutes!==null&&Number.isFinite(r.next?.minutes))meta.append(qo4Node('small',Math.ceil(r.next.minutes)+' min estimated'));if(Object.hasOwn(prefs.recent,r.id))meta.append(qo4Node('small','Last opened '+historyTime(prefs.recent[r.id])));main.append(meta)}summary.append(main);details.append(summary);");
 replace("summary.append(main);details.append(summary);","summary.append(main);details.append(summary);summary.addEventListener('click',()=>{if(!details.open)qo10Remember(r.id)});");
 replace("function qo5Open(id){\n qo6Forget();","function qo5Open(id){\n qo6Forget();qo10Remember(id);");
 replace("move.disabled=!ordered[index+direction]||prefs.pins.includes(id)!==prefs.pins.includes(ordered[index+direction]?.id);","move.disabled=prefs.sort==='recent'||!ordered[index+direction]||prefs.pins.includes(id)!==prefs.pins.includes(ordered[index+direction]?.id);");
 replace("for(const [direction,label] of [[-1,'Move up'],[1,'Move down']]){const move=qo4Button(label,safe(","if(prefs.sort==='recent')body.append(qo4Node('small','Switch to manual order in Journal options to move adventures.'));for(const [direction,label] of [[-1,'Move up'],[1,'Move down']]){const move=qo4Button(label,safe(");
 replace('</head>',`<style id="qo10-style">
#qo10-settings select{min-height:44px;width:100%;margin:6px 0 12px}#qo10-settings .btn{min-height:44px;width:100%}.qo10-meta{display:grid;gap:3px;margin-top:8px;padding-top:8px;border-top:1px solid rgba(187,166,109,.22)}.qo10-review{padding:10px;border:1px solid rgba(187,166,109,.25);border-radius:8px;margin:8px 0}.qo10-review summary{min-height:44px;display:flex;align-items:center;cursor:pointer}.qo10-review-row{padding:8px 0;display:grid;gap:5px;border-top:1px solid rgba(187,166,109,.22)}
</style></head>`);
 return html;
}
