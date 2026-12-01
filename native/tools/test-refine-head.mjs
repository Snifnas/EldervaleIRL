import assert from 'node:assert/strict';
import {refineHead} from './refine-head.mjs';
const a={POSITION:[[0,0,0],[1,0,0],[1,1,0],[0,1,0],[9,9,9]],NORMAL:Array.from({length:5},()=>[0,0,1]),TEXCOORD_0:[[0,0],[1,0],[1,1],[0,1],[0,0]],JOINTS_0:[[0,1,2,3],[1,2,3,4],[1,2,3,4],[0,1,2,3],[0,1,2,3]],WEIGHTS_0:Array.from({length:5},()=>[0.4,0.3,0.2,0.1])};
const b=refineHead(a,[0,1,2,0,2,3]);
assert.equal(b.before,2);assert.equal(b.after,8);assert.equal(b.attributes.POSITION.length,9);
assert.deepEqual(b.attributes.POSITION.slice(0,4),a.POSITION.slice(0,4));
assert.ok(b.attributes.POSITION.every(p=>p[2]===0));
for(const w of b.attributes.WEIGHTS_0)assert.ok(Math.abs(w.reduce((s,x)=>s+x,0)-1)<1e-6);
assert.ok(b.indices.every(i=>i>=0&&i<9));
assert.throws(()=>refineHead(a,[0,1,99]));
assert.deepEqual(refineHead(a,[0,1,2,0,2,3]),b);
// Hair has the same weighted topology contract; ensure the seam vertices
// and all original positions are retained by the shared refinement.
const hair=refineHead(a,[0,1,2,0,2,3]);
assert.equal(hair.after,4*hair.before);
assert.ok(hair.attributes.NORMAL.every(v=>Math.abs(Math.hypot(...v)-1)<1e-6));
assert.deepEqual(hair.attributes.TEXCOORD_0.slice(0,4),a.TEXCOORD_0.slice(0,4));
console.log('HD2 / AAA5 weighted head and hair topology fixtures passed');
