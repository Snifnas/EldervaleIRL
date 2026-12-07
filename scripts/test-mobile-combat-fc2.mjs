import assert from 'node:assert/strict';
import {commandArgs,actionReady,catalogueGroups} from '../mobile-combat-fc2.mjs';
import {readFile} from 'node:fs/promises';
const s={session:'session',revision:4,status:'active',stamina:2,opening:true};
assert.deepEqual(commandArgs('act',s,null,'riposte','request'),{p_op:'act',p_creature:null,p_session:'session',p_revision:4,p_request:'request',p_action:'riposte'});
assert.equal(commandArgs('list',null).p_revision,0);assert(actionReady(s,'riposte'));assert(!actionReady(s,'heavy'));assert(!actionReady({...s,opening:false},'riposte'));assert(!actionReady({...s,status:'victory'},'light'));assert(!actionReady(s,'__proto__'));
const sql=await readFile('scripts/fc2-combat-schema.sql','utf8'),rows=JSON.parse(sql.match(/\$json\$([\s\S]+?)\$json\$/)[1]);const w={};for(const f of ['enemy-catalog-v56.js','lore-catalog-v58.js'])new Function('window',await readFile(f,'utf8'))(w);
assert.equal(rows.length,52);assert.equal(catalogueGroups(rows).length,13);assert.equal(rows.filter(r=>r.boss).length,13);
for(const e of w.irlEnemyCatalog.all){let r=rows.find(x=>x.id===e.id);assert(r);assert.equal(r.name,e.name);assert.equal(r.reward,e.reward);assert.deepEqual(r.quests,w.irlLoreCatalog.regions.find(x=>x.g===r.gate).q.map(x=>x[0]));}
assert(sql.includes('pg_advisory_xact_lock')&&sql.includes('for update')&&sql.includes('auth.uid()')&&sql.includes('security invoker'));assert(!/update public\.adventurers/i.test(sql));
const publisher=await readFile('scripts/publish-companion.mjs','utf8');assert(publisher.includes('openRegionalArena')&&publisher.includes('mobile-combat-fc2.mjs')&&publisher.includes('-fc2'));
console.log('FC2 canonical encounter catalogue, request projection and publish integration passed');
