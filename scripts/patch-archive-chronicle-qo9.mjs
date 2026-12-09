import assert from 'node:assert/strict';
export function patchArchiveChronicleQO9(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'QO9 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 const boot=';window.irlQO9=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {archiveDateRows,archiveCounts,nextRouteAction}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 const bridge=`
let qo9Owner=null,qo9Mode='adventures',qo9Filter=null,qo9RouteBusy=new Set();
function qo9State(){const owner=qo3Owner();if(qo9Owner!==owner){qo9Owner=owner;qo9Mode='adventures';qo9Filter=null;qo9RouteBusy.clear()}return qo9Mode}
function qo9Route(name){
 if(!name||!qf2Allowed(name))return null;
 const spec=qf6Spec(name),progress=qf6Progress(S,spec),next=window.irlQO9.nextRouteAction(spec,progress,window.irlQF6.routeCanWork);
 return spec&&next?{name,spec,...next}:null;
}
function qo9RouteReady(){return !!window.irlAccountId?.()&&!!window.irlProgressReady?.()&&!!window.irlClaimHabitMC1}
function qo9MediaRecaps(index){
 const v=mobileMediaView(S),current=mobileMediaRoute[index];
 if(v.status!=='accepted'||!qf2Allowed(mobileMediaName)||!current||index<1||index>v.p)return null;
 // Reuse the original authored recap function. Restrict its context to the
 // selected objective, including revisits, rather than a later episode.
 const rows=mobileMediaRecaps({...v,p:index,current});
 if(!rows.length)return null;
 const details=qo4Node('details',undefined,'qo9-media-recaps');
 details.dataset.qo9Recaps=current.id;details.open=true;
 details.append(qo4Node('summary','Skipped episode recaps · '+rows.length));
 for(const r of rows){const line=qo4Node('p');line.dataset.qo9RecapEpisode=r.id;line.append(qo4Node('b',r.id.toUpperCase()),document.createTextNode(' · '+r.note));details.append(line)}
 return details;
}
function qo9RouteControl(name){
 const route=qo9Route(name);if(!route)return null;
 const media=name===mobileMediaName,owner=qo3Owner(),box=qo4Node('section',undefined,'qo9-route-action');
 box.dataset.qo9Route=name;
 const episode=media?mobileMediaRoute[route.index]:null;
 box.append(qo4Node('small',route.revisit?'REVISIT OBJECTIVE':'CURRENT OBJECTIVE'),qo4Node('b',episode?episode.id.toUpperCase()+' · '+episode.title:route.spec.labels[route.index]));
 const recaps=media?qo9MediaRecaps(route.index):null;if(recaps)box.append(recaps);
 const button=qo4Button(media?"I've finished this episode":"I've completed this stage",async()=>{
  const fresh=qo9Route(name);if(owner!==qo3Owner()||!fresh||fresh.id!==route.id||!qo9RouteReady()||qo9RouteBusy.has(name)){toast('Quest or sync status changed. Reopen the journal.');return}
  if(!confirm('Confirm that you actually completed '+(episode?episode.id.toUpperCase()+' · '+episode.title:fresh.spec.labels[fresh.index])+'?'))return;
  qo9RouteBusy.add(name);button.disabled=true;
  let result;try{result=media?await mobileMediaCommand('complete',fresh.id):await mobileGameCommandVG9({route:window.irlGamesVG9.ID,kind:'complete',step:fresh.id})}catch{result='unavailable'}finally{qo9RouteBusy.delete(name)}
  if(owner!==qo3Owner())return;
  if(result==='confirmed'){if(tab==='Quests')renderMobileQuestsMC6()}
  else if(button.isConnected){button.disabled=true;box.append(qo4Node('small',result==='pending'?'Save pending. Sync before trying again.':'Completion not confirmed. Reopen the current objective.'))}
 },'mc6-primary');button.dataset.qo9Complete=route.id;button.disabled=!qo9RouteReady()||qo9RouteBusy.has(name);box.append(button);
 if(!qo9RouteReady())box.append(qo4Node('small','Sync your character before recording progress.'));
 const stages=qo4Button('Choose or revisit stage',()=>{if(owner===qo3Owner())qf6Open(name)});stages.disabled=!qf3Ready();box.append(stages);return box;
}
function qo9Primary(r){
 if(r.family==='media'||r.family==='game')return qo9RouteControl(r.members[0]?.name);
 if(!r.next)return null;
 const b=qo4Button(r.next.revisit?'Revisit objective':'Continue objective',()=>{if(!qo6Open(r.id))qo5Open(r.id)},'mc6-primary');b.dataset.qo9Continue=r.id;return b;
}
function qo9MissingRoutes(root){
 // Independent fallback for accepted routes, even if an unrelated projection
 // fails. Lifecycle and route reducers still decide whether work is permitted.
 for(const name of [mobileMediaName,window.irlGamesVG9?.NAME]){
  if([...root.querySelectorAll('[data-qo9-route]')].some(n=>n.dataset.qo9Route===name))continue;
  const control=qo9RouteControl(name);if(!control)continue;
  const card=qo4Node('article',undefined,'mc6-quest qo9-route-fallback');card.append(qo4Node('h3',name),control);root.querySelector('.qo4-journal')?.prepend(card)||(!card.isConnected&&root.append(card));
 }
}
function qo9Archive(root){
 qo9State();
 const owner=qo3Owner(),nav=qo4Node('div',undefined,'qo7-modes');
 for(const [key,label] of [['adventures','Adventures'],['history','History'],['collections','Collections']]){
  const b=qo4Button(label,()=>{qo9Mode=key;renderMobileQuestsMC6()});b.dataset.qo9Mode=key;b.setAttribute('aria-pressed',String(qo9Mode===key));if(key==='history')b.id='qf8-open';nav.append(b)
 }
 root.append(qo4Node('h2','Archive & chronicle'),nav);
 const host=qo4Node('section');host.id='qo3-content';root.append(host);
 if(qo9Mode==='history'){
  qf8Open(true);
  if(!host.childElementCount)host.append(qo4Node('p','Sign in and sync to view decision history.'));
  host.append(qo4Button('Open life chronicle',()=>openMobileLifeChronicleMR3()));return;
 }
 if(qo9Mode==='collections'){
  const group=qo4Node('section',undefined,'qo9-collection-grid');
  function collection(title,description,button){const tile=qo4Node('article',undefined,'mc6-quest');tile.append(qo4Node('h3',title),qo4Node('p',description),button);group.append(tile)}
  const writing=qo4Button('Open writing archive',()=>{});writing.onclick=null;writing.dataset.writingArchive='';
  const photo=qo4Button('Open photography album',()=>{});photo.onclick=null;photo.dataset.photoArchive='';
  collection('Manuscripts','Your saved writing and revisits.',writing);
  collection('Photography','Your private photographs and captions.',photo);
  collection('Life chronicle','Recorded quests, books, habits and creative milestones.',qo4Button('Open chronicle',()=>openMobileLifeChronicleMR3()));
  const p=qo2Snapshot();
  if(p.ok&&p.archive.some(r=>qo1ArchiveRecordsRow(r))&&window.irlAccountId?.()===owner)collection('Investigation records','Saved dossiers, evidence, collections and documentary bookmarks.',qo4Button('Open investigation records',qo1OpenArchiveRecords));
  host.append(group);return;
 }
 const data=qf5Data(),counts=window.irlQO9.archiveCounts(data?.rows);
 const summary=qo4Node('div',undefined,'qo9-counts');
 for(const [status,label] of [['completed','Completed'],['on-hold','On hold'],['abandoned','Abandoned'],['declined','Declined']]){const b=qo4Button(counts[status]+' '+label,()=>{const select=el('qf5-status');if(select){select.value=status;select.dispatchEvent(new Event('change'))}});summary.append(b)}
 root.insertBefore(summary,host);qf5Open(true);
 if(!host.childElementCount)host.append(qo4Node('p','Sign in and sync to view archived adventures.'));
}
window.addEventListener('irl-profile-change',()=>{if(qo9Owner!==qo3Owner()){qo9Owner=null;qo9Mode='adventures';qo9Filter=null;qo9RouteBusy.clear()}});
`;
 replace('function renderMobileQuestsMC6(){',bridge+'\nfunction renderMobileQuestsMC6(){');
 replace("if(section==='discover')qo7Discovery(root);else qo3Archive(root);","if(section==='discover')qo7Discovery(root);else qo9Archive(root);");
 replace("wrapper.append(details,bar);block.append(wrapper);","wrapper.append(details);const primary=qo9Primary(r);if(primary)wrapper.append(primary);wrapper.append(bar);block.append(wrapper);");
 replace("qo4Active(root);\n  for(const id","qo4Active(root);qo9MissingRoutes(root);\n  for(const id");
 // On detail pages the recording action is visible without expanding a legacy disclosure.
 replace("if(section==='active'){const work=qo5Section('Continue adventure');","if(section==='active'){const work=qo5Section('Continue adventure');if(r.family==='media'||r.family==='game'){const primary=qo9RouteControl(r.members[0]?.name);if(primary)work.append(primary)}");
 // The focused screen uses the same authored recap block as the direct action.
 replace("if(t.family==='media'){const e=mobileMediaRoute[t.index];if(e?.id===t.stageId)section.append(qo4Node('p','The Mentalist · '+e.id.toUpperCase()+' · '+e.title))}","if(t.family==='media'){const e=mobileMediaRoute[t.index];if(e?.id===t.stageId){section.append(qo4Node('p','The Mentalist · '+e.id.toUpperCase()+' · '+e.title));const recaps=qo9MediaRecaps(t.index);if(recaps)section.append(recaps)}}");
 // Embed the existing decision chronicle in Archive, preserving private notes.
 replace("function qf8Open(){","function qf8Open(embedded=false){");
 replace("showDialog('<section id=\"qf8-chronicle\"","const mountHistory=embedded?html=>{const target=el('qo3-content');if(target)target.innerHTML=html}:showDialog;mountHistory('<section id=\"qf8-chronicle\"");
 replace("const host=el('qf8-chronicle'),live=()=>host?.isConnected&&el('modal').open&&window.irlAccountId?.()===owner;","const host=el('qf8-chronicle'),live=()=>host?.isConnected&&(embedded?tab==='Quests'&&qo3State().section==='archive'&&qo9Mode==='history':el('modal').open)&&window.irlAccountId?.()===owner;");
 replace("el('qf8-close').onclick=closeDialog;paint();","el('qf8-close').onclick=()=>{if(embedded){qo9Mode='adventures';renderMobileQuestsMC6()}else closeDialog()};if(embedded)el('qf8-close').textContent='Back to archived adventures';paint();");
 replace("if(el('qf8-chronicle'))closeDialog()","if(el('modal').querySelector('#qf8-chronicle'))closeDialog()");
 // Add date filters to the existing archive renderer, not a second archive.
 replace("const page=A.archivePage(selectedId?data.rows.filter(r=>r.id===selectedId):data.rows,filter);","const page=A.archivePage(selectedId?data.rows.filter(r=>r.id===selectedId):window.irlQO9.archiveDateRows(data.rows,filter.month,filter.unknownOnly),filter);");
 replace("const host=el('qf5-archive'),live=","const host=el('qf5-archive');if(embedded&&!selectedId){const dates=document.createElement('div');dates.className='qo9-dates';dates.innerHTML='<label>Record month<input id=\"qo9-month\" type=\"month\"></label><label><input id=\"qo9-unknown\" type=\"checkbox\"> Date not recorded</label>';el('qf5-results').before(dates);el('qo9-month').onchange=e=>{filter.month=e.target.value;filter.page=0;paint()};el('qo9-unknown').onchange=e=>{filter.unknownOnly=e.target.checked;filter.page=0;paint()}}const live=");
 replace('</head>',`<style id="qo9-style">
.qo9-route-action{display:flex;flex-direction:column;gap:7px;margin:6px 0;padding:10px;border:1px solid rgba(187,166,109,.34);border-radius:8px}.qo9-route-action button,.qo5-list-card>[data-qo9-continue]{min-height:44px;width:100%}.qo9-counts{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:5px;margin:10px 0}.qo9-counts button{min-height:44px}.qo9-dates{display:grid;gap:6px;margin:8px 0}.qo9-dates input[type=month]{min-height:44px;width:100%}.qo9-collection-grid{display:grid;gap:8px}.qo9-collection-grid button{min-height:44px}.qo9-route-fallback{margin:8px 0}.qo9-media-recaps{padding:9px 0;border-top:1px solid rgba(187,166,109,.22)}.qo9-media-recaps summary{cursor:pointer;min-height:44px;display:flex;align-items:center;color:#c9b47d;font-weight:600}.qo9-media-recaps p{margin:6px 0;font-size:.92rem;line-height:1.45}
</style></head>`);
 return html;
}
