// CC0 Poly Haven asset import, run by the deployment build. No credentials or dependencies.
import {mkdir,writeFile,readFile} from 'node:fs/promises';
const dir='assets/architecture';
await mkdir(dir,{recursive:true});
const entries=[{tile:0,asset:'rustic_stone_wall_02'},{tile:1,asset:'medieval_wall_01'},{tile:2,asset:'roof_planks'},{tile:3,asset:'grey_roof_tiles_02'},{tile:4,asset:'clay_roof_tiles'},{tile:7,asset:'roof_planks'}];
const get=async(url)=>{const u=new URL(url);if(u.protocol!=='https:'||!['api.polyhaven.com','dl.polyhaven.org','cdn.polyhaven.com','polyhaven.com'].includes(u.hostname))throw Error('Unexpected texture host '+u.hostname);let r=await fetch(u,{signal:AbortSignal.timeout(20000),headers:{'User-Agent':'EldervaleIRL/1.0 (CC0 asset import)'}});if(!r.ok)throw Error(r.status+' '+u);return r};
const pick=(data,key)=>data[key]?.['1k']?.jpg?.url||data[key]?.['1k']?.png?.url;
async function asset(e){
 let base=e.asset,existing;
 try{existing=JSON.parse(await readFile(dir+'/'+base+'.json','utf8'));await readFile(dir+'/'+existing.diff);if(existing.disp)await readFile(dir+'/'+existing.disp);return {...e,...existing}}catch{}
 let data=await (await get('https://api.polyhaven.com/files/'+base)).json(),info={diff:null,disp:null};
 for(let key of ['diff','disp']){let url=pick(data,key);if(!url)continue;try{let res=await get(url),bytes=Buffer.from(await res.arrayBuffer());if(bytes.length<1000||bytes.length>8*1024*1024)throw Error('Unexpected texture size');let ext=url.endsWith('.png')?'png':'jpg';let file=base+'_'+key+'.'+ext;await writeFile(dir+'/'+file,bytes);info[key]=file}catch(err){console.warn(base,key,String(err))}}
 if(!info.diff)throw Error('Diffuse unavailable '+base);await writeFile(dir+'/'+base+'.json',JSON.stringify(info));return {...e,...info}
}
const unique=[...new Map(entries.map(e=>[e.asset,e])).values()];const result=await Promise.allSettled(unique.map(asset)),by=new Map();for(let i=0;i<result.length;i++){let r=result[i];if(r.status==='fulfilled')by.set(unique[i].asset,r.value);else console.warn('Texture fallback:',unique[i].asset,String(r.reason))}
const available=entries.filter(e=>by.has(e.asset)).map(e=>({...by.get(e.asset),...e}));
await writeFile(dir+'/manifest.json',JSON.stringify({source:'Poly Haven',license:'CC0',textures:available},null,2));console.log('Architecture asset tiles:',available.length,'/',entries.length);
