// Optional scanned hero props. Download only CC0 assets and their declared glTF dependencies.
import {mkdir,writeFile} from 'node:fs/promises';
const root='assets/artisan/models';await mkdir(root,{recursive:true});
const allowed=new Set(['api.polyhaven.com','dl.polyhaven.org','cdn.polyhaven.com','polyhaven.com']);
async function get(url,limit){let u=new URL(url);if(u.protocol!=='https:'||!allowed.has(u.hostname))throw Error('Unapproved asset host');let r=await fetch(u,{signal:AbortSignal.timeout(20000),headers:{'User-Agent':'EldervaleIRL/1.0 CC0 asset import'}});if(!r.ok)throw Error('HTTP '+r.status);let length=Number(r.headers.get('content-length'));if(length>limit)throw Error('Asset too large');let b=Buffer.from(await r.arrayBuffer());if(b.length>limit)throw Error('Asset too large');return b}
const assets=[['apple','food_apple_01'],['pear','food_pears_asian_01'],['roll','hamburger_buns'],['jug','jug_01'],['pot','planter_pot_clay'],['basket','wicker_basket_01']];
async function download([kind,asset]){
 let meta=JSON.parse((await get('https://api.polyhaven.com/files/'+asset,2e6)).toString()),g=Object.entries(meta).find(([k])=>k.toLowerCase()==='gltf')?.[1],res=g?.['1k']||g?.['1K'],entry=res?.gltf||res?.glTF||res;
 if(!entry?.url)throw Error('No 1k glTF');
 let body=await get(entry.url,2e6),j=JSON.parse(body.toString()),includes=entry.include||{},count=0,bytes=body.length;
 for(let mesh of j.meshes||[])for(let p of mesh.primitives||[]){if(p.mode!==undefined&&p.mode!==4)throw Error('Unsupported primitive');count+=(j.accessors?.[p.indices??p.attributes?.POSITION]?.count||0)/3}
 if(!count||count>55000)throw Error('Geometry budget exceeded: '+count);
 const folder=root+'/'+asset;await mkdir(folder,{recursive:true});
 const deps=[...(j.buffers||[]),...(j.images||[])].filter(x=>typeof x.uri==='string'&&!x.uri.startsWith('data:'));
 for(let i=0;i<deps.length;i++){
  let item=deps[i],uri=item.uri,match=includes[uri]||includes[decodeURIComponent(uri)]||Object.entries(includes).find(([key])=>key.split('/').pop()===uri.split('/').pop())?.[1],url=typeof match==='string'?match:match?.url||new URL(uri,entry.url).href;
  let ext=(uri.split('.').pop()||'bin').toLowerCase();if(!['bin','jpg','jpeg','png','webp','ktx2'].includes(ext))throw Error('Unsupported dependency');if(ext==='ktx2')throw Error('Compressed texture requires unsupported loader');let data=await get(url,9e6);bytes+=data.length;if(bytes>20e6)throw Error('Total model budget exceeded');let name='dep_'+i+'.'+ext;await writeFile(folder+'/'+name,data);item.uri=name
 }
 await writeFile(folder+'/model.gltf',JSON.stringify(j));return {kind,asset,path:asset+'/model.gltf',triangles:Math.round(count),bytes,license:'CC0'}
}
let results=await Promise.allSettled(assets.map(download)),models=[];for(let i=0;i<results.length;i++){let r=results[i];if(r.status==='fulfilled')models.push(r.value);else console.warn('Artisan model fallback',assets[i][1],String(r.reason))}
await writeFile(root+'/manifest.json',JSON.stringify({source:'Poly Haven',license:'CC0',models},null,2));console.log('Scanned artisan props:',models.length,'/',assets.length);
