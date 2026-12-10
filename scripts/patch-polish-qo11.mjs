import assert from 'node:assert/strict';
export function patchQuestPolishQO11(html){
 const replace=(a,b)=>{assert(html.includes(a),'QO11 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 // Cache only during one synchronous paint. Never use a cached projection
 // between clicks, saves, account changes, or async claim callbacks.
 replace("function qo2Snapshot(){try{return qo2Build()}catch{return window.irlQO2.projectAdventurePresentation({})}}",`let qo11Paint=null;
let qo11LastPaint={builds:0,requests:0};
function qo2Snapshot(){
 const scope=qo11Paint,owner=qo3Owner();
 if(scope){scope.requests++;if(scope.owner===owner&&scope.state===S&&scope.snapshot)return scope.snapshot}
 let result;try{result=qo2Build()}catch{result=window.irlQO2.projectAdventurePresentation({})}
 if(scope){scope.builds++;scope.owner=owner;scope.state=S;scope.snapshot=result}
 return result;
}
window.irlQuestRenderQO11={stats:()=>({...qo11LastPaint})};
`);
 replace('function renderMobileQuestsMC6(){',`function renderMobileQuestsMC6(){
 const previous=qo11Paint,scope={owner:qo3Owner(),state:S,snapshot:null,builds:0,requests:0};
 qo11Paint=scope;
 try{return qo11RenderJournal()}finally{qo11Paint=previous;qo11LastPaint={builds:scope.builds,requests:scope.requests}}
}
function qo11RenderJournal(){`);
 // Selected details do not construct unrelated chapter cards or journal
 // wrappers. Keep the existing binding functions, including native forms.
 replace('function renderMobileQuestsLegacyQO3(){','function renderMobileQuestsLegacyQO3(selectedId=null){');
 replace('journalNames=new Set(presentation.active.flatMap(r=>r.members.map(m=>m.name)))','journalNames=new Set(presentation.active.filter(r=>!selectedId||r.id===selectedId).flatMap(r=>r.members.map(m=>m.name)))');
 replace('if(presentation.ok){for(let i=known.length-1;i>=0;i--)if(!journalNames.has(known[i].name))known.splice(i,1)}known.push(...native);','if(presentation.ok){for(let i=known.length-1;i>=0;i--)if(!journalNames.has(known[i].name))known.splice(i,1)}known.push(...native.filter(q=>!selectedId||journalNames.has(q.name)));');
 replace('mountMobileMedia(root,mc6Filter);mountMobileGamesVG9(root,mc6Filter);','if(!selectedId||selectedId===qf2Id(mobileMediaName))mountMobileMedia(root,mc6Filter);if(!selectedId||selectedId===qf2Id(window.irlGamesVG9?.NAME))mountMobileGamesVG9(root,mc6Filter);');
 replace('function qo4Active(root){','function qo4Active(root,selectedId=null){');
 replace("mc6Filter='All';renderMobileQuestsLegacyQO3();","mc6Filter='All';renderMobileQuestsLegacyQO3(selectedId);");
 replace('const byId=new Map(),unknown=[];','const byId=new Map(),unknown=[],activeIds=new Set(p.active.map(r=>r.id));');
 replace('if(!p.active.some(r=>r.id===id))continue;','if(!activeIds.has(id))continue;');
 replace('for(const r of group.rows){\n   const details=','for(const r of group.rows){\n   if(selectedId&&selectedId!==r.id)continue;\n   const details=');
 replace('try{qo4Active(root);const card=','try{qo4Active(root,r.id);const card=');
 // Archive histories are generated only on deliberate expansion. No cloud
 // fetch or hidden-record access occurs; this is deferred DOM construction.
 replace("if(m.history.length){const history=node('details');history.append(node('summary','Saved objective history · '+m.history.length));for(const h of m.history)history.append(node('p',h.label+' · '+h.status+(h.at?' · '+historyTime(h.at):'')));item.append(history)}","if(m.history.length){const history=node('details');history.dataset.qo11History='';history.append(node('summary','Saved objective history · '+m.history.length));history.ontoggle=()=>{if(!history.open||!live()||history.dataset.loaded)return;history.dataset.loaded='true';const fragment=document.createDocumentFragment();for(const h of m.history)fragment.append(node('p',h.label+' · '+h.status+(h.at?' · '+historyTime(h.at):'')));history.append(fragment)};item.append(history)}");
 // Native disclosure toggle events are deferred and can arrive out of order
 // after rerenders (particularly WebKit). Commit the user choice synchronously.
 replace("details.append(body);details.ontoggle=()=>{if(!details.isConnected)return;if(details.open){qo4Expanded=r.id;for(const other of host.querySelectorAll('[data-qo4-card][open]'))if(other!==details)other.open=false}else if(qo4Expanded===r.id)qo4Expanded=null};","details.append(body);summary.addEventListener('click',event=>{if(!details.isConnected)return;event.preventDefault();const opening=!details.open;if(opening){qo4Expanded=r.id;for(const other of host.querySelectorAll('[data-qo4-card][open]'))if(other!==details)other.open=false;details.open=true}else{details.open=false;if(qo4Expanded===r.id)qo4Expanded=null}});");
 // Maintain the exact user-facing recap text and actual completion buttons.
 // Distinct visual states, no replacement of existing interactive nodes.
 replace("details.dataset.qo4Card=r.id;details.open=","details.dataset.qo4Card=r.id;details.dataset.qo11State=r.blocked?'blocked':r.tracked?'tracked':prefs.pins.includes(r.id)?'pinned':'active';details.open=");
 replace("const titles=qo4Node('div',undefined,'qo4-card-title');","const titles=qo4Node('div',undefined,'qo4-card-title');");
 replace("const wrapper=qo4Node('div',undefined,'qo5-list-card');","const wrapper=qo4Node('div',undefined,'qo5-list-card');wrapper.dataset.qo11Family=r.family;");
 replace("if(root.querySelector('#qo3-nav [aria-current=\"page\"]')?.dataset.qo3Section===section)state.scroll[section]=root.scrollTop;","if(root.querySelector('#qo3-nav [aria-current=\"page\"]')?.dataset.qo3Section===section)state.scroll[section]=root.scrollTop;");
 replace("const nav=document.createElement('nav');nav.id='qo3-nav';","const nav=document.createElement('nav');nav.id='qo3-nav';");
 replace('</head>',`<style id="qo11-style">
/* Quest UI only: readable parchment accents, restrained ornament, mobile-first. */
#panel:has(#qo3-nav),#panel:has(#qo6-focus){--q-ink:#f0e5cd;--q-muted:#c6ba9e;--q-brass:#c6a86a;--q-rule:rgba(195,165,104,.30);--q-surface:#332e25;--q-deep:#26231e;min-width:0;scroll-padding-top:62px;scroll-padding-bottom:16px;overscroll-behavior-y:contain}
#qo3-nav{position:sticky;top:0;z-index:5;display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:4px;padding:5px 0 9px;margin:0 0 8px;background:#28251f;border-bottom:1px solid var(--q-rule);isolation:isolate}
#qo3-nav .btn{min-height:44px;padding:8px 3px;border:1px solid var(--q-rule);border-radius:5px;background:#332e25;color:var(--q-muted);font:600 .92rem Georgia,serif;box-shadow:none;text-shadow:none}
#qo3-nav .btn[aria-current=page]{background:#4b3c27;border-color:var(--q-brass);color:#ffe6a9;box-shadow:inset 0 -2px #c6a86a}
#qo3-content,.qo5-page,.qo9-collection-grid{min-width:0;color:var(--q-ink);font:400 14px/1.5 system-ui,-apple-system,BlinkMacSystemFont,sans-serif}
#qo3-content h2,.qo5-page h2,#qo3-content h3,.qo5-page h3{font-family:Georgia,'Times New Roman',serif;color:#f2d89a;letter-spacing:.015em;font-weight:600;line-height:1.28}
#qo3-content h2,.qo5-page h2{font-size:1.35rem}
#qo3-content small,.qo5-page small{color:var(--q-muted);line-height:1.4;font-size:.81rem}
.qo4-title{align-items:center;gap:6px 9px}.qo4-title h2{flex:1 1 50%;margin:0}.qo4-title small{order:3;flex:1 1 100%}
.qo4-hero,.qo5-head,.qo5-section,.qo7-card,.qo7-region,.qo9-collection-grid article{border:1px solid var(--q-rule);border-radius:8px;background:var(--q-surface);box-shadow:none}
.qo4-hero{border-color:#9c804e;background:linear-gradient(160deg,#493b29,#30291e);position:relative;padding:14px}
.qo4-hero>small:first-child,.qo6-task>small,.qo9-route-action>small:first-child{letter-spacing:.08em;font-size:.72rem;color:#e3c88c;font-weight:700}
.qo5-list-card{border:1px solid var(--q-rule);border-radius:8px;background:var(--q-deep);padding:0 9px 8px;margin:0 0 10px;overflow-wrap:anywhere;min-width:0}
.qo5-list-card .qo4-card{border:0;border-radius:0;background:transparent;overflow:visible}
.qo4-card-summary{padding:10px 0}.qo4-card-title b{font:600 1.08rem/1.3 Georgia,serif;color:#f1ddac}.qo4-card-title small{margin-top:3px}
.qo4-card[data-qo11-state=tracked] .qo4-card-title b{color:#ffe6a9}.qo4-card[data-qo11-state=pinned] .qo4-card-title b::before{content:'◆ ';font-size:.65em;color:#d4b674}.qo4-card[data-qo11-state=blocked] .qo4-card-title small{color:#d8b8a4}
.qo4-skill-icon{width:34px;height:34px;display:grid;place-items:center;flex-shrink:0;border:1px solid var(--q-rule);border-radius:6px;background:#1f1d18}
.qo4-meter{height:6px;border-radius:3px;background:#181713;box-shadow:inset 0 1px 2px #0005}.qo4-earned{background:#c9ab6b}.qo4-imported{background:#80968a}
.qo4-next{font-size:.83rem;line-height:1.45;color:#d9ceb7}
.qo4-group>h3{margin:8px 0 7px;font-size:.85rem!important;letter-spacing:.075em!important;color:#c9ac71!important;text-transform:uppercase}
.qo4-filters,.qo10-review{background:#2b2720;border-color:var(--q-rule)}
.qo4-filter-grid{gap:8px}.qo4-filter{font-size:.78rem;color:var(--q-muted)}.qo4-filter select,#qo7-search,#qo3-content input:not([type=checkbox]),#qo3-content select,.qo5-page input{min-height:44px;max-width:100%;min-width:0;font:400 16px/1.3 system-ui,sans-serif;color:var(--q-ink);background:#201e19;border:1px solid var(--q-rule);border-radius:6px;padding:8px}
.qo5-list-card .mc6-primary,.qo5-page .mc6-primary,.qo7-discover .mc6-primary{min-height:44px;background:linear-gradient(#806338,#624a2a);border:1px solid #c6a86a;border-radius:6px;color:#fff4d8;font-weight:650;text-shadow:none;box-shadow:none;padding:9px 12px}
.qo8-card-bar{display:grid;grid-template-columns:minmax(0,1fr) auto;align-items:start;padding:5px 0 0}.qo8-menu>summary{min-width:44px;color:#e3c88c;background:#322b20}.qo8-menu-body{max-width:min(230px,65vw);background:#312c23}.qo8-menu-body button{white-space:normal;overflow-wrap:anywhere}
.qo9-route-action{background:#30291e;border:1px solid #8e7446;margin:6px 0;padding:10px;gap:6px}.qo9-route-action b{font-family:Georgia,serif;font-size:1rem;color:#f0d8a2}.qo9-media-recaps{margin:3px 0;padding:3px 0 5px}.qo9-media-recaps p{font-size:.86rem;color:#e8dfcb;line-height:1.5;margin:6px 0}.qo9-media-recaps p b{font:600 .84rem system-ui,sans-serif;color:#d7b87a}
.qo5-page{padding-bottom:12px;gap:10px}.qo5-current{background:#3e3426}.qo5-member{border-color:var(--q-rule)}.qo5-objective{min-width:0}.qo5-objective>div{min-width:0;overflow-wrap:anywhere}
.qo7-modes button{min-width:0;overflow-wrap:anywhere;min-height:44px}.qo7-modes button[aria-pressed=true]{color:#ffe5ac;background:#453724}
.qo9-counts button,.qo9-collection-grid button,.qo5-page .btn{min-height:44px;white-space:normal}
#qo3-content button:focus-visible,#qo3-content summary:focus-visible,.qo5-page button:focus-visible,#qo3-nav button:focus-visible{outline:2px solid #f3cf84;outline-offset:2px}
#qo3-content [hidden],.qo5-page [hidden]{display:none!important}
@media(max-width:360px){.qo4-filter-grid{grid-template-columns:1fr}.qo7-modes{gap:3px}.qo7-modes button{font-size:.78rem}.qo4-card-title b{font-size:1rem}.qo5-list-card{padding:0 7px 7px}.qo4-hero,.qo5-section{padding:10px}}
@media(prefers-reduced-motion:reduce){#qo3-content *,#qo3-nav *, .qo5-page *{scroll-behavior:auto!important;transition:none!important;animation:none!important}}
/* Interactive quest cards remain fully laid out. WebKit's content-visibility:auto can hide an expanded legacy stage chooser. */
</style></head>`);
 return html;
}
