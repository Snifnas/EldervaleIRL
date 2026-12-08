// Production is companion-only. The legacy source remains available to Godot's
// exporter and archived local build-world pipeline, never in the web output.
import {readFile,writeFile,rm,mkdir,cp,readdir,stat} from 'node:fs/promises';
import {dirname} from 'node:path';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {publishTripo} from './publish-tripo.mjs';
import {publishCharacter} from './export-character-ec7.mjs';
import {publishSkinPreviews} from './publish-skin-previews.mjs';
import {equippedXpReward} from '../shared/skins/xp.mjs';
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
html=html.replace(wardrobeAnchor,"{const openSkinWardrobe=(initialFilter='owned')=>{const account=window.irlAccountId?.()||null,ready=!!account&&(!window.irlProgressReady||window.irlProgressReady())&&(!window.irlHabitSyncMC3||window.irlHabitSyncMC3()==='ready'),live=()=> (window.irlAccountId?.()||null)===account,read=()=>({coins:S.coins,skinsV1:S.skinsV1,companionSkinsV1:S.companionSkinsV1,bossVictories:S.bossVictories}),buy=ready&&window.irlCommitCompanionPurchase?async apply=>{if(!live()||!window.irlProgressReady?.()||window.irlHabitSyncMC3?.()!=='ready'||gearContext65().combat())return {status:'unavailable'};const status=await window.irlCommitCompanionPurchase(()=>{if(!live()||gearContext65().combat())return false;const next=apply(S);if(!next)return false;S.coins=next.coins;S.companionSkinsV1=next.companionSkinsV1;return true});if(status==='confirmed'&&live()){render();return {status,state:read()}}return {status}}:null;import('./mobile-wardrobe-sk4.mjs').then(m=>{if(live())return m.openWardrobe(ready?read():{},{owner:ready?account:null,live,buy,initialFilter})}).catch(()=>toast('Wardrobe unavailable'))};root.querySelector('[data-ec7-open]')?.addEventListener('click',()=>openSkinWardrobe());const shop=document.createElement('button');shop.type='button';shop.className='btn';shop.dataset.skinShopOpen='1';shop.textContent='Skin Shop';shop.onclick=()=>openSkinWardrobe('shop');root.append(shop);const arena=document.createElement('button');arena.type='button';arena.className='btn';arena.dataset.combatArenaOpen='1';arena.textContent='Combat Arena';arena.onclick=()=>{const owner=window.irlAccountId?.()||null,live=()=> (window.irlAccountId?.()||null)===owner;import('./mobile-combat-fc2.mjs').then(m=>{if(live())m.openRegionalArena({live})}).catch(()=>toast('Combat arena unavailable'))};root.append(arena)}");
// SK7: ship the exact pure reward calculation in the companion bootstrap.
const xpCatalogue=JSON.parse(await readFile('shared/skins/catalog-v1.json','utf8'));
const xpBoot="window.irlSkinXp=(state,skill,amount)=>("+equippedXpReward.toString()+")("+JSON.stringify(xpCatalogue)+",state,skill,amount);";
html=html.replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+xpBoot);
const gainAnchor="function gain(k,n){let old=level(k);S.xp[k]=Math.min(200000000,S.xp[k]+Math.round(n));";
assert(html.includes(gainAnchor),"SK7 gain anchor missing");
html=html.replace(gainAnchor,"function gain(k,n,eligible=false){let old=level(k),prior=S.xp[k];const base=Math.round(n),award=eligible?window.irlSkinXp(S,k,base):{total:base,bonus:0};S.xp[k]=Math.min(200000000,prior+award.total);const bonus=Math.max(0,S.xp[k]-prior-base);if(bonus>0)msg('Equipped skin: +'+bonus+' '+k+' XP.','system');");
const gainReturn="msg('You have earned a Cape of Accomplishment!','rare')}}}";
assert(html.includes(gainReturn),"SK7 gain return anchor missing");
html=html.replace(gainReturn,"msg('You have earned a Cape of Accomplishment!','rare')}}return S.xp[k]-prior}");
const xpReward="gain(k,xp);S.coins+=gp;";
assert(html.includes(xpReward),"SK7 reward anchor missing");
html=html.replace(xpReward,"const requestedBaseXp=xp,priorXp=S.xp[k];xp=gain(k,xp,!!(meta.quest||meta.daily));const baseXp=Math.min(requestedBaseXp,Math.max(0,200000000-priorXp)),skinBonusXp=Math.max(0,xp-baseXp);S.coins+=gp;");
const xpLog="credited,xp,gp,drop,supply,t:new Date().toISOString(),rewardEpoch:18,effort:d,...meta";
assert(html.includes(xpLog),"SK7 log anchor missing");
html=html.replace(xpLog,"credited,xp,gp,drop,supply,t:new Date().toISOString(),rewardEpoch:18,effort:d,...meta,...(skinBonusXp>0?{baseXp,skinBonusXp}:{})");
const excluded="gain('Thieving',32);";
assert(html.includes(excluded),"SK7 media quest anchor missing");
html=html.replace(excluded,"gain('Thieving',32,true);");
const habitScope="let before,earned=[];\nlet result=await window.irlClaimHabitMC1";
assert(html.includes(habitScope),"AI8 habit reward scope anchor missing");
html=html.replace(habitScope,"let before,earned=[],creditedXp=0,baseXp=0,skinBonusXp=0;\nlet result=await window.irlClaimHabitMC1");
const habit="gain(h.skill,h.xp);S.coins+=h.gp;";
assert(html.includes(habit),"SK7 habit anchor missing");
html=html.replace(habit,"const priorXp=S.xp[h.skill];creditedXp=gain(h.skill,h.xp,true);baseXp=Math.min(h.xp,Math.max(0,200000000-priorXp));skinBonusXp=Math.max(0,creditedXp-baseXp);S.coins+=h.gp;");
const habitLog="xp:h.xp,gp:h.gp,t:receipt.t,rewardEpoch:18,habit:id";
assert(html.includes(habitLog),"SK7 habit log anchor missing");
html=html.replace(habitLog,"xp:creditedXp,gp:h.gp,t:receipt.t,rewardEpoch:18,...(skinBonusXp>0?{baseXp,skinBonusXp}:{}),habit:id");
const questGain="for(let k of Object.keys(rewards))gain(k,rewards[k]);";
assert(html.includes(questGain),"SK7 quest completion XP anchor missing");
html=html.replace(questGain,"const actualRewards={},skinBonuses={};for(let k of Object.keys(rewards)){const priorXp=S.xp[k],credited=gain(k,rewards[k],true),base=Math.min(rewards[k],Math.max(0,200000000-priorXp));actualRewards[k]=credited;if(credited>base)skinBonuses[k]=credited-base}");
const questRecord="S.questCompletions[q[0]]={t:new Date().toISOString(),qp:q[5],gp:q[6],xp:rewards,item:q[7]};";
assert(html.includes(questRecord),"SK7 quest receipt anchor missing");
html=html.replace(questRecord,"S.questCompletions[q[0]]={t:new Date().toISOString(),qp:q[5],gp:q[6],xp:rewards,creditedXp:actualRewards,skinBonusXp:skinBonuses,item:q[7]};");
const questMessage="fmt(Object.values(rewards).reduce((a,b)=>a+b,0))+' bonus XP and '";
assert(html.includes(questMessage),"SK7 quest message anchor missing");
html=html.replace(questMessage,"fmt(Object.values(actualRewards).reduce((a,b)=>a+b,0))+' bonus XP and '");

const mediaGain="const old=S.xp.Thieving;gain('Thieving',32,true);const xp=S.xp.Thieving-old;S.coins+=10;";
assert(html.includes(mediaGain),"SK7 media XP calculation anchor missing");
html=html.replace(mediaGain,"const old=S.xp.Thieving;const xp=gain('Thieving',32,true),baseXp=Math.min(32,Math.max(0,200000000-old)),skinBonusXp=Math.max(0,xp-baseXp);S.coins+=10;");
const mediaLog="xp,gp:10,t:stamp,rewardEpoch:18,effort:1,media:mobileMediaID,episode:id";
assert(html.includes(mediaLog),"SK7 media XP receipt anchor missing");
html=html.replace(mediaLog,"xp,gp:10,t:stamp,rewardEpoch:18,effort:1,...(skinBonusXp>0?{baseXp,skinBonusXp}:{}),media:mobileMediaID,episode:id");
const habitMessage="msg(h.clinical?'Diagnostic ritual complete. +30 Magic XP.':h.untimed?'A moment of wonder recorded. +5 Prayer XP.':'Habit complete: '+h.name+'. +'+h.xp+' '+h.skill+' XP, +'+h.gp+' coins.','level');";
assert(html.includes(habitMessage),"SK7 habit message anchor missing");
html=html.replace(habitMessage,"msg(h.clinical?'Diagnostic ritual complete. +'+creditedXp+' Magic XP.':h.untimed?'A moment of wonder recorded. +'+creditedXp+' Prayer XP.':'Habit complete: '+h.name+'. +'+creditedXp+' '+h.skill+' XP, +'+h.gp+' coins.','level');");
const habitSummary="progressSummary(before,{xp:h.xp,gp:h.gp,drop:null,credited:m},h.skill,{habit:true,habitId:h.id,habitName:h.name,habitMilestone:earned});";
assert(html.includes(habitSummary),"SK7 habit summary anchor missing");
html=html.replace(habitSummary,"progressSummary(before,{xp:creditedXp,baseXp,skinBonusXp,gp:h.gp,drop:null,credited:m},h.skill,{habit:true,habitId:h.id,habitName:h.name,habitMilestone:earned});");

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
await cp('mobile-cottage-cc1.mjs',output+'/mobile-cottage-cc1.mjs');
characterAssets.push('./mobile-cottage-cc1.mjs');
await cp('mobile-combat-fc1.mjs',output+'/mobile-combat-fc1.mjs');
characterAssets.push('./mobile-combat-fc1.mjs');
await cp('mobile-combat-fc2.mjs',output+'/mobile-combat-fc2.mjs');
characterAssets.push('./mobile-combat-fc2.mjs');
const skinAssets=['./mobile-wardrobe-sk4.mjs','./shared/skins/catalog-v1.json','./shared/skins/rules.mjs','./shared/skins/wardrobe.mjs'];
for(const rel of skinAssets){await mkdir(dirname(output+'/'+rel.slice(2)),{recursive:true});await cp(rel.slice(2),output+'/'+rel.slice(2))}
const skinCatalogue=JSON.parse(await readFile('shared/skins/catalog-v1.json','utf8'));
for(const r of Object.values(skinCatalogue.skins)){if(!(r.status==='approved'||r.status==='candidate'&&r.previewListed===true)||r.companionModel==null)continue;assert(/^assets\/skins\/[a-z0-9-]+\.webp$/.test(r.companionModel),'SK4 invalid preview path');const rel='./'+r.companionModel;await mkdir(dirname(output+'/'+r.companionModel),{recursive:true});await cp(r.companionModel,output+'/'+r.companionModel);skinAssets.push(rel)}
characterAssets.push(...skinAssets,...await publishSkinPreviews(output,skinCatalogue));
const manifest=JSON.parse(await readFile('manifest.webmanifest','utf8'));
manifest.name='Eldervale IRL Companion';manifest.description='Your Eldervale skills, quests, habits and daily progress. Play the 3D world in the native client.';
await writeFile(output+'/manifest.webmanifest',JSON.stringify(manifest,null,2));
const skinRevision=createHash('sha256').update(await readFile('shared/skins/catalog-v1.json')).update(await readFile(output+'/ma/skin-previews.json')).digest('hex').slice(0,20);
const cacheName=marker+'-companion-only-mc10-tripo3-iron-helm-sk4i-cc1-fc1-fc2-fc3-fc5-fc6-sk4j-sk7-ai7-'+skinRevision;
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
