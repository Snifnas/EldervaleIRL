import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';
const read=p=>readFile(p,'utf8'),w={};new Function('window',await read('habits-mc1.js'))(w);new Function('window',await read('habits-v60.js'))(w);
const H=w.irlHabitsMC1,R=w.irlRitual60,cat=JSON.parse(await read('native/data/habits-mc1.json'));
assert.deepEqual(H.catalog,cat);const h=H.assigned('nuninhooo','nuninhooo')[1];assert.equal(H.assigned('guest','nuninhooo').length,0);assert.equal(H.assigned('nuninhooo','guest').length,0);
assert.deepEqual(H.receipt(h,0,'  light  ','2026-12-03T12:00:00Z'),{t:'2026-12-03T12:00:00Z',minutes:0,xp:5,gp:0,untimed:true,memory:'light'});
assert.equal(H.receipt(h,1,'','x'),null);assert.equal(H.receipt(h,0,'a\nb','x'),null);assert.equal(H.receipt(h,0,'x'.repeat(121),'x'),null);assert.equal(H.receipt(cat.habits[0],29,'','x'),null);assert.equal(H.validDay('2026-02-30'),false);
let s={habitCompletions:{[h.id]:{}},milestones:{},xp:{Prayer:35},coins:0};for(let i=1;i<=7;i++){let day='2026-12-0'+i;s.habitCompletions[h.id][day]=H.receipt(h,0,'',day+'T12:00:00Z')}
s.habitCompletions[h.id]['2026-12-08']={minutes:30,xp:150,gp:30};assert.equal(R.stats(s,h.id,'2026-12-08').n,7);
assert.equal(R.sync(s,[h],()=>{throw Error('sublime must not trigger gym relics')}).length,2);assert.equal(R.sync(s,[h],()=>false).length,0);assert.equal(s.milestones['habit:sublime-glimpse:7'].name,'Eyes Unveiled');assert.equal(s.xp.Prayer,35);assert.equal(s.coins,0);
const native=await read('native/sublime_habit.gd');assert(native.includes('res://data/habits-mc1.json'));for(let [n,name] of h.milestones)assert(native.includes('['+n+',"'+name+'"]'));assert(native.includes('const XP='+h.xp));assert(native.includes('const MAX_MEMORY='+h.maxMemory));assert(native.includes('const ID="'+h.id+'"'));
const html=await read('index.html'),cloud=await read('cloud-v15.js'),sw=await read('sw.js');for(let m of html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g))if(m[1].trim()&&!m[0].includes('type="importmap"'))new Function(m[1]);new Function(cloud);new Function(sw);assert(html.includes('window.irlClaimHabitMC1'));assert(cloud.includes("q=q.eq('updated_at',p.revision)"));assert(!cloud.includes('Keep this device'));assert(sw.includes('./habits-mc1.js'));console.log('MC1 catalogue parity, receipt validation, owner isolation, milestones and revision guard passed');

/* Execute the real browser claim/save functions against an in-memory revisioned
   transport. No network, real user, or production state is touched. */
const source=cloud.slice(cloud.indexOf('let retryDelayMC8='),cloud.indexOf('function adopt(session)'));
assert(source.includes('window.irlClaimHabitMC1='));
const harness=new Function('source',`
let ROOT='fixture',S={name:'nuninhooo',xp:{Prayer:0},habitCompletions:{}},row={state:JSON.parse(JSON.stringify(S)),updated_at:'2026-12-03T00:00:00.000Z'},revision=row.updated_at;
let user={id:'fixture'},username='nuninhooo',loaded=true,conflict=false,pending=null,saving=false,habitBusy=false,refreshBusy=false,timer=null,save=null,window={},authKnown=true,fail=false,race=false,lostAck=false,writes=0;
const copy=v=>JSON.parse(JSON.stringify(v)),base=()=>({}),valid=v=>!!v?.xp,toast=()=>{},status=()=>{},setTimeout=()=>0,clearTimeout=()=>{},localStorage={setItem(){},getItem(){return null},removeItem(){}};
const sb={from(){let body=null,expected=null;const q={update(b){body=b;return q},eq(k,v){if(k==='updated_at')expected=v;return q},select(){return q},async single(){return {data:copy(row)}},async maybeSingle(){if(fail)return {error:new Error('offline')};if(race){race=false;row.updated_at='2026-12-03T00:00:01.000Z';row.state.otherReward=77;}if(expected!==row.updated_at)return {data:null};writes++;row=copy(body);if(lostAck){lostAck=false;return {error:new Error('response lost')}}return {data:{updated_at:row.updated_at}}}};return q}};
function claim(){return window.irlClaimHabitMC1(()=>{if(S.habitCompletions['sublime-glimpse'])return false;S.habitCompletions['sublime-glimpse']={'2026-12-03':{xp:5}};S.xp.Prayer+=5;return true})}
return new Function('getContext','source','return getContext(source)')((src)=>eval(src+'\\n;({claim,flush,inspect:()=>copy({row,S,pending,conflict,writes}),nativeClaim:()=>{row.state.habitCompletions["sublime-glimpse"]={"2026-12-03":{xp:5}};row.state.xp.Prayer=5;row.updated_at="2026-12-03T00:00:02.000Z"},race:()=>race=true,fail:v=>fail=v,lostAck:()=>lostAck=true})'),source);
`);
let fixture=harness(source);assert.equal(await fixture.claim(),'confirmed');assert.equal(await fixture.claim(),'duplicate');assert.equal(fixture.inspect().row.state.xp.Prayer,5);assert.equal(fixture.inspect().writes,1);
fixture=harness(source);fixture.nativeClaim();assert.equal(await fixture.claim(),'duplicate');assert.equal(fixture.inspect().writes,0);assert.equal(fixture.inspect().S.xp.Prayer,5);
fixture=harness(source);fixture.race();assert.equal(await fixture.claim(),'conflict');assert.equal(fixture.inspect().row.state.otherReward,77);assert.equal(fixture.inspect().row.state.xp.Prayer,0);assert.equal(fixture.inspect().writes,0);
fixture=harness(source);fixture.fail(true);assert.equal(await fixture.claim(),'pending');assert.equal(fixture.inspect().row.state.xp.Prayer,0);fixture.fail(false);await fixture.flush();assert.equal(fixture.inspect().row.state.xp.Prayer,5);assert.equal(fixture.inspect().writes,1);
console.log('MC1 revision transport: same-day duplicate, fresh native claim, concurrent update conflict, offline retry passed.');

fixture=harness(source);fixture.lostAck();assert.equal(await fixture.claim(),'pending');assert.equal(fixture.inspect().row.state.xp.Prayer,5);await fixture.flush();assert.equal(fixture.inspect().pending,null);assert.equal(fixture.inspect().writes,1);assert.equal(await fixture.claim(),'duplicate');console.log('MC8 response lost after successful write: retry reconciles without duplicate XP.');

// DR2: one-tap receipts and historical structured receipts share one reward ledger.
const clinical=H.catalog.habits.find(x=>x.id==='diagnostic-ritual');assert.equal(clinical.skill,'Magic');assert.equal(clinical.xp,30);assert.equal(clinical.gp,0);
const dr=H.receipt(clinical,0,'','2026-12-03T12:00:00Z');assert.deepEqual(dr,{t:'2026-12-03T12:00:00Z',minutes:0,xp:30,gp:0,untimed:true});assert(H.validReceipt(clinical,dr));
const payload={diagnosis:'  Test diagnosis  ',puzzleDone:true,reviewDone:true};const old=H.receipt(clinical,0,payload,'2026-12-02T12:00:00Z');assert.equal(old.diagnosis,'Test diagnosis');assert(H.validReceipt(clinical,old));
for(const bad of [{...payload,puzzleDone:false},{...payload,reviewDone:false},{...payload,diagnosis:' '},{...payload,diagnosis:'x'.repeat(121)},{...payload,diagnosis:'a\nb'},null,'unsolicited note'])assert.equal(H.receipt(clinical,0,bad,'x'),null);
assert.equal(H.receipt(clinical,1,'','x'),null);assert.equal(H.validReceipt(clinical,{...old,reviewDone:false}),false);assert.equal(H.validReceipt(clinical,{...dr,diagnosis:'unverified'}),false);assert.equal(H.validReceipt(clinical,{...dr,xp:300}),false);
let drState={habitCompletions:{[clinical.id]:{'2026-12-02':old,'2026-12-03':dr}},milestones:{},xp:{Magic:60},coins:0};assert.equal(R.stats(drState,clinical.id,'2026-12-03').n,2);assert.equal(R.sync(drState,[clinical],()=>{throw Error('gym milestone called')}).length,1);assert.equal(R.sync(drState,[clinical],()=>false).length,0);assert.equal(drState.milestones['habit:diagnostic-ritual:1'].name,'First Clinical Insight');assert.equal(drState.milestones['habit:diagnostic-ritual:1'].t,old.t);assert.equal(drState.xp.Magic,60);assert.equal(drState.coins,0);console.log('DR2 quick receipt, legacy receipt, mixed history, bounded rewards and independent milestones passed.');
