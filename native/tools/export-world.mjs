// Reuse the production browser's own deterministic world builder, with no live account.
// Capture final geometry after all town placements, curiosities and roads are resolved.
import fs from 'node:fs/promises';
import path from 'node:path';
import http from 'node:http';
import {gzipSync} from 'node:zlib';
import {execFileSync} from 'node:child_process';
import {chromium} from 'playwright';
import {clearGeneratedWorld,pruneOrphanImports} from './world-export-cleanup.mjs';
const source=path.resolve(process.argv[2]||'.');
const catalogOnly=process.argv.includes('--catalog-only');
const output=path.resolve('native/assets/world');
await fs.mkdir(output,{recursive:true});
if(!catalogOnly)await clearGeneratedWorld(output);
const exportVersion=7;
const revision=execFileSync('git',['-C',source,'rev-parse','HEAD'],{encoding:'utf8'}).trim();
const original=await fs.readFile(path.join(source,'world-v8.js'),'utf8');
// Native-only exact prop instrumentation; never edit browser files.
function hf4Source(js){
 const patch=(a,b)=>{if(js.split(a).length!==2)throw Error('HF4 ownership source anchor '+a);js=js.replace(a,b)};
 patch('// Render continuous paths and riverbanks across tile boundaries in both graphics modes.',"const nativePropRanges=[];let nativePropDepth=0;\nfunction nativeProp(kind,fn,describe,leaf=false){return function(...args){\n if(dest!==verts||(nativePropDepth&&!leaf))return fn.apply(this,args);\n const start=verts.length;nativePropDepth++;\n try{const value=fn.apply(this,args);if(verts.length>start){const info=describe?describe(args):{};nativePropRanges.push({kind,leaf,...info,start,end:verts.length})}return value}\n finally{nativePropDepth--}\n}}\nbench=nativeProp('bench',bench,a=>({angle:Number(a[2]||0),subtype:Math.abs(Math.round(a[0]*13+a[1]*19))%3===0?'backless':'backed'}),true);\nbarrel=nativeProp('barrel',barrel,undefined,true);\nfence=nativeProp('fence',fence,a=>({angle:a[3]?Math.PI/2:0,segments:a[2]}),true);\nstall=nativeProp('stall',stall);\nwell=nativeProp('well',well);\nlantern=nativeProp('lantern',lantern);\nmerchantBuilding=nativeProp('merchant',merchantBuilding,a=>({site:String(a[0].id||'')}));\nartisanStall=nativeProp('stall',artisanStall,a=>({site:String(a[7]||'')}));\nartisanCrate=nativeProp('crate',artisanCrate,a=>({angle:Number(a[0].rot||0),subtype:Number(a[2])<.4?'floor':'filled'}),true);\nartisanBasket=nativeProp('basket',artisanBasket,a=>({angle:Number(a[0].rot||0),subtype:Number(a[2])<.4?'floor':'filled'}),true);\nartisanFood=nativeProp('food',artisanFood,a=>({angle:Number(a[0].rot||0),site:String(a[1]||'')}),true);\nplaceTownDiscovery=nativeProp('curiosity',placeTownDiscovery,a=>({site:String(a[0].id),subtype:String(a[0].kind)}));\nbasin=nativeProp('fountain_shell',basin,a=>({site:String(fountainSites.length-1),radius:a[3],base:a[1]}),true);\nartisanStallGeometry=nativeProp('stall_shell',artisanStallGeometry,a=>({site:String(a[6]),counter:a[3]>1.4?.83:.70,base:a[1],width:a[3],depth:a[4],variant:a[7]||0}),true);\nartisanCuriosity=nativeProp('curiosity_model',artisanCuriosity,a=>({site:String(a[0].id),subtype:String(a[0].kind),base:a[2]}),true);\nfunction nativeRail(side,fn,...args){return nativeProp('bridge_rail',fn,()=>({site:String(side)}),true)(...args)}\n\n"+'\n// Render continuous paths and riverbanks across tile boundaries in both graphics modes.');
 patch('return {P,B,E,L,Q,T,ring,vessel,s}', 'return {P,B,E,L,Q,T,ring,vessel,s,rot}');
 patch("B(0,roof-.31,D+.035,w*.44,.21,.045,wood);B(0,roof-.285,D+.063,w*.39,.15,.009,'#c3a779',ARCH.inlay);artisanLettering(k,artisanTradeSigns[kind]||'GOODS',0,roof-.265,D+.075,w*.34,.10,'#4e493a');","{const nativeSignStart=verts.length;B(0,roof-.31,D+.035,w*.44,.21,.045,wood);B(0,roof-.285,D+.063,w*.39,.15,.009,'#c3a779',ARCH.inlay);artisanLettering(k,artisanTradeSigns[kind]||'GOODS',0,roof-.265,D+.075,w*.34,.10,'#4e493a');nativePropRanges.push({kind:'stall_sign',leaf:true,start:nativeSignStart,end:verts.length})}");
 patch("for(let i=0;i<5;i++)B((i-2)*.116,.13,0,.108,1.61,.14,i%2?'#907154':'#745940');for(let h of [.30,1.43])B(0,h,.084,.59,.049,.028,iron,ARCH.iron);","{const nativeDoorStart=verts.length;for(let i=0;i<5;i++)B((i-2)*.116,.13,0,.108,1.61,.14,i%2?'#907154':'#745940');for(let h of [.30,1.43])B(0,h,.084,.59,.049,.028,iron,ARCH.iron);nativePropRanges.push({kind:'curiosity_door_leaf',site:String(a.id),leaf:true,start:nativeDoorStart,end:verts.length})}");

 patch('function artisanDiscard(start){verts.length=start;', 'function artisanDiscard(start){for(let i=nativePropRanges.length-1;i>=0;i--)if(nativePropRanges[i].end>start)nativePropRanges.splice(i,1);verts.length=start;');
 patch('let bx=riverCenter(bridgeZ);for(let i=0;i<16;i++)','const nativeBridgeStart=verts.length;const nativeBridgeDeck=nativeProp(\'bridge_deck\',cub,undefined,true);let bx=riverCenter(bridgeZ);for(let i=0;i<16;i++)');
 patch("cub(x,.19,bridgeZ,.49,.15,2.6,i%2?'#96774c':'#a08253')","nativeBridgeDeck(x,.19,bridgeZ,.49,.15,2.6,i%2?'#96774c':'#a08253')");
 patch("cub(x,.34,bridgeZ+s*1.25,.13,.86,.13,'#735536')","nativeRail(s,cub,x,.34,bridgeZ+s*1.25,.13,.86,.13,'#735536')");
 patch("beam([x,.92,bridgeZ+s*1.25],[x+.50,.92,bridgeZ+s*1.25],.09,.1,'#917246')","nativeRail(s,beam,[x,.92,bridgeZ+s*1.25],[x+.50,.92,bridgeZ+s*1.25],.09,.1,'#917246')");
 patch("archCub(ARCH.iron,x,.99,bridgeZ+side*1.25,.16,.045,.16,'#7f8175')","nativeRail(side,archCub,ARCH.iron,x,.99,bridgeZ+side*1.25,.16,.045,.16,'#7f8175')");
 patch("archBeam(ARCH.timber,[x,.42,bridgeZ+side*1.25],[x+.33,.85,bridgeZ+side*1.25],.047,.055,'#97764f')","nativeRail(side,archBeam,ARCH.timber,[x,.42,bridgeZ+side*1.25],[x+.33,.85,bridgeZ+side*1.25],.047,.055,'#97764f')");
 patch('// Forest and scattered oaks, clear all roads and buildings.',"nativePropRanges.push({kind:'bridge',start:nativeBridgeStart,end:verts.length});\n// Forest and scattered oaks, clear all roads and buildings.");
 return js;
}
const anchor='\nconnectGroundLinks();';
if(original.split(anchor).length!==2)throw Error('World export anchor changed');
const regionalStart=original.indexOf('function regionalRestoration66(');
const regionalEnd=original.indexOf('function v59SecurityDecor()',regionalStart);
const markerStart=original.indexOf('cub(x,y,z,.48,.12,.48',original.indexOf('function loreWorldDecor()'));
const markerEnd=original.indexOf('regionalRestoration66(gate,x,y,z,col);',markerStart);
if([regionalStart,regionalEnd,markerStart,markerEnd].some(n=>n<0))throw Error('Restoration source anchors missing');
const restorationRegion=original.slice(regionalStart,regionalEnd).replace('function regionalRestoration66(','function nativeRegionalRestoration(').replace('sceneTick*.001','0').replace('audioPrefs().reduce?0:.025*Math.sin(time*2+i)','0');
const restorationMarker=original.slice(markerStart,markerEnd).replace('audioPrefs().reduce?0:.045*Math.sin(sceneTick*.002+x)','0');
const combatSource=await fs.readFile(path.join(source,'combat-world-v56.js'),'utf8');
const placeStart=combatSource.indexOf('function placeRegions(o)');
const placeEnd=combatSource.indexOf('function art(',placeStart);
if(placeStart<0||placeEnd<0)throw Error('Missing source encounter placement');
const combatPlacement=combatSource.slice(placeStart,placeEnd);
const legendStart=combatSource.indexOf('function legendPoint('),legendEnd=combatSource.indexOf('function legendSites(',legendStart);
if(legendStart<0||legendEnd<0)throw Error('Missing source legendary placements');
const legendPlacement=combatSource.slice(legendStart,legendEnd);
const fitStart=original.indexOf('function weaponFit('),fitEnd=original.indexOf('const TWO_HAND_CARRY=',fitStart);
if(fitStart<0||fitEnd<0)throw Error('Missing source weapon fit');
const fitSource=original.slice(fitStart,fitEnd);
// Reuse the two original seamless authored atlases, independent of the browser renderer.
const atlasA=original.indexOf('function materialAtlas()'),atlasB=original.indexOf('// Seamless architecture atlas:',atlasA);
const atlasC=original.indexOf('function architectureAtlas()',atlasB),atlasD=original.indexOf('// Real photo textures',atlasC);
if([atlasA,atlasB,atlasC,atlasD].some(x=>x<0))throw Error('Native material source anchors changed');
const atlasSource=original.slice(atlasA,atlasB)+original.slice(atlasC,atlasD);
const capture=String.raw`
(async()=>{
 try{

  // Authoritative gameplay contract, after the real browser bootstrap has registered all content.
  const normalizeQuest=q=>{const site=questSite(q)||{};const keeper=questKeeper(site);return {name:q[0],difficulty:q[1],description:q[2],steps:q[3],prerequisites:q[4],qp:q[5],gp:q[6],reward:q[7],bonus:questBonus(q),extra:questExtra(q)?.n||null,site:site.name||'',gate:site.gate||'alderwick',keeper:keeper[0],hub:site.hub||'',line:site.line||'',personal:!!site.personal,storyGate:site.storyGate||null,chain:!!site.chain,curriculum:SIMS_CURRICULUM[q[0]]||null,adventure:site.adventure||null}};
  balanceQuest(mapleBrickQuest);
  const quests=Object.fromEntries(QUESTS.map(q=>[q[0],normalizeQuest(q)]));
  const items={};for(const i of ITEMS){if(!Object.hasOwn(items,i.n))items[i.n]={...i,slot:i.s,skill:i.k||'',level:i.l||1,rarity:i.r||0,color:i.c,design:designOf(i),gate:itemGate(i)}}
  const E=window.irlLoreEngine,C=window.irlRelicCatalog65,H=window.irlChronicle66,D=window.irlDaily66,B=window.irlCombat59,M=window.irlMusicCatalog64;
  const dailyCatalogue=D.catalogue(SKILLS,DAILY_LIBRARY),lore=E.C;
  const catalogue={version:'browser-authoritative-v13',skills:SKILLS.map(k=>k[0]),skillRows:SKILLS,quests,items,rawItems:ITEMS,regions:REGION_DATA.map(r=>({...r,intro:E.byGate[r.id]?.intro||''})),npcs:themedHubs.map(s=>{const [name,role,intro,color,head,body]=questKeeper(s);return {name,role,intro,color,head,body,quest:s.q,x:s.x,z:s.z,gate:s.gate,personal:!!s.personal,hub:s.hub}}),questSites:QUEST_SITES,curiosities:ALDERWICK_DISCOVERIES,merchants:MERCHANTS,questVariants:{nuninhooo:{[mapleBrickQuest[0]]:normalizeQuest(mapleBrickQuest)}},personalQuestRequired:personalUser(),brickwrightQuest:personalQuest[0],dailyCatalogue,dailyLegacy:DAILY_LIBRARY,habits:PERSONAL_HABITS,home:{furniture:HOME_FURNITURE,mounts:HOME_MOUNTS},forge:FORGE_RECIPES,materials:MATERIAL_TRACKS,diaries:DIARIES.map(([id,name,description,_,target])=>({id,name,description,target})),thresholds:X,xpRate:XP_RATE,base:base(),evidence:E.quests.map(q=>({quest:q.name,region:E.byGate[q.g].n,title:q.artifact,record:q.record,speaker:q.speaker,testimony:q.testimony})),lore:{catalog:lore,quests:E.quests,clues:E.clues,chapters:H.chapters},relics:{items:C.items,sets:C.sets,recipes:C.recipes,runes:C.runes,bossMeta:C.bossMeta,profiles:C.profiles,slots:C.slots,materials:C.materials,labels:C.labels,quests:C.quests,dyes:C.dyes},combat:{catalog:window.irlEnemyCatalog,progression:B.D,legends:B.legends},music:M.tracks};
  if(Object.keys(quests).length!==QUESTS.length||QUEST_SITES.some(s=>!quests[s.q])||dailyCatalogue.length!==720||E.validate().length)throw Error('Authoritative catalogue coverage failed');
  const dailyFixtures=[];for(let i=0;i<366;i+=3){let date=new Date(Date.UTC(2026,0,i+1)).toISOString().slice(0,10);for(const prefs of [{},{indoor:true},{lowDemand:true},{indoor:true,lowDemand:true}]){let state={daily:{},log:[],daily66:{prefs,days:{}}};dailyFixtures.push({date,state,expected:D.select(state,date,SKILLS,DAILY_LIBRARY).map(q=>q.key)})}}
  const sampleDate='2026-11-30',earlier='2026-11-29',pinned=D.select({daily:{},log:[]},earlier,SKILLS,DAILY_LIBRARY);
  for(const state of [{daily:{[sampleDate+':1']:true},log:[]},{daily:{},log:[{dailyDay:sampleDate}]},{daily:{},log:[],daily66:{prefs:{indoor:true},days:{[earlier]:pinned}}},{daily:{},log:[],daily66:{prefs:{lowDemand:true},days:{[sampleDate]:D.select({daily:{},log:[]},sampleDate,SKILLS,DAILY_LIBRARY)}}}])dailyFixtures.push({date:sampleDate,state,expected:D.select(state,sampleDate,SKILLS,DAILY_LIBRARY).map(q=>q.key)});
  const timeFixtures=['2026-03-29T00:59:59Z','2026-03-29T01:00:00Z','2026-06-30T22:59:59Z','2026-06-30T23:00:00Z','2026-10-25T00:59:59Z','2026-10-25T01:00:00Z','2026-12-31T23:59:59Z','2027-01-01T00:00:00Z'].map(t=>({unix:Date.parse(t)/1000,day:new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Lisbon',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date(t))}));
  const gearFixtures=[],regionFixtures=[],rewardFixtures=[],questGateFixtures=[],discoveryFixtures=[],bonusFixtures=[],progressFixtures=[],economyFixtures=[],homeFixtures=[],loreFixtures=[],old=S;
  try{
   for(const name of ['Bronze sword','Iron sword','Knight\'s practice blade','Brickwright gloves','Chef\'s hat','Alderwick Longsword','Copper ore']){
    let i=item(name);if(!i)continue;
    for(const mode of ['unowned','owned','earned','high']){
     S=base();S.inventory={};S.equip={};S.quests={};S.worldUnlocks={};
     if(mode!=='unowned')S.inventory[name]=1;
     if(mode==='earned'){let q=QUESTS.find(q=>q[7]===name||questExtra(q)?.n===name||i.quest===q[0]);if(q)S.quests[q[0]]=q[3].length}
     if(mode==='high'){for(const k of Object.keys(S.xp))S.xp[k]=200000000;S.qp=999}
     const result=equipEligibility66(i);
     gearFixtures.push({name,state:{xp:S.xp,inventory:S.inventory,quests:S.quests,worldUnlocks:S.worldUnlocks,qp:S.qp},expected:{ok:result.ok,earned:!!result.earned,scale:result.scale}});
    }
   }
   for(const mode of ['fresh','high','brick-complete','already-unlocked']){
    S=base();S.worldUnlocks={};if(mode==='high'){for(const k of Object.keys(S.xp))S.xp[k]=200000000;S.qp=999}
    if(mode==='brick-complete')S.quests[personalQuest[0]]=personalQuest[3].length;
    if(mode==='already-unlocked')S.worldUnlocks.brickwright=true;
    regionFixtures.push({state:{xp:S.xp,quests:S.quests,qp:S.qp,worldUnlocks:S.worldUnlocks},expected:Object.fromEntries(REGION_DATA.map(r=>[r.id,regionUnlocked(r.id)]))});
   }
   S=base();S.inventory={};S.equip={};
   for(const minutes of [0,1,10,25,40,179,180,720])for(let effort=1;effort<=3;effort++)for(const extra of [1,1.15])for(const cap of [15,180])rewardFixtures.push({minutes,effort,extra,cap,bonus:bonus('Magic'),expected:rewardEstimate('Magic',minutes,effort,extra,cap)});
   // Execute the actual browser predicates for every authored quest across
   // several profiles, including known, high-level and fully resolved states.
   for(const mode of ['fresh','high','known','resolved']){
    S=base();S.name='fixture';S.discoveredQuests={};S.worldUnlocks={};
    if(mode!=='fresh'){for(const k of Object.keys(S.xp))S.xp[k]=200000000;S.qp=999}
    if(mode==='known')for(const q of QUESTS)S.discoveredQuests[q[0]]=true;
    if(mode==='resolved'){
     for(const q of QUESTS)S.quests[q[0]]=q[3].length;
     S.inventory['Relic Fragment']=1;
     S.bossVictories=Object.fromEntries(REGION_DATA.map(r=>[r.id==='alderwick'?'alderstone':r.id+'-boss',true]));
     for(const t of ALDERWICK_DISCOVERIES)S.milestones['town:'+t.id]={kind:'discovery'};
    }
    const expected=Object.fromEntries(QUEST_SITES.map(s=>{let q=QUESTS.find(a=>a[0]===s.q);return [s.q,[questKnown(q),questIsLocked(q),siteVisible(s),activeSite(s),questTrackable(s.q),questTrackable(s.q,false)]]}));
    questGateFixtures.push({state:JSON.parse(JSON.stringify(S)),expected,chapter:E.chapter(loreContext())});
   }
   for(const mode of ['base','all-owned','outfits']){
    S=base();S.name='fixture';
    if(mode!=='base'){
     for(const k of Object.keys(S.xp))S.xp[k]=200000000;S.qp=999;S.worldUnlocks=Object.fromEntries(REGION_DATA.map(r=>[r.id,true]));
     S.inventory=Object.fromEntries(ITEMS.filter(i=>!i.cosmeticOnly).map(i=>[i.n,1]));
     for(const i of ITEMS.filter(i=>i.relic65&&i.set&&!i.cosmeticOnly))S.equip[i.s]=i.n;
     window.irlRelics65.init(S,gearContext65());
     if(mode==='outfits')for(const k of SKILLS.map(s=>s[0])){
      const eq={};for(const i of ITEMS.filter(i=>i.k===k&&!i.cosmeticOnly&&C.slots.includes(i.s)))eq[i.s]=i.n;
      S.relicsV65.outfits[k]=eq;
     }
    }
    bonusFixtures.push({state:JSON.parse(JSON.stringify(S)),expected:Object.fromEntries(SKILLS.map(([k])=>[k,{bonus:bonus(k),tool:bestTool(k)?.n||'',effects:window.irlRelics65.effects(window.irlRelics65.skillGear(S,gearContext65(),k),k)}]))});
   }
   const originalDate=window.Date,originalSave=save,originalCue=window.irlReward60;
   try{
    const stamp='2026-11-30T12:00:00.000Z';window.Date=class extends originalDate{constructor(...a){super(...(a.length?a:[stamp]))}static now(){return originalDate.parse(stamp)}};save=()=>{};window.irlReward60=()=>{};
    S=base();S.name='fixture';S.discoveredQuests={};const starters=QUEST_SITES.filter(s=>activeSite(s)&&regionUnlocked(s.gate)).slice(0,5);
    for(const entry of starters){
     const before=JSON.parse(JSON.stringify(S)),ok=discoverQuestSite(entry);
     if(ok)discoveryFixtures.push({command:'discover',name:entry.q,stamp,state:before,expected:JSON.parse(JSON.stringify(S))});
     const b=JSON.parse(JSON.stringify(S));if(setQuestTracking(entry.q,{toggle:true,quiet:true}))discoveryFixtures.push({command:'track',name:entry.q,toggle:true,state:b,expected:JSON.parse(JSON.stringify(S))});
    }
   }finally{window.Date=originalDate;save=originalSave;window.irlReward60=originalCue}
   // Run the real browser action modal submit handlers, not a second JS port.
   // Suppress unrelated render-time repair/migration systems; keep diary updates.
   const saved={date:window.Date,random:Math.random,save,render,progressSummary,owner:window.irlAccountId,cue:window.irlReward60,refresh:window.irlRefreshObjectives,ready:window.irlProgressReady,claim:window.irlClaimHabitMC1};
   const stamp='2026-11-30T12:00:00.000Z',unix=Date.parse(stamp)/1000,dayStamp='2026-11-30';
   try{
    window.Date=class extends saved.date{constructor(...a){super(...(a.length?a:[stamp]))}static now(){return saved.date.parse(stamp)}};
    save=()=>{};render=()=>{updateDiaries()};progressSummary=()=>{};window.irlReward60=()=>{};window.irlRefreshObjectives=()=>{};window.irlAccountId=()=>S.name;
    // Export runs offline in a disposable browser with synthetic state. Keep the
    // real claim callback and modal, but emulate the confirmed cloud transaction.
    // Yield before applying it so a forgotten await fails the fixture.
    window.irlProgressReady=()=>true;
    window.irlClaimHabitMC1=async apply=>{await Promise.resolve();return apply()?'confirmed':'duplicate'};
    const clone=x=>JSON.parse(JSON.stringify(x));
    const reset=(owner='fixture')=>{S=base();S.name=owner;S.discoveredQuests={};S.worldUnlocks={};S.trackedQuest=null;S.followupQuest=null;syncPersonalQuest();window.irlRelics65.init(S,gearContext65())};
    const run=async(command,roll=.99)=>{
     const before=clone(S);Math.random=()=>roll;
     if(command.kind==='quest'||command.kind==='daily'){
      action('', '', command.kind==='quest'?{quest:command.quest,step:command.step}:{daily:command.id,dailyDay:command.day});
      const f=el('actform');if(!f)throw Error('Missing browser action form '+JSON.stringify(command));
      el('amin').value=command.minutes;el('adiff').value=command.effort;if(command.kind==='quest')el('finish-step').checked=command.finish;
      await f.onsubmit({preventDefault(){}});
     }else if(command.kind==='habit'){
      openPersonalHabit(command.id);const f=el('habit-form');if(!f)throw Error('Missing browser habit form');el('habit-minutes').value=command.minutes;await f.onsubmit({preventDefault(){}});
      const receipt=S.habitCompletions?.[command.id]?.[command.day];
      if(receipt?.minutes!==command.minutes||receipt.xp!==150||receipt.gp!==30)throw Error('Confirmed gym habit receipt missing or incorrect');
      const confirmed=clone(S),duplicate=await claimPersonalHabit(command.id,command.minutes,'',command.day);
      if(duplicate!=='duplicate'||JSON.stringify(confirmed)!==JSON.stringify(S))throw Error('Duplicate browser habit changed progression');
     }
     if(JSON.stringify(before)===JSON.stringify(S))throw Error('Browser action fixture produced no change '+JSON.stringify(command));
     progressFixtures.push({state:before,command,stamp,unix,roll,pick:roll,expected:clone(S)});
    };
    reset();const q=QUESTS.find(a=>a[0]==="Cook's Assistant")||QUESTS.find(a=>a[3].length>1&&!questIsLocked(a)&&regionUnlocked(questSite(a)?.gate));
    S.discoveredQuests[q[0]]=true;
    await run({kind:'quest',quest:q[0],step:0,minutes:Math.ceil(q[3][0][2]*1.5),effort:2,finish:false});
    await run({kind:'quest',quest:q[0],step:0,minutes:10,effort:2,finish:true});
    for(let i=1;i<q[3].length;i++)await run({kind:'quest',quest:q[0],step:i,minutes:q[3][i][2],effort:3,finish:true},i===q[3].length-1?0:.99);
    reset('nuninhooo');const personal=QUESTS.find(a=>a[0]===mapleBrickQuest[0]);const idx=personal[3].findIndex(x=>x[2]>=90);if(idx<0)throw Error('Missing long Maple objective');
    S.discoveredQuests[personal[0]]=true;S.quests[personal[0]]=idx;
    await run({kind:'quest',quest:personal[0],step:idx,minutes:60,effort:2,finish:false});
    await run({kind:'quest',quest:personal[0],step:idx,minutes:90,effort:2,finish:true});
    reset();D.pin(S,dayStamp,SKILLS,DAILY_LIBRARY);
    for(const d of dailyTasks())await run({kind:'daily',id:d.id,key:d.key,day:dayStamp,minutes:d.min,effort:2});
    reset();let rare=catalogue.dailyCatalogue.find(d=>d.rare&&d.tier===2);
    if(rare){D.pin(S,dayStamp,SKILLS,DAILY_LIBRARY);S.daily66.days[dayStamp][2]={...rare,id:3};await run({kind:'daily',id:3,key:rare.key,day:dayStamp,minutes:40,effort:3},0)}
    reset('nuninhooo');await run({kind:'habit',id:'gym-strength',day:dayStamp,minutes:45});
    reset();const mining=QUESTS.find(q=>q[3][0][1]==='Mining'&&!questIsLocked(q)&&regionUnlocked(questSite(q)?.gate));
    if(mining){S.discoveredQuests[mining[0]]=true;S.xp.Mining=X[99]-1;S.materialMinutes.Mining=29;await run({kind:'quest',quest:mining[0],step:0,minutes:60,effort:2,finish:true},0)}
   }finally{window.Date=saved.date;Math.random=saved.random;save=saved.save;render=saved.render;progressSummary=saved.progressSummary;window.irlAccountId=saved.owner;window.irlReward60=saved.cue;window.irlRefreshObjectives=saved.refresh;window.irlProgressReady=saved.ready;window.irlClaimHabitMC1=saved.claim;S=old;syncPersonalQuest()}
   // Actual v65 engine and original inventory/shop form handlers; freeze time.
   const econSaved={date:window.Date,save,render,owner:window.irlAccountId,cue:window.irlReward60};
   try{
    const stamp='2026-11-30T12:00:00.000Z',unix=Date.parse(stamp)/1000,L=window.irlRelics65;
    window.Date=class extends econSaved.date{constructor(...a){super(...(a.length?a:[stamp]))}static now(){return econSaved.date.parse(stamp)}};
    save=()=>{};render=()=>{updateDiaries()};window.irlReward60=()=>{};window.irlAccountId=()=>S.name;
    const clone=x=>JSON.parse(JSON.stringify(x));
    const reset=(high=false)=>{S=base();S.name='fixture';S.discoveredQuests={};S.worldUnlocks={};if(high){S.coins=1000000;S.qp=999;for(const k of Object.keys(S.xp))S.xp[k]=200000000;for(const r of REGION_DATA)S.worldUnlocks[r.id]=true}L.init(S,gearContext65());S.future={nested:{preserve:[1,'future']}}};
    const run=(command,fn)=>{const before=clone(S);const ok=fn();if(ok===false)throw Error('Rejected economy oracle '+JSON.stringify(command));updateDiaries();economyFixtures.push({state:before,command,stamp,unix,expected:clone(S),visual:L.visual(S,gearContext65()),effects:L.effects(L.enriched(S,gearContext65()))})};
    reset();
    const o=gearContext65();
    const sellItem='Bronze sword';S.inventory[sellItem]=2;
    run({kind:'sell',item:sellItem},()=>{itemDialog(sellItem);el('sell').onclick()});
    run({kind:'unequip',item:sellItem},()=>{itemDialog(sellItem);el('unequip').onclick()});
    run({kind:'equip',item:sellItem},()=>{itemDialog(sellItem);el('equip').onclick()});
    const buy=ITEMS.find(i=>!i.rewardOnly&&i.l<99&&shopRegion(i)==='alderwick'&&itemAvailable(i)&&i.v>0&&i.v<=S.coins);
    if(!buy)throw Error('No starter merchant item');
    run({kind:'buy',item:buy.n,merchant:'alderwick'},()=>{merchantFilter='alderwick';shopFilter='';slotFilter='All';shopRarity='All';renderShop();let b=[...document.querySelectorAll('[data-buy]')].find(x=>x.dataset.buy===buy.n);if(!b||b.disabled)throw Error('Buy fixture unavailable');b.onclick()});
    S.inventory['Copper ore']=5;run({kind:'forge',id:0},()=>forgeItem(FORGE_RECIPES[0]));
    run({kind:'material',skill:'Mining',item:'Copper ore'},()=>{historyStore('materialChoice').Mining='Copper ore'});
    reset(true);
    // One fixture per authored recipe; every input is seeded in disposable state.
    for(let id=0;id<C.recipes.length;id++){
     const r=C.recipes[id];reset(true);
     for(const [n,v] of Object.entries(r.materials))S.inventory[n]=v+2;
     if(r.requires){S.inventory[r.requires]=1;S.equip.weapon=r.requires;L.note(S,r.requires,stamp);let v=L.instance(S,r.requires);v.objectives=50;v.engraving='Fixture';S.relicsV65.loadouts.Guardian={weapon:r.requires};S.relicsV65.outfits.Attack={weapon:r.requires}}
     else if(r.master){const art=C.sets.find(a=>a.id==='artisan');for(const n of art.pieces){let i=item(n);S.inventory[n]=1;S.equip[i.s]=n}}
     if(item(r.out).s!=='material')delete S.inventory[r.out];
     if(L.required(r,S,o))throw Error('Recipe fixture '+id+' '+L.required(r,S,o));
     run({kind:'craft',id},()=>L.craft(S,o,id));
    }
    reset(true);
    let target=ITEMS.find(i=>i.relic65&&i.s==='weapon'&&i.sockets>0);
    let rune=Object.keys(C.runes).find(n=>L.canSocket(target,C.runes[n]));
    S.inventory[target.n]=1;S.inventory[rune]=2;S.inventory['Artisan Mark']=3;S.collection.push(target.n);S.equip.weapon=target.n;L.note(S,target.n,stamp);
    run({kind:'socket',item:target.n,rune,index:0},()=>L.socket(S,o,target.n,rune,0));
    run({kind:'unsocket',item:target.n,index:0},()=>L.unsocket(S,o,target.n,0));
    run({kind:'store_preset',name:'Guardian'},()=>L.storePreset(S,o,'Guardian'));
    S.equip={};run({kind:'apply_preset',name:'Guardian'},()=>L.applyPreset(S,o,'Guardian'));
    run({kind:'outfit',skill:'Attack'},()=>L.outfit(S,o,'Attack'));
    run({kind:'outfit',skill:'Attack',clear:true},()=>L.outfit(S,o,'Attack',true));
    run({kind:'cosmetic',slot:'head',item:'hide'},()=>L.cosmetic(S,o,'head','hide'));
    run({kind:'cosmetic',slot:'head',item:''},()=>L.cosmetic(S,o,'head',''));
    run({kind:'dye',slot:'weapon',item:'verdigris'},()=>L.dye(S,o,'weapon','verdigris'));
    run({kind:'dye',slot:'weapon',item:''},()=>L.dye(S,o,'weapon',''));
    S.inventory['Bronze sword']=3;run({kind:'salvage',item:'Bronze sword'},()=>L.salvage(S,o,'Bronze sword'));
   }finally{window.Date=econSaved.date;save=econSaved.save;render=econSaved.render;window.irlAccountId=econSaved.owner;window.irlReward60=econSaved.cue;S=old}
   const hSaved={date:window.Date,save,owner:window.irlAccountId,refresh:window.irlHomeRefresh,cue:window.irlReward60};
   try{
    const stamp='2026-11-30T12:00:00.000Z',unix=Date.parse(stamp)/1000,L=window.irlRelics65;
    window.Date=class extends hSaved.date{constructor(...a){super(...(a.length?a:[stamp]))}static now(){return hSaved.date.parse(stamp)}};
    save=()=>{};window.irlAccountId=()=>S.name;window.irlHomeRefresh=()=>{};window.irlReward60=()=>{};
    const clone=x=>JSON.parse(JSON.stringify(x));
    const reset=(mode='fresh')=>{S=base();S.name='fixture';S.discoveredQuests={};S.worldUnlocks={};L.init(S,gearContext65());if(mode!=='fresh'){S.qp=999;S.coins=1000000;for(const k of Object.keys(S.xp))S.xp[k]=200000000;for(const r of REGION_DATA)S.worldUnlocks[r.id]=true}};
    const run=(command,fn)=>{const before=clone(S);if(fn()===false)throw Error('Rejected home/lore oracle '+JSON.stringify(command));homeFixtures.push({state:before,command,stamp,unix,expected:clone(S)})};
    reset('high');
    const q=QUESTS.find(a=>!questIsLocked(a)&&siteVisible(questSite(a)));S.quests[q[0]]=q[3].length;S.discoveredQuests[q[0]]=true;
    run({kind:'home_claim'},()=>homeClaim());
    for(const [id,,options] of HOME_FURNITURE){
     for(let tier=1;tier<options.length;tier++)run({kind:'home_purchase',id,tier},()=>homePurchase(id,tier));
     run({kind:'home_equip',id,tier:0},()=>homeEquip(id,0));
    }
    run({kind:'home_display',id:HOME_MOUNTS[0][0],value:'quest:'+q[0]},()=>homeDisplay(HOME_MOUNTS[0][0],'quest:'+q[0]));
    run({kind:'home_display',id:HOME_MOUNTS[0][0],value:'item:Bronze sword'},()=>homeDisplay(HOME_MOUNTS[0][0],'item:Bronze sword'));
    run({kind:'home_display',id:HOME_MOUNTS[0][0],value:''},()=>homeDisplay(HOME_MOUNTS[0][0],''));
    for(const mode of ['fresh','high','partial','resolved']){
     reset(mode);
     if(mode==='partial'||mode==='resolved'){
      for(const q of E.quests.filter(q=>mode==='resolved'||q.g==='alderwick')){let a=QUESTS.find(a=>a[0]===q.name);S.quests[q.name]=a[3].length}
      if(mode==='resolved'){S.bossVictories=Object.fromEntries(REGION_DATA.map(r=>[r.id==='alderwick'?'alderstone':r.id+'-boss',true]));for(const t of ALDERWICK_DISCOVERIES)S.milestones['town:'+t.id]={kind:'discovery'}}
     }
     const ctx=loreContext();
     loreFixtures.push({state:clone(S),evidence:E.evidence(ctx).map(c=>c.id),chapter:E.chapter(ctx),investigations:Object.fromEntries(E.C.regions.map(r=>[r.g,H.investigation(E,r.g,ctx,S)])),reputation:E.C.factions.map((_,i)=>E.score(ctx,i))});
     if(mode==='partial')run({kind:'lore_review',id:'alderwick'},()=>H.review(E,'alderwick',ctx,S));
    }
   }finally{window.Date=hSaved.date;save=hSaved.save;window.irlAccountId=hSaved.owner;window.irlHomeRefresh=hSaved.refresh;window.irlReward60=hSaved.cue;S=old}
  }finally{S=old}
  // Rasterize the exact original browser SVG item icons at 2x nominal size.
  // No network access or synthetic replacements; every tile must contain art.
  const iconNames=Object.keys(catalogue.items),tile=64,columns=32;
  const iconAtlas=document.createElement('canvas');iconAtlas.width=columns*tile;iconAtlas.height=Math.ceil(iconNames.length/columns)*tile;
  const iconContext=iconAtlas.getContext('2d',{willReadFrequently:true});
  const iconMap={};
  for(let offset=0;offset<iconNames.length;offset+=32){
   await Promise.all(iconNames.slice(offset,offset+32).map(async(name,local)=>{
    const index=offset+local,x=index%columns*tile,y=Math.floor(index/columns)*tile;
    const container=document.createElement('div');container.innerHTML=itempic(item(name));
    const svg=container.querySelector('svg');
    if(!svg)throw Error('Missing original item SVG '+name);
    svg.setAttribute('xmlns','http://www.w3.org/2000/svg');
    svg.setAttribute('width','64');svg.setAttribute('height','64');
    const url=URL.createObjectURL(new Blob([new XMLSerializer().serializeToString(svg)],{type:'image/svg+xml;charset=utf-8'}));
    try{
     const image=new Image();image.src=url;await image.decode();
     iconContext.drawImage(image,x+2,y+2,60,60);
     const pixels=iconContext.getImageData(x,y,tile,tile).data;let visible=0;
     for(let i=3;i<pixels.length;i+=4)if(pixels[i]>15)visible++;
     if(visible<30)throw Error('Blank item artwork '+name);
     iconMap[name]=[x,y,tile,tile];
    }finally{URL.revokeObjectURL(url)}
   }));
  }
  // Stabilize serialized ordering regardless of image decode completion.
  catalogue.itemIcons=Object.fromEntries(iconNames.map(n=>[n,iconMap[n]]));
  await window.__nativeItemAtlas(iconAtlas.toDataURL('image/png').split(',')[1]);
  // Export four independently selectable source furnishing tiers per floor.
  {
   const T=await import('/__native_three/build/three.module.js');
   const {GLTFExporter}=await import('/__native_three/examples/jsm/exporters/GLTFExporter.js');
   const engine=window.irlInteriorFactory({T,scene:new T.Scene(),renderer:{capabilities:{getMaxAnisotropy:()=>1}},invalidate:()=>{}});
   const homes=rooms.filter(r=>r.type==='player-home');
   if(homes.length!==1)throw Error('Missing source cottage');
   const room=homes[0],variants=[];
   for(let floor=0;floor<window.irlInteriorPlan.bounds(room).floors;floor++){
    let entries=[];
    for(let tier=0;tier<4;tier++){
     const home={bedTier:tier,trophies:0,displays:[]};
     for(const [id,,options] of HOME_FURNITURE)home[id]=options[tier][3];
     const p=window.irlInteriorPlan.plan(room,floor,0,home);
     const check=window.irlInteriorPlan.validate(p);
     if(!check.spawn||!check.npc||check.unreachable.length)throw Error('Cottage collision changed');
     const a=engine.nativeBuild({...room,x:0,z:0,floor:0},p);
     a.root.name='Interior';for(let j=0;j<a.doorMeshes.length;j++)a.doorMeshes[j].name='door-pivot-'+j;
     for(const n of a.anim){if(n.kind==='dust')n.m.removeFromParent()}
     const groups=a.root.children.filter(n=>n.name.startsWith('home-slot-')).map(n=>n.name);
     if(!groups.includes('home-slot-rug')||!groups.includes('home-slot-lamp'))throw Error('Cottage renderer batch instrumentation failed');
     if(tier>0)for(const child of [...a.root.children])if(!child.name.startsWith('home-slot-'))a.root.remove(child);
     const bytes=await new GLTFExporter().parseAsync(a.root,{binary:true,onlyVisible:false});
     const file='cottage_'+floor+'_'+tier+'.glb.gz';let raw='';const b=new Uint8Array(bytes);for(let n=0;n<b.length;n+=16384)raw+=String.fromCharCode(...b.subarray(n,n+16384));
     await window.__nativeHomeBinary(file,btoa(raw));entries.push({file,groups});
     a.root.traverse(n=>{if(n.geometry)n.geometry.dispose()});
    }
    variants.push(entries);
   }
   catalogue.home.variants={room:room.id,floors:variants};
  }
  // Capture original source restoration triangles at collision-free anchors.
  ${restorationRegion}
  {
   const entries=[],savedDest=dest,savedSeed=seed;
   try{
    for(const r of E.C.regions){
     const gate=r.g,s=QUEST_SITES.find(s=>s.storyGate===gate);
     if(!s)throw Error('Missing restoration quest site '+gate);
     let p=null;
     for(let rad of [1.8,2.4,3.2,4.2]){
      for(let i=0;i<16;i++){
       let a=i*Math.PI/8,x=s.x+Math.cos(a)*rad,z=s.z+Math.sin(a)*rad;
       if(gateFor(x,z)===s.gate&&!overlaps(x,z,.40)&&!path(x,z)&&Math.abs(x-riverCenter(z))>riverWidth+.5){p={x,z};break}
      }
      if(p)break;
     }
     if(!p)throw Error('Missing source restoration placement '+gate);
     const {x,z}=p,y=terrain(x,z),col=r.color;
     for(const final of (gate==='alderwick'?[false,true]:[false])){
      const w=final?.52:.32;
      dest=[];seed=savedSeed;
      ${restorationMarker}
      nativeRegionalRestoration(gate,x,y,z,col);
      if(!dest.length||dest.length%18)throw Error('Missing restoration mesh '+gate);
      entries.push({gate,x,z,final,vertices:dest.map(v=>Math.round(v*10000)/10000)});
     }
    }
   }finally{dest=savedDest;seed=savedSeed}
   catalogue.lore.restorations=entries;
  }
  // Actual original combat engine: every species, difficulty, normal/rare
  // encounter, phase and attack type, with deterministic random inputs.
  const combatFixtures=[],combatStats=[];
  {
   const R=window.irlCombatRules,CC=window.irlEnemyCatalog,saved=S;
   try{
    for(const high of [false,true]){
     S=base();S.name='fixture';
     if(high){for(const k of Object.keys(S.xp))S.xp[k]=200000000;S.qp=999;S.worldUnlocks=Object.fromEntries(REGION_DATA.map(r=>[r.id,true]));}
     window.irlRelics65.init(S,gearContext65());
     const gear=window.irlRelics65.enriched(S,gearContext65()),stats=R.stats(level,gear);
     combatStats.push({state:JSON.parse(JSON.stringify(S)),stats});
    }
    const stats=combatStats[0].stats;
    for(const d of CC.all)for(const mode of CC.modes)for(const rare of (d.boss?[false]:[false,true])){
     const e=R.newEnemy(d,mode,rare);e.x=0;e.z=0;
     const initial=JSON.parse(JSON.stringify(e)),rounds=[];
     for(let turn=0;turn<6;turn++){
      e.hp=Math.max(1,Math.round(e.max*[1,.6,.25][turn%3]));R.phase(e);e.turn=turn;
      const before=JSON.parse(JSON.stringify(e)),a=R.begin(e,{x:0,z:0});
      let action=['light','heavy','special'][turn%3],randoms=[.1,.5],idx=0;
      const hit=R.strike(e,stats,action,()=>randoms[idx++]??.5);
      const afterStrike=JSON.parse(JSON.stringify(e));
      const guard=turn%3===0,prayer=turn%3===1,dodge=turn%3===2,p={x:turn%2===0?0:8,z:0};
      let impact=null;if(e.state==='windup')impact=R.resolve(e,stats,p,guard,prayer,dodge);
      rounds.push({before,a,action,hit,afterStrike,guard,prayer,dodge,p,impact,after:JSON.parse(JSON.stringify(e))});
     }
     combatFixtures.push({initial,rounds});
    }
   }finally{S=saved}
  }
  // Execute the unmodified browser encounter-placement function with the
  // same authored safe zones, path and collision predicates.
  {
   const C=window.irlEnemyCatalog,dist=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
   ${combatPlacement}
   const safePoints=[...rooms.map(r=>({x:r.x,z:r.z,r:Math.max(r.w,r.d)*.5+.65})),...themedHubs.map(s=>({x:s.x,z:s.z,r:1.6})),...MERCHANTS.map(s=>({x:s.x,z:s.z,r:1.4})),{x:0,z:0,r:4}];
   const safeDistance=p=>Math.min(...safePoints.map(a=>Math.hypot(p.x-a.x,p.z-a.z)-a.r));
   const open=(x,z,g)=>Math.abs(x)<WORLD_PLAY_EDGE-.4&&Math.abs(z)<WORLD_PLAY_EDGE-.4&&gateFor(x,z)===g&&Math.abs(x-riverCenter(z))>riverWidth+.4&&!overlaps(x,z,.35);
   const sites=placeRegions({edge:WORLD_PLAY_EDGE,gate:gateFor,open,safeDistance,road:path,alderstone:BOSS_SITE});
   const ids=new Set(sites.filter(s=>!s.rare).map(s=>s.def.id));
   if(ids.size!==52||sites.some(s=>!open(s.x,s.z,s.gate)||safeDistance(s)<1.6))throw Error('Encounter placement coverage mismatch '+ids.size);
   catalogue.combat.sites=sites.map(s=>({...s,def:s.def.id}));
   catalogue.combat.safePoints=safePoints;
   const B=window.irlCombat59,legendPoints=new Map(),o={open,safeDistance},TAU=Math.PI*2;
   ${legendPlacement}
   const legends=[];
   for(const l of B.legends)for(let stage=0;stage<(l.type==='observe'?3:1);stage++){
    const s=legendPoint(l,stage);if(!s||!open(s.x,s.z,s.gate)||safeDistance(s)<1.6)throw Error('Invalid original legend site '+l.id);
    legends.push({...s,def:l.base,variant:s.def,observe:l.type==='observe'});
   }
   catalogue.combat.legendSites=legends;
  }
  // Real v59 persistence engine, using synthetic encounters only.
  const combatLedger=[];
  {
   const B=window.irlCombat59,R=window.irlCombatRules,CC=window.irlEnemyCatalog,old=S;
   const now=Date.parse('2026-11-30T12:00:00.000Z'),clone=x=>JSON.parse(JSON.stringify(x));
   try{
    for(const d of CC.all){
     S=base();S.name='fixture';S.qp=999;
     for(const k of Object.keys(S.xp))S.xp[k]=200000000;
     S.worldUnlocks=Object.fromEntries(REGION_DATA.map(r=>[r.id,true]));
     for(const q of QUESTS)S.quests[q[0]]=q[3].length;
     S.bossVictories=Object.fromEntries(CC.all.filter(a=>a.boss&&a.id!==d.id).map(a=>[a.id,true]));
     S.chronicle66={reviewed:Object.fromEntries(REGION_DATA.map(r=>[r.id,true]))};
     B.state(S);
     const site={id:d.id,gate:d.gate,def:d.id,rare:false},mode=CC.modes[1],before=clone(S);
     const run=B.allocate(S,{...site,def:d},mode,now);
     if(!run)throw Error('Missing combat run '+d.id);
     const allocated=clone(S),runBefore=clone(run);
     const e=R.newEnemy(d,mode,false);e.hp=0;e.site=site;
     const result=B.finish(S,e,run,now+12000,()=>.1);
     if(!result)throw Error('Browser combat victory failed '+d.id);
     combatLedger.push({before,allocated,site,mode,now,run:runBefore,enemy:e,result,expected:clone(S)});
    }
   }finally{S=old}
  }
  // Preserve source-authored per-item geometry instead of recolouring generic props.
  {
   const slots={weapon:'weapon',shield:'shield',head:'headgear',neck:'neck',ring:'ring',tool:'tool',ammo:'ammo'};
   const ground=terrain(0,0),saved={dest,seed};
   // The world capture intentionally runs before the live render loop's
   // lexical variables are initialized. Supply an explicit frozen pose to
   // the original renderer, including its original head-size adjustment.
   ${fitSource}
   const captureItem=(i,parts)=>{
    let partStart=0;
    const mesh={projectedShadow:true,h:terrain,tri,quad,cub,roundedTaper,beam,roundLimb,gem,roundMesh,walkBlend:0,sceneTick:0,
     beginPart:()=>{partStart=dest.length},endPart:id=>{parts[id]=dest.slice(partStart)},capturePart:(id,a,b)=>{parts[id]=dest.slice(a,b)},beginHead:()=>dest.length,
     endHead:(start,p,pivot)=>{for(let k=start;k<dest.length;k+=6){dest[k]=p.x+(dest[k]-p.x)*.78;dest[k+1]=pivot+(dest[k+1]-pivot)*.79;dest[k+2]=p.z+(dest[k+2]-p.z)*.78}}};
    drawEldervaleAdventurer(mesh,{x:0,z:0},0,0,false,false,{equip:{[i.slot]:i.n}});
   };
   const coverage={},missing=[],packets={};
   try{
    for(const i of Object.values(items)){
     if(!slots[i.slot])continue;
     const parts={};dest=[];seed=267;
     captureItem(i,parts);
     const data=parts[slots[i.slot]];
     if(!data?.length){missing.push(i.n);continue}
     if(data.length%18||data.some(v=>!Number.isFinite(v)))throw Error('Invalid original gear mesh '+i.n);
     let anchor=[0,ground,0],fit=[1,1,1];
     if(i.slot==='weapon'){let f=weaponFit(i.design,i.visualBase||i.n);anchor=[f[0]*.945,ground+f[1]*1.004,.13];fit=f.slice(2)}
     else if(i.slot==='shield'){let round=i.design==='roundshield';anchor=[(round?-.475:-.50)*.945,ground+(round?.888:.90)*1.004,.28];let f=i.design==='towershield'?.70:round?.84:.77;fit=[f,f,f]}
     else if(i.slot==='head')anchor=[0,ground+(['goggles','spectacles'].includes(i.design)?1.715:i.design==='headphones'?1.67:1.685),['goggles','spectacles'].includes(i.design)?.14:0];
     else {
      let lo=[Infinity,Infinity,Infinity],hi=[-Infinity,-Infinity,-Infinity];
      for(let j=0;j<data.length;j+=6)for(let k=0;k<3;k++){lo[k]=Math.min(lo[k],data[j+k]);hi[k]=Math.max(hi[k],data[j+k])}
      anchor=lo.map((v,k)=>(v+hi[k])*.5);
      if(i.slot==='neck')fit=[.8,.82,.4];
      if(i.slot==='tool')fit=[.72,.72,.72];
      if(i.slot==='ammo')fit=[.76,.76,.76];
     }
     let bytes=new Uint8Array(data.length/6*9),view=new DataView(bytes.buffer);
     for(let j=0;j<data.length;j+=6){let o=j/6*9;for(let k=0;k<3;k++){let v=Math.round((data[j+k]-anchor[k])*fit[k]*8192);if(Math.abs(v)>32767)throw Error('Gear quantization overflow '+i.n);view.setInt16(o+k*2,v,true);bytes[o+6+k]=Math.round(Math.max(0,Math.min(1,data[j+3+k]))*255)}}
     let encoded='';for(let j=0;j<bytes.length;j+=16384)encoded+=String.fromCharCode(...bytes.subarray(j,j+16384));
     (packets[i.slot]??=[]).push({name:i.n,encoded:btoa(encoded),count:data.length/6,design:i.design});
     coverage[i.n]=i.slot;
    }
   }finally{dest=saved.dest;seed=saved.seed}
   catalogue.sourceGear={};
   for(const [slot,records] of Object.entries(packets))Object.assign(catalogue.sourceGear,await window.__nativeGearPack(slot,records));
   catalogue.sourceGearMissing=missing;
   if(Object.keys(coverage).length<100||!coverage['Iron sword']||!coverage['Iron kiteshield']||!coverage['Iron full helm'])throw Error('Missing source equipment geometry');
  }
  await window.__nativeCatalog(catalogue,{daily:dailyFixtures,time:timeFixtures,gear:gearFixtures,regions:regionFixtures,reward:rewardFixtures,questGates:questGateFixtures,discovery:discoveryFixtures,bonuses:bonusFixtures,progress:progressFixtures,economy:economyFixtures,home:homeFixtures,lore:loreFixtures,combat:combatFixtures,combatStats,combatLedger});
  if(window.__nativeCatalogOnly){window.__nativeDone=true;return}
  const T=await import('/__native_three/build/three.module.js');
  const {GLTFExporter}=await import('/__native_three/examples/jsm/exporters/GLTFExporter.js');
  {
   let hdAtlas=null,archAtlas=null;
   const renderer={capabilities:{getMaxAnisotropy:()=>8}};
   ${atlasSource}
   for(const [name,tex] of [['surface_materials.png',materialAtlas()],['surface_architecture.png',architectureAtlas()]]){
    const canvas=tex.image;
    if(canvas.width!==1024||canvas.height!==512)throw Error('Unexpected original atlas dimensions '+name);
    await window.__nativeImage(name,canvas.toDataURL('image/png').split(',')[1]);tex.dispose();
   }
  }
  const records=natureRecords.filter(n=>!rooms.some(r=>n.start>=r.start&&n.start<r.end));
  const points=[...themedHubs,...MERCHANTS,...ALDERWICK_DISCOVERIES,...frontierLandmarks,{x:-1.6*worldScale,z:2.1*worldScale}].map(p=>({x:p.x,z:p.z,radius:1.10}));
  const nature=window.irlNatureFactory({T,scene:new T.Scene(),records,points,rooms,terrain,path,roadInfo,overlaps,gateFor,riverWidth,riverCenter,bridgeZ,noPlants:(x,z,r)=>{let u=x/worldScale,v=z/worldScale;return u>3.5-r&&u<10.8+r&&v>4.65-r&&v<11.15+r||Math.abs(u)<1.02+r&&v>11.1-r&&v<14.15+r},edge:WORLD_PLAY_EDGE,invalidate:()=>{}});
  const templates={},texIds=new Map();
  for(const [key,defs] of nature.nativeParts){
   templates[key]=[];
   for(const def of defs){
    const g=def.g,m=def.m;
    let texture='';
    if(m.map?.image?.toDataURL){
     if(!texIds.has(m.map)){const id='nature_texture_'+texIds.size+'.png';texIds.set(m.map,id);await window.__nativeImage(id,m.map.image.toDataURL('image/png').split(',')[1])}
     texture=texIds.get(m.map);
    }
    const pack=a=>Array.from(a,x=>Math.round(x*10000)/10000);
    templates[key].push({position:pack(g.attributes.position.array),normal:pack(g.attributes.normal.array),uv:pack(g.attributes.uv.array),color:m.color.toArray(),texture,alpha:m.alphaTest||0});
   }
  }
  const natureCells={};
  for(const p of nature.nativePoints){
   const variant=['oak','pine','rock','bush','sapling','grass','flowers'].includes(p.kind)?p.variant:0;
   const kind=p.kind==='sapling'?'oak':p.kind,key=kind+':'+variant+':near';
   const defs=nature.nativeParts.get(key)||[];
   if(!defs.length)throw Error('Missing nature template '+key);
   const cell=Math.floor(p.x/16)+'_'+Math.floor(p.z/16);
   (natureCells[cell]??=[]).push({kind:p.kind,key,far:nature.nativeParts.has(kind+':'+variant+':far')?kind+':'+variant+':far':'',matrix:p.matrix.toArray().map(x=>Math.round(x*10000)/10000),colors:defs.map(d=>nature.nativeTint(p,d).toArray())});
  }
  await window.__nativeJson('nature_templates.json.gz',templates);
  for(const [cell,items] of Object.entries(natureCells))await window.__nativeJson('nature_'+cell+'.json.gz',items);
  const chunkSize=16, map=new Map(), skip=[...shadowMeshes,...records].sort((a,b)=>a.start-b.start);
  let si=0, triangles=0;
  // Preserve all source triangles, except the browser's fake shadow overlays:
  // Godot supplies actual lighting and shadows.
  for(let i=0;i<verts.length;i+=18){
   while(si<skip.length&&skip[si].end<=i)si++;
   if(si<skip.length&&i>=skip[si].start&&i<skip[si].end)continue;
   const x=(verts[i]+verts[i+6]+verts[i+12])/3,z=(verts[i+2]+verts[i+8]+verts[i+14])/3;
   const cx=Math.floor(x/chunkSize),cz=Math.floor(z/chunkSize),ground=i<groundVertexEnd;
   const wet=ground&&Math.abs(x-riverCenter(z))<riverWidth-.015&&Math.abs(verts[i+1]+.16)<.001&&Math.abs(verts[i+7]+.16)<.001&&Math.abs(verts[i+13]+.16)<.001;
   const key=cx+'_'+cz+'_'+(wet?'water':ground?'ground':'objects');
   if(!map.has(key))map.set(key,[]);
   map.get(key).push(i);triangles++;
  }
  // Exact source ownership, not a spatial guess. Only the cottage pilot and
  // two nearby residential shells are eligible; source ranges are unchanged.
  const home=rooms.find(r=>r.type==='player-home');
  const pilot=home?[home,...rooms.filter(r=>r!==home&&r.type==='home'&&r.gate==='alderwick'&&r.id.startsWith('cottage:')).sort((a,b)=>Math.hypot(a.x-home.x,a.z-home.z)-Math.hypot(b.x-home.x,b.z-home.z)).filter(r=>Math.hypot(r.x-home.x,r.z-home.z)<22).slice(0,2)]:[];
  const pilotIds=pilot.map(r=>r.id);
  const hf2Candidates=rooms.map(r=>{
   const range=Number.isInteger(r.start)&&Number.isInteger(r.end)&&r.start>=groundVertexEnd&&r.end>r.start&&r.start%18===0&&r.end%18===0&&r.end<=verts.length;
   if(!range)return {id:r.id,type:r.type,owned:false,reason:'no exact exterior source range'};
   let minY=Infinity,maxY=-Infinity,minX=Infinity,maxX=-Infinity,minZ=Infinity,maxZ=-Infinity;
   for(let i=r.start;i<r.end;i+=6){minX=Math.min(minX,verts[i]);maxX=Math.max(maxX,verts[i]);minY=Math.min(minY,verts[i+1]);maxY=Math.max(maxY,verts[i+1]);minZ=Math.min(minZ,verts[i+2]);maxZ=Math.max(maxZ,verts[i+2]);}
   return {id:r.id,type:r.type,owned:true,start:r.start,end:r.end,door:r.door||1,bounds:{min:[minX,minY,minZ],max:[maxX,maxY,maxZ]}};
  });
  const hf2Sorted=hf2Candidates.filter(r=>r.owned).sort((a,b)=>a.start-b.start);
  for(let i=1;i<hf2Sorted.length;i++)if(hf2Sorted[i].start<hf2Sorted[i-1].end){hf2Sorted[i].owned=false;hf2Sorted[i-1].owned=false;hf2Sorted[i].reason='overlapping exterior range';hf2Sorted[i-1].reason='overlapping exterior range';}
  const hf2Inventory=Object.fromEntries(hf2Candidates.map(({start,end,...r})=>[r.id,r]));
  const owners=hf2Sorted.filter(r=>r.owned);
  const ownerCounts=Object.fromEntries(owners.map(r=>[r.id,0]));
  // Exact HF4 ranges are captured at the original object construction call.
  // Never claim overlaps with an architectural shell or another prop.
  const hf4Candidates=nativePropRanges.map((r,index)=>{
   const id='hf4:'+r.kind+':'+index,angle=Number(r.angle||0);
   const item={id,kind:r.kind,leaf:!!r.leaf,site:r.site||'',subtype:r.subtype||'',angle,segments:r.segments||0,radius:r.radius||0,base:r.base??null,counter:r.counter??null,variant:r.variant??null,start:r.start,end:r.end,owned:false};
   if(!Number.isInteger(r.start)||!Number.isInteger(r.end)||r.start<groundVertexEnd||r.end<=r.start||r.start%18||r.end%18||r.end>verts.length){item.reason='invalid exact range';return item}
   if(owners.some(o=>r.start<o.end&&o.start<r.end)){item.reason='inside architectural owner';return item}
   // Derive local bounds from the FINAL transformed geometry, excluding
   // source fake shadows and independently streamed nature triangles.
   // A stall's structural shell excludes each exact nested container and
   // good. Curiosities are whole assemblies: nested goods are not separately
   // owned when the full identity is required (chest, stage).
   const exclusions=r.kind==='stall_shell'||r.kind==='curiosity_model'?nativePropRanges.filter(o=>o!==r&&(r.kind==='stall_shell'?['crate','basket','food','stall_sign'].includes(o.kind):o.kind==='curiosity_door_leaf')&&o.start>=r.start&&o.end<=r.end).sort((a,b)=>a.start-b.start):[];
   if(['crate','basket','food'].includes(r.kind)&&nativePropRanges.some(o=>o.kind==='curiosity_model'&&r.start>=o.start&&r.end<=o.end)){item.reason='part of complete curiosity assembly';return item}
   let cursor=r.start;const slices=[];
   for(const o of exclusions){if(o.start>cursor)slices.push([cursor,o.start]);cursor=Math.max(cursor,o.end)}
   if(cursor<r.end)slices.push([cursor,r.end]);
   item.slices=slices;
   let lo=[Infinity,Infinity,Infinity],hi=[-Infinity,-Infinity,-Infinity],count=0;
   const co=Math.cos(angle),si=Math.sin(angle);
   let sk=0;while(sk<skip.length&&skip[sk].end<=r.start)sk++;
   for(const [from,to] of slices)for(let i=from;i<to;i+=18){
    while(sk<skip.length&&skip[sk].end<=i)sk++;
    if(sk<skip.length&&i>=skip[sk].start&&i<skip[sk].end)continue;
    count++;
    for(let j=i;j<i+18;j+=6){
     const x=verts[j],z=verts[j+2],p=[co*x+si*z,verts[j+1],-si*x+co*z];
     for(let k=0;k<3;k++){lo[k]=Math.min(lo[k],p[k]);hi[k]=Math.max(hi[k],p[k])}
    }
   }
   if(count<12||lo.some((v,i)=>!Number.isFinite(v)||hi[i]-v<.001)){item.reason='empty exported range';return item}
   const cx=(lo[0]+hi[0])*.5,cz=(lo[2]+hi[2])*.5;
   item.anchor=[co*cx-si*cz,lo[1],si*cx+co*cz];item.size=hi.map((v,i)=>v-lo[i]);item.owned=true;
   if(r.kind==='fence'&&Number.isInteger(r.segments)&&r.segments>0){
    const heights=Array(r.segments+1).fill(Infinity),pitch=(hi[0]-lo[0])/(r.segments+1/6),first=lo[0]+pitch/12;
    for(let i=r.start;i<r.end;i+=6){
     const x=verts[i]*co+verts[i+2]*si,idx=Math.round((x-first)/pitch);
     if(idx>=0&&idx<heights.length&&Math.abs(x-(first+idx*pitch))<pitch*.15)heights[idx]=Math.min(heights[idx],verts[i+1]);
    }
    if(heights.every(Number.isFinite))item.ground=heights.map(y=>y-lo[1]);
    else{item.owned=false;item.reason='missing exact fence post elevations'}
   }
   return item;
  });
  const hf4Sorted=hf4Candidates.filter(r=>r.owned).sort((a,b)=>a.start-b.start);
  for(let i=0;i<hf4Sorted.length;i++)for(let j=i+1;j<hf4Sorted.length&&hf4Sorted[j].start<hf4Sorted[i].end;j++){
   const a=hf4Sorted[i],b=hf4Sorted[j];
   if(!a.slices.some(([s,e])=>b.slices.some(([t,u])=>s<u&&t<e)))continue;
   // A parent inventory remains useful, but cannot own the same triangles
   // as its individually captured goods. Strict leaf containment is safe.
   if(!a.leaf&&b.leaf&&a.start<=b.start&&a.end>=b.end){a.owned=false;a.reason='contains individually owned props';}
   else if(a.leaf&&!b.leaf&&b.start<=a.start&&b.end>=a.end){b.owned=false;b.reason='contains individually owned props';}
   else{a.owned=false;b.owned=false;a.reason=b.reason='overlapping prop range';}
  }
  const hf4Owners=hf4Sorted.filter(r=>r.owned).flatMap(r=>r.slices.map(([start,end])=>({id:r.id,start,end}))).sort((a,b)=>a.start-b.start);
  const hf4Counts=Object.fromEntries(hf4Owners.map(r=>[r.id,0]));
  const hf4Inventory=hf4Candidates.map(({start,end,slices,...r})=>r);
  const chunks=[];
  for(const [key,indices] of map){
   const buffer=new Uint8Array(indices.length*30),view=new DataView(buffer.buffer);let off=0;
   for(const i of indices)for(let k=0;k<3;k++){
    const j=i+k*6;
    for(let n=0;n<3;n++){
     const v=Math.round(verts[j+n]*256);if(v<-32768||v>32767||!Number.isFinite(v))throw Error('Vertex out of bounds');
     view.setInt16(off+n*2,v,true);
    }
    for(let n=0;n<3;n++)buffer[off+6+n]=Math.round(Math.max(0,Math.min(1,verts[j+3+n]))*255);
    buffer[off+9]=verts.architecture?.get(i)||0;off+=10;
   }
   let raw='';for(let p=0;p<buffer.length;p+=16384)raw+=String.fromCharCode(...buffer.subarray(p,p+16384));
   await window.__nativeChunk(key,btoa(raw));
   const [cx,cz,kind]=key.split('_'),chunk={key,x:Number(cx),z:Number(cz),kind,triangles:indices.length};
   if(kind==='objects'){
    const spans=[];
    for(let j=0;j<indices.length;j++){
     const owner=owners.find(r=>indices[j]>=r.start&&indices[j]<r.end);
     if(!owner)continue;
     ownerCounts[owner.id]++;
     const last=spans.at(-1);
     if(last&&last[0]===owner.id&&last[1]+last[2]===j)last[2]++;
     else spans.push([owner.id,j,1]);
    }
    if(spans.length)chunk.aaa2Owners=spans;
    const propSpans=[];let pi=0;
    for(let j=0;j<indices.length;j++){
     while(pi<hf4Owners.length&&hf4Owners[pi].end<=indices[j])pi++;
     const owner=hf4Owners[pi];if(!owner||indices[j]<owner.start||indices[j]>=owner.end)continue;
     hf4Counts[owner.id]++;const last=propSpans.at(-1);
     if(last&&last[0]===owner.id&&last[1]+last[2]===j)last[2]++;else propSpans.push([owner.id,j,1]);
    }
    if(propSpans.length)chunk.hf4Owners=propSpans;
   }
   chunks.push(chunk);
  }
  const gridStep=.5, gridSize=Math.round(WORLD_EDGE*2/gridStep)+1, height=new Float32Array(gridSize*gridSize);
  for(let z=0;z<gridSize;z++)for(let x=0;x<gridSize;x++)height[z*gridSize+x]=terrain(x*gridStep-WORLD_EDGE,z*gridStep-WORLD_EDGE);
  const bytes=new Uint8Array(height.buffer);let heightRaw='';for(let p=0;p<bytes.length;p+=16384)heightRaw+=String.fromCharCode(...bytes.subarray(p,p+16384));
  await window.__nativeHeight(btoa(heightRaw));
  const names=[...ALDERWICK_DISCOVERIES.filter(a=>a.placed&&a.kind==='fountain').map(a=>[a.name,a.x,a.z]),...frontierLandmarks.map(a=>[a.name,a.x,a.z]),...FRONTIER.map(a=>[a.name,a.x,a.z]),...[
  ['Brickwright Workshop',-11.5,10.5],['Greywatch Keep',-11,-27],['Copperleaf Market',0,-13],['Alderwick',0,-2],['Barleyfield',7,8],['Silverbrook Crossing',15,-1.5],['Eastmere',26,5],['Briarwood',-25,12],['Frostpine Reach',0,-29],['Mossfen',0,25],['Rookgate',-22,10],['Windwhistle Fields',-15,21],['Starfall Rise',7,-22]].map(([n,x,z])=>[n,x*worldScale,z*worldScale])];
  const people=themedHubs.filter(s=>!s.townNew||s.townPlaced).map(s=>{const [name,role,intro,color,head,body]=questKeeper(s);return {id:s.hub,name,role,intro,color,head,body,x:s.x,z:s.z,gate:s.gate,quest:s.q,quests:(HUB_GROUPS.get(s.hub)||[s]).map(q=>q.q),personal:!!s.personal}});
  for(const m of MERCHANTS){const [name,role]=merchantKeeper(m);people.push({id:'merchant-'+m.id,name,role,intro:m.desc,color:m.c,body:'Canvas work vest',x:m.x,z:m.z,gate:m.id,quest:'',merchant:m.name})}
  people.push({id:'steward',name:'Alden',role:'Village steward',intro:'Welcome to Alderwick.',color:'#8b7954',head:"Wayfarer's hood",body:'Canvas work vest',x:-1.6*worldScale,z:2.1*worldScale,gate:'alderwick',quest:''});
  if(window.irlLoreEngine){for(const [i,t] of window.irlLoreEngine.C.travellers.entries()){let anchor=QUEST_SITES.find(s=>s.storyGate===t[0]);if(!anchor)continue;let p=null;for(let rad of [2.4,3.2,4.4,5.6]){for(let j=0;j<16;j++){let a=j*Math.PI/8,x=anchor.x+Math.cos(a)*rad,z=anchor.z+Math.sin(a)*rad;if(gateFor(x,z)===anchor.gate&&!overlaps(x,z,.55)&&Math.abs(x-riverCenter(z))>riverWidth+.6&&!themedHubs.some(h=>Math.hypot(x-h.x,z-h.z)<1.6)){p={x,z};break}}if(p)break}if(p)people.push({id:'lore-traveller-'+i,name:t[1],role:'Mysterious traveller',intro:t[3],color:'#b49361',head:"Wayfarer's hood",body:"Harbour master's coat",...p,gate:anchor.gate,quest:'',loreAct:i})}}
  const curiosities=ALDERWICK_DISCOVERIES.map(a=>({...a,placed:!!a.placed}));
  const missing=curiosities.filter(a=>!a.placed);
  const roomData=rooms.map(r=>({id:r.id,name:r.name,type:r.type,x:r.x,z:r.z,w:r.w,d:r.d,door:r.door,gate:r.gate}));
  const roomEngine=window.irlInteriorFactory({T,scene:new T.Scene(),renderer:{capabilities:{getMaxAnisotropy:()=>1}},invalidate:()=>{}});
  let floors=0,interiorDetails=0,unreachable=0;
  for(let i=0;i<roomData.length;i++){
   const r=roomData[i];r.plans=[];
   for(let f=0;f<window.irlInteriorPlan.bounds(r).floors;f++){
    const p=window.irlInteriorPlan.plan(r,f,0,{}),check=window.irlInteriorPlan.validate(p);
    if(!check.spawn||!check.npc||check.unreachable.length){unreachable+=check.unreachable.length;console.warn('Original interior navigation warning',r.id,f,check)}
    const a=roomEngine.nativeBuild({...r,x:0,z:0,floor:0},p);
    a.root.name='Interior';for(let j=0;j<a.doorMeshes.length;j++)a.doorMeshes[j].name='door-pivot-'+j;
    for(const n of a.anim){if(n.kind==='dust')n.m.removeFromParent()}
    const bytes=await new GLTFExporter().parseAsync(a.root,{binary:true,onlyVisible:false});
    const file='interior_'+i+'_'+f+'.glb.gz';let raw='';const b=new Uint8Array(bytes);for(let n=0;n<b.length;n+=16384)raw+=String.fromCharCode(...b.subarray(n,n+16384));
    await window.__nativeBinary(file,btoa(raw));r.plans.push({...p,file,validation:check,hf3OwnershipVersion:1});
    a.root.traverse(n=>{if(n.geometry)n.geometry.dispose()});
    floors++;interiorDetails+=p.spots.length;
   }
  }
  // HD10: native map image is a source-derived terrain base, not a rescaled screenshot.
  const atlasSize=2048,atlas=document.createElement('canvas');atlas.width=atlas.height=atlasSize;const ctx=atlas.getContext('2d'),img=ctx.createImageData(atlasSize,atlasSize);
  const reliefStep=WORLD_EDGE*2/atlasSize;
  for(let z=0;z<atlasSize;z++)for(let x=0;x<atlasSize;x++){
   const u=(x+.5)/atlasSize*WORLD_EDGE*2-WORLD_EDGE,v=(z+.5)/atlasSize*WORLD_EDGE*2-WORLD_EDGE;
   const wet=Math.abs(u-riverCenter(v))<riverWidth,road=roadInfo(u,v).distance<0,g=gateFor(u,v),pal=biomeGround[g]||grasses;
   const height=terrain(u,v),slope=terrain(u-reliefStep*2,v-reliefStep*2)-height;
   const c=hex(wet?'#56848e':road?'#b8a17c':pal[0]);
   const sh=wet?1.0:Math.max(.74,Math.min(1.18,.94+.045*Math.sin(u*.32+v*.19)+.035*height+Math.max(-.12,Math.min(.12,slope*.9))));
   const i=(z*atlasSize+x)*4;for(let k=0;k<3;k++)img.data[i+k]=Math.round(Math.max(0,Math.min(1,c[k]*sh))*255);img.data[i+3]=255;
  }
  ctx.putImageData(img,0,0);const scale=atlasSize/(WORLD_EDGE*2),pix=n=>(n+WORLD_EDGE)*scale;
  for(const o of mapObjects){ctx.fillStyle=o.c||'#a7a78a';if(o.r!==undefined){ctx.beginPath();ctx.arc(pix(o.x),pix(o.z),Math.max(1,o.r*scale),0,Math.PI*2);ctx.fill()}else{ctx.fillRect(pix(o.x-o.w/2),pix(o.z-o.d/2),o.w*scale,o.d*scale)}}
  // Region outlines are generated from the exact gate function.
  ctx.strokeStyle='#d5c59a';ctx.globalAlpha=.66;ctx.lineWidth=2;ctx.beginPath();
  for(let z=-WORLD_EDGE;z<WORLD_EDGE;z+=.5)for(let x=-WORLD_EDGE;x<WORLD_EDGE;x+=.5){
   const g=gateFor(x,z);if(g!==gateFor(x+.5,z)){ctx.moveTo(pix(x+.25),pix(z-.25));ctx.lineTo(pix(x+.25),pix(z+.25))}
   if(g!==gateFor(x,z+.5)){ctx.moveTo(pix(x-.25),pix(z+.25));ctx.lineTo(pix(x+.25),pix(z+.25))}
  }ctx.stroke();ctx.globalAlpha=1;
  await window.__nativeAtlas(atlas.toDataURL('image/png').split(',')[1]);
  await window.__nativeMeta({edge:WORLD_EDGE,playEdge:WORLD_PLAY_EDGE,scale:worldScale,riverWidth,bridgeZ,gridStep,gridSize,chunkSize,chunks,triangles,aaa2Owners:ownerCounts,aaa2Pilot:pilotIds,hf2Inventory,hf4Version:4,hf4Inventory,hf4Counts,regions:REGION_DATA,landmarks:names,curiosities,rooms:roomData,people,questSites:QUEST_SITES.map(s=>({q:s.q,hub:s.hub,x:s.x,z:s.z,gate:s.gate,placed:!s.townNew||!!s.townPlaced})),colliders:solid,mapObjects,districts,publicGreens,frontierLandmarks,frontier:FRONTIER,hubStructures,groundLinks,accessGates,lanterns,chimneys,fountains:fountainSites,artisanSites,artisanBunting,natureCells:Object.keys(natureCells),boss:BOSS_SITE,counts:{rooms:roomData.length,people:people.length,curiosities:curiosities.length,placedCuriosities:curiosities.length-missing.length,regions:REGION_DATA.length,questSites:QUEST_SITES.length,props:mapObjects.length,triangles,natureInstances:nature.nativePoints.length,natureTemplates:Object.keys(templates).length,floors,interiorDetails,unreachable}});
  window.__nativeDone=true;
 }catch(e){window.__nativeError=String(e.stack||e);console.error(e)}
})();
return;
`;
const server=http.createServer(async(req,res)=>{try{
 const u=new URL(req.url,'http://localhost');const threeRoute=u.pathname.startsWith('/__native_three/');
 const base=threeRoute?path.resolve('node_modules/three'):source;
 const file=path.resolve(base,'.'+(threeRoute?u.pathname.slice('/__native_three'.length):u.pathname==='/'?'/index.html':decodeURIComponent(u.pathname)));
 if(!file.startsWith(base+path.sep)){res.writeHead(403);res.end();return}
 let bytes=await fs.readFile(file);if(threeRoute&&file.endsWith('.js'))bytes=Buffer.from(bytes.toString().replace(/from ['"]three['"]/g,"from '/__native_three/build/three.module.js'"));
 if(u.pathname==='/world-start.js')bytes=Buffer.from("(async()=>{for(const src of ['./interior-v54.js','./nature-v40.js'])await new Promise((ok,no)=>{const s=document.createElement('script');s.src=src;s.onload=ok;s.onerror=no;document.body.append(s)});const s=document.createElement('script');s.src='./world-v8.js';document.body.append(s)})();");
 if(u.pathname==='/nature-v40.js')bytes=Buffer.from(bytes.toString().replace('return {update,loadPhotos:', 'return {nativeParts:parts,nativePoints:all,nativeTint:tintFor,update,loadPhotos:'));
 if(u.pathname==='/interior-v54.js'){
  let js=bytes.toString();
  const patch=(a,b)=>{if(!js.includes(a))throw Error('Cottage source anchor '+a);js=js.replace(a,b)};
  patch('return {show,hide,update,load,','return {nativeBuild:build,show,hide,update,load,');
  patch('const batches=new Map(),sections=new Map(),anim=[],lightPoints=[],solids=[];','const batches=new Map(),sections=new Map(),anim=[],lightPoints=[],solids=[];let nativeHomePart="",nativeArtistPart="",nativeTablePart="";');
  patch("rz=0){g.rotateX(rx);g.rotateY(ry);g.rotateZ(rz);g.translate(x,y,z);","rz=0){if(r.type==='player-home'&&nativeHomePart)part='home-slot-'+nativeHomePart;else if(nativeArtistPart)part=nativeArtistPart;g.rotateX(rx);g.rotateY(ry);g.rotateZ(rz);g.translate(x,y,z);");
  patch('let rug=cloth(p.home.rug','nativeHomePart="rug";let rug=cloth(p.home.rug');
  patch('function furniture(a){','nativeHomePart="";function furniture(a){');
  patch("for(let a of p.items){let scanned=r.type!=='player-home'&&scanObject(a);if(scanned)root.add(scanned);else furniture(a)}","for(let [nativeIndex,a] of p.items.entries()){let scanned=r.type!=='player-home'&&scanObject(a);if(scanned){scanned.name='hf3-scan-'+a.kind+'-'+nativeIndex;root.add(scanned)}else {nativeHomePart=({bed:'bed',hearth:'hearth',table:'table',books:'shelf',shelf:'shelf'})[a.kind]||'';nativeArtistPart=['chair','barrel','chest','bench'].includes(a.kind)?'hf-artist-'+a.kind+'-'+nativeIndex+'-'+(a.turn?1:0):'';nativeTablePart=r.type!=='player-home'&&['table','desk','map','workbench','lab'].includes(a.kind)?'hf-artist-tablebase-'+nativeIndex+'-'+(a.turn?1:0):'';furniture(a);nativeArtistPart='';nativeHomePart='';nativeTablePart=''}}");
  patch("legs();if(kind==='desk'||kind==='map'){","nativeArtistPart=nativeTablePart;legs();nativeArtistPart='';if(kind==='desk'||kind==='map'){");
  patch("if(a.kind==='chandelier'){cyl(a.x,2.47","if(a.kind==='chandelier'){nativeHomePart='lamp';cyl(a.x,2.47");
  patch("):fire)}}else if(a.kind==='window')","):fire)}nativeHomePart=''}else if(a.kind==='window')");
  bytes=Buffer.from(js);
 }
 if(u.pathname==='/world-v8.js')bytes=Buffer.from(hf4Source(original).replace(anchor,anchor+'\n'+capture));
 const mime=file.endsWith('.html')?'text/html; charset=utf-8':file.endsWith('.js')?'application/javascript':file.endsWith('.json')?'application/json':'application/octet-stream';
 res.writeHead(200,{'Content-Type':mime,'Cache-Control':'no-store'});res.end(bytes)
 }catch(e){res.writeHead(404);res.end()}});
await new Promise(r=>server.listen(0,'127.0.0.1',r));
const origin='http://127.0.0.1:'+server.address().port;
const browser=await chromium.launch({headless:true,args:['--enable-webgl','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']});
try{
 const page=await browser.newPage({viewport:{width:1440,height:900},serviceWorkers:'block'});
 await page.addInitScript(mode=>{window.__nativeCatalogOnly=mode},catalogOnly);
 await page.route('**/*',r=>r.request().url().startsWith(origin)?r.continue():r.abort());
 page.on('pageerror',e=>console.error('Browser error:',e.message));
 page.on('console',m=>{if(m.type()==='error')console.error(m.text())});
 await page.exposeFunction('__nativeChunk',async(key,b64)=>{if(!/^-?\d+_-?\d+_(ground|objects|water)$/.test(key))throw Error(key);await fs.writeFile(path.join(output,'chunk_'+key+'.bin.gz'),gzipSync(Buffer.from(b64,'base64'),{level:6}))});
 await page.exposeFunction('__nativeHeight',async b64=>fs.writeFile(path.join(output,'world.heights.gz'),gzipSync(Buffer.from(b64,'base64'))));
 await page.exposeFunction('__nativeAtlas',async b64=>fs.writeFile(path.join(output,'atlas.png'),Buffer.from(b64,'base64')));
 await page.exposeFunction('__nativeJson',async(name,data)=>{if(!/^nature_[a-z0-9_-]+\.json\.gz$/.test(name))throw Error(name);await fs.writeFile(path.join(output,name),gzipSync(JSON.stringify(data),{level:6}))});
 await page.exposeFunction('__nativeImage',async(name,b64)=>{if(!/^(nature_texture_\d+|surface_materials|surface_architecture)\.png$/.test(name))throw Error(name);await fs.writeFile(path.join(output,name),Buffer.from(b64,'base64'))});
 await page.exposeFunction('__nativeBinary',async(name,b64)=>{if(!/^interior_\d+_\d+\.glb\.gz$/.test(name))throw Error(name);await fs.writeFile(path.join(output,name),gzipSync(Buffer.from(b64,'base64'),{level:6}))});
 await page.exposeFunction('__nativeHomeBinary',async(name,b64)=>{if(!/^cottage_\d+_[0-3]\.glb\.gz$/.test(name))throw Error(name);await fs.mkdir('native/data',{recursive:true});await fs.writeFile(path.join('native/data',name),gzipSync(Buffer.from(b64,'base64'),{level:6}))});
 await page.exposeFunction('__nativeGearPack',async(slot,records)=>{
  if(!['weapon','shield','head','neck','ring','tool','ammo'].includes(slot))throw Error('Invalid gear slot');
  const chunks=[],index={};let offset=0;
  for(const r of records){const raw=Buffer.from(r.encoded,'base64');if(raw.length!==r.count*9)throw Error('Gear data length '+r.name+': '+raw.length+' vs '+r.count*9);const bytes=gzipSync(raw,{level:6});index[r.name]={slot,offset,length:bytes.length,count:r.count,design:r.design};chunks.push(bytes);offset+=bytes.length}
  await fs.mkdir('native/data',{recursive:true});await fs.writeFile('native/data/gear-'+slot+'.bin',Buffer.concat(chunks));
  console.log('SOURCE GEAR',slot,records.length,offset);
  return index;
 });
 await page.exposeFunction('__nativeItemAtlas',async b64=>{await fs.mkdir('native/data',{recursive:true});await fs.writeFile('native/data/item-icons.png',Buffer.from(b64,'base64'))});
 await page.exposeFunction('__nativeCatalog',async(catalogue,fixtures)=>{catalogue.sourceRevision=revision;fixtures.sourceRevision=revision;await fs.mkdir('native/data',{recursive:true});await fs.writeFile('native/data/catalog.json',JSON.stringify(catalogue));await fs.writeFile('native/data/rule_fixtures.json',JSON.stringify(fixtures));console.log('GAMEPLAY CATALOGUE',JSON.stringify({quests:Object.keys(catalogue.quests).length,items:Object.keys(catalogue.items).length,daily:catalogue.dailyCatalogue.length,lore:catalogue.lore.clues.length,fixtures:Object.values(fixtures).filter(Array.isArray).reduce((n,a)=>n+a.length,0)}))});
 await page.exposeFunction('__nativeMeta',async meta=>{meta.sourceRevision=revision;meta.exportVersion=exportVersion;await fs.writeFile(path.join(output,'world.json'),JSON.stringify(meta));console.log('WORLD COVERAGE',JSON.stringify(meta.counts));if(meta.counts.placedCuriosities!==meta.counts.curiosities)console.warn('Unplaced source curiosities:',meta.curiosities.filter(x=>!x.placed).map(x=>x.id));if(meta.counts.regions<13||meta.counts.rooms<20||meta.counts.curiosities<20||meta.triangles<100000||meta.counts.floors<meta.counts.rooms||meta.counts.natureInstances<1000)throw Error('Incomplete source export')});
 await page.goto(origin,{waitUntil:'domcontentloaded',timeout:120000});
 await page.waitForFunction(()=>window.__nativeDone||window.__nativeError,{},{timeout:420000});
 const err=await page.evaluate(()=>window.__nativeError);if(err)throw Error(err);
 if(!catalogOnly)await pruneOrphanImports(output);
}finally{await browser.close();server.close()}
