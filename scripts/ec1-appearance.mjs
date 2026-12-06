import assert from 'node:assert/strict';
import {readFile,writeFile} from 'node:fs/promises';
import {buildAppearance} from '../shared/appearance/ec1.mjs';
const args=process.argv.slice(2), check=args.includes('--check'), files=args.filter(x=>x!=='--check');
const input=files[0]??'native/data/catalog.json', output=files[1]??'shared/appearance/catalog-v1.json';
const c=JSON.parse(await readFile(input,'utf8')), before=JSON.stringify(c), result=buildAppearance(c);
assert.equal(JSON.stringify(c),before,'Catalogue was mutated');
assert.equal(result.audit.total,Object.keys(c.items).length);
assert.equal(new Set(Object.keys(result.items)).size,result.audit.total);
for(const [id,row] of Object.entries(result.items)){assert.equal(decodeURIComponent(id.slice(8)),row.legacyKey);assert.equal(c.items[row.legacyKey].slot,row.slot);assert.equal(row.assets,null);assert.equal(row.artStatus,'unreviewed');}
const fixture={items:{'A B':{n:'A B',slot:'ring',design:'gemring'},'A-B':{n:'A-B',slot:'ring',design:'gemring'},'A/B':{n:'A/B',slot:'material'},'A%2FB':{n:'A%2FB',slot:'material'}}};
const f=buildAppearance(fixture);assert.equal(f.audit.total,4);assert.equal(f.audit.wearableWithoutSourceGeometry.length,2);assert.equal(f.audit.sharedDesignFamilies['ring:gemring'].length,2);assert.equal(f.audit.missingAtlas.length,4);
assert.throws(()=>buildAppearance({items:{bad:{n:'other',slot:'ring'}}}));
const out=JSON.stringify(result,null,0)+'\n';
if(check)assert.equal(await readFile(output,'utf8'),out,'Appearance manifest stale; run node scripts/ec1-appearance.mjs');else await writeFile(output,out);
console.log('EC1_APPEARANCE_OK',result.audit.total,'items;',result.audit.legacyGeometryCount,'legacy meshes;',result.audit.legacyAtlasCount,'atlas entries');
