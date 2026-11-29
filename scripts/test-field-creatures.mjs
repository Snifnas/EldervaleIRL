import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const w = {};
for (const file of ['enemy-catalog-v56.js','creature-library-v61.js'])
  new Function('window',await readFile(file,'utf8'))(w);
const catalog = JSON.parse(await readFile('assets/combat/manifest.json'));
const models = new Map(catalog.models.map(m=>[m.id,m]));
for (const [id,asset] of Object.entries({
  'alderwick-0':'wild-boar','alderwick-2':'bog-monster','market-1':'mimic','market-2':'merchant',
  'alderwick-1':'scarecrow','eastmere-2':'crab','greywatch-1':'gargoyle'
})) {
  const def = w.irlEnemyCatalog.all.find(d => d.id === id);
  const choice = w.irlCreature61.choose(def,new Set(models.keys()));
  assert.equal(choice.id,'field-'+asset,def.name);
  const model = models.get(choice.id);
  const bytes = await readFile('assets/combat/'+model.file);
  assert.equal(bytes.length,model.bytes);
  assert(model.triangles > 0 && model.triangles <= 24000,def.name);
}
const all = w.irlEnemyCatalog.all;
assert(all.every(d=>w.irlCreature61.choose(d,new Set(models.keys()))));
assert(models.get('field-mimic').clips.includes('Bite'));
console.log('Verified field replacements and model coverage for all '+all.length+' encounters.');
