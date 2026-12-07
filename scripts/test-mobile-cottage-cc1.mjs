import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const src=await readFile('mobile-cottage-cc1.mjs','utf8');
const {modelType,privateCover}=new Function(src.replace(/^import .*;$/m,'').replaceAll('export function ','function ').replaceAll('export async function ','async function ')+'\nreturn {modelType,privateCover}')();
for(const [id,kind,expected] of [['botanical:Maple','artefact','bonsai'],['scholar:shea','book','book'],['scholar:greene','book','book'],['wonder:lantern','artefact','lantern'],['scholar:celestial-sphere','artefact','sphere'],['media:the-mentalist:projector','artefact','projector'],['gaming:case','artefact','game'],['quest:First','quest','replica']])assert.equal(modelType({id,kind}),expected);
assert.equal(privateCover('https://example.com'),null);assert.equal(privateCover('UklGR'+'A'.repeat(100000)),null);assert.equal(privateCover('UklGRabc='),'data:image/webp;base64,UklGRabc=');
const pub=await readFile('scripts/publish-companion.mjs','utf8');assert(pub.includes("characterAssets.push('./mobile-cottage-cc1.mjs')"));assert(pub.includes('sk4i-cc1'));console.log('CC1 model dispatch, private cover gate and publication passed.');
