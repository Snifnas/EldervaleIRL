/* VA5: bounded private concept graph; derived records are never asserted as facts. */
(function(w){'use strict';
const M=w.irlQuestSyncMC9,MAX_CONCEPTS=40,MAX_LINKS=80,MAX_BYTES=32768;
const relations=['Related to','Contrasts with','Builds on','Supports','Challenges','Raises question'];
const obj=v=>v&&typeof v==='object'&&!Array.isArray(v)?v:{};
const object=v=>!!v&&typeof v==='object'&&!Array.isArray(v);
const validText=(v,n)=>typeof v==='string'&&v.length<=n;
const dateOK=v=>typeof v==='string'&&Number.isFinite(Date.parse(v));
const owner=s=>String(s.name||'').trim().toLowerCase();
const allowed=s=>M.definitions.some(q=>q.archive&&q.owner===owner(s));
const seed=[['persona','Persona','A topic for investigation, not an established clinical fact.'],['shadow','Shadow','Explore Jung’s terminology and its interpretation.'],['archetype','Archetypes','Distinguish theoretical constructs from evidence.'],['alchemy','Alchemy','Historical practices and later symbolic interpretations.'],['red-book','The Red Book','A historical text; interpretations require context.'],['evidence','Evidence and uncertainty','Separate documented claims from speculative ones.']];
const empty=()=>({revision:0,concepts:[],links:[]});
function valid(g){
 if(!object(g)||!Number.isSafeInteger(g.revision)||g.revision<0||!Array.isArray(g.concepts)||g.concepts.length>MAX_CONCEPTS||!Array.isArray(g.links)||g.links.length>MAX_LINKS)return false;
 const ids=new Set(),names=new Set(seed.map(x=>x[1].toLowerCase())),edgeIds=new Set(),keys=new Set();
 for(const c of g.concepts){
  if(!object(c)||!/^u[1-9][0-9]{0,15}$/.test(c.id)||ids.has(c.id)||!validText(c.title,80)||!c.title.trim()||names.has(c.title.trim().toLowerCase())||!validText(c.note,400)||!dateOK(c.created)||!dateOK(c.updated))return false;
  ids.add(c.id);names.add(c.title.trim().toLowerCase());
 }
 for(const l of g.links){
  if(!object(l)||!/^l[1-9][0-9]{0,15}$/.test(l.id)||edgeIds.has(l.id)||!validText(l.from,120)||!validText(l.to,120)||!l.from||!l.to||l.from===l.to||!relations.includes(l.relation)||!validText(l.reason,400)||!l.reason.trim()||!dateOK(l.created))return false;
  const key=edgeKey(l);if(keys.has(key))return false;keys.add(key);edgeIds.add(l.id);
 }
 return new TextEncoder().encode(JSON.stringify(g)).length<=MAX_BYTES;
}
function edgeKey(l){return JSON.stringify([...(l.relation==='Related to'||l.relation==='Contrasts with'?[l.from,l.to].sort():[l.from,l.to]),l.relation])}
function graphStore(s){
 if(!allowed(s))return null;
 const root=s.veiledArchiveV1;if(root!==undefined&&!object(root))return null;
 const raw=root?.graph;if(raw===undefined)return empty();
 return valid(raw)?JSON.parse(JSON.stringify(raw)):null;
}
function graphModel(s){
 const g=graphStore(s);if(!g)return null;
 const nodes=[],edges=[],seen=new Set();
 const node=(id,type,title,detail='',extra={})=>{if(!seen.has(id)){seen.add(id);nodes.push({id,type,title,detail,...extra})}return id};
 const edge=(from,to,relation)=>{if(from!==to&&seen.has(from)&&seen.has(to)&&!edges.some(x=>x.from===from&&x.to===to&&x.relation===relation))edges.push({from,to,relation,automatic:true,id:'auto:'+edges.length})};
 const jung=node('case:jung-001','Investigation','Carl Gustav Jung','The Man of Two Worlds',{route:'dossier'});
 for(const q of M.definitions.filter(q=>q.archive&&!q.archive.branch)){
  const id=node('quest:'+q.archive.index,'Objective',q.name,M.finished(s,q.name)?'Completed':'Curated objective');edge(jung,id,'Includes objective');
  if(q.archive.source){
   const source=node('source:'+([0,1,2].includes(q.archive.index)?'video':q.archive.index===3?'redbook':'bair'),'Source',q.archive.index<3?'Double Agent: Carl Jung':q.archive.index===3?'Library of Congress · The Red Book':'Deirdre Bair interview','Curated reference',{url:q.archive.source});
   edge(id,source,'References');
  }
 }
 for(const q of M.branchDefinitions||[]){
  const branch=node('case:'+q.archive.branch,'Investigation',q.line.replace('The Veiled Archive · ',''),'Curated research path');
  const id=node('quest:'+q.archive.index,'Objective',q.name,M.finished(s,q.name)?'Completed':'Curated objective');edge(branch,id,'Includes objective');
  if(q.archive.source){const source=node('branch-source:'+q.archive.index,'Source',q.archive.sourceLabel,'Curated reference',{url:q.archive.source});edge(id,source,'References')}
 }
 for(const [id,title,note] of seed){const k=node('concept:'+id,'Concept',title,note);edge(jung,k,'Suggested topic')}
 const d=M.dossier(s);
 for(const c of d?.claims||[]){
  const id=node('claim:'+c.id,'Claim',c.claim,c.classification+' · '+c.reasoning,{route:'dossier',classification:c.classification});
  const q=M.definitions.find(q=>q.archive&&q.name===c.quest);if(q)edge('quest:'+q.archive.index,id,'Recorded claim');
  if(c.url){const canonical=M.canonicalSubmissionURL(c.url)||c.url;let existing=nodes.find(x=>x.type==='Source'&&(M.canonicalSubmissionURL(x.url)||x.url)===canonical);
   const src=existing?.id||node('claim-source:'+c.id,'Source',c.reference||c.url,'User-recorded reference',{url:c.url});edge(id,src,'Cites source')}
 }
 for(const x of M.submissions(s)?.entries||[]){
  const id=node('submission:'+x.id,'Investigation',x.title,x.type+' · '+x.status+' · '+x.receipts.length+'/3 objectives',{route:'submission',target:x.id});
  const src=node('submission-source:'+x.id,'Source',x.title+' · source',x.scope,{url:x.url});edge(id,src,'References');
  for(const r of x.receipts){const k=node('receipt:'+x.id+':'+r.step,'Claim',r.step===1?'Evidence assessment: '+x.title:'Observation: '+x.title,(r.classification?r.classification+' · ':'')+r.body,{route:'submission',target:x.id,classification:r.classification});edge(id,k,'Recorded work')}
 }
 for(const c of g.concepts)node('concept:'+c.id,'Concept',c.title,c.note);
 const active=g.links.filter(l=>seen.has(l.from)&&seen.has(l.to));
 edges.push(...active.map(l=>({...l,automatic:false})));
 return {revision:g.revision,nodes,edges,orphaned:g.links.filter(l=>!seen.has(l.from)||!seen.has(l.to)),concepts:g.concepts,links:g.links};
}
function graphEdit(s,cmd){
 const g=graphStore(s),model=graphModel(s);if(!g||!model||!object(cmd)||cmd.revision!==g.revision||g.revision>=Number.MAX_SAFE_INTEGER||!dateOK(cmd.stamp))return false;
 const byId=new Map(model.nodes.map(n=>[n.id,n]));
 if(cmd.kind==='concept'){
  if(!validText(cmd.title,80)||!cmd.title.trim()||!validText(cmd.note,400))return false;
  const i=g.concepts.findIndex(x=>x.id===cmd.id),old=g.concepts[i];
  if(cmd.id&&!old||!old&&g.concepts.length>=MAX_CONCEPTS)return false;
  const title=cmd.title.trim(),note=cmd.note.trim();
  if(model.nodes.some(n=>n.type==='Concept'&&n.id!=='concept:'+cmd.id&&n.title.toLowerCase()===title.toLowerCase()))return false;
  if(old&&old.title===title&&old.note===note)return false;
  const c={id:old?.id||'u'+(g.revision+1),title,note,created:old?.created||cmd.stamp,updated:cmd.stamp};
  if(old)g.concepts[i]=c;else g.concepts.push(c);
 }else if(cmd.kind==='deleteConcept'){
  const i=g.concepts.findIndex(x=>x.id===cmd.id);if(i<0)return false;
  g.concepts.splice(i,1);const id='concept:'+cmd.id;g.links=g.links.filter(l=>l.from!==id&&l.to!==id);
 }else if(cmd.kind==='link'){
  if(g.links.length>=MAX_LINKS||!byId.has(cmd.from)||!byId.has(cmd.to)||cmd.from===cmd.to||!relations.includes(cmd.relation)||!validText(cmd.reason,400)||!cmd.reason.trim())return false;
  const l={id:'l'+(g.revision+1),from:cmd.from,to:cmd.to,relation:cmd.relation,reason:cmd.reason.trim(),created:cmd.stamp};
  if(g.links.some(x=>edgeKey(x)===edgeKey(l)))return false;g.links.push(l);
 }else if(cmd.kind==='deleteLink'){
  const i=g.links.findIndex(x=>x.id===cmd.id);if(i<0)return false;g.links.splice(i,1);
 }else return false;
 g.revision++;
 if(!valid(g))return false;
 const next={...obj(s.veiledArchiveV1),graph:g};
 if(new TextEncoder().encode(JSON.stringify({...s,veiledArchiveV1:next})).length>=495000)return false;
 s.veiledArchiveV1=next;return true;
}
const colors={'Investigation':'#c6a567','Objective':'#a7b8a0','Concept':'#9ab6dc','Source':'#d0ba89','Claim':'#d29d9b'};
function neighborhood(model,id){
 const focus=model.nodes.find(n=>n.id===id)||model.nodes[0];if(!focus)return {focus:null,neighbors:[],edges:[]};
 const connections=model.edges.filter(l=>l.from===focus.id||l.to===focus.id);
 const ids=[...new Set(connections.map(l=>l.from===focus.id?l.to:l.from))];
 return {focus,neighbors:ids.map(i=>model.nodes.find(n=>n.id===i)).filter(Boolean),edges:connections};
}
function graphSVG(model,id,e){
 const {focus,neighbors,edges}=neighborhood(model,id);if(!focus)return '';
 const visible=neighbors.slice(0,8),cx=170,cy=150;
 const positions=visible.map((n,i)=>{const a=-Math.PI/2+2*Math.PI*i/Math.max(1,visible.length);return {n,x:cx+116*Math.cos(a),y:cy+109*Math.sin(a)}});
 const label=(n,x,y)=>{const t=n.title.length>18?n.title.slice(0,17)+'…':n.title;return '<g data-va5-node="'+e(n.id)+'" role="button" tabindex="0" aria-label="'+e(n.type+': '+n.title)+'" style="cursor:pointer"><circle cx="'+x+'" cy="'+y+'" r="'+(n.id===focus.id?13:9)+'" fill="'+colors[n.type]+'" stroke="#f4e3bf" stroke-width="1"/><text x="'+x+'" y="'+(y+22)+'" text-anchor="middle" fill="#eee8d7" font-size="9">'+e(t)+'</text><title>'+e(n.title)+'</title></g>'};
 return '<svg class="va5-map" viewBox="0 0 340 300" role="group" aria-label="Selected node and up to eight neighbors">'+positions.map(({n,x,y})=>'<line x1="'+cx+'" y1="'+cy+'" x2="'+x+'" y2="'+y+'" stroke="#85927e" stroke-width="1.5"'+(edges.some(l=>!l.automatic&&[l.from,l.to].includes(n.id))?'':' stroke-dasharray="3 4"')+'/>').join('')+positions.map(({n,x,y})=>label(n,x,y)).join('')+label(focus,cx,cy)+'</svg>';
}
function graphMarkup(s,e,view={}){
 const m=graphModel(s);if(!m)return '<h2>Knowledge graph unavailable</h2><button type="button" data-va5-close>Close</button>';
 const {focus,neighbors,edges}=neighborhood(m,view.focus),query=String(view.query||'').slice(0,100).toLowerCase(),type=['All',...Object.keys(colors)].includes(view.type)?view.type:'All';
 const list=m.nodes.filter(n=>(type==='All'||n.type===type)&&(!query||(n.title+' '+n.detail).toLowerCase().includes(query)));
 const page=Math.min(Math.max(0,Number.isInteger(view.page)?view.page:0),Math.max(0,Math.ceil(list.length/12)-1));
 const selected=focus?.id||'',edit=m.concepts.find(c=>'concept:'+c.id===selected),option=(n)=>'<option value="'+e(n.id)+'">'+e(n.type+' · '+n.title.slice(0,100))+'</option>';
 const linkRows=edges.map(l=>{const target=m.nodes.find(n=>n.id===(l.from===selected?l.to:l.from));return '<article class="mc6-quest"><small>'+e(l.automatic?'Recorded relationship':(l.from===selected?'Your connection →':'← Your connection'))+'</small><p>'+e(l.relation)+'</p><button type="button" data-va5-node="'+e(target.id)+'">'+e(target.title.slice(0,120))+'</button>'+(l.reason?'<p>'+e(l.reason)+'</p>':'')+(!l.automatic?'<button type="button" data-va5-delete-link="'+e(l.id)+'">Remove connection</button>':'')+'</article>'}).join('');
 return '<section class="va3-dossier va5-graph" data-revision="'+m.revision+'" data-focus="'+e(selected)+'"><div class="row"><h2>Knowledge graph</h2><button type="button" data-va5-close>Close</button></div><p>'+m.nodes.length+' nodes · '+m.edges.length+' connections · '+m.concepts.length+'/'+MAX_CONCEPTS+' personal concepts</p><p class="mc6-hint">Dotted lines are recorded references or suggested topics. Solid lines are your connections, not verified evidence. No XP. Your graph is account-private, not end-to-end encrypted.</p><p role="status" data-va5-status>'+e(view.status||'')+'</p>'+graphSVG(m,selected,e)+'<small>Showing '+Math.min(8,neighbors.length)+' of '+neighbors.length+' neighbors. All connections are listed below.</small><details open><summary>Browse nodes</summary><form class="mc9-reading-log" data-va5-search><label>Search<input name="query" maxlength="100" value="'+e(view.query||'')+'"></label><label>Type<select name="type">'+['All',...Object.keys(colors)].map(t=>'<option'+(t===type?' selected':'')+'>'+e(t)+'</option>').join('')+'</select></label><button type="submit">Search</button></form><div class="va5-nodes">'+list.slice(page*12,page*12+12).map(n=>'<button type="button" data-va5-node="'+e(n.id)+'" aria-pressed="'+(n.id===selected)+'"><small>'+e(n.type)+'</small> '+e(n.title.slice(0,120))+'</button>').join('')+'</div><div class="mc6-actions">'+(page?'<button type="button" data-va5-page="'+(page-1)+'">Previous</button>':'')+'<small>Page '+(page+1)+'/'+Math.max(1,Math.ceil(list.length/12))+'</small>'+(page+1<Math.ceil(list.length/12)?'<button type="button" data-va5-page="'+(page+1)+'">Next</button>':'')+'</div></details><details open><summary>Selected node</summary><h3>'+e(focus?.title||'')+'</h3><p>'+e(focus?.detail||'')+'</p>'+(focus?.url?'<p><a href="'+e(focus.url)+'" target="_blank" rel="noopener noreferrer">Open source</a></p>':'')+(focus?.route?'<button type="button" data-va5-route="'+e(focus.route)+'" data-target="'+e(focus.target||'')+'">Open original record</button>':'')+'<h3>Connections</h3>'+(linkRows||'<p>No connections yet.</p>')+'</details><details><summary>Create or edit personal concept</summary><form class="mc9-reading-log" data-va5-form="concept" data-id="'+e(edit?.id||'')+'"><label>Title<input name="title" maxlength="80" required value="'+e(edit?.title||'')+'"></label><label>Private definition or question<textarea name="note" maxlength="400" rows="3">'+e(edit?.note||'')+'</textarea></label><button type="submit" class="mc6-primary">'+(edit?'Save concept':'Add concept')+'</button></form>'+(edit?'<button type="button" data-va5-delete-concept="'+e(edit.id)+'">Delete concept and its connections</button><button type="button" data-va5-node="case:jung-001">Select another node to add a new concept</button>':'')+'</details><details><summary>Connect selected node</summary><form class="mc9-reading-log" data-va5-form="link"><label>Connect to<select name="to" required><option value="">Choose a node</option>'+m.nodes.filter(n=>n.id!==selected).map(option).join('')+'</select></label><label>Relationship<select name="relation">'+relations.map(x=>'<option>'+e(x)+'</option>').join('')+'</select></label><label>Why are these connected?<textarea name="reason" maxlength="400" rows="3" required></textarea></label><button type="submit" class="mc6-primary">Add connection</button></form></details>'+(m.orphaned.length?'<details><summary>Unavailable references · '+m.orphaned.length+'</summary><p>Deleted source records are hidden from the graph; remove their saved connections here.</p>'+m.orphaned.map(l=>'<p>'+e(l.relation)+' · '+e(l.reason)+' <button type="button" data-va5-delete-link="'+e(l.id)+'">Remove</button></p>').join('')+'</details>':'')+'</section>';
}
Object.assign(M,{graphStore,graphModel,graphEdit,graphMarkup,graphSVG,neighborhood,graphRelations:relations});
})(window);
