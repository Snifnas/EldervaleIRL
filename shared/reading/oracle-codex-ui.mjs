// Codex personal notes sync privately; never invokes a quest claim.
import {catalogue} from './oracle.mjs';
import {NOTE_LIMIT,readCodex,changeCodex,searchCodex,makeAnnotationSync} from './oracle-codex.mjs';
const node=(tag,text,cls)=>{const n=document.createElement(tag);if(text!==undefined)n.textContent=text;if(cls)n.className=cls;return n};
const button=(text,action)=>{const b=node('button',text,'op3-btn');b.type='button';b.onclick=action;return b};
const stamp=()=>new Date().toISOString();
const labelDate=t=>{try{return new Date(t).toLocaleString(undefined,{dateStyle:'medium',timeStyle:'short'})}catch{return t}};
const code=n=>String(n).padStart(3,'0');
export function makeCodex({owner,live,progress,history,syncReady=()=>false,privateEnabled=true,entries=()=>[],hasEdition,openPassage,close,scroll}){
 const panel=node('section',undefined,'op9-codex');panel.hidden=true;panel.setAttribute('aria-label','Codex of Prudence');
 let query='',scope='all',sort='number',page=0,detail=null,active=false;
 const annotation=privateEnabled?makeAnnotationSync({owner,live}):null;
 const watchers=new Set();
 let noteStatus='Notes are cached on this device. Sync to confirm cloud backup.';
 async function syncNotes(){
  if(!annotation||!live())return;
  noteStatus='Checking private cloud notes…';
  const result=await annotation.sync();
  if(!live())return;
  noteStatus=result==='synced'?'Annotations saved to your private cloud library.':result==='pending'?'Cloud sync not confirmed. Local edits are kept for retry.':'Local notes only until your account is connected.';
  for(const w of watchers){if(!w.host.isConnected)watchers.delete(w);else w.update()}
  if(active&&!detail)list();
  return result;
 }
 const heading=node('h1','Codex of Prudence');heading.tabIndex=-1;
 const top=node('div',undefined,'op9-top'),body=node('div'),notice=node('p',undefined,'op9-notice');notice.setAttribute('role','status');
 top.append(button('Return to reading',()=>close()),heading,node('p','Browse the 300 aphorisms by number, original book text (when imported), or your own notes.','op3-meta'),node('p',privateEnabled?'Annotations sync privately to your account. Bookmarks, favourites and recent visits remain on this device. Recorded quest completion is cloud-saved.':'Public reference mode. Sign in to access your private book, annotations and recorded progress.','op3-meta'),notice);
 panel.append(top,body);
 const load=()=>privateEnabled?readCodex(owner):{ok:true,state:{bookmarks:[],favourites:[],notes:{},recent:[]}};
 function change(cmd,feedback){if(!privateEnabled||!live())return false;const result=changeCodex(owner,cmd);if(feedback)feedback.textContent=result.ok?'Saved on this device.':'Could not save. Your previous local record was not replaced.';return result.ok}
 function visit(id){if(!privateEnabled||!live())return;change({kind:'visit',id,at:stamp()});}
 function tools(id){
  const host=node('section',undefined,'op9-personal');host.setAttribute('aria-label','Personal Codex tools');
  const loaded=load(),feedback=node('p',loaded.ok?'Private annotations · cloud sync available.':'Local Codex storage unavailable. Changes are disabled.','op3-meta');feedback.setAttribute('role','status');
  host.append(node('h2','Your Codex'));
  const toggles=node('div',undefined,'op9-toggles');
  for(const [kind,k,name] of [['bookmark','bookmarks','Bookmark'],['favourite','favourites','Favourite']]){
   const b=button('',()=>{const l=load();if(!l.ok||!live())return;const value=!l.state[k].includes(id);if(change({kind,id,value},feedback))paint()});
   function paint(){const l=load(),on=l.state[k].includes(id);b.textContent=on?'Remove '+name.toLowerCase():name;b.setAttribute('aria-pressed',String(on));b.disabled=!l.ok}
   paint();b.dataset.op9Toggle=kind;toggles.append(b);
  }
  const input=node('textarea');input.maxLength=NOTE_LIMIT;input.rows=4;input.value=loaded.state.notes[id]?.text??'';input.setAttribute('aria-label','Private annotation');input.placeholder='Your own thoughts, questions or applications…';input.disabled=!loaded.ok;
  let baseline=input.value;
  const count=node('small',input.value.length+'/'+NOTE_LIMIT);
  const persist=text=>{
   if(!live()||!annotation)return;
   if(!annotation.queue({kind:'note',id,text,at:stamp()})){feedback.textContent='Could not save annotation locally. Your draft is still here.';return}
   baseline=load().state.notes[id]?.text??'';input.value=baseline;count.textContent=input.value.length+'/'+NOTE_LIMIT;feedback.textContent='Saved locally · checking cloud…';void syncNotes();
  };
  const save=button('Save annotation',()=>persist(input.value));
  const remove=button('Delete annotation',()=>{if(!live()||!confirm('Delete this annotation from your account and synced devices?'))return;persist('')});
  const retry=button('Sync annotations',()=>{if(live())void syncNotes()});
  watchers.add({host,update:()=>{if(input.value!==baseline){feedback.textContent='Unsaved annotation. Use Save annotation before leaving.';return}baseline=load().state.notes[id]?.text??'';input.value=baseline;count.textContent=input.value.length+'/'+NOTE_LIMIT;feedback.textContent=noteStatus}});
  input.oninput=()=>{count.textContent=input.value.length+'/'+NOTE_LIMIT;feedback.textContent='Unsaved annotation. Use Save annotation before leaving.'};
  save.disabled=remove.disabled=!loaded.ok;
  host.append(toggles,node('h3','Private annotation'),input,count,save,remove,retry,feedback);
  return host;
 }
 function list(){
  if(!live()||!active)return;
  detail=null;body.replaceChildren();
  const filters=node('div',undefined,'op9-filters'),input=node('input');input.type='search';input.maxLength=200;input.placeholder='Search original text, notes or number';input.value=query;input.setAttribute('aria-label','Search the Codex');
  const select=(label,items,current,fn)=>{const wrap=node('label',label),s=node('select');s.setAttribute('aria-label',label);for(const [v,t] of items){const opt=node('option',t);opt.value=v;s.append(opt)}s.value=current;s.onchange=()=>{fn(s.value);page=0;results()};wrap.append(s);return wrap};
  filters.append(input,select('Collection',[...([['all','All aphorisms'],...(privateEnabled?[['completed','Completed reading'],['unread','Not yet completed'],['bookmarks','Bookmarks'],['favourites','Favourites'],['notes','Annotated'],['recent','Recently viewed']]:[])])],scope,v=>{scope=v;if(v==='recent')sort='recent';else if(v==='completed')sort='completed';else sort=query?'relevance':'number';sortSelect.value=sort}),select('Order',[['number','Aphorism number'],['relevance','Search relevance'],...(privateEnabled?[['recent','Recently viewed'],['completed','Latest completion']]:[])],sort,v=>sort=v));
  const sortSelect=filters.querySelector('select[aria-label="Order"]');
  const resultsHost=node('div',undefined,'op9-results'),summary=node('p',undefined,'op9-count');summary.setAttribute('aria-live','polite');
  const nav=node('div',undefined,'op9-pagination');
  input.oninput=()=>{query=input.value;sort=query?'relevance':'number';sortSelect.value=sort;page=0;results()};
  function results(){
   if(!live()||!active)return;const loaded=load();
   notice.textContent=loaded.ok?'': 'Personal storage unavailable. Number and imported text search still work.';
   let n=null,h=[];try{n=progress();h=history()??[]}catch{}
   const rows=searchCodex({query,entries:entries(),scope,sort,completed:n,state:loaded.state,history:h}),size=12,pages=Math.max(1,Math.ceil(rows.length/size));page=Math.max(0,Math.min(page,pages-1));
   summary.textContent=rows.length+' aphorism'+(rows.length===1?'':'s')+' · Page '+(page+1)+'/'+pages;
   resultsHost.replaceChildren();if(!rows.length)resultsHost.append(node('p','No aphorisms match these filters.'));
   for(const r of rows.slice(page*size,(page+1)*size)){
    const card=node('article',undefined,'op9-result');card.dataset.op9Id=r.id;
    const b=button(code(r.number)+' · '+r.title,()=>open(r.id));b.classList.add('op9-result-title');
    const markers=[n===null?'Completion status unavailable':r.completed?(syncReady()?'Recorded complete':'Recorded locally · sync status unavailable'):'Not completed',r.bookmarked?'Bookmarked':'',r.favourite?'Favourite':'',r.hasNote?'Annotated':''].filter(Boolean).join(' · ');
    card.append(b,node('small',markers));
    if(r.completionAt)card.append(node('small',(syncReady()?'Completed ':'Recorded locally ')+labelDate(r.completionAt)));
    if(scope==='recent'&&r.visitedAt)card.append(node('small','Viewed '+labelDate(r.visitedAt)));
    resultsHost.append(card);
   }
   nav.replaceChildren();const back=button('Previous results',()=>{page--;results();scroll()}),next=button('Next results',()=>{page++;results();scroll()});back.disabled=page===0;next.disabled=page>=pages-1;nav.append(back,next);
  }
  body.append(filters,summary,resultsHost,nav);results();
 }
 function open(id){
  if(!live()||!active||!catalogue.some(r=>r.id===id))return;detail=id;visit(id);body.replaceChildren();
  const h=node('h2','Aphorism '+code(Number(id.slice(-3))));h.tabIndex=-1;
  body.append(button('Back to Codex results',()=>{list();scroll()}),h);
  const launch=button('Open aphorism in reader',()=>openPassage(Number(id.slice(-3))));launch.disabled=!hasEdition();body.append(launch);
  if(!hasEdition())body.append(node('p','Import your EPUB from the reader to open the original passage.','op3-meta'));
  if(privateEnabled)body.append(tools(id));scroll();h.focus({preventScroll:true});
 }
 function show(id){active=true;panel.hidden=false;if(id&&catalogue.some(r=>r.id===id))open(id);else{list();scroll();heading.focus({preventScroll:true})}}
 function hide(){active=false;panel.hidden=true;body.replaceChildren();detail=null}
 return {panel,show,hide,visit,tools,open,syncNotes,refresh:()=>{if(active&&!detail)list()}};
}
