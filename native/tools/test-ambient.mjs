import assert from 'node:assert/strict';
import {ambience,extraStep} from './ambient-synthesis.mjs';
for(const kind of ['wind','rain','river','fountain','hearth','cave']){
 const a=ambience(kind),b=ambience(kind);
 assert.equal(a.rate,24000);
 assert.equal(a.samples.length,24000*12);
 let peak=0,sum=0;
 for(let i=0;i<a.samples.length;i++){
  const s=a.samples[i];assert(Number.isFinite(s));assert.equal(s,b.samples[i]);peak=Math.max(peak,Math.abs(s));sum+=s*s;
 }
 assert(peak>.1&&peak<=.501,kind+' peak');assert(Math.sqrt(sum/a.samples.length)>.005,kind+' silence');
 if(kind==='fountain'){assert(peak<=.211,'AAA7 fountain peak budget');assert(Math.sqrt(sum/a.samples.length)<.060,'AAA7 fountain RMS budget');}
 assert(Math.abs(a.samples[0]-a.samples.at(-1))<.00001,kind+' loop seam');
}
for(const kind of ['stone','snow','mud','gravel','water']){
 const a=extraStep(kind,0),b=extraStep(kind,1);
 assert.equal(a.samples.length,5280);assert(a.samples.every(Number.isFinite));assert.notDeepEqual(a.samples,b.samples);
 assert(Math.abs(a.samples[0])<.00001);assert(Math.abs(a.samples.at(-1))<.01);
}
assert.throws(()=>ambience('birds'));assert.throws(()=>ambience('crickets'));
console.log('N6_AUDIO_ASSETS_OK: deterministic, finite, bounded, non-silent, closed ambience loops and surface variants');
