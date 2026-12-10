// Search the numbered book, locally imported original text and private annotations.
import {catalogue} from './oracle.mjs';
export const NOTE_LIMIT=2000;
const validOwner=o=>typeof o==='string'&&o.trim()===o&&o.length>0&&o.length<=256;
const validId=id=>typeof id==='string'&&/^oracle-(00[1-9]|0[1-9]\d|[12]\d\d|300)$/.test(id);
const number=id=>Number(id.slice(-3));
const rec=o=>o!==null&&typeof o==='object'&&!Array.isArray(o);
const date=t=>typeof t==='string'&&Number.isFinite(Date.parse(t))&&new Date(t).toISOString()===t;
const empty=owner=>({schema:1,owner,bookmarks:[],favourites:[],notes:{},recent:[]});
export const codexKey=owner=>{if(!validOwner(owner))throw Error('Invalid Codex owner');return 'eldervale-oracle-codex-v1:'+encodeURIComponent(owner)};
export const normalize=s=>String(s??'').normalize('NFD').replace(/\p{M}/gu,'').toLowerCase().trim().replace(/\s+/g,' ');
export function validateCodex(s,owner){
 if(!validOwner(owner)||!rec(s)||s.schema!==1||s.owner!==owner||Object.keys(s).length!==6)return false;
 for(const k of ['bookmarks','favourites'])if(!Array.isArray(s[k])||s[k].length>300||new Set(s[k]).size!==s[k].length||!s[k].every(validId))return false;
 if(!rec(s.notes)||Object.keys(s.notes).length>300||Object.entries(s.notes).some(([id,n])=>!validId(id)||!rec(n)||Object.keys(n).length!==2||typeof n.text!=='string'||!n.text.trim()||n.text.length>NOTE_LIMIT||!date(n.at)))return false;
 if(!Array.isArray(s.recent)||s.recent.length>100||new Set(s.recent.map(r=>r?.id)).size!==s.recent.length||s.recent.some(r=>!rec(r)||Object.keys(r).length!==2||!validId(r.id)||!date(r.at)))return false;
 return true;
}
export function readCodex(owner,storage){
 try{storage??=globalThis.localStorage;const raw=storage.getItem(codexKey(owner));if(raw===null)return {ok:true,state:empty(owner)};const s=JSON.parse(raw);return validateCodex(s,owner)?{ok:true,state:s}:{ok:false,state:empty(owner)}}catch{return {ok:false,state:empty(owner)}}
}
// Always read the current local record before modifying; no quest or cloud mutation.
export function changeCodex(owner,cmd,storage){
 try{storage??=globalThis.localStorage;
  const loaded=readCodex(owner,storage);if(!loaded.ok||!rec(cmd)||!validId(cmd.id))return {ok:false};
  const s=loaded.state,id=cmd.id;
  if(['bookmark','favourite'].includes(cmd.kind)){
   const k=cmd.kind==='bookmark'?'bookmarks':'favourites';
   if(typeof cmd.value!=='boolean')return {ok:false};
   s[k]=s[k].filter(x=>x!==id);if(cmd.value)s[k].push(id);
  }else if(cmd.kind==='note'){
   if(typeof cmd.text!=='string'||cmd.text.length>NOTE_LIMIT||!date(cmd.at))return {ok:false};
   if(cmd.text.trim())s.notes[id]={text:cmd.text.trim(),at:cmd.at};else delete s.notes[id];
  }else if(cmd.kind==='visit'){
   if(!date(cmd.at))return {ok:false};
   s.recent=[{id,at:cmd.at},...s.recent.filter(x=>x.id!==id)].slice(0,100);
  }else return {ok:false};
  if(!validateCodex(s,owner))return {ok:false};
  storage.setItem(codexKey(owner),JSON.stringify(s));return {ok:true,state:s};
 }catch{return {ok:false}}
}
export function searchCodex({query='',entries=[],scope='all',sort='number',completed=null,state=null,history=[]}={}){
 const q=normalize(query).slice(0,200),terms=q.split(' ').filter(Boolean);
 const count=Number.isInteger(completed)&&completed>=0&&completed<=300?completed:null;
 const bookmarks=new Set(state?.bookmarks??[]),favourites=new Set(state?.favourites??[]),recent=new Map((state?.recent??[]).map((r,i)=>[r.id,{...r,order:i}]));
 const recorded=new Map(history.filter(r=>validId(r?.id)&&date(r.at)).map(r=>[r.id,r.at]));
 const rows=[],original=new Map(entries.map(r=>[r.id,r]));
 for(const r of catalogue){
  const done=count!==null&&r.number<=count;
  const note=state?.notes?.[r.id],visited=recent.get(r.id);
  if(scope==='completed'&&!done||scope==='unread'&&(count===null||done)||scope==='bookmarks'&&!bookmarks.has(r.id)||scope==='favourites'&&!favourites.has(r.id)||scope==='notes'&&!note||scope==='recent'&&!visited)continue;
  const key=String(r.number),padded=String(r.number).padStart(3,'0');
  const tokens=original.get(r.id)?.tokens??[],title=tokens[0]?.kind==='emphasis'?tokens[0].text:'Aphorism '+padded,body=normalize(tokens.filter(t=>t.kind==='text'||t.kind==='emphasis').map(t=>t.text).join(' ')),titleKey=normalize(title);
  const hay=[body,normalize(note?.text),r.id,key,padded].join(' ');
  const numeric=/^(?:oracle-)?\d{1,3}$/.test(q);
  if(numeric?Number(q.replace('oracle-',''))!==r.number:!terms.every(t=>hay.includes(t)))continue;
  const score=q?(titleKey===q?100:0)+(titleKey.includes(q)?30:0)+(q===key||q===padded||q===r.id?100:0)+terms.filter(t=>titleKey.includes(t)).length*5:0;
  rows.push({id:r.id,number:r.number,title,hasOriginal:original.has(r.id),completed:done,completionAt:done?recorded.get(r.id)??null:null,bookmarked:bookmarks.has(r.id),favourite:favourites.has(r.id),hasNote:!!note,visitedAt:visited?.at??null,order:visited?.order??Infinity,score});
 }
 return rows.sort((a,b)=>sort==='recent'?a.order-b.order||a.number-b.number:sort==='relevance'?b.score-a.score||a.number-b.number:sort==='completed'?String(b.completionAt??'').localeCompare(String(a.completionAt??''))||b.number-a.number:a.number-b.number);
}

// Private note sync is independent of quest state, XP and the original EPUB.
// Journal holds unsent edits/deletion tombstones across reloads. Legacy notes migrate once.
export function makeAnnotationSync({owner,live=()=>true,getStore=()=>globalThis.window?.irlWritingStore?.(),storage=globalThis.localStorage}){
 const key=codexKey(owner)+':annotation-sync';
 let running=null,dirtyDuringSync=false;
 function journal(){
  const raw=storage.getItem(key);if(raw===null)return {migrated:false,pending:{}};
  const j=JSON.parse(raw);
  if(!rec(j)||typeof j.migrated!=='boolean'||!rec(j.pending)||Object.entries(j.pending).some(([id,n])=>!validId(id)||!rec(n)||typeof n.text!=='string'||n.text.length>NOTE_LIMIT||!date(n.at)))throw Error('Invalid note journal');
  return j;
 }
 const write=j=>storage.setItem(key,JSON.stringify(j));
 function storeNow(){const s=getStore();return s&&/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(s.owner)&&typeof s.client?.from==='function'&&typeof s.client?.rpc==='function'?s:null}
 function queue(cmd){
  if(!live()||!validId(cmd.id)||typeof cmd.text!=='string'||cmd.text.length>NOTE_LIMIT||!date(cmd.at))return false;
  try{const j=journal();j.pending[cmd.id]={text:cmd.text.trim(),at:cmd.at};write(j);if(running)dirtyDuringSync=true;return changeCodex(owner,cmd,storage).ok}catch{return false}
 }
 async function run(){
  const store=storeNow();if(!live()||!store)return 'local';
  const current=()=>live()&&storeNow()?.owner===store.owner;
  const read=async()=>{const r=await store.client.from('oracle_annotations').select('aphorism_id,body,edited_at').eq('owner_id',store.owner);if(r.error||!Array.isArray(r.data)||!current())throw Error('Cloud notes unavailable');const map=new Map();for(const n of r.data){if(!validId(n.aphorism_id)||typeof n.body!=='string'||n.body.length>NOTE_LIMIT||!Number.isFinite(Date.parse(n.edited_at)))throw Error('Invalid note row');map.set(n.aphorism_id,{text:n.body,at:new Date(n.edited_at).toISOString()})}return map};
  try{
   const remote=await read();let j=journal();const local=readCodex(owner,storage);if(!local.ok)throw Error('Local note storage unavailable');
   if(!j.migrated){
    for(const [id,n] of Object.entries(local.state.notes))if(!j.pending[id]&&(!remote.has(id)||n.at>remote.get(id).at))j.pending[id]=n;
    j.migrated=true;write(j);
   }
   for(const [id,n] of Object.entries(j.pending)){
    if(!current())return 'local';
    const r=await store.client.rpc('save_oracle_annotation',{p_id:id,p_body:n.text,p_edited_at:n.at});
    if(r.error||!current())throw Error('Cloud note write unavailable');
   }
   const confirmed=await read();
   const fresh=journal();
   for(const [id,n] of confirmed){
    const queued=fresh.pending[id],sent=j.pending[id];
    if(queued&&(!sent||queued.at!==sent.at||queued.text!==sent.text))continue;
    if(queued&&n.at<queued.at)continue;
    if(!current()||!changeCodex(owner,{kind:'note',id,text:n.text,at:n.at},storage).ok)throw Error('Local note cache unavailable');
    if(queued)delete fresh.pending[id];
   }
   write(fresh);return Object.keys(fresh.pending).length?'pending':'synced';
  }catch{return 'pending'}
 }
 function sync(){if(running)return running;running=(async()=>{let result;do{dirtyDuringSync=false;result=await run()}while(dirtyDuringSync&&live());return result})().finally(()=>{running=null});return running}
 return {queue,sync};
}
