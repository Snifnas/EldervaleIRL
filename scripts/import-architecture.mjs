// CC0 Poly Haven asset import, run by the deployment build. No credentials or dependencies.
import {mkdir,writeFile,readFile} from 'node:fs/promises';
const dir='assets/architecture';
await mkdir(dir,{recursive:true});
const entries=[{tile:0,asset:'rustic_stone_wall_02'},{tile:1,asset:'medieval_wall_01'},{tile:2,asset:'roof_planks'},{tile:3,asset:'grey_roof_tiles_02'},{tile:4,asset:'clay_roof_tiles'},{tile:7,asset:'roof_planks'}];
const get=async(url)=>{const u=new URL(url);if(u.protocol!=='https:'||!['api.polyhaven.com','dl.polyhaven.org','cdn.polyhaven.com','polyhaven.com'].includes(u.hostname))throw Error('Unexpected texture host '+u.hostname);let r=await fetch(u,{signal:AbortSignal.timeout(20000),headers:{'User-Agent':'EldervaleIRL/1.0 (CC0 asset import)'}});if(!r.ok)throw Error(r.status+' '+u);return r};
function pick(data,key,asset){
 const aliases=key==='diff'?['diff','diffuse','albedo','basecolor','base_color']:['disp','displacement','height','bump'];
 for(let alias of aliases){let d=Object.entries(data).find(([k])=>k.toLowerCase()===alias)?.[1];if(!d)continue;let res=d['1k']||d['1K']||d['2k']||d['2K']||d;for(let f of ['jpg','jpeg','png']){let v=res[f];if(typeof v==='string'&&v.startsWith('https:'))return v;if(v?.url)return v.url}}
 let urls=[];function walk(v){if(typeof v==='string'&&v.startsWith('https:'))urls.push(v);else if(v&&typeof v==='object')Object.values(v).forEach(walk)}walk(data);
 let re=key==='diff'?/_(diff|diffuse|albedo|basecolor)_1k\.(jpg|jpeg|png)$/i:/_(disp|displacement|height|bump)_1k\.(jpg|jpeg|png)$/i;
 return urls.find(u=>re.test(u))||'https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/'+asset+'/'+asset+'_'+key+'_1k.jpg'
}
async function asset(e){
 let base=e.asset,existing;
 try{existing=JSON.parse(await readFile(dir+'/'+base+'.json','utf8'));await readFile(dir+'/'+existing.diff);if(existing.disp)await readFile(dir+'/'+existing.disp);return {...e,...existing}}catch{}
 let data={};try{data=await (await get('https://api.polyhaven.com/files/'+base)).json();console.log(base,'API fields:',Object.keys(data).join(','))}catch(e){console.warn(base,'API unavailable',String(e))}let info={diff:null,disp:null};
 for(let key of ['diff','disp']){let url=pick(data,key,base);if(!url)continue;try{let res=await get(url),bytes=Buffer.from(await res.arrayBuffer());if(bytes.length<1000||bytes.length>8*1024*1024)throw Error('Unexpected texture size');let ext=url.endsWith('.png')?'png':'jpg';let file=base+'_'+key+'.'+ext;await writeFile(dir+'/'+file,bytes);info[key]=file}catch(err){console.warn(base,key,String(err))}}
 if(!info.diff)throw Error('Diffuse unavailable '+base);await writeFile(dir+'/'+base+'.json',JSON.stringify(info));return {...e,...info}
}
const unique=[...new Map(entries.map(e=>[e.asset,e])).values()];const result=await Promise.allSettled(unique.map(asset)),by=new Map();for(let i=0;i<result.length;i++){let r=result[i];if(r.status==='fulfilled')by.set(unique[i].asset,r.value);else console.warn('Texture fallback:',unique[i].asset,String(r.reason))}
const available=entries.filter(e=>by.has(e.asset)).map(e=>({...by.get(e.asset),...e}));
await writeFile(dir+'/manifest.json',JSON.stringify({source:'Poly Haven',license:'CC0',textures:available},null,2));console.log('Architecture asset tiles:',available.length,'/',entries.length);
