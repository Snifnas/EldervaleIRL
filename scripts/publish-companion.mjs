// Production is companion-only. The legacy source remains available to Godot's
// exporter and archived local build-world pipeline, never in the web output.
import {readFile,writeFile,rm,mkdir,cp,readdir,stat} from 'node:fs/promises';
import {dirname} from 'node:path';
import assert from 'node:assert/strict';
import {patchQuestLifecycle} from './patch-quest-lifecycle-qf2.mjs';
import {patchQuestManagement} from './patch-quest-management-qf3.mjs';
import {patchQuestObjectives,patchReadingObjectives} from './patch-quest-objectives-qf4.mjs';
import {patchAdventureArchive} from './patch-adventure-archive-qf5.mjs';
import {patchSpecialistRoutes,patchGameRoutes,patchInvestigationPanel} from './patch-specialist-routes-qf6.mjs';
import {patchElectiveProgression} from './patch-elective-progression-qf7.mjs';
import {patchDecisionChronicle} from './patch-decision-chronicle-qf8.mjs';
import {patchQuestRecommendations} from './patch-quest-recommendations-qf9.mjs';
import {patchQuestVisibilityQO1,verifyQuestVisibilityQO1} from './patch-quest-visibility-qo1.mjs';
import {patchQuestPresentationQO2} from './patch-quest-presentation-qo2.mjs';
import {patchQuestNavigationQO3} from './patch-quest-navigation-qo3.mjs';
import {patchActiveJournalQO4} from './patch-active-journal-qo4.mjs';
import {patchAdventureDetailQO5} from './patch-adventure-detail-qo5.mjs';
import {patchFocusedExecutionQO6} from './patch-focused-execution-qo6.mjs';
import {patchUnifiedDiscoveryQO7} from './patch-unified-discovery-qo7.mjs';
import {patchContextManagementQO8} from './patch-context-management-qo8.mjs';
import {patchArchiveChronicleQO9} from './patch-archive-chronicle-qo9.mjs';
import {patchPortfolioQO10} from './patch-portfolio-qo10.mjs';
import {patchQuestPolishQO11} from './patch-polish-qo11.mjs';
import {patchOracleOP3} from './patch-oracle-op3.mjs';
import {patchOracleOP2} from './patch-oracle-op2.mjs';
import {patchFinalIntegrationQO12} from './patch-final-integration-qo12.mjs';
import {createHash} from 'node:crypto';
import {publishTripo} from './publish-tripo.mjs';
import {publishCharacter} from './export-character-ec7.mjs';
import {publishSkinPreviews} from './publish-skin-previews.mjs';
import {publishSkinThumbnails} from './publish-skin-thumbnails.mjs';
import {validateSkinRarities} from '../shared/skins/wardrobe.mjs';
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
// SS1: production-only secondary pages; existing reducers and RPCs are retained.
const ss1Source="\nconst ss1Routes={SkinShop:'#skin-shop',CombatArena:'#combat-arena'};\nfunction ss1FromHash(){return Object.keys(ss1Routes).find(k=>ss1Routes[k]===location.hash)||null}\nlet ss1Route=null,ss9Intent=null;\nfunction ss9Clean(target,data={}){const safe=x=>typeof x==='string'&&/^[a-z0-9][a-z0-9-]{0,80}$/.test(x)?x:null;return target==='SkinShop'?{skin:safe(data.skin),skill:SKILLS.some(s=>s[0]===data.skill)?data.skill:null}:target==='CombatArena'?{boss:safe(data.boss),skin:safe(data.skin),category:data.category==='records'?'records':null}:{}}\nfunction ss9Navigate(target,data={}){if(!mobileSkillsOnly)return;closeDialog();if(target==='Skills'){if(!SKILLS.some(s=>s[0]===data.skill))return;switchGameTab('Skills');mobileSelectSkill(data.skill);return}if(target==='Lore'){const gate=typeof data.gate==='string'&&REGION_DATA.some(r=>r.id===data.gate)?data.gate:'all';window.irlLoreUI?.open('campaign',gate);return}if(!Object.hasOwn(ss1Routes,target))return;ss9Intent=ss9Clean(target,data);if(tab===target){ss1Dispose();history.pushState({ss1Tab:target,ss9Intent},'',location.href);renderMobileViewMC7()}else switchGameTab(target)}\n\nfunction ss1Dispose(){if(!ss1Route)return;const previous=ss1Route;ss1Route=null;previous.controller.abort();previous.host.remove()}\nfunction ss1RouteError(route,message){if(ss1Route!==route||route.controller.signal.aborted)return;route.host.replaceChildren();const h=document.createElement('h2');h.textContent=route.tab==='SkinShop'?'Skin Shop':'Combat Arena';const p=document.createElement('p');p.textContent=message;const back=document.createElement('button');back.className='btn';back.textContent='Back to More';back.onclick=()=>switchGameTab('More');const retry=document.createElement('button');retry.className='btn';retry.textContent='Retry';retry.onclick=()=>{ss1Dispose();renderMobileViewMC7()};route.host.append(h,p,back,retry)}\nfunction ss1OpenWardrobe(initialFilter='owned',route=null){const account=window.irlAccountId?.()||null,ready=!!account&&(!window.irlProgressReady||window.irlProgressReady())&&(!window.irlHabitSyncMC3||window.irlHabitSyncMC3()==='ready'),live=()=> (window.irlAccountId?.()||null)===account&&(!route||ss1Route===route&&!route.controller.signal.aborted),read=()=>({coins:S.coins,skinsV1:S.skinsV1,companionSkinsV1:S.companionSkinsV1,bossVictories:S.bossVictories}),buy=ready&&window.irlCommitCompanionPurchase?async apply=>{if(!live()||!window.irlProgressReady?.()||window.irlHabitSyncMC3?.()!=='ready'||gearContext65().combat())return {status:'unavailable'};const status=await window.irlCommitCompanionPurchase(()=>{if(!live()||gearContext65().combat())return false;const next=apply(S);if(!next)return false;S.coins=next.coins;S.companionSkinsV1=next.companionSkinsV1;return true});if(status==='confirmed'&&live()){render();return {status,state:read()}}return {status}}:null;import('./mobile-wardrobe-sk4.mjs').then(m=>{if(live()){if(route)route.host.replaceChildren();return m.openWardrobe(ready?read():{},{owner:ready?account:null,live,buy,initialFilter,host:route?.host,onBack:()=>switchGameTab('More'),routeSignal:route?.controller.signal,intent:route?.intent,navigate:(target,data)=>{if(live())ss9Navigate(target,data)}}).then(refresh=>{if(route&&live()&&typeof refresh==='function')route.refresh=refresh})}}).catch(()=>{if(live()){if(route)ss1RouteError(route,'Skin Shop unavailable');else toast('Wardrobe unavailable')}})}\nfunction ss1RenderRoute(){const root=el('panel'),account=window.irlAccountId?.()||null,ready=!!account&&(!window.irlProgressReady||window.irlProgressReady())&&(!window.irlHabitSyncMC3||window.irlHabitSyncMC3()==='ready');\n if(ss1Route?.tab===tab&&ss1Route.host.isConnected&&ss1Route.account===account&&(ss1Route.ready||!ready)){if(ready)ss1Route.refresh?.({coins:S.coins,skinsV1:S.skinsV1,companionSkinsV1:S.companionSkinsV1,bossVictories:S.bossVictories});return}\n ss1Dispose();root.replaceChildren();const host=document.createElement('div');host.dataset.ss1Route=tab;host.setAttribute('role','region');host.setAttribute('aria-label',tab==='SkinShop'?'Skin Shop':'Combat Arena');root.append(host);\n const route={tab,host,account,ready,intent:ss9Clean(tab,ss9Intent??history.state?.ss9Intent??{}),controller:new AbortController()};ss9Intent=null;ss1Route=route;\n const live=()=>ss1Route===route&&!route.controller.signal.aborted&&(window.irlAccountId?.()||null)===account;\n const loading=document.createElement('p');loading.setAttribute('role','status');loading.textContent='Loading…';host.append(loading);\n const back=document.createElement('button');back.className='btn';back.textContent='Back to More';back.onclick=()=>switchGameTab('More');host.append(back);\n if(tab==='SkinShop'){host.replaceChildren();ss1OpenWardrobe('shop',route);if(!host.childNodes.length){host.append(loading,back)}}\n else import('./mobile-combat-fc2.mjs').then(m=>{if(live()){host.replaceChildren();m.openRegionalArena({live,host,onBack:()=>switchGameTab('More'),routeSignal:route.controller.signal,equipped:()=>S.companionSkinsV1?.active??null,intent:route.intent,navigate:(target,data)=>{if(live())ss9Navigate(target,data)}})}}).catch(()=>ss1RouteError(route,'Combat Arena unavailable'));\n}\nwindow.addEventListener('popstate',()=>{const dest=ss1FromHash();if(dest){ss9Intent=ss9Clean(dest,history.state?.ss9Intent??{});if(dest===tab){ss1Dispose();renderMobileViewMC7()}else switchGameTab(dest,false)}else if(Object.hasOwn(ss1Routes,tab))switchGameTab(history.state?.ss1Tab&&MOBILE_TABS.includes(history.state.ss1Tab)?history.state.ss1Tab:'More',false)});\nwindow.addEventListener('irl-profile-change',()=>{ss9Intent=null;if(Object.hasOwn(ss1Routes,tab)){history.replaceState({ss1Tab:tab},'',location.href);ss1Dispose();renderMobileViewMC7()}});\n";
function ss1Replace(from,to){assert(html.includes(from),'SS1 anchor missing: '+from.slice(0,100));html=html.replace(from,to)}
ss1Replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';window.irlCompanionSS1=true;");
ss1Replace(wardrobeAnchor,"root.querySelector('[data-ec7-open]')?.addEventListener('click',()=>ss1OpenWardrobe())");
ss1Replace("function renderMobileMoreMC4(){",ss1Source+"\nfunction renderMobileMoreMC4(){");
ss1Replace("renderPersonalHabits();window.irlLoreUI?.mountMobile()}","renderPersonalHabits();window.irlLoreUI?.mountMobile();const ss9Skill=document.createElement('button');ss9Skill.type='button';ss9Skill.className='btn';ss9Skill.dataset.ss9SkillShop=k;ss9Skill.textContent='Find skins boosting '+k;ss9Skill.onclick=()=>ss9Navigate('SkinShop',{skill:k});panel.querySelector('.detail')?.after(ss9Skill)}");
ss1Replace("Combat:mobileCombatRecordsMC4","Combat:()=>ss9Navigate('CombatArena',{category:'records'})");
ss1Replace("let tab='Skills',selected=", "let tab=({'#skin-shop':'SkinShop','#combat-arena':'CombatArena'}[location.hash]||'Skills'),selected=");
ss1Replace("const MOBILE_TABS=['Skills','Quests','Habits','Daily','Log','Bank','More']", "const MOBILE_TABS=['Skills','Quests','Habits','Daily','Log','Bank','More','SkinShop','CombatArena']");
ss1Replace("function switchGameTab(n){","function switchGameTab(n,recordHistory=true){");
ss1Replace("!(mobileSkillsOnly&&n==='More'))return;", "!(mobileSkillsOnly&&(n==='More'||Object.hasOwn(ss1Routes,n))))return;");
ss1Replace("if(p)panelScroll[tab]=p.scrollTop;tab=n;", "if(p)panelScroll[tab]=p.scrollTop;if(n!==tab&&mobileSkillsOnly){const wasRoute=Object.hasOwn(ss1Routes,tab),isRoute=Object.hasOwn(ss1Routes,n);if(recordHistory&&(wasRoute||isRoute)){const url=new URL(location.href);if(isRoute)url.hash=ss1Routes[n];else url.hash='';if(!wasRoute)history.replaceState({...history.state,ss1Tab:tab},'',location.href);history.pushState({ss1Tab:n,ss9Intent:isRoute?ss9Clean(n,ss9Intent??{}):null},'',url)}if(wasRoute)ss1Dispose()}tab=n;");
ss1Replace("const actions={Bank:()=>switchGameTab('Bank')","const actions={SkinShop:()=>switchGameTab('SkinShop'),CombatArena:()=>switchGameTab('CombatArena'),Bank:()=>switchGameTab('Bank')");
ss1Replace("function renderMobileViewMC7(prior){","function renderMobileViewMC7(prior){if(!Object.hasOwn(ss1Routes,tab))ss1Dispose();");
ss1Replace("({Skills:renderSkills,Quests:renderQuests,Habits:showRituals,More:renderMobileMoreMC4,Music:showMusic64,Bank:renderInventory,Gear:renderEquipment,Shop:renderShop,World:renderUnlocks,Diary:renderDiaries,Bestiary:()=>{if(window.irlBestiary)window.irlBestiary(el('panel'));else el('panel').innerHTML='<h2>Bestiary</h2><p>Enter the 3D world to access combat and the regional bestiary.</p>'}}[tab])?.();if(tab==='Daily')","({SkinShop:ss1RenderRoute,CombatArena:ss1RenderRoute,Skills:renderSkills,Quests:renderQuests,Habits:showRituals,More:renderMobileMoreMC4,Music:showMusic64,Bank:renderInventory,Gear:renderEquipment,Shop:renderShop,World:renderUnlocks,Diary:renderDiaries,Bestiary:()=>{if(window.irlBestiary)window.irlBestiary(el('panel'));else el('panel').innerHTML='<h2>Bestiary</h2><p>Enter the 3D world to access combat and the regional bestiary.</p>'}}[tab])?.();if(tab==='Daily')");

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

html=patchQuestLifecycle(html,await readFile('shared/quests/lifecycle.mjs','utf8'),await readFile('shared/quests/transactions.mjs','utf8'));
html=patchQuestManagement(html,await readFile('shared/quests/management.mjs','utf8'));
html=patchQuestObjectives(html,await readFile('shared/quests/objectives.mjs','utf8'));
html=patchAdventureArchive(html,await readFile('shared/quests/archive.mjs','utf8'));
html=patchSpecialistRoutes(html,await readFile('shared/quests/routes.mjs','utf8'));
html=patchElectiveProgression(html,await readFile('shared/quests/electives.mjs','utf8'));
html=patchDecisionChronicle(html,await readFile('shared/quests/chronicle.mjs','utf8'));
html=patchQuestRecommendations(html,await readFile('shared/quests/recommendations.mjs','utf8'));
html=patchQuestVisibilityQO1(html);
html=patchQuestPresentationQO2(html,await readFile('shared/quests/presentation.mjs','utf8'));
html=patchQuestNavigationQO3(html,await readFile('shared/quests/navigation.mjs','utf8'));
html=patchActiveJournalQO4(html,await readFile('shared/quests/active-journal.mjs','utf8'));
html=patchAdventureDetailQO5(html,await readFile('shared/quests/adventure-detail.mjs','utf8'));
html=patchFocusedExecutionQO6(html,await readFile('shared/quests/focused-execution.mjs','utf8'));
html=patchUnifiedDiscoveryQO7(html,await readFile('shared/quests/discovery.mjs','utf8'));
html=patchContextManagementQO8(html,await readFile('shared/quests/context-management.mjs','utf8'));
html=patchArchiveChronicleQO9(html,await readFile('shared/quests/archive-chronicle.mjs','utf8'));
html=patchPortfolioQO10(html,await readFile('shared/quests/portfolio.mjs','utf8'));
html=patchQuestPolishQO11(html);
html=patchFinalIntegrationQO12(html);
html=patchOracleOP2(html,await readFile('shared/reading/oracle-progress.mjs','utf8'));
html=patchOracleOP3(html,await readFile('shared/reading/oracle-reader.css','utf8'));
precache.push('./shared/reading/oracle-experience.mjs','./shared/reading/oracle-codex.mjs','./shared/reading/oracle-codex-ui.mjs','./shared/reading/oracle-progress.mjs','./shared/reading/oracle.mjs','./shared/reading/oracle-reader.mjs','./shared/reading/oracle-analyses.mjs','./shared/reading/analyses/oracle-001-025.mjs','./shared/reading/analyses/oracle-026-050.mjs','./shared/reading/analyses/oracle-051-075.mjs','./shared/reading/analyses/oracle-076-100.mjs','./shared/reading/analyses/oracle-examples-001-100.mjs','./shared/reading/analyses/oracle-101-125.mjs','./shared/reading/analyses/oracle-126-150.mjs','./shared/reading/analyses/oracle-151-175.mjs','./shared/reading/analyses/oracle-176-200.mjs','./shared/reading/analyses/oracle-201-225.mjs','./shared/reading/analyses/oracle-226-250.mjs','./shared/reading/analyses/oracle-251-275.mjs','./shared/reading/analyses/oracle-276-300.mjs','./shared/reading/oracle-syntheses.mjs','./shared/reading/syntheses/oracle-chapters.mjs','./shared/reading/syntheses/oracle-acts.mjs');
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
await writeFile(output+'/mobile-games-vg9.js',patchGameRoutes(await readFile('mobile-games-vg9.js','utf8')));
const investigationQO1=patchInvestigationPanel(patchReadingObjectives(await readFile('mobile-quest-sync-mc9.js','utf8')));
verifyQuestVisibilityQO1(html,investigationQO1);
await writeFile(output+'/mobile-quest-sync-mc9.js',investigationQO1);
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
validateSkinRarities(skinCatalogue);
for(const r of Object.values(skinCatalogue.skins)){if(!(r.status==='approved'||r.status==='candidate'&&r.previewListed===true)||r.companionModel==null)continue;assert(/^assets\/skins\/[a-z0-9-]+\.webp$/.test(r.companionModel),'SK4 invalid preview path');const rel='./'+r.companionModel;await mkdir(dirname(output+'/'+r.companionModel),{recursive:true});await cp(r.companionModel,output+'/'+r.companionModel);skinAssets.push(rel)}
characterAssets.push(...skinAssets,...await publishSkinPreviews(output,skinCatalogue));
characterAssets.push(...await publishSkinThumbnails(output,skinCatalogue));
const manifest=JSON.parse(await readFile('manifest.webmanifest','utf8'));
manifest.name='Eldervale IRL Companion';manifest.description='Your Eldervale skills, quests, habits and daily progress. Play the 3D world in the native client.';
await writeFile(output+'/manifest.webmanifest',JSON.stringify(manifest,null,2));
const skinRevision=createHash('sha256').update(await readFile('shared/skins/catalog-v1.json')).update(await readFile(output+'/ma/skin-previews.json')).update(await readFile(output+'/ma/skin-thumbnails.json')).digest('hex').slice(0,20);
const oracleHash=createHash('sha256');for(const rel of precache.filter(x=>x.startsWith('./shared/reading/')))oracleHash.update(await readFile(output+'/'+rel.slice(2)));oracleHash.update(await readFile(output+'/cloud-v15.js')).update(html);const oracleRevision=oracleHash.digest('hex').slice(0,16);
const cacheName=marker+'-companion-only-mc10-tripo3-iron-helm-sk4i-cc1-fc1-fc2-fc3-fc5-fc6-sk4j-sk7-ai7-ss1-ss2-ss3-ss4-ss5a-ss6-ss7-ss8-ss9-ss10-qf2-qf3-qf4-qf5-qf6-qf7-qf8-qf9-qo1-qo2-qo3-qo4-qo5-qo6-qo7-qo8-qo9-recaps1-qo10-qo11-qo12-op3-op4-op5-op6-op7-op8-op9-op10-op11-'+skinRevision+'-'+oracleRevision;
// Preserve existing app identity, account storage and offline shell. Only
// companion-owned same-origin files may enter the new cache; no Three.js CDN.
const worker="const C="+JSON.stringify(cacheName)+";const A="+JSON.stringify(precache)+";\n"+
"const allowed=new Set(A.concat("+JSON.stringify([...extras,...characterAssets])+").map(p=>new URL(p,self.registration.scope).pathname));\n"+
"self.addEventListener('install',e=>e.waitUntil(caches.open(C).then(c=>c.addAll(A)).then(()=>self.skipWaiting())));\n"+
"self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('eldervale-irl-')&&k!==C).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));\n"+
"self.addEventListener('fetch',e=>{if(e.request.method!=='GET')return;const u=new URL(e.request.url);if(u.origin!==location.origin)return;const nav=e.request.mode==='navigate';if(!allowed.has(u.pathname))return;if(u.pathname.startsWith(new URL('./shared/reading/',self.registration.scope).pathname)&&!u.search){e.respondWith(caches.open(C).then(async c=>(await c.match(e.request))||fetch(e.request).then(async r=>{if(r.ok)await c.put(e.request,r.clone());return r})));return}e.respondWith(fetch(e.request).then(async r=>{if(r.ok){const c=await caches.open(C);await c.put(e.request,r.clone())}return r}).catch(async()=>{const c=await caches.open(C);return (await c.match(e.request))||(nav?await c.match('./index.html'):null)||Response.error()}))});\n";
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
