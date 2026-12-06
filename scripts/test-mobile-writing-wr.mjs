import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import vm from 'node:vm';
const source=await readFile('manuscripts.js','utf8');
const sandbox={window:{},TextEncoder,writingQuests:new Set(['The Unsent Letter'])};
vm.runInNewContext(source.slice(source.indexOf('/* WR3 candidate:')),sandbox);
const wr=sandbox.window.irlWritingWR;
assert.equal(wr.keyFor('The Hundred-Word Tale'),'the-hundred-word-tale');
assert.equal(wr.keyFor('The Moon’s Missing Face'),'the-moon-s-missing-face');
assert(wr.validBody('é'.repeat(32768)));assert(!wr.validBody('é'.repeat(32769)));assert(!wr.validBody('a\0b'));
assert.equal(wr.words('  two \n words '),2);
assert(wr.button('The Unsent Letter').includes('data-writing-quest'));assert.equal(wr.button('other'),'');
let row=null;
function store(owner){return {owner,client:{from(){let mode='read',payload,filters={};const q={select(){return q},eq(k,v){filters[k]=v;return q},insert(v){mode='insert';payload=v;return q},update(v){mode='update';payload=v;return q},async maybeSingle(){if(mode==='insert'){if(row)return {error:{code:'23505'}};row={...payload,revision:1};return {data:row}}if(!row||row.owner_id!==filters.owner_id||row.quest_key!==filters.quest_key)return {data:null};if(mode==='update'){if(row.revision!==filters.revision)return {data:null};row={...row,...payload}}return {data:row}}};return q}}}}
const s=store('owner-a'),key='the-unsent-letter';
assert.equal(await wr.load(s,key),null);
assert((await wr.saveEntry(s,key,'first',0)).ok);
assert((await wr.saveEntry(s,key,'second',1)).ok);
const stale=await wr.saveEntry(s,key,'stale',1);assert(!stale.ok&&stale.conflict);
assert.equal((await wr.load(s,key)).body,'second');assert.equal(await wr.load(store('owner-b'),key),null);
assert(!wr.checkRow(row,'owner-b',key));
console.log('WR companion transport: slug, Unicode bounds, ownership response checks, CAS and stale-write handling passed (mock only).');

assert(wr.localDate('2028-02-29T09:00'));assert.equal(wr.localDate('2027-02-29T09:00'),null);assert.equal(wr.localDate('2028-02-29T25:00'),null);

// Subscription creation must execute synchronously within the click, not after an await.
let invoked=false;const subscription={endpoint:'https://web.push.apple.com/test'};
const prepared={key:new Uint8Array([1]),sub:null,reg:{pushManager:{subscribe(options){invoked=true;assert.equal(options.userVisibleOnly,true);assert.equal(options.applicationServerKey,prepared.key);return Promise.resolve(subscription)}}}};
const pending=wr.subscribePrepared(prepared);assert(invoked);assert.equal(await pending,subscription);
invoked=false;prepared.sub=subscription;assert.equal(await wr.subscribePrepared(prepared),subscription);assert(!invoked);
console.log('WR push: direct subscription invocation and existing subscription reuse passed (mock only).');
