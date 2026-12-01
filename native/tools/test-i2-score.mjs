import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {arrangementIds,arrangement,composeAmbient,renderAmbient} from './ambient-score-i2.mjs';
import '../../music-catalog-v64.js';
const tracks=globalThis.irlMusicCatalog64.tracks.filter(t=>t.license==='Original');
const calm=tracks.filter(t=>!['combat','boss'].includes(t.kind));
assert.equal(tracks.length,49);assert.equal(calm.length,34);
assert.deepEqual([...arrangementIds].sort(),calm.map(t=>t.id).sort());
const fingerprints=new Set(),families=new Set(),forms=new Set(),voicings=new Set();
for(const t of calm){
 const a=arrangement(t),p=composeAmbient(t);
 assert(a.duration>=240&&a.duration<=540,t.id+' length');
 families.add(a.family);forms.add(a.form);voicings.add(JSON.stringify(a.voicings));
 assert(p.events.length>=75,t.id+' missing phrases');
 assert(p.events.every(e=>e.span<30),t.id+' long stationary voice');
 for(let s=0;s<a.duration-35;s+=30){
  const pitches=new Set(p.events.filter(e=>e.span<10&&e.start>=s&&e.start<s+30).map(e=>e.pitch));
  assert(pitches.size>=2,t.id+' missing melodic movement at '+s);
 }
 assert(p.events.every(e=>e.start>=0&&e.span>0&&e.start+e.span<=p.duration+1e-8&&e.pitch>=24&&e.pitch<=86&&e.attack>0&&e.release>0),t.id+' event bounds');
 assert(p.events.every(e=>!['piano','drum','pulse'].includes(e.voice)),t.id+' intrusive rhythmic voice');
 assert(p.events.some(e=>e.start>p.duration*.60),t.id+' missing late structure');
 const s=renderAmbient(t,6000,18),n=s.samples.length/2;
 assert.equal(s.channels,2);assert.equal(n,108000);
 let peak=0,power=0,difference=0;
 for(let i=0;i<n;i++){const l=s.samples[2*i],r=s.samples[2*i+1];assert(Number.isFinite(l)&&Number.isFinite(r));peak=Math.max(peak,Math.abs(l),Math.abs(r));power+=l*l+r*r;difference+=(l-r)**2}
 const rms=Math.sqrt(power/(2*n));
 assert(peak>0.015&&peak<=.551&&rms>.003&&rms<=.081,t.id+' quiet/headroom');
 assert(difference/power>.002,t.id+' mono or collapsed stereo');
 assert(s.samples[0]===0&&s.samples.at(-1)===0,t.id+' missing fades');
 fingerprints.add(createHash('sha256').update(Buffer.from(s.samples.buffer)).digest('hex'));
}
assert.equal(fingerprints.size,34);assert.equal(voicings.size,34);assert(families.size>=11);assert(forms.size>=7);
const a=renderAmbient(calm[0],4000,5),b=renderAmbient(calm[0],4000,5);
assert.deepEqual(a.samples,b.samples);
const full=renderAmbient(calm.find(t=>t.id==='no-hurry'),4000);
assert.equal(full.samples.length,full.duration*4000*2);
assert(full.samples.every(Number.isFinite));
console.log('I2_SCORE_OK: 34 distinct arrangements, '+families.size+' timbres, '+forms.size+' forms, stereo/headroom/fades/determinism; full-length night score verified');
