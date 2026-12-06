import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const icons=JSON.parse(await readFile('native/data/ec2-icons.json','utf8')), cat=JSON.parse(await readFile('native/data/catalog.json','utf8')), classic=await readFile('classic.js','utf8');
const code=classic.split('/* EC2_ART_START */')[1].split('/* EC2_ART_END */')[0];
const render=new Function(code+'\nreturn ec2ItemIcon')();
const source=new Function(code+'\nreturn ec2Artwork')();
assert.deepEqual(source,Object.fromEntries(Object.entries(icons).map(([n,a])=>[n,a.svg])));
assert.equal(new Set(Object.values(icons).map(a=>a.svg)).size,Object.keys(icons).length);
for(const [name,a] of Object.entries(icons)){assert(cat.items[name],name);assert(a.svg.startsWith('<svg'));assert(!/<(?:script|image|foreignObject)\\b/i.test(a.svg));assert(a.brief.length>8);const first=render({n:name}),second=render({n:name});assert(first.includes('class="itempic"'));assert.notEqual(first,second);const ids=[...first.matchAll(/id="([^"]+)"/g)].map(x=>x[1]);for(const [,id] of first.matchAll(/url\\(#([^)]*)\\)/g))assert(ids.includes(id),name);}
assert.equal(render({n:'__proto__'}),'');assert.equal(render({n:'unknown'}),'');assert.equal(render(null),'');
console.log('EC2_ICON_PARITY_OK',Object.keys(icons).length);
