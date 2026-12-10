// OP9: searchable authored commentary and private, device-local, account-keyed reader metadata.
import {analyses} from './oracle-analyses.mjs';
import {syntheses} from './oracle-syntheses.mjs';
export const NOTE_LIMIT=2000;
const validOwner=o=>typeof o==='string'&&o.trim()===o&&o.length>0&&o.length<=256;
const validId=id=>typeof id==='string'&&/^oracle-(00[1-9]|0[1-9]\d|[12]\d\d|300)$/.test(id);
const number=id=>Number(id.slice(-3));
const rec=o=>o!==null&&typeof o==='object'&&!Array.isArray(o);
const date=t=>typeof t==='string'&&Number.isFinite(Date.parse(t))&&new Date(t).toISOString()===t;
const empty=owner=>({schema:1,owner,bookmarks:[],favourites:[],notes:{},recent:[]});
export const codexKey=owner=>{if(!validOwner(owner))throw Error('Invalid Codex owner');return 'eldervale-oracle-codex-v1:'+encodeURIComponent(owner)};
export const normalize=s=>String(s??'').normalize('NFD').replace(/\p{M}/gu,'').toLowerCase().trim().replace(/\s+/g,' ');
const index=analyses.map(r=>Object.freeze({id:r.id,number:number(r.id),title:r.title,tags:r.tags,takeaway:r.takeaway,titleKey:normalize(r.title),body:normalize([r.title,...r.tags,r.interpretation,r.critical,r.example,r.takeaway,r.reflection].join(' '))}));
const byId=new Map(index.map(r=>[r.id,r]));
export const themes=Object.freeze([...new Set(index.flatMap(r=>r.tags))].sort((a,b)=>a.localeCompare(b)));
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
export function searchCodex({query='',theme='',scope='all',sort='number',completed=null,state=null,history=[]}={}){
 const q=normalize(query).slice(0,200),terms=q.split(' ').filter(Boolean);
 const count=Number.isInteger(completed)&&completed>=0&&completed<=300?completed:null;
 const bookmarks=new Set(state?.bookmarks??[]),favourites=new Set(state?.favourites??[]),recent=new Map((state?.recent??[]).map((r,i)=>[r.id,{...r,order:i}]));
 const recorded=new Map(history.filter(r=>validId(r?.id)&&date(r.at)).map(r=>[r.id,r.at]));
 const rows=[];
 for(const r of index){
  const done=count!==null&&r.number<=count;
  const note=state?.notes?.[r.id],visited=recent.get(r.id);
  if(theme&&!r.tags.includes(theme))continue;
  if(scope==='completed'&&!done||scope==='unread'&&(count===null||done)||scope==='bookmarks'&&!bookmarks.has(r.id)||scope==='favourites'&&!favourites.has(r.id)||scope==='notes'&&!note||scope==='recent'&&!visited)continue;
  const key=String(r.number),padded=String(r.number).padStart(3,'0');
  const hay=[r.body,normalize(note?.text),r.id,key,padded].join(' ');
  const numeric=/^(?:oracle-)?\d{1,3}$/.test(q);
  if(numeric?Number(q.replace('oracle-',''))!==r.number:!terms.every(t=>hay.includes(t)))continue;
  const score=q?(r.titleKey===q?100:0)+(r.titleKey.includes(q)?30:0)+(q===key||q===padded||q===r.id?100:0)+terms.filter(t=>r.titleKey.includes(t)).length*5:0;
  rows.push({id:r.id,number:r.number,title:r.title,tags:r.tags,takeaway:r.takeaway,completed:done,completionAt:done?recorded.get(r.id)??null:null,bookmarked:bookmarks.has(r.id),favourite:favourites.has(r.id),hasNote:!!note,visitedAt:visited?.at??null,order:visited?.order??Infinity,score});
 }
 return rows.sort((a,b)=>sort==='recent'?a.order-b.order||a.number-b.number:sort==='relevance'?b.score-a.score||a.number-b.number:sort==='completed'?String(b.completionAt??'').localeCompare(String(a.completionAt??''))||b.number-a.number:a.number-b.number);
}
export function relatedAphorisms(id,limit=5){
 const r=byId.get(id);if(!r)return [];
 const linked=new Set(syntheses.filter(s=>s.refs.includes(number(id))).flatMap(s=>s.refs));
 return index.filter(x=>x.id!==id).map(x=>({id:x.id,number:x.number,title:x.title,shared:x.tags.filter(t=>r.tags.includes(t)),linked:linked.has(x.number)})).filter(x=>x.shared.length||x.linked).sort((a,b)=>b.shared.length-a.shared.length||Number(b.linked)-Number(a.linked)||Math.abs(a.number-r.number)-Math.abs(b.number-r.number)||a.number-b.number).slice(0,Math.max(0,Math.min(10,limit)));
}
