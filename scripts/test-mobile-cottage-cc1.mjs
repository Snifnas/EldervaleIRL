import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const src=await readFile('mobile-cottage-cc1.mjs','utf8');
const {modelType,privateCover}=new Function(src.replace(/^import .*;$/m,'').replaceAll('export function ','function ').replaceAll('export async function ','async function ')+'\nreturn {modelType,privateCover}')();
for(const [id,kind,expected] of [['botanical:Maple','artefact','bonsai'],['scholar:shea','book','book'],['scholar:greene','book','book'],['wonder:lantern','artefact','lantern'],['scholar:celestial-sphere','artefact','sphere'],['media:the-mentalist:projector','artefact','projector'],['gaming:case','artefact','game'],['quest:First','quest','replica']])assert.equal(modelType({id,kind}),expected);
assert.equal(privateCover('https://example.com'),null);assert.equal(privateCover('UklGR'+'A'.repeat(100000)),null);assert.equal(privateCover('UklGRabc='),'data:image/webp;base64,UklGRabc=');
const pub=await readFile('scripts/publish-companion.mjs','utf8');assert(pub.includes("characterAssets.push('./mobile-cottage-cc1.mjs')"));assert(pub.includes('sk4i-cc1'));console.log('CC1 model dispatch, private cover gate and publication passed.');

const html=await readFile('index.html','utf8');
const curate=new Function(html.slice(html.indexOf('function cottageCuratedCC1('),html.indexOf('function openMobileCottageMR6(){'))+';return {cottageCuratedCC1,cottageVisibleCC1}')();
const {cottageCuratedCC1,cottageVisibleCC1}=curate;
assert(cottageCuratedCC1('nuninhooo','NUNINHOOO'));
assert(!cottageCuratedCC1('nuninhooo',''));assert(!cottageCuratedCC1('other','nuninhooo'));assert(!cottageCuratedCC1('other','other'));
const botanical='botanical:Brickwright',sample=[{id:'scholar:shea'},{id:botanical},{id:'quest:Brickwright'},{id:'scholar:greene'},{id:'botanical:Other'},{id:'item:Reward'}];
assert.deepEqual(cottageVisibleCC1(sample,botanical),sample.slice(0,2));assert.deepEqual(cottageVisibleCC1(sample,botanical,true),sample.slice(2));assert.deepEqual(cottageVisibleCC1([],botanical),[]);
assert(html.includes('can=!curated&&h.claimed&&editable()'));assert(html.includes('if(curated||!current()||!editable())return'));assert(html.includes("if(view==='Mounts'&&!curated)"));
console.log('CC1.1 personal cottage display, owner isolation and hidden archive checks passed.');
