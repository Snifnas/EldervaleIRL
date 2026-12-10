import assert from 'node:assert/strict';
import {analyses,analysisFor,analysisCount} from '../shared/reading/oracle-analyses.mjs';
import {aphorismId} from '../shared/reading/oracle.mjs';
assert.equal(analysisCount,200);assert(Object.isFrozen(analyses));
const fields=['title','interpretation','critical','example','takeaway','reflection'];
const all=new Set();
for(let i=1;i<=200;i++){
 const r=analysisFor(aphorismId(i));
 assert.equal(r,analyses[i-1]);assert(Object.isFrozen(r));assert(Object.isFrozen(r.tags));
 for(const k of fields){assert(typeof r[k]==='string'&&r[k].trim().length>0);assert(!all.has(r[k]),'Duplicate commentary field: '+r.id+' '+k);all.add(r[k])}
 assert.equal(r.tags.length,2);
 const words=fields.slice(1).map(k=>r[k]).join(' ').split(/\s+/).length;
 assert(words>=150&&words<=350,r.id+' commentary length '+words);
}
assert.equal(analysisFor('oracle-201'),null);assert.equal(analysisFor('oracle-300'),null);assert.equal(analysisFor('constructor'),null);
console.log('OP4–OP5 all 200 ordered analyses, unique content, practical examples, reflections, tags, length and availability passed');
