import assert from 'node:assert/strict';
import {NOTE_LIMIT,codexKey,readCodex,changeCodex,validateCodex,searchCodex,normalize,makeAnnotationSync} from '../shared/reading/oracle-codex.mjs';
const a='fixture-A',b='fixture-B',at='2026-12-10T12:00:00.000Z',map=new Map(),storage={getItem:k=>map.get(k)??null,setItem:(k,v)=>map.set(k,v)};
const id=n=>'oracle-'+String(n).padStart(3,'0');
assert.equal(searchCodex().length,300);assert.equal(new Set(searchCodex().map(x=>x.id)).size,300);
assert.equal(normalize('  Gracián   PRUDENCE '),'gracian prudence');
for(let n=1;n<=300;n++){assert.deepEqual(searchCodex({query:String(n)}).map(x=>x.id),[id(n)]);assert.deepEqual(searchCodex({query:id(n)}).map(x=>x.id),[id(n)])}
const entries=[{id:id(2),tokens:[{kind:'emphasis',text:'Original heading'},{kind:'text',text:' Original passage.'}]}];
assert.deepEqual(searchCodex({query:'original passage',entries}).map(x=>x.id),[id(2)]);
assert.equal(searchCodex({query:'original passage'}).length,0);
assert.equal(searchCodex({entries,query:'2'})[0].title,'Original heading');
for(const row of searchCodex())for(const k of ['takeaway','tags','interpretation','critical','reflection'])assert(!Object.hasOwn(row,k));
assert.equal(searchCodex({scope:'completed',completed:17}).length,17);
assert.equal(searchCodex({scope:'unread',completed:17}).length,283);
assert.equal(searchCodex({scope:'completed',completed:null}).length,0);
assert.equal(searchCodex({scope:'unread',completed:null}).length,0);
const initial=readCodex(a,storage);assert(initial.ok);assert(validateCodex(initial.state,a));assert.equal(map.size,0);
const set=cmd=>{const r=changeCodex(a,cmd,storage);assert(r.ok);return r.state};
set({kind:'bookmark',id:id(2),value:true});set({kind:'bookmark',id:id(2),value:true});
set({kind:'favourite',id:id(7),value:true});set({kind:'note',id:id(2),text:'  Personal élucidation <script>literal</script>  ',at});
let state=readCodex(a,storage).state;assert.deepEqual(state.bookmarks,[id(2)]);assert.deepEqual(state.favourites,[id(7)]);assert.equal(state.notes[id(2)].text,'Personal élucidation <script>literal</script>');
assert.deepEqual(searchCodex({state,query:'elucidation'}).map(x=>x.id),[id(2)]);
for(const [scope,n] of [['bookmarks',2],['favourites',7],['notes',2]])assert.deepEqual(searchCodex({state,scope}).map(x=>x.id),[id(n)]);
assert.equal(searchCodex({state,query:'elucidation',scope:'completed',completed:1}).length,0);
assert.deepEqual(readCodex(b,storage).state.notes,{});assert.notEqual(codexKey(a),codexKey(b));
for(let n=1;n<=101;n++)set({kind:'visit',id:id(n),at});
set({kind:'visit',id:id(40),at});state=readCodex(a,storage).state;
assert.equal(state.recent.length,100);assert.equal(state.recent[0].id,id(40));assert(!state.recent.some(x=>x.id===id(1)));
assert.equal(searchCodex({state,scope:'recent',sort:'recent'})[0].id,id(40));
assert.equal(searchCodex({completed:1,history:[{id:id(1),at}]}).find(x=>x.id===id(1)).completionAt,at);
const saved=map.get(codexKey(a));for(const cmd of [{kind:'note',id:id(2),text:'x'.repeat(NOTE_LIMIT+1),at},{kind:'visit',id:'__proto__',at},{kind:'bookmark',id:id(0),value:true},{kind:'note',id:id(2),text:'x',at:'invalid'}])assert(!changeCodex(a,cmd,storage).ok);
assert.equal(map.get(codexKey(a)),saved);
assert(!changeCodex(a,{kind:'note',id:id(2),text:'new',at},{getItem:storage.getItem,setItem(){throw Error('quota')}}).ok);
assert.equal(map.get(codexKey(a)),saved);
set({kind:'note',id:id(2),text:'',at});set({kind:'bookmark',id:id(2),value:false});assert.equal(readCodex(a,storage).state.notes[id(2)],undefined);
map.set(codexKey(b),map.get(codexKey(a)));assert(!readCodex(b,storage).ok);assert(!changeCodex(b,{kind:'bookmark',id:id(2),value:true},storage).ok);
assert(!readCodex(a,{getItem(){throw Error('blocked')}}).ok);
console.log('Original-only Codex: all 300 exact lookups, imported text, combined filters, account separation, bounded local history, note deletion and storage failure passed.');

 // Independent fake cloud with row-level last-edit-wins semantics and two device caches.
 const uuid='22222222-2222-2222-2222-222222222222',rows=new Map();
 let online=true,session=uuid;
 const getStore=()=>({owner:session,client:{
  from(table){assert.equal(table,'oracle_annotations');return {select(){return {async eq(col,who){assert.equal(col,'owner_id');assert.equal(who,session);return online?{data:[...rows.values()].filter(r=>r.owner_id===who),error:null}:{error:Error('offline')}}}}}},
  async rpc(fn,args){assert.equal(fn,'save_oracle_annotation');if(!online)return {error:Error('offline')};const k=session+':'+args.p_id,old=rows.get(k);if(!old||args.p_edited_at>old.edited_at)rows.set(k,{owner_id:session,aphorism_id:args.p_id,body:args.p_body,edited_at:args.p_edited_at});return {error:null}}
 }});
 const device=()=>{const m=new Map();return {getItem:k=>m.get(k)??null,setItem:(k,v)=>m.set(k,v)}};
 const left=device(),right=device(),owner='reader',later='2026-12-10T12:01:00.000Z',last='2026-12-10T12:02:00.000Z';
 assert(changeCodex(owner,{kind:'note',id:id(2),text:'Legacy note',at},left).ok);
 const A=makeAnnotationSync({owner,storage:left,getStore}),B=makeAnnotationSync({owner,storage:right,getStore});
 assert.equal(await A.sync(),'synced');assert.equal(await B.sync(),'synced');assert.equal(readCodex(owner,right).state.notes[id(2)].text,'Legacy note');
 online=false;assert(B.queue({kind:'note',id:id(2),text:'Offline edit',at:later}));assert.equal(await B.sync(),'pending');
 online=true;assert.equal(await B.sync(),'synced');assert.equal(await A.sync(),'synced');assert.equal(readCodex(owner,left).state.notes[id(2)].text,'Offline edit');
 assert(A.queue({kind:'note',id:id(2),text:'',at:last}));assert.equal(await A.sync(),'synced');assert.equal(await B.sync(),'synced');assert.equal(readCodex(owner,right).state.notes[id(2)],undefined);
 const stale=device();assert(changeCodex(owner,{kind:'note',id:id(2),text:'Stale',at},stale).ok);assert.equal(await makeAnnotationSync({owner,storage:stale,getStore}).sync(),'synced');assert.equal(readCodex(owner,stale).state.notes[id(2)],undefined);
 console.log('Private annotation migration, second-device restore, offline retry and deletion tombstone passed.');
