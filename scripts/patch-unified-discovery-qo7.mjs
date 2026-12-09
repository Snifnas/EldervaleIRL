import assert from 'node:assert/strict';
export function patchUnifiedDiscoveryQO7(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'QO7 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 const boot=';window.irlQO7=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {discoverRows,discoverFacets,discoverPage,discoverDefaults}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 const bridge=`
let qo7Owner=null,qo7Filters=null;
function qo7State(){
 const owner=qo3Owner();if(!qo7Filters||qo7Owner!==owner){qo7Owner=owner;qo7Filters=window.irlQO7.discoverDefaults()}return qo7Filters;
}
function qo7Rows(p){
 const names=new Set((p.discover||[]).map(r=>r.next?.member)),regions=new Map(REGION_DATA.map(r=>[r.id,r]));
 const metadata=[];
 for(const q of QUESTS){
  const name=q[0];if(!names.has(name))continue;
  const site=questSite(q);if(!site)continue;
  const hidden=!!(site.secretClues?.length||site.adventure?.public===false||window.irlLoreEngine?.questByName[name]?.secret);
  // Public browsing never reveals undiscovered secrets or unavailable regions.
  const gate=site.gate||'alderwick',tags=site.adventure?[site.adventure.environment,site.adventure.activity]:FA10_PUBLIC_TAGS[name];
  metadata.push({name,hidden:hidden&&!questKnown(q),region:gate,regionName:regions.get(gate)?.name,regionOpen:regionUnlocked(gate),keeper:questKeeper(site)[0],environment:tags?.[0],difficulty:typeof q[1]==='string'?q[1]:null});
 }
 return window.irlQO7.discoverRows(p,metadata);
}
function qo7Discovery(root){
 const p=qo2Snapshot(),M=window.irlQO7,f=qo7State(),host=qo4Node('section',undefined,'qo7-discover');host.id='qo3-content';root.append(host);
 host.append(qo4Node('h2','Discover adventures'));
 if(!p.ok){host.append(qo4Node('p','Adventure catalogue unavailable. Existing progress is preserved.'));return}
 const rows=qo7Rows(p),facets=M.discoverFacets(rows),openRegions=REGION_DATA.filter(r=>regionUnlocked(r.id)).map(r=>[r.id,r.name]);
 if(qo3Intent){const index=rows.findIndex(r=>r.id===qo3Intent);if(index>=0){Object.assign(f,M.discoverDefaults());f.query=rows[index].title}}
 const modes=qo4Node('div',undefined,'qo7-modes');
 for(const [key,title] of [['all','All adventures'],['recommended','Recommended'],['regions','Regions']]){
  const b=qo4Button(title,()=>{f.mode=key;f.page=0;renderMobileQuestsMC6()});b.dataset.qo7Mode=key;b.setAttribute('aria-pressed',String(f.mode===key));modes.append(b)
 }host.append(modes);
 const search=qo4Node('input');search.id='qo7-search';search.type='search';search.placeholder='Search adventures, objectives or keepers';search.setAttribute('aria-label','Search adventures');search.value=f.query;host.append(search);
 const filters=qo4Node('details',undefined,'qo4-filters');filters.open=['skill','activity','region','environment','difficulty'].some(k=>f[k]!=='all')||f.maximum>0||f.sort!=='title';filters.append(qo4Node('summary','Filter & sort'));
 const grid=qo4Node('div',undefined,'qo4-filter-grid');
 function select(label,key,values){const wrap=qo4Node('label',label,'qo4-filter'),input=qo4Node('select');input.id='qo7-'+key;for(const [v,t] of values){const o=qo4Node('option',t);o.value=String(v);input.append(o)}if(!values.some(v=>String(v[0])===String(f[key])))f[key]=key==='maximum'?0:values[0][0];input.value=String(f[key]);input.onchange=()=>{f[key]=key==='maximum'?Number(input.value):input.value;f.page=0;paint()};wrap.append(input);return wrap}
 const choices=(xs,label)=>[['all',label],...xs.map(x=>[x,x])];
 grid.append(select('Activity','activity',choices(facets.activities,'Any activity')),select('Skill','skill',choices(facets.skills,'Any skill')),select('Region','region',[['all','Any region'],...openRegions]),select('Environment','environment',choices(facets.environments,'Any environment')),select('Difficulty','difficulty',choices(facets.difficulties,'Any difficulty')),select('Next objective duration','maximum',[[0,'Any time'],[15,'15 min'],[30,'30 min'],[60,'60 min'],[120,'120 min']]),select('Sort','sort',[['title','Name'],['time','Shortest next task']]));
 filters.append(grid,qo4Button('Reset filters',()=>{Object.assign(f,M.discoverDefaults(),{mode:f.mode});renderMobileQuestsMC6()}));host.append(filters);
 const regionPanel=qo4Node('section',undefined,'qo7-regions');host.append(regionPanel);
 const explanation=qo4Node('p',undefined,'mc6-hint');host.append(explanation);
 const count=qo4Node('p',undefined,'tiny');count.id='qo7-count';count.setAttribute('aria-live','polite');host.append(count);
 const results=qo4Node('div',undefined,'qo7-results');results.id='qo7-results';host.append(results);
 const paging=qo4Node('div',undefined,'qo3-tools'),prev=qo4Button('Previous',()=>{f.page--;paint()}),next=qo4Button('Next',()=>{f.page++;paint()});prev.id='qo3-prev';next.id='qo3-next';paging.append(prev,next);host.append(paging);
 function paint(){
  if(!host.isConnected||qo7Owner!==qo3Owner())return;
  regionPanel.replaceChildren();regionPanel.hidden=f.mode!=='regions';
  if(f.mode==='regions'){
   const regions=atlasRegionsMR5();regionPanel.append(qo4Node('h3','World regions'));
   for(const r of regions){const tile=qo4Node('article',undefined,'qo7-region');tile.append(qo4Node('b',r.name),qo4Node('small',r.open?'Unlocked · '+rows.filter(a=>a.region===r.id).length+' eligible adventures':r.requirements));if(r.open){const b=qo4Button(f.region===r.id?'Selected':'Browse region',()=>{f.region=r.id;f.page=0;el('qo7-region').value=r.id;paint()});b.disabled=f.region===r.id;tile.append(b);if(r.loreVisible)tile.append(qo4Button('Region story',()=>window.irlLoreUI?.open('campaign',r.id)))}regionPanel.append(tile)}
  }
  explanation.textContent=f.mode==='recommended'?'Suggestions ordered by shortest known next objective, using your filters. Nothing is accepted automatically.':f.exclude?'Showing alternatives to the selected adventure.':'Only currently eligible, unaccepted adventures are shown. Active adventures stay in Active.';
  const page=M.discoverPage(rows,f);f.page=page.page;count.textContent=page.count+' adventures · '+(page.page+1)+' / '+page.pages;prev.disabled=page.page===0;next.disabled=page.page>=page.pages-1;results.replaceChildren();
  for(const r of page.rows){const card=qo4Node('article',undefined,'mc6-quest qo7-card');card.dataset.qo3Adventure=r.id;card.append(qo4Node('b',r.title),qo4Node('small',[r.activity,r.skill,r.difficulty].filter(Boolean).join(' · ')),qo4Node('small',[r.regionName,r.keeper,r.minutes===null?'Time varies':r.minutes+' min estimated'].filter(Boolean).join(' · ')),qo4Node('p',r.objective,'qo7-objective'),qo5Link(r.id,'View adventure'));if(r.kind==='specialist'){const model=nativeQuestModelsMC9().find(m=>m.name===r.member);if(model?.archive&&model.canAccept){const accept=qo4Button('Accept from the Archivist',async()=>{if(qo7Owner!==qo3Owner()||!qo7Rows(qo2Snapshot()).some(a=>a.id===r.id&&a.member===r.member))return;accept.disabled=true;await archiveActionVA2('accept',r.member);if(accept.isConnected)accept.disabled=false});accept.dataset.va2Accept=r.member;card.append(accept)}}results.append(card)}
  if(!page.count)results.append(qo4Node('p','No eligible adventures match these filters.','mc6-hint'));
 }
 search.oninput=()=>{f.query=search.value;f.page=0;paint()};
 // Keep the native-only reading preview, never manufacture an acceptance path.
 const book=nativeQuestModelsMC9().find(m=>m.book&&!m.known&&!m.done&&qf2Allowed(m.name));if(book){const card=qo4Node('article',undefined,'mc6-quest');card.dataset.qo3Preview=book.name;card.append(qo4Node('b',book.book),qo4Node('p','Not accepted. This reading route needs its existing acceptance record before objectives can be logged.'));card.id='qo7-reading-preview';host.append(card);const toggle=()=>{card.hidden=!!(f.exclude||f.region!=='all'||f.environment!=='all'||f.difficulty!=='all'||f.maximum>0||f.skill!=='all'||f.activity!=='all'&&f.activity!=='Reading'||f.query&&!([book.book,book.name].join(' ').toLowerCase().includes(f.query.trim().toLowerCase())))};search.addEventListener('input',toggle);for(const select of grid.querySelectorAll('select'))select.addEventListener('change',toggle);toggle()}
 const tools=qo4Node('div',undefined,'qo3-tools qo7-secondary');tools.append(qo3Button('fa10-board','Public board',openMobileAdventureBoardFA10),qo3Button('mr5-quest-atlas','Full world atlas',()=>openMobileAtlasMR5()),qo3Button('qo3-keepers','Keeper directory',openMobileKeeperDirectoryMR2));host.append(tools);paint();
}
window.addEventListener('irl-profile-change',()=>{if(qo7Owner!==qo3Owner()){qo7Owner=null;qo7Filters=null}});
window.irlQuestDiscoveryQO7={view:()=>qo7Rows(qo2Snapshot()),filters:()=>({...qo7State()})};
`;
 replace('function qo3Discover(root){',bridge+'\nfunction qo3DiscoverLegacyQO7(root){');
 replace("if(section==='discover')qo3Discover(root);else qo3Archive(root);","if(section==='discover')qo7Discovery(root);else qo3Archive(root);");
 // Archive alternatives use the consolidated discovery view, not a second list.
 replace('function qf9Open(exclude=null){','function qf9OpenLegacyQO7(exclude=null){');
 replace('function qf9Mount(root){',"function qf9Open(exclude=null){const source=qf9Source(exclude);if(exclude&&!source){toast('Adventure record unavailable.');return}if(!qf3Ready()){toast('Sign in and sync to explore alternatives.');return}const f=qo7State();Object.assign(f,window.irlQO7.discoverDefaults(),{mode:'recommended',exclude});if(source?.skill&&source.skill!=='all')f.skill=source.skill;qo3Navigate('discover');}\nfunction qf9Mount(root){");
 replace('</head>',`<style id="qo7-style">
.qo7-discover{display:flex;flex-direction:column;gap:12px}.qo7-discover h2{margin:0}.qo7-modes{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:5px}.qo7-modes button{min-height:44px;padding:6px 3px}.qo7-modes button[aria-pressed=true]{border-color:#b9a36c;background:rgba(185,163,108,.18)}#qo7-search{min-height:44px;width:100%}.qo7-results{display:flex;flex-direction:column;gap:8px}.qo7-card{margin:0;padding:12px}.qo7-card b,.qo7-card small{display:block}.qo7-card .btn{min-height:44px}.qo7-objective{display:-webkit-box;-webkit-line-clamp:3;-webkit-box-orient:vertical;overflow:hidden}.qo7-regions[hidden]{display:none}.qo7-regions{display:grid;gap:7px}.qo7-region{border:1px solid rgba(187,166,109,.25);padding:10px;border-radius:8px}.qo7-region b,.qo7-region small{display:block}.qo7-region .btn{min-height:44px}.qo7-secondary{opacity:.9}.qo7-secondary button{min-height:44px}
</style></head>`);
 return html;
}
