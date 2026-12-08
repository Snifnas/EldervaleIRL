// FC2 regional arena: server owns HP, turn, revision, eligibility and outcome.
// FC1 practice is deliberately independent and never writes an account.
import {actions,opponents as practiceOpponents,openArena as practice} from "./mobile-combat-fc1.mjs";
import {appearanceKey,skinRarity,skinThumbnail,skinForBoss} from "./shared/skins/wardrobe.mjs";
const labels={strike:"Quick attack incoming. Guard or trade damage.",heavy:"Heavy blow incoming. Evade to open a riposte.",guard:"Enemy guard raised. Heavy strike breaks it.",feint:"Feint incoming. Guard instead of evading.",recover:"Enemy is exposed. Attack or recover stamina."};
const help={light:"9 damage · +1 stamina",heavy:"19 damage · 3 stamina",guard:"Reduce damage and parry quick attacks",evade:"Avoid strikes · 2 stamina",riposte:"24 damage · opening required",rest:"Restore up to 4 stamina · no defence"};
const terminal={victory:"Victory",defeat:"Defeated",draw:"Draw",retreated:"Retreated / expired"};
export function rewardLines(receipt){if(!receipt)return ["No reward receipt for this earlier encounter."];if(receipt.first!==true)return ["Rematch complete · no additional gold, loot or XP."];return ["+"+receipt.coins+" GP",receipt.item, ...(receipt.skin==="ice-warrior"?["Skin unlocked: Ice Warrior"]:[]),"No combat XP"].filter(Boolean);}
export function opponentReward(row){return row.won?"Previously defeated · reward-free rematch":row.allowed?"First victory: "+row.firstGP+" GP + "+row.reward:null;}
export function commandArgs(op,state,id=null,action=null,request=null){
 return {p_op:op,p_creature:id,p_session:state?.session??null,p_revision:state?.revision??0,p_request:request,p_action:action};
}
export function actionCost(s,key){return key==="evade"?(s?.profile?.evadeCost??2):actions[key]?.cost??Infinity;}
export function actionReady(s,key){return s?.status==="active"&&Object.hasOwn(actions,key)&&s.stamina>=actionCost(s,key)&&(key!=="riposte"||s.opening===true);}
export function chooseProfile(profiles,preferred){return profiles.find(p=>p.skinId===preferred)??profiles.find(p=>p.skinId==="base-male")??null;}
const fmt=v=>String(Math.round(Number(v)*100)/100);
export function actionHelp(s,key){const p=s?.profile;if(!p)return help[key];if(["light","heavy","riposte"].includes(key))return fmt(p[key])+" base damage"+(key==="riposte"?" · opening required":key==="heavy"?" · 3 stamina":" · +"+fmt(p.regen)+" stamina");if(key==="evade")return "Avoid strikes · "+fmt(p.evadeCost)+" stamina";if(key==="rest")return "Restore up to "+fmt(3+p.regen)+" stamina · no defence";return help[key];}
export function catalogueGroups(rows){return [...new Set(rows.map(r=>r.region))].map(region=>({region,rows:rows.filter(r=>r.region===region)}));}
export function bestiaryProgress(rows){return {won:rows.filter(r=>r.won).length,total:rows.length,bosses:rows.filter(r=>r.boss&&r.won).length,bossTotal:rows.filter(r=>r.boss).length};}
export function encounterHint(row,profile){if(!profile?.levels||!row.allowed)return "";const levels=Object.values(profile.levels);const average=levels.reduce((a,b)=>a+b,0)/levels.length;return row.level>average+15?"Challenging for your current combat skills":row.level<average-12?"Lower difficulty":"Level-appropriate encounter";}

// SS8: read-only presentation of authoritative encounter listings.
export function arenaRows(rows,{category="regional",region="",search="",status="all"}={}){
 const words=String(search??"").trim().toLowerCase().split(/\s+/).filter(Boolean);
 return rows.filter(r=>{
  if(category==="regional"&&r.boss||category==="bosses"&&!r.boss||category==="records"&&!r.won)return false;
  if(region&&r.region!==region)return false;
  if(status==="available"&&!r.allowed||status==="locked"&&r.allowed||status==="undefeated"&&r.won)return false;
  return words.every(w=>[r.name,r.region,r.reward].filter(Boolean).join(" ").toLowerCase().includes(w));
 });
}
export function arenaStatus(row){
 return !row.allowed?"locked":row.won?"rematch":"first";
}
export function arenaDifficulty(row,profile){
 const hint=encounterHint(row,profile);
 return !hint?null:hint.startsWith("Challenging")?"Challenging":hint.startsWith("Lower")?"Lower difficulty":"Level-appropriate";
}
export function arenaPreferenceKey(owner){return appearanceKey(owner)?.replace("companion-skin:v1:","arena-loadout:v1:")??null}

let current=null;
export function openRegionalArena({live=()=>true,store=()=>window.irlWritingStore?.(),account=()=>window.irlAccountId?.(),call=args=>window.irlCombatRPCFC5?.(args),host=null,onBack=null,routeSignal=null,equipped=()=>null,intent=null,navigate=null}={}){
 current?.();if(!live()||routeSignal?.aborted)return;
 const initial=store(),owner=initial?.owner??null;
 const alive=()=>!closed&&live()&&(store()?.owner??null)===owner;
 const embedded=!!host,dlg=document.createElement(embedded?"section":"dialog");dlg.className="ec7-character";dlg.dataset.regionalCombat="1";dlg.setAttribute("aria-label","Regional combat");
 dlg.style.cssText="width:min(94vw,540px);max-height:88dvh;overflow:auto;background:#202927;color:#e3e5dc;border:1px solid #68735e;padding:14px;border-radius:8px;box-sizing:border-box";
 if(embedded)dlg.style.cssText="width:100%;max-width:1000px;margin:0 auto;padding:4px 0;box-sizing:border-box";
 let closed=false,busy=false,failed=false,rows=[],profiles=[],selected=null,encounter=null,region="",showTerminal=true,notice="",category=intent?.category==="records"?"records":intent?.boss?"bosses":"regional",query="",statusFilter="all",artCatalogue=null,artModels=null,artThumbs=null,practiceClose=null,ready=false,initialIntent=intent;
 const artController=new AbortController();
 const key=arenaPreferenceKey(account());
 function preferred(){try{return (key?localStorage.getItem(key):null)??equipped()}catch{return null}}
 function setPreferred(id){try{if(key)localStorage.setItem(key,id)}catch{}}
 const node=(tag,content,cls)=>{let n=document.createElement(tag);if(content!=null)n.textContent=content;if(cls)n.className=cls;return n};
 const button=(label,fn,disabled=false)=>{let b=node("button",label,"btn");b.type="button";b.style.cssText="min-height:44px;white-space:normal";b.disabled=disabled;b.onclick=()=>{if(!alive()){close();return}if(!busy)fn()};return b};
 const close=()=>{if(closed)return;closed=true;artController.abort();practiceClose?.();window.removeEventListener("irl-profile-change",close);routeSignal?.removeEventListener("abort",close);if(!embedded)dlg.close();dlg.remove();if(current===close)current=null};
 current=close;routeSignal?.addEventListener("abort",close,{once:true});
 const header=node(embedded?"div":"header");header.style.cssText="display:flex;justify-content:space-between;align-items:center;gap:8px";
 const back=()=>{if(embedded&&onBack)onBack();else close()};
 header.append(node("h2","Combat Arena"),button(embedded?"Back to More":"Close",back));header.lastChild.onclick=back;
 const info=node("p","Regional mode · first victories award gold and trophies. Rematches and training grant nothing. No combat XP.","tiny"),root=node("section");
 const css=node("style");css.textContent=`
 [data-regional-combat] .ss8-tabs{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px;margin:12px 0}
 [data-regional-combat] .ss8-tabs button[aria-pressed=true]{border-color:#e4c676;background:#3b4b37}
 [data-regional-combat] .ss8-panel{border:1px solid #68735e;border-radius:8px;background:#1a2821;padding:12px;margin:10px 0;min-width:0}
 [data-regional-combat] .ss8-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,240px),1fr));gap:10px;margin:10px 0}
 [data-regional-combat] .ss8-card{text-align:left;display:flex;flex-direction:column;gap:6px;min-width:0;white-space:normal;overflow-wrap:anywhere;padding:12px;border:1px solid #68735e;border-radius:8px;background:#263a2f;color:#e3e5dc}
 [data-regional-combat] .ss8-card[data-boss=true]{border-color:#b69b68;background:linear-gradient(150deg,#473b2b,#26352b)}
 [data-regional-combat] .ss8-card:disabled{opacity:.68}
 [data-regional-combat] .ss8-card:focus-visible,[data-regional-combat] button:focus-visible{outline:2px solid #e5c78d;outline-offset:2px}
 [data-regional-combat] .ss8-tag{display:inline-block;border:1px solid #788c79;border-radius:4px;padding:3px 6px;font-size:11px;width:fit-content}
 [data-regional-combat] .ss8-stats{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:6px;margin:8px 0}
 [data-regional-combat] .ss8-stat{background:#263a2f;border-radius:4px;padding:7px;min-width:0;overflow-wrap:anywhere}
 [data-regional-combat] .ss8-filter{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px;margin:8px 0}
 [data-regional-combat] .ss8-filter select,[data-regional-combat] .ss8-filter input{display:block;width:100%;min-width:0;min-height:44px;margin-top:3px}
 [data-regional-combat] .ss8-emblem{display:grid;place-items:center;width:42px;height:42px;flex-shrink:0;border:1px solid #8e9b7c;border-radius:8px;background:#172820;color:#d9bd85;font-size:24px}
 [data-regional-combat] .ss8-loadout{display:flex;align-items:center;gap:10px;margin:8px 0}
 [data-regional-combat] .ss8-loadout img{width:88px;height:88px;object-fit:contain;flex-shrink:0}
 @media(min-width:650px){[data-regional-combat] .ss8-tabs{grid-template-columns:repeat(4,minmax(0,1fr))}}
 `;
 dlg.append(css,header,info,root);if(embedded)host.append(dlg);else document.body.append(dlg);dlg.addEventListener("cancel",e=>{e.preventDefault();close()});dlg.addEventListener("close",close);window.addEventListener("irl-profile-change",close);if(!embedded)dlg.showModal();
 const openPractice=(id=null)=>{if(!alive()||busy)return;practiceClose?.();practiceClose=practice({live:()=>alive(),initialOpponent:id,routeSignal});};
 const meter=(label,value,max,color)=>{let box=node("div");box.style.margin="8px 0";const caption=node("div",label+" · "+fmt(value)+" / "+fmt(max));caption.style.cssText="font-size:.9em;margin-bottom:4px";let track=node("div");track.setAttribute("role","meter");track.setAttribute("aria-label",label);track.setAttribute("aria-valuemin","0");track.setAttribute("aria-valuemax",String(max));track.setAttribute("aria-valuenow",String(value));track.style.cssText="height:10px;background:#101813;border-radius:4px;overflow:hidden";let fill=node("div");fill.style.cssText="height:100%;width:"+Math.max(0,Math.min(100,100*value/max))+"%;background:"+color;track.append(fill);box.append(caption,track);return box};

 const gp=n=>Number.isFinite(n)?Number(n).toLocaleString("en-GB")+" GP":"Reward unavailable";
 const tag=(label,color="#d9bd85")=>{const t=node("span",label,"ss8-tag");t.style.color=color;return t};
 const panel=(name)=>{const p=node("section",null,"ss8-panel");p.append(node("h3",name));return p};
 const stat=(label,value)=>{const d=node("div",null,"ss8-stat");d.append(node("small",label),node("div",value));return d};
 const emblem=boss=>{const d=node("span",null,"ss8-emblem");d.setAttribute("aria-hidden","true");const ns="http://www.w3.org/2000/svg",s=document.createElementNS(ns,"svg");s.setAttribute("viewBox","0 0 32 32");s.setAttribute("width","29");s.setAttribute("height","29");const p=document.createElementNS(ns,"path");p.setAttribute("d",boss?"M4 10l6 7 6-12 6 12 6-7-3 15H7z M7 28h18":"M6 4l21 21-4 3L3 7z M26 4 5 25l4 3L29 7z");p.setAttribute("fill",boss?"#a88a53":"#809688");p.setAttribute("stroke","#e0c58d");p.setAttribute("stroke-linejoin","round");s.append(p);d.append(s);return d};
 function paintLoadout(){
  if(!selected)return;
  const p=panel("Combat loadout");p.dataset.ss8Loadout="1";
  const tier=artCatalogue?.skins?.[selected.skinId]?.rarity,t=skinRarity(tier),top=node("div",null,"ss8-loadout"),portrait=skinThumbnail(artThumbs,selected.skinId,artModels,artCatalogue?.base);
  if(portrait){const image=node("img");image.src="./ma/"+portrait.file;image.alt="";image.width=88;image.height=88;image.decoding="async";image.addEventListener("error",()=>image.remove(),{once:true});top.append(image)}else top.append(emblem(false));
  const names=node("div");names.append(node("b",selected.name));if(t.rank)names.append(node("br"),tag(t.symbol+" "+t.label,t.color));names.append(node("p",(selected.weapon??"Unarmed")+(selected.perk?" · "+selected.perk:""),"tiny"));top.append(names);p.append(top);
  const title=node("label","Combat skin"),skinSelect=node("select");skinSelect.setAttribute("aria-label","Combat skin");skinSelect.style.cssText="display:block;width:100%;min-height:44px;margin:6px 0";skinSelect.disabled=busy;
  for(const profile of profiles){const o=node("option",profile.name);o.value=profile.skinId;o.selected=profile.skinId===selected.skinId;skinSelect.append(o)}
  skinSelect.onchange=()=>{selected=chooseProfile(profiles,skinSelect.value);if(selected)setPreferred(selected.skinId);paint()};title.append(skinSelect);p.append(title);
  const stats=node("div",null,"ss8-stats");for(const [label,value] of [["Max HP",fmt(selected.maxHp)],["Stamina",fmt(selected.maxStamina)],["Quick damage",fmt(selected.light)],["Heavy damage",fmt(selected.heavy)],["Riposte damage",fmt(selected.riposte)],["Full-hit chance",fmt(selected.accuracy*100)+"%"],["Mitigation",fmt(selected.mitigation*100)+"%"],["Evade cost",fmt(selected.evadeCost)]])stats.append(stat(label,value));p.append(stats,node("p","Server-confirmed eligible loadouts only. Arena selection does not equip your skin for skill XP. Locked when a battle starts.","tiny"));if(typeof navigate==="function"){const b=button("Inspect selected skin",()=>navigate("SkinShop",{skin:selected.skinId}),busy);b.dataset.ss9Inspect=selected.skinId;p.append(b);p.append(button("Browse skins",()=>navigate("SkinShop",{}),busy))}root.append(p);
 }
 function opponentCard(r){
  const b=button("",()=>send("start",r.id),busy||!r.allowed);b.classList.add("ss8-card");b.dataset.ss8Opponent=r.id;b.dataset.boss=String(!!r.boss);b.dataset.ss8Status=arenaStatus(r);
  const top=node("div");top.style.cssText="display:flex;align-items:center;gap:8px";top.append(emblem(r.boss));const name=node("div");name.append(node("strong",r.name),node("div",r.region+(r.boss?" · Regional boss":" · Creature"),"tiny"));top.append(name);b.append(top);
  b.append(tag("Level "+r.level+" · "+r.hp+" HP"));
  if(!r.allowed){b.append(tag("Locked","#e5c78d"),node("small",r.boss?"Lore: "+r.loreDone+"/4 · "+(r.reviewed?"Reviewed":"Review needed")+" · Region requirements apply":"Region locked"))}
  else {b.append(tag(r.won?"Defeated · rematch":"First victory",r.won?"#a8d9a5":"#e5c78d"));const hint=arenaDifficulty(r,selected);if(hint)b.append(tag(hint,hint==="Challenging"?"#ffb5a9":"#c3d7b8"))}
  b.append(node("small",r.won?"Previously defeated · reward-free rematch":"First victory: "+gp(r.firstGP)+" + "+r.reward));b.append(node("small",r.allowed?"Select to enter arena":"Unlock required"));return b;
 }
 function paintRecords(){
  const p=panel("Combat records");p.append(node("p","Confirmed defeats in the current bestiary. This is completion history, not a chronological battle log.","tiny"));
  if(encounter&&encounter.status!=="active"){const last=node("div",null,"ss8-panel");last.append(node("b","Latest encounter"),node("p",(rows.find(r=>r.id===encounter.id)?.name??encounter.id)+" · "+(terminal[encounter.status]??"Ended")));for(const line of encounter.status==="victory"?rewardLines(encounter.reward):[])last.append(node("p",line,"tiny"));p.append(last)}
  const won=arenaRows(rows,{category:"records"});if(!won.length)p.append(node("p","No confirmed victories yet.","tiny"));
  for(const r of won){const line=node("div",null,"ss8-stat");line.append(node("strong",r.name),node("p",r.region+(r.boss?" · Boss":"")+" · Defeated","tiny"));p.append(line)}
  root.append(p);
 }
 function paintTraining(){
  const p=panel("Offline training");p.append(node("p","Practise combat independently. No XP, gold, trophies, skin unlocks or world health changes.","tiny"));
  const grid=node("div",null,"ss8-grid");for(const [id,e] of Object.entries(practiceOpponents)){const b=button("",()=>openPractice(id),busy);b.classList.add("ss8-card");b.dataset.ss8Training=id;b.append(emblem(false),node("strong",e.name),tag(e.hp+" HP"),node("small","Practice · no rewards"));grid.append(b)}p.append(grid);root.append(p);
 }
 function paintLobby(){
  const tabs=node("div",null,"ss8-tabs");tabs.setAttribute("role","group");tabs.setAttribute("aria-label","Arena sections");
  for(const [id,label] of [["regional","Regional enemies"],["bosses","Bosses"],["training","Training"],["records","Combat records"]]){const b=button(label,()=>{category=id;query="";statusFilter="all";paint()},busy||(!owner&&id!=="training"));b.dataset.ss8Tab=id;b.setAttribute("aria-pressed",String(category===id));tabs.append(b)}root.append(tabs);
  if(category==="training"){paintTraining();return}
  if(!owner)return;
  if(category==="records"){paintRecords();return}
  const groups=catalogueGroups(rows);if(!groups.some(g=>g.region===region))region=groups.find(g=>g.rows.some(r=>r.allowed))?.region??groups[0]?.region??"";
  const progress=bestiaryProgress(rows),summary=panel("Regional bestiary");
  summary.append(node("p",progress.won+"/"+progress.total+" creatures defeated"),meter("Boss completion",progress.bosses,progress.bossTotal||1,"#d4b16a"));root.append(summary);
  paintLoadout();
  const filters=node("div",null,"ss8-filter"),regionLabel=node("label","Region"),select=node("select");select.setAttribute("aria-label","Choose region");select.disabled=busy;
  for(const g of groups){const matching=g.rows.filter(r=>category==="bosses"?r.boss:!r.boss);let o=node("option",g.region+" · "+matching.filter(r=>r.won).length+"/"+matching.length);o.value=g.region;o.selected=g.region===region;select.append(o)}
  select.onchange=()=>{region=select.value;paint()};regionLabel.append(select);filters.append(regionLabel);
  const statusLabel=node("label","Availability"),status=node("select");status.setAttribute("aria-label","Filter encounters");for(const [id,label] of [["all","All encounters"],["available","Unlocked"],["locked","Locked"],["undefeated","Undefeated"]]){const o=node("option",label);o.value=id;o.selected=statusFilter===id;status.append(o)}status.disabled=busy;status.onchange=()=>{statusFilter=status.value;paint()};statusLabel.append(status);filters.append(statusLabel);
  const searchLabel=node("label","Search opponents"),search=node("input");search.type="search";search.value=query;search.placeholder="Name or trophy";search.setAttribute("aria-label","Search opponents");search.disabled=busy;searchLabel.style.gridColumn="1/-1";searchLabel.append(search);filters.append(searchLabel);root.append(filters);
  const grid=node("div",null,"ss8-grid");grid.dataset.ss8Opponents="1";const renderRows=()=>{grid.replaceChildren();const visible=arenaRows(rows,{category,region,search:query,status:statusFilter});if(!visible.length)grid.append(node("p","No matching encounters.","tiny"));for(const r of visible){const card=node("div");card.style.minWidth="0";const opponent=opponentCard(r);opponent.style.width="100%";card.append(opponent);if(r.boss&&typeof navigate==="function"){const lore=button("View regional investigation",()=>navigate("Lore",{gate:r.gate}),busy);lore.dataset.ss9Lore=r.gate??"";lore.style.width="100%";card.append(lore);const skin=artCatalogue?skinForBoss(artCatalogue,r.id):null;if(skin){const b=button("Inspect skin reward",()=>navigate("SkinShop",{skin}),busy);b.dataset.ss9Reward=skin;b.style.width="100%";card.append(b)}}grid.append(card)}};
  search.oninput=()=>{query=search.value;renderRows()};renderRows();root.append(grid);
 }

 function paint(){
  if(!alive()){close();return}root.replaceChildren();
  if(notice||busy){const p=node("p",busy?"Contacting combat server…":notice,"tiny");p.setAttribute("role","status");root.append(p)}
  if(!owner){root.append(node("p","Sign in and sync to fight regional creatures."));category="training";paintLobby();return}
  if(failed){root.append(button("Refresh encounter",()=>load(),busy),button("Offline training",()=>openPractice(),busy));return}
  if(!ready){root.append(node("p","Loading encounter catalogue…","tiny"));return}
  if(encounter&&(encounter.status==="active"||showTerminal)){
   const s=encounter,e=rows.find(r=>r.id===s.id);
   const battle=panel(s.status==="active"?"Encounter in progress":"Battle result");battle.dataset.ss8Battle=s.status;const head=node("div");head.style.cssText="display:flex;align-items:center;gap:10px";head.append(emblem(e?.boss),node("h3",e?.name??s.id));battle.append(head);root.append(battle);
   root.append(node("p",(e?.region??"Unknown region")+(s.phase===2?" · Phase II":"")+(e?.boss?" · Regional boss":""),"tiny"),meter("Enemy health",s.enemyHp,s.maxHp,"#bd7364"),meter("Your health",s.hp,s.profile?.maxHp??80,"#86bc83"),meter("Stamina",s.stamina,s.profile?.maxStamina??6,"#d4b16a"),node("p","Turn "+s.turn+" / 30"+(s.opening?" · Riposte available":""),"tiny"));
   if(s.profile)root.append(node("p",s.profile.name+(s.profile.weapon?" · "+s.profile.weapon:" · Unarmed")+(s.profile.perk?" · "+s.profile.perk:"")+" · Loadout locked for this encounter","tiny"));
   const p=node("p",s.status==="active"?labels[s.intent]:terminal[s.status]??"Encounter ended");p.style.cssText="padding:10px;border:1px solid #ac925e;border-radius:6px;color:#e4c68d";p.setAttribute("role","status");root.append(p);
   if(s.status==="active"){
    root.append(node("p","Closing the arena saves your encounter for up to 24 hours. Retreat ends it without rewards.","tiny"));
    const grid=node("div");grid.style.cssText="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px";
    for(const [key,a] of Object.entries(actions)){const b=button(a.label,()=>send("act",null,key),busy||!actionReady(s,key));const small=node("small",actionHelp(s,key));small.style.cssText="display:block;font-weight:normal";b.append(small);grid.append(b)}root.append(grid,button("Save and leave arena",back,busy),button("Retreat",()=>{if(confirm("End this encounter?"))send("act",null,"retreat")},busy));
   }else {
    if(s.status==="victory"){const rewards=node("section");rewards.style.cssText="padding:12px;border:1px solid #ac925e;background:#28382a;border-radius:6px;margin:10px 0";rewards.append(node("h3",s.reward?.first?"First victory rewards":"Battle result"));for(const line of rewardLines(s.reward))rewards.append(node("p",line,"tiny"));root.append(rewards)}
    else root.append(node("p","No gold or loot lost. Your next encounter starts at full arena health and stamina.","tiny"));
    root.append(button("Choose another opponent",()=>load(false),busy));
   }
   const log=node("section");log.append(node("h4","Last turn"));for(const line of s.notes??[])log.append(node("p",line,"tiny"));root.append(log);return;
  }
  paintLobby();
 }
 async function rpc(args){
  const c=store();if(!alive()||!c?.client||c.owner!==owner)throw Error("Account unavailable");
  const data=await call(args);if(!data)throw Error("Combat server unavailable");return data;
 }
 async function load(show=true){
  if(!owner||busy)return;busy=true;failed=false;notice="";paint();
  try{const r=await rpc(commandArgs("list",null));if(!alive())return;if(!Array.isArray(r.opponents))throw Error("Invalid catalogue");rows=r.opponents;profiles=Array.isArray(r.profiles)?r.profiles:[];selected=chooseProfile(profiles,initialIntent?.skin??preferred());if(initialIntent?.boss){const boss=rows.find(x=>x.boss&&x.id===initialIntent.boss);if(boss){region=boss.region;query=boss.name}}initialIntent=null;encounter=r.encounter??null;showTerminal=show;ready=true;}
  catch{failed=true;notice="Unable to load regional combat. Refresh or use offline training."}
  finally{busy=false;if(alive())paint()}
 }
 async function send(op,id,action=null){
  if(busy||failed)return;busy=true;notice="";paint();
  try{
   const r=await rpc(commandArgs(op,encounter,id,op==="start"?(selected?.skinId??null):action,crypto.randomUUID()));
   if(!alive())return;encounter=r.encounter??null;showTerminal=true;
   if(r.conflict){notice="Another device changed the encounter. Current server state restored.";if(!encounter)throw Error("Refresh required");}
   if(!encounter)throw Error("Invalid encounter");
   if(encounter.status==="victory"&&encounter.reward)rows=rows.map(x=>x.id===encounter.id?{...x,won:true}:x);
  }catch{failed=true;notice="Action not confirmed. Refresh to recover the authoritative encounter before trying again."}
  finally{busy=false;if(alive())paint()}
 }
 paint();if(owner){load();const get=async path=>{try{const r=await fetch(path,{signal:artController.signal,credentials:"same-origin"});return r.ok?await r.json():null}catch{return null}};Promise.all([get("./shared/skins/catalog-v1.json"),get("./ma/skin-previews.json"),get("./ma/skin-thumbnails.json")]).then(([catalogue,models,thumbs])=>{if(!alive())return;artCatalogue=catalogue;artModels=models;artThumbs=thumbs;if(!busy&&category!=="training"&&!(encounter&&(encounter.status==="active"||showTerminal)))paint()})}
}
