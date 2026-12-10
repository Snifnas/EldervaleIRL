// QF8: decision events share the progression transaction; private text never enters cloud state.
export const DECISION_FIELD='questDecisionHistoryV1';
export const DECISION_LIMIT=500;
export const NOTE_LIMIT=240;
const ACTIONS={lifecycle:['pause','abandon','resume','decline','restore'],objective:['skip'],route:['skip'],chapter:['defer','resume']};
export const DECISION_LABELS=Object.freeze({pause:'Put on hold',abandon:'Adventure left behind',resume:'Adventure resumed',decline:'Invitation declined',restore:'Invitation restored',skip:'Objective deferred',defer:'Chapter deferred'});
const obj=x=>x!==null&&typeof x==='object'&&!Array.isArray(x)&&(Object.getPrototypeOf(x)===Object.prototype||Object.getPrototypeOf(x)===null);
const nat=x=>Number.isSafeInteger(x)&&x>=0;
const stamp=x=>typeof x==='string'&&Number.isFinite(Date.parse(x))&&new Date(x).toISOString()===x;
const bounded=(x,n)=>typeof x==='string'&&x.length>0&&x.length<=n&&x.trim()===x;
const targetId=x=>bounded(x,4096)&&/^(ordinary|specialist|media|game|reading):(line|quest|route):[^\s]+$/.test(x);
const eventId=x=>typeof x==='string'&&/^(lifecycle|objective|route|chapter):[1-9][0-9]{0,15}$/.test(x);
function validEvent(e){
 return obj(e)&&Object.keys(e).length===8&&eventId(e.id)&&nat(e.revision)&&e.revision>0&&e.id===e.domain+':'+e.revision&&Object.hasOwn(ACTIONS,e.domain)&&ACTIONS[e.domain].includes(e.action)&&targetId(e.target)&&bounded(e.title,256)&&(e.detail===null||bounded(e.detail,512))&&stamp(e.at);
}
export function decisionHistory(s){
 if(!obj(s))return null;if(!Object.hasOwn(s,DECISION_FIELD))return {schema:1,dropped:0,events:[]};
 const h=s[DECISION_FIELD];if(!obj(h)||h.schema!==1||!nat(h.dropped)||!Array.isArray(h.events)||h.events.length>DECISION_LIMIT||!h.events.every(validEvent)||new Set(h.events.map(e=>e.id)).size!==h.events.length)return null;
 return h;
}
export function appendDecision(s,{domain,revision,action,target,title,detail=null,at}){
 const h=decisionHistory(s);if(!h)return null;
 const e={id:domain+':'+revision,domain,revision,action,target,title,detail,at};
 if(!validEvent(e)||h.events.some(x=>x.domain===domain&&x.revision>=revision))return null;
 const events=[...h.events,e],overflow=Math.max(0,events.length-DECISION_LIMIT);
 if(h.dropped+overflow>Number.MAX_SAFE_INTEGER)return null;
 return {...s,[DECISION_FIELD]:{schema:1,dropped:h.dropped+overflow,events:events.slice(-DECISION_LIMIT)}};
}
export function decisionPage(h,{action='all',query='',page=0}={}){
 const q=String(query).trim().toLowerCase(),rows=h.events.filter(e=>(action==='all'||e.action===action)&&(!q||[e.title,e.detail??'',DECISION_LABELS[e.action]].some(t=>t.toLowerCase().includes(q)))).reverse();
 const pages=Math.max(1,Math.ceil(rows.length/8)),current=Math.max(0,Math.min(pages-1,Number.isInteger(page)?page:0));
 return {rows:rows.slice(current*8,current*8+8),total:rows.length,page:current,pages};
}
export function decisionNarrative(e){
 if(e.domain==='objective'||e.domain==='route')return 'You set this objective aside. No completion or reward was recorded.';
 if(e.domain==='chapter')return e.action==='resume'?'You reopened this chapter at its saved progress.':'You set this chapter aside for now. Your reading route can continue.';
 return {pause:'You chose to take a break from this adventure.',abandon:'You chose another direction. Your earned progress remains yours.',resume:'You returned to this adventure at its saved progress.',decline:'You chose not to begin this adventure.',restore:'You made this invitation available again without accepting it.'}[e.action];
}
const noteKey=owner=>typeof owner==='string'&&/^[a-z0-9_]{3,24}$/.test(owner)?'eldervale:qf8:notes:'+owner:null;
export function getNotes(storage,owner){
 const key=noteKey(owner);if(!key)return null;
 try{const raw=storage.getItem(key);if(!raw)return {};const notes=JSON.parse(raw);if(!obj(notes)||Object.keys(notes).length>DECISION_LIMIT||Object.entries(notes).some(([id,t])=>!eventId(id)||!bounded(t,NOTE_LIMIT)))return null;return notes}catch{return null}
}
export function saveNote(storage,owner,id,text,retainedIds){
 if(!noteKey(owner)||!eventId(id)||typeof text!=='string'||text.trim().length>NOTE_LIMIT||!Array.isArray(retainedIds)||!retainedIds.includes(id))return false;
 const notes=getNotes(storage,owner);if(!notes)return false;
 const kept=new Set(retainedIds),next=Object.fromEntries(Object.entries(notes).filter(([k])=>kept.has(k)));
 if(text.trim())next[id]=text.trim();else delete next[id];
 try{if(Object.keys(next).length)storage.setItem(noteKey(owner),JSON.stringify(next));else storage.removeItem(noteKey(owner));return true}catch{return false}
}
