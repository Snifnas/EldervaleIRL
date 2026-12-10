import assert from 'node:assert/strict';
import {milestones,aphorismId} from '../shared/reading/oracle.mjs';
import {analysisFor} from '../shared/reading/oracle-analyses.mjs';
import {syntheses,synthesisFor,synthesesAt,milestoneStatus} from '../shared/reading/oracle-syntheses.mjs';
assert.equal(syntheses.length,37);assert(Object.isFrozen(syntheses));
const fields=['title','synthesis','tension','application','reflection'],seen=new Set();
for(let i=0;i<37;i++){
 const m=milestones[i],r=syntheses[i];assert.equal(synthesisFor(m.id),r);
 for(const k of ['id','first','last'])assert.equal(r[k],m[k]);
 assert(Object.isFrozen(r));assert(Object.isFrozen(r.refs));
 for(const k of fields){assert(typeof r[k]==='string'&&r[k].trim());assert(!seen.has(r[k]),'Duplicate '+k);seen.add(r[k])}
 const words=fields.slice(1).map(k=>r[k]).join(' ').split(/\s+/).length;
 assert(words>=(i<30?120:i<36?350:700),m.id+' depth');
 assert.equal(new Set(r.refs).size,r.refs.length);assert(r.refs.length>=5);
 for(const n of r.refs){assert(n>=m.first&&n<=m.last);assert(analysisFor(aphorismId(n)))}
 assert.deepEqual(milestoneStatus(m.id,m.first-1),{covered:0,total:m.last-m.first+1,complete:false});
 assert.deepEqual(milestoneStatus(m.id,m.last),{covered:m.last-m.first+1,total:m.last-m.first+1,complete:true});
 assert.equal(milestoneStatus(m.id,null),null);
}
for(let n=1;n<=300;n++)assert.deepEqual(synthesesAt(n).map(x=>x.id),milestones.filter(m=>m.last===n).map(m=>m.id));
assert.deepEqual(synthesesAt(300).map(x=>x.id),['oracle-chapter-30','oracle-act-6','oracle-finale']);
assert.deepEqual(synthesesAt(301),[]);assert.deepEqual(synthesesAt('10'),[]);
assert.equal(synthesisFor('constructor'),null);assert.equal(synthesisFor('oracle-chapter-31'),null);
assert.deepEqual(milestoneStatus('oracle-chapter-02',15),{covered:5,total:10,complete:false});
for(const n of [-1,301,1.5,'10',undefined,NaN])assert.equal(milestoneStatus('oracle-finale',n),null);
console.log('OP7 all 37 milestone syntheses, references, depth, boundaries and read-only progress projection passed');
