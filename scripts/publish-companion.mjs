// Production is companion-only. The legacy source remains available to Godot's
// exporter and archived local build-world pipeline, never in the web output.
import {readFile,writeFile,rm,mkdir,cp,readdir,stat} from 'node:fs/promises';
import {dirname} from 'node:path';
import assert from 'node:assert/strict';
import {publishTripo} from './publish-tripo.mjs';
import {publishCharacter} from './export-character-ec7.mjs';
import {publishSkinPreviews} from './publish-skin-previews.mjs';
const source=await readFile('index.html','utf8'),sw=await readFile('sw.js','utf8');
const precache=JSON.parse(sw.match(/const A=(\[[^;]+\]);/)[1]);
const marker=sw.match(/const C='([^']+)';/)[1];
const mode=source.match(/<script>window\.irlMobileSkills=[\s\S]*?<\/script>/);
assert(mode,'Missing archived mode selector');
let html=source.replace(mode[0],"<script>Object.defineProperty(window,'irlMobileSkills',{value:true,writable:false,configurable:false});window.irlCompanionRelease='MC10';</script>");
const legacy=['adventurer','creature-library-v61','combat-effects-v61','cloth-v66','music-catalog-v64','music-engine-v64','guardian-v17'];
for(const name of legacy){
 const script="<script>if(!window.irlMobileSkills)document.write('<script src=\"./"+name+".js\"><\\/script>')</script>";
 assert(html.includes(script),'Unexpected legacy loader: '+name);
 html=html.replace(script,'');
}
const world='<script>if(!window.irlMobileSkills){let ws=document.createElement("script");ws.src="./world-start.js";document.body.append(ws)}</script>';
assert(html.includes(world),'Missing legacy world boot');
html=html.replace(world,'');
html=html.replace('<title>Eldervale IRL</title>','<title>Eldervale IRL Companion</title>');
// Companion-only Character skin wardrobe; archived and bank item inspection stay unchanged.
const wardrobeAnchor="root.querySelector('[data-ec7-open]')?.addEventListener('click',openMobileCharacterEC7)";
assert(html.includes(wardrobeAnchor),"Missing companion character menu anchor");
html=html.replace(wardrobeAnchor,"root.querySelector('[data-ec7-open]')?.addEventListener('click',()=>{const snapshot=S,account=window.irlAccountId?.()||null,ready=!window.irlProgressReady||window.irlProgressReady(),live=()=>S===snapshot&&(window.irlAccountId?.()||null)===account;import('./mobile-wardrobe-sk4.mjs').then(m=>{if(live())return m.openWardrobe(ready?{skinsV1:S.skinsV1}:{},{owner:ready?account:null,live})}).catch(()=>toast('Wardrobe unavailable'))})");
const output='dist';
await rm(output,{recursive:true,force:true});
await mkdir(output,{recursive:true});
const extras=['./assets/mobile-avatar/tripo/iron-full-helm-icon.png','./eldervale-logo.jpg','./docs/sims-curriculum.json','./assets/combat/credits.html',...Array.from({length:5},(_,i)=>'./assets/portraits/keepers-'+i+'.webp')];
const files=[...new Set([...precache,...extras])].filter(p=>p!=='./'&&p!=='./index.html');
for(const rel of files){
 assert(/^\.\//.test(rel)&&!rel.includes('..')&&!/\.glb$|^\.\/(?:models|vendor|native)\//.test(rel));
 const path=rel.slice(2);
 await mkdir(dirname(output+'/'+path),{recursive:true});
 await cp(path,output+'/'+path);
}
await writeFile(output+'/index.html',html);
// Viewer code and meshes are optional same-origin assets, never shell precache.
const characterAssets=['./mobile-character-ec7.js',...await publishCharacter(output),...await publishTripo(output)];
await cp('mobile-character-ec7.js',output+'/mobile-character-ec7.js');
const skinAssets=['./mobile-wardrobe-sk4.mjs','./shared/skins/catalog-v1.json','./shared/skins/rules.mjs','./shared/skins/wardrobe.mjs'];
for(const rel of skinAssets){await mkdir(dirname(output+'/'+rel.slice(2)),{recursive:true});await cp(rel.slice(2),output+'/'+rel.slice(2))}
const skinCatalogue=JSON.parse(await readFile('shared/skins/catalog-v1.json','utf8'));
for(const r of Object.values(skinCatalogue.skins)){if(!(r.status==='approved'||r.status==='candidate'&&r.previewListed===true)||r.companionModel==null)continue;assert(/^assets\/skins\/[a-z0-9-]+\.webp$/.test(r.companionModel),'SK4 invalid preview path');const rel='./'+r.companionModel;await mkdir(dirname(output+'/'+r.companionModel),{recursive:true});await cp(r.companionModel,output+'/'+r.companionModel);skinAssets.push(rel)}
characterAssets.push(...skinAssets,...await publishSkinPreviews(output,skinCatalogue));
const manifest=JSON.parse(await readFile('manifest.webmanifest','utf8'));
manifest.name='Eldervale IRL Companion';manifest.description='Your Eldervale skills, quests, habits and daily progress. Play the 3D world in the native client.';
await writeFile(output+'/manifest.webmanifest',JSON.stringify(manifest,null,2));
const cacheName=marker+'-companion-only-mc10-tripo3-iron-helm-sk4e';
// Preserve existing app identity, account storage and offline shell. Only
// companion-owned same-origin files may enter the new cache; no Three.js CDN.
const worker="const C="+JSON.stringify(cacheName)+";const A="+JSON.stringify(precache)+";\n"+
"const allowed=new Set(A.concat("+JSON.stringify([...extras,...characterAssets])+").map(p=>new URL(p,self.registration.scope).pathname));\n"+
"self.addEventListener('install',e=>e.waitUntil(caches.open(C).then(c=>c.addAll(A)).then(()=>self.skipWaiting())));\n"+
"self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('eldervale-irl-')&&k!==C).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));\n"+
"self.addEventListener('fetch',e=>{if(e.request.method!=='GET')return;const u=new URL(e.request.url);if(u.origin!==location.origin)return;const nav=e.request.mode==='navigate';if(!allowed.has(u.pathname))return;e.respondWith(fetch(e.request).then(async r=>{if(r.ok){const c=await caches.open(C);await c.put(e.request,r.clone())}return r}).catch(async()=>{const c=await caches.open(C);return (await c.match(e.request))||(nav?await c.match('./index.html'):null)||Response.error()}))});\n";
const writingPush="self.addEventListener('push',e=>{e.waitUntil(self.registration.showNotification('Eldervale IRL',{body:'A sealed letter is ready to open.',icon:'./icon-192.png',tag:'eldervale-letter-ready',data:{kind:'writing-letter-ready'}}))});\nself.addEventListener('notificationclick',e=>{e.notification.close();e.waitUntil((async()=>{const target=new URL('./?writing=letter',self.registration.scope);const windows=await self.clients.matchAll({type:'window',includeUncontrolled:true});for(const c of windows){if(new URL(c.url).origin!==target.origin)continue;await c.focus();c.postMessage({kind:'writing-letter-ready'});return}await self.clients.openWindow(target.href)})())});\n";
await writeFile(output+'/sw.js',worker+writingPush);
const publishedMode=html.match(/<script>([\s\S]*?)<\/script>/)[1];
for(const search of ['','?companion=0','?mode=3d','?companion=1']){
 const window={};new Function('window','location',publishedMode)(window,{search});
 assert.equal(window.irlMobileSkills,true);
 assert.equal(window.irlCompanionRelease,'MC10');
 assert.equal(Object.getOwnPropertyDescriptor(window,'irlMobileSkills').writable,false);
}
for(const m of html.matchAll(/<script src="\.\/([^"]+)"><\/script>/g))await stat(output+'/'+m[1]);
for(const m of html.matchAll(/<link[^>]+href="\.\/([^"]+)"/g))await stat(output+'/'+m[1]);
for(const name of [...legacy,'world-start','world-v8'])assert(!await stat(output+'/'+name+'.js').then(()=>true,()=>false),'Legacy script published: '+name);
assert(!await stat(output+'/models').then(()=>true,()=>false));
assert(!await stat(output+'/vendor').then(()=>true,()=>false));
new Function(worker+writingPush);
console.log('MC10 companion-only production: desktop and mobile forced to companion; legacy loaders/models excluded; offline cache rotated.');
