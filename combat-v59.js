/* v59: persistent combat progression, no real-life XP mutations. */
(function(w){'use strict';
const C=w.irlEnemyCatalog,R=w.irlCombatRules;
if(!C||!R)return;
const rows=[
['alderwick-0','Bristle and tusk','Boarhide clasp','A boar driven from its usual feeding ground. Give it space.','wildlife','A trail of churned earth','charge'],
['alderwick-1','Binding straw','Harvest ward','An abandoned field guardian still obeys an obsolete watch order.','curse','The broken scarecrow','sweep'],
['alderwick-2','Moss resin','Mossbound ring','A colony of living moss feeds on leaking Echoes.','wildlife','The walking moss','split'],
['barleyfield-0','Ember seed','Imp talisman','A mischievous spirit nesting in abandoned grain stores.','curse','The missing grain','lunge'],
['barleyfield-1','Field rat whisker','Granary charm','An unusually large scavenger adapted to grain stores.','wildlife','Tracks in the granary','bite'],
['barleyfield-2','Wicker fibre','Woven guard','A woven sentinel guarding crops long since harvested.','curse','The endless watch','sweep'],
['market-0','Stolen trade token','Cutpurse buckle','A former toll collector preying on travellers outside the market.','human','The stolen toll','parry'],
['market-1','Tarnished brass hinge','Treasury brooch','A storage chest animated by a corrupted ownership register.','curse','The wandering treasury','bite'],
['market-2','Cursed doubloon','Merchant’s coin purse','A trader whose name was erased from his own ledger. His cursed coins bind him to a ruined account.','curse','The price of greed','bolt'],
['briarwood-0','Wolf fur','Antlerwatch clasp','A territorial wolf whose hunting routes cross an old trade trail.','wildlife','The woodland crossing','pack'],
['briarwood-1','Thorn silk','Thornweave ring','A thorn-backed crawler nesting beneath the forest canopy.','wildlife','The thorn nest','venom'],
['briarwood-2','Echo dust','Woodland keepsake','A refugee’s memory caught in an ancient tree.','curse','A name beneath the roots','bolt'],
['eastmere-0','River scale','Silverbrook lure','A river predator nesting beside the abandoned ford.','wildlife','The river crossing','lunge'],
['eastmere-1','Waterlogged sailcloth','Sailor’s token','A drowned courier still searching for a lost dispatch.','curse','The last dispatch','sweep'],
['eastmere-2','Crab shell','Shellguard ring','A territorial armoured crustacean living near the ford.','wildlife','The shellbank','armor'],
['mossfen-0','Bog secretion','Reedwatch charm','A large leech that follows vibrations in the mud.','wildlife','The reedbank','venom'],
['mossfen-1','Marsh pigment','Hag’s pendant','A former keeper of the peat archive twisted by its buried Echoes.','curse','The buried petition','bolt'],
['mossfen-2','Spore fibre','Mycelial ring','A fungal colony growing over abandoned survey stakes.','wildlife','The spore trail','spores'],
['frostpine-0','Frost fur','Winter clasp','A wolf adapted to the highland snow.','wildlife','Tracks in the frost','pack'],
['frostpine-1','Glacial shard','Glacial ring','An elemental formed near the observatory’s abandoned experiments.','curse','The frozen signal','frost'],
['frostpine-2','Frozen echo','Winter memory charm','An observer whose last recorded hour refuses to end.','curse','The unchanging hour','bolt'],
['greywatch-0','Blackened rivet','Broken oath signet','An old warden still defending a command he no longer understands.','curse','The knight who forgot his oath','parry'],
['greywatch-1','Carved stone chip','Gargoyle pendant','A carved watch beast awakened by a damaged ward.','curse','The silent watch','charge'],
['greywatch-2','Frayed bowstring','Warden’s arrow charm','An archer bound to the keep’s obsolete muster.','curse','The lost company','bolt'],
['brickwright-0','Baked clay fragment','Claymaker charm','An unfinished helper construct looking for instructions.','curse','The unfinished helper','lunge'],
['brickwright-1','Clockwork spring','Clockwork signet','A maintenance machine whose patrol has lost its purpose.','curse','The broken schedule','venom'],
['brickwright-2','Foundry cog','Artificer’s token','A damaged construct repeatedly attempting to repair itself.','curse','The endless repair','armor'],
['amber-0','Amber antler shed','Autumn clasp','A stag displaced by the grove’s endless season.','wildlife','The amber trail','charge'],
['amber-1','Living bark','Open-leaf ring','A wraith formed from an orchard that was never allowed to change.','curse','The orchard’s guardian','roots'],
['amber-2','Ember fur','Foxfire charm','A quick forest fox drawn to unusually warm roots.','wildlife','The glowing tracks','lunge'],
['crown-0','Storm crystal','Astral compass','A living discharge from the central observatory.','curse','The broken mirror','bolt'],
['crown-1','Crystal plate','Mirror signet','An instrument sentinel that mistakes visitors for faults.','curse','The last calibration','armor'],
['crown-2','Drake scale','Highland drake charm','A territorial drake nesting beyond the old summit roads.','wildlife','Wings above the summit','sweep'],
['tide-0','Reef tooth','Reef pendant','A coastal predator attracted by old shipwrecks.','wildlife','The reef passage','lunge'],
['tide-1','Spectral cordage','Exile fleet token','A sailor bound to the flagship’s final order.','curse','The unreturned crew','parry'],
['tide-2','Storm serpent scale','Stormglass ring','A sea creature living where the old signal reached the water.','wildlife','The stormglass trail','bolt'],
['verdant-0','Bloom nectar','Petal ward','A carnivorous plant grown beyond the garden’s original boundaries.','wildlife','The overgrown path','bite'],
['verdant-1','Hornet chitin','Amberwing charm','A territorial insect drawn to the living cathedral.','wildlife','The hornet colony','venom'],
['verdant-2','Vine tendril','Garden limiter','A living construct whose growth control was removed.','curse','The missing limiter','roots']
];
const D=Object.fromEntries(rows.map(([id,material,unique,lore,type,title,mechanic])=>[id,{material,unique,lore,type,title,mechanic}]));
const bosses=Object.fromEntries(C.regions.map(r=>[r.boss.id,{type:'boss',lore:'A regional guardian tied to the history of the Great Stillness.',title:'Secure '+r.lair}]));
Object.assign(D,bosses);
const day=now=>new Date(now).toISOString().slice(0,10),num=v=>Math.max(0,Math.floor(Number(v)||0)),obj=v=>v&&typeof v==='object'&&!Array.isArray(v)?v:{},known=(s,n)=>!!(s.collection?.includes(n)||s.inventory?.[n]),byId=Object.fromEntries(C.all.map(d=>[d.id,d]));
const legends=[
{id:'moonlit-stag',name:'The Moonlit Stag',gate:'briarwood',base:'amber-0',require:'A Catalogue of Small Lives',type:'observe',reward:'Moonlit antler keepsake',color:'#b8c5c0',glow:'#d6f1dc',clue:'Silver hair is caught on a branch near the old refuge. Follow three peaceful sightings; no combat is required.',stages:['A pale silhouette pauses near the trail. The grass bears no sign of damage.','The stag leaves a trail of silver hair and leads towards a hidden clearing.','The stag bows its head. Beyond it lies the refuge marker, an open door carved into stone.']},
{id:'ninth-bell',name:'The Knight of the Ninth Bell',gate:'greywatch',base:'greywatch-0',require:'The Missing Muster',type:'duel',reward:'Ninth Bell oath ring',color:'#3d4b5a',glow:'#dbbc89',clue:'A marginal note in the recovered muster mentions a warden who answered a ninth bell. His challenge is honourable, not an execution.'},
{id:'wandering-treasury',name:'The Wandering Treasury',gate:'market',base:'market-1',require:'A Price for a Name',type:'duel',reward:'Wandering Treasury coin',color:'#6e593a',glow:'#dbbd72',clue:'A recovered tariff describes a chest that never stayed at the same stall. Find its hidden trading mark and break the final ownership curse.'}
];
const legendById=Object.fromEntries(legends.map(x=>[x.id,x]));
function legendStatus(s,id){let l=legendById[id],c=s.combatV56||{};if(!l)return 'unknown';if(c.legends?.[id]?.resolved)return 'resolved';if(!(s.questCompletions?.[l.require]||Number(s.quests?.[l.require])>=1)||l.type==='duel'&&!Number(c.kills?.[l.base]))return 'locked';return 'active'}
function legendStage(s,id){return Math.max(0,Math.min(2,num(s.combatV56?.legends?.[id]?.stage)))}
function observeLegend(s,id,stage){let l=legendById[id];if(!l||l.type!=='observe'||legendStatus(s,id)!=='active'||legendStage(s,id)!==stage)return null;let c=state(s),r=c.legends[id]={stage:stage+1,resolved:stage===2};if(r.resolved){s.inventory[l.reward]=num(s.inventory[l.reward])+1;if(!s.collection.includes(l.reward))s.collection.push(l.reward);}return {resolved:r.resolved,body:l.stages[stage],reward:r.resolved?l.reward:null};}
function state(s,max=9999){const c=R.normalize(s,s.combatV56?max:Math.min(max,41));c.ledger=Array.isArray(c.ledger)?c.ledger:[];c.cleared=obj(c.cleared);c.respawn=obj(c.respawn);c.bounties=obj(c.bounties);c.mastery=obj(c.mastery);c.studied=obj(c.studied);c.rareKills=obj(c.rareKills);c.legends=obj(c.legends);c.lootDay=obj(c.lootDay);c.lootFound=obj(c.lootFound);c.seq=num(c.seq);return c}
function migrate(s,max){const had=!!s.combatV56,c=state(s,max);if(!had)c.hp=max;if(c.epoch59===2)return false;
for(const d of C.all){const m=s.milestones?.['combat:'+d.id],rare=s.milestones?.['combat:'+d.id+':rare'];let normal=!!(c.claims[d.id]||m||known(s,d.reward)||d.boss&&s.bossVictories?.[d.id]),r=!!(c.claims[d.id+':rare']||rare||known(s,'Rare '+d.reward));if(normal||r||num(c.kills[d.id])){c.seen[d.id]=true;c.kills[d.id]=Math.max(num(c.kills[d.id]),Number(normal)+Number(r),1);if(r){c.rareKills[d.id]=Math.max(1,num(c.rareKills[d.id]));c.claims[d.id+':rare']=true;if(!d.boss&&D[d.id].type!=='wildlife')c.cleared[d.id]=true;}if(normal){c.claims[d.id]=true;if(d.boss){s.bossVictories=obj(s.bossVictories);s.bossVictories[d.id]=true;}else if(D[d.id].type!=='wildlife')c.cleared[d.id]=true;}if(!normal&&!r&&num(c.kills[d.id])){c.claims[d.id]=true;if(d.boss){s.bossVictories=obj(s.bossVictories);s.bossVictories[d.id]=true;}else if(D[d.id].type!=='wildlife')c.cleared[d.id]=true;}}}
c.epoch59=2;return true}
function status(s,id,now=Date.now()){if(id.startsWith('legend:'))return legendStatus(s,id.slice(7));let c=s.combatV56||{},d=byId[id.replace(/-rare$/,'')];if(!d)return 'unknown';if(d.boss)return s.bossVictories?.[id]?'memory':'active';if(c.cleared?.[id])return 'cleared';if(Number(c.respawn?.[id])>now)return 'recovering';if(id.endsWith('-rare')&&!Number(c.kills?.[d.id]))return 'hidden';return 'active'}
function secure(s,gate){let r=C.regions.find(r=>r.gate===gate);if(!r)return {done:0,total:0,secured:false};let c=s.combatV56||{},done=r.enemies.filter(d=>num(c.kills?.[d.id])>0).length+Number(!!s.bossVictories?.[r.boss.id]);return {done,total:4,secured:done===4}}
function register(items){let add=i=>{if(!items.some(x=>x.n===i.n))items.push(i)};for(const d of C.all){let a=D[d.id];if(!d.boss){add({n:a.material,s:'material',l:1,r:1,c:d.color,v:0,b:0,gate:d.gate,rewardOnly:true,design:'ore'});add({n:a.unique,s:'ring',l:1,r:2,c:d.glow,v:0,b:0,gate:d.gate,rewardOnly:true,combatPower:Math.ceil(d.lv*.3),design:'gemring'});add({n:'Rare '+d.reward,s:'material',l:1,r:2,c:d.glow,v:0,b:0,gate:d.gate,rewardOnly:true,design:'talisman'});}}
for(const r of C.regions)add({n:'Warden seal · '+r.gate,s:'material',l:1,r:2,c:r.boss.glow,v:0,b:0,rewardOnly:true,gate:r.gate,design:'talisman'});
for(const l of legends)add({n:l.reward,s:'ring',l:1,r:3,c:l.glow,v:0,b:0,gate:l.gate,rewardOnly:true,design:'gemring',combatPower:8});
add({n:'Trail provisions',s:'food',l:1,r:0,c:'#b58b57',v:18,b:0,gate:'alderwick',design:'bread',heal:15});add({n:'Restorative draught',s:'food',l:1,r:1,c:'#7dbca2',v:45,b:0,gate:'alderwick',design:'potion',heal:32,rewardOnly:true});
}
function allocate(s,site,mode,now=Date.now()){if(site.def.boss&&w.irlBossGate66&&!w.irlBossGate66(site.gate||site.def.gate,s).allowed)return null;const c=state(s);return {id:'v59-'+(++c.seq)+'-'+Math.floor(now).toString(36),site:site.id,def:site.def.id,mode:mode.id,start:now,damage:0,food:0,guards:0,dodges:0,practice:!!site.practice,rare:!!site.rare,legend:site.legend||null}}
function finish(s,e,run,now=Date.now(),rng=Math.random){const c=state(s),d=e.def,a=D[d.id];if(d.boss&&w.irlBossGate66&&!w.irlBossGate66(d.gate,s).allowed)return null;if(!run||run.practice&&!c.kills[d.id]||run.def!==d.id||run.mode!==e.mode.id||run.rare!==!!e.rare||c.ledger.some(x=>x.id===run.id)||run.finished||e.hp>0||run.site!==e.site?.id||!run.practice&&!d.boss&&status(s,run.site,now)!=='active'||run.legend&&(legendStatus(s,run.legend)!=='active'||legendById[run.legend]?.base!==d.id||!e.rare))return null;
run.finished=true;const old=num(c.kills[d.id]),first=!c.claims[d.id+(e.rare&&!d.boss?':rare':'')]&&!(d.boss&&s.bossVictories?.[d.id]);if(run.practice&&!d.boss)c.claims[d.id+(e.rare?':rare':'')]=true;let result=R.claim(s,d,e.mode,e.rare);c.studied[d.id]=true;if(e.rare)c.rareKills[d.id]=num(c.rareKills[d.id])+1;
const mastery=run.food===0&&run.damage<=Math.max(3,Math.floor(d.atk*.75))&&(run.guards+run.dodges>0);if(mastery)c.mastery[d.id]=true;
let loot=[],coins=result.coins||0;if(result.item)loot.push([result.item,1]);if(result.challenge)loot.push([result.challenge,1]);
let today=day(now);if(c.lootDay.date!==today)c.lootDay={date:today,count:0};let eligible=!run.practice&&(first||(!d.boss&&c.lootDay.count<12));
if(!d.boss&&eligible){let count=a.type==='wildlife'?1+(rng()<.35?1:0)+(e.rare?1:0):3+(e.rare?1:0);loot.push([a.material,count]);if(!known(s,a.unique)&&rng()<(e.rare?.35:.15))loot.push([a.unique,1]);if(!first)coins=Math.max(2,Math.floor(d.lv*.7));c.lootDay.count=num(c.lootDay.count)+1;}
if(run.legend){let l=legendById[run.legend];c.legends[l.id]={resolved:true,stage:3};loot.push([l.reward,1]);coins+=20;}else if(!run.practice&&!d.boss){let key=e.site?.id||run.site||d.id;if(a.type==='wildlife')c.respawn[key]=now+(e.rare?90:30)*60000;else{c.cleared[key]=true;c.cleared[d.id]=true;}}
s.inventory=obj(s.inventory);s.collection=Array.isArray(s.collection)?s.collection:[];s.coins=num(s.coins)+coins;
for(const [n,k] of loot){s.inventory[n]=num(s.inventory[n])+k;if(!s.collection.includes(n))s.collection.push(n);c.lootFound[d.id]=obj(c.lootFound[d.id]);c.lootFound[d.id][n]=num(c.lootFound[d.id][n])+k;}
let record={id:run.id,def:d.id,name:d.name,gate:d.gate,mode:e.mode.name,t:new Date(now).toISOString(),duration:Math.max(0,Math.round((now-run.start)/1000)),damage:num(run.damage),food:num(run.food),coins,loot,first:result.first,rare:!!e.rare,practice:!!run.practice,legend:run.legend,mastery};
c.ledger.unshift(record);return {record,first:result.first,challenge:result.challenge,item:result.item,coins,loot,mastery,secured:secure(s,d.gate).secured}}
function history(s){if(!s.combatV56)return [];let c=state(s),events=c.ledger.map(r=>({kind:r.def.endsWith('-boss')||r.def==='alderstone'?'boss':'combat',name:r.name,t:r.t,detail:[r.mode,r.rare?'Rare encounter':r.practice?'Rematch':'Victory',r.duration+'s',r.damage+' damage received',r.coins+' gp',...(r.loot||[]).map(([n,k])=>k+' × '+n)].join(' · ')}));let counts={};for(const r of c.ledger)counts[r.def]=(counts[r.def]||0)+1;for(const d of C.all){let n=num(c.kills[d.id])-num(counts[d.id]);if(n>0){let m=s.milestones?.['combat:'+d.id]||s.milestones?.['combat:'+d.id+':rare'];events.push({kind:d.boss?'boss':'combat',name:d.name,t:m?.t||null,detail:n+' earlier '+(n===1?'victory':'victories')+' · recovered from previous combat records'});}}return events}
function bounty(s,d,action){let c=state(s),a=D[d.id];if(!a||d.boss)return null;let b=c.bounties[d.id]||{};if(action==='accept'&&!b.accepted){b.accepted=true;c.bounties[d.id]=b;return b}if(action==='claim'&&b.accepted&&!b.claimed&&num(c.kills[d.id])>0){b.claimed=true;let gp=12+d.lv;s.coins=num(s.coins)+gp;return {gp,title:a.title}}return null}
function claimRegion(s,g){let c=state(s),key='region:'+g;if(!secure(s,g).secured||c.bounties[key]?.claimed)return null;c.bounties[key]={claimed:true};let n='Warden seal · '+g;let gp=40+C.regions.find(r=>r.gate===g).lv;s.coins=num(s.coins)+gp;s.inventory[n]=num(s.inventory[n])+1;if(!s.collection.includes(n))s.collection.push(n);return {n,gp}}
function craft(s,id){let c=state(s),a=D[id];if(!a||a.type==='boss'||num(s.inventory?.[a.material])<3||known(s,a.unique))return false;s.inventory[a.material]-=3;s.inventory[a.unique]=1;if(!s.collection.includes(a.unique))s.collection.push(a.unique);return true}
function salvage(s,id){let a=D[id];if(!a||a.type==='boss')return 0;let count=num(s.inventory?.[a.material]),reserve=known(s,a.unique)?0:3;if(count<=reserve)return 0;s.inventory[a.material]--;let gp=Math.max(1,Math.floor(byId[id].lv*.08));s.coins=num(s.coins)+gp;return gp}
function healValue(stats,item){return Math.round((item?.heal||stats.heal+Math.floor((item?.l||0)*.35))*(1+(stats.fx?.heal||0)))}
function consume(s,stats,item){let c=state(s,stats.max);if(!item||item.s!=='food'||!num(s.inventory?.[item.n])||c.hp>=stats.max)return 0;let amt=Math.min(stats.max-c.hp,healValue(stats,item));s.inventory[item.n]--;c.hp+=amt;return amt}
w.irlCombat59={D,byId,state,migrate,register,status,secure,allocate,finish,history,bounty,claimRegion,craft,salvage,healValue,consume,legends,legendById,legendStatus,legendStage,observeLegend};
})(window);
