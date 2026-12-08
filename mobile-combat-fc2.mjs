// FC2 regional arena: server owns HP, turn, revision, eligibility and outcome.
// FC1 practice is deliberately independent and never writes an account.
import {actions,openArena as practice} from "./mobile-combat-fc1.mjs";
import {appearanceKey} from "./shared/skins/wardrobe.mjs";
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
let current=null;
export function openRegionalArena({live=()=>true,store=()=>window.irlWritingStore?.(),account=()=>window.irlAccountId?.(),call=args=>window.irlCombatRPCFC5?.(args),host=null,onBack=null,routeSignal=null}={}){
 current?.();if(!live()||routeSignal?.aborted)return;
 const initial=store(),owner=initial?.owner??null;
 const alive=()=>!closed&&live()&&(store()?.owner??null)===owner;
 const embedded=!!host,dlg=document.createElement(embedded?"section":"dialog");dlg.className="ec7-character";dlg.dataset.regionalCombat="1";dlg.setAttribute("aria-label","Regional combat");
 dlg.style.cssText="width:min(94vw,540px);max-height:88dvh;overflow:auto;background:#202927;color:#e3e5dc;border:1px solid #68735e;padding:14px;border-radius:8px;box-sizing:border-box";
 if(embedded)dlg.style.cssText="width:100%;max-width:1000px;margin:0 auto;padding:4px 0;box-sizing:border-box";
 let closed=false,busy=false,failed=false,rows=[],profiles=[],selected=null,encounter=null,region="",showTerminal=true,notice="";
 const key=appearanceKey(account());
 function preferred(){try{return key?localStorage.getItem(key):null}catch{return null}}
 function setPreferred(id){try{if(key)localStorage.setItem(key,id)}catch{}}
 const node=(tag,content,cls)=>{let n=document.createElement(tag);if(content!=null)n.textContent=content;if(cls)n.className=cls;return n};
 const button=(label,fn,disabled=false)=>{let b=node("button",label,"btn");b.type="button";b.style.cssText="min-height:44px;white-space:normal";b.disabled=disabled;b.onclick=()=>{if(!alive()){close();return}if(!busy)fn()};return b};
 const close=()=>{if(closed)return;closed=true;window.removeEventListener("irl-profile-change",close);routeSignal?.removeEventListener("abort",close);if(!embedded)dlg.close();dlg.remove();if(current===close)current=null};
 current=close;routeSignal?.addEventListener("abort",close,{once:true});
 const header=node(embedded?"div":"header");header.style.cssText="display:flex;justify-content:space-between;align-items:center;gap:8px";
 const back=()=>{if(embedded&&onBack)onBack();else close()};
 header.append(node("h2","Combat Arena"),button(embedded?"Back to More":"Close",back));header.lastChild.onclick=back;
 const info=node("p","Regional mode · first victories award gold and trophies. Rematches and training grant nothing. No combat XP.","tiny"),root=node("section");
 dlg.append(header,info,root);if(embedded)host.append(dlg);else document.body.append(dlg);dlg.addEventListener("cancel",e=>{e.preventDefault();close()});dlg.addEventListener("close",close);window.addEventListener("irl-profile-change",close);if(!embedded)dlg.showModal();
 const openPractice=()=>{if(!embedded)close();practice({live})};
 const meter=(label,value,max,color)=>{let box=node("div");box.style.margin="8px 0";const caption=node("div",label+" · "+fmt(value)+" / "+fmt(max));caption.style.cssText="font-size:.9em;margin-bottom:4px";let track=node("div");track.setAttribute("role","meter");track.setAttribute("aria-label",label);track.setAttribute("aria-valuemin","0");track.setAttribute("aria-valuemax",String(max));track.setAttribute("aria-valuenow",String(value));track.style.cssText="height:10px;background:#101813;border-radius:4px;overflow:hidden";let fill=node("div");fill.style.cssText="height:100%;width:"+Math.max(0,Math.min(100,100*value/max))+"%;background:"+color;track.append(fill);box.append(caption,track);return box};
 function paint(){
  if(!alive()){close();return}root.replaceChildren();
  if(notice||busy){const p=node("p",busy?"Contacting combat server…":notice,"tiny");p.setAttribute("role","status");root.append(p)}
  if(!owner){root.append(node("p","Sign in and sync to fight regional creatures."),button("Offline training",openPractice));return}
  if(failed){root.append(button("Refresh encounter",load,busy),button("Offline training",openPractice,busy));return}
  if(!rows.length){root.append(button("Offline training",openPractice,busy));return}
  if(encounter&&(encounter.status==="active"||showTerminal)){
   const s=encounter,e=rows.find(r=>r.id===s.id);
   root.append(node("h3",e?.name??s.id),node("p",e?.region+(s.phase===2?" · Phase II":"")+(e?.boss?" · Regional boss":""),"tiny"),meter("Enemy health",s.enemyHp,s.maxHp,"#bd7364"),meter("Your health",s.hp,s.profile?.maxHp??80,"#86bc83"),meter("Stamina",s.stamina,s.profile?.maxStamina??6,"#d4b16a"),node("p","Turn "+s.turn+" / 30"+(s.opening?" · Riposte available":""),"tiny"));
   if(s.profile)root.append(node("p",s.profile.name+(s.profile.weapon?" · "+s.profile.weapon:" · Unarmed")+(s.profile.perk?" · "+s.profile.perk:"")+" · Loadout locked for this encounter","tiny"));
   const p=node("p",s.status==="active"?labels[s.intent]:terminal[s.status]??"Encounter ended");p.style.cssText="padding:10px;border:1px solid #ac925e;border-radius:6px;color:#e4c68d";p.setAttribute("role","status");root.append(p);
   if(s.status==="active"){
    root.append(node("p","Closing the arena saves your encounter for up to 24 hours. Retreat ends it without rewards.","tiny"));
    const grid=node("div");grid.style.cssText="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px";
    for(const [key,a] of Object.entries(actions)){const b=button(a.label,()=>send("act",null,key),busy||!actionReady(s,key));const small=node("small",actionHelp(s,key));small.style.cssText="display:block;font-weight:normal";b.append(small);grid.append(b)}root.append(grid,button("Retreat",()=>{if(confirm("End this encounter?"))send("act",null,"retreat")},busy));
   }else {
    if(s.status==="victory"){const rewards=node("section");rewards.style.cssText="padding:12px;border:1px solid #ac925e;background:#28382a;border-radius:6px;margin:10px 0";rewards.append(node("h3",s.reward?.first?"First victory rewards":"Battle result"));for(const line of rewardLines(s.reward))rewards.append(node("p",line,"tiny"));root.append(rewards)}
    else root.append(node("p","No gold or loot lost. Your next encounter starts at full arena health and stamina.","tiny"));
    root.append(button("Choose another opponent",()=>load(false),busy));
   }
   const log=node("section");log.append(node("h4","Last turn"));for(const line of s.notes??[])log.append(node("p",line,"tiny"));root.append(log);return;
  }
  const groups=catalogueGroups(rows);if(!groups.some(g=>g.region===region))region=groups.find(g=>g.rows.some(r=>r.allowed))?.region??groups[0].region;
  const progress=bestiaryProgress(rows);root.append(node("h3","Regional bestiary"),node("p",progress.won+"/"+progress.total+" creatures defeated · "+progress.bosses+"/"+progress.bossTotal+" bosses","tiny"));
  if(selected){const title=node("label","Combat skin");const skinSelect=node("select");skinSelect.setAttribute("aria-label","Combat skin");skinSelect.style.cssText="width:100%;min-height:44px;margin:6px 0";skinSelect.disabled=busy;for(const p of profiles){const o=node("option",p.name);o.value=p.skinId;o.selected=p.skinId===selected.skinId;skinSelect.append(o)}skinSelect.onchange=()=>{selected=chooseProfile(profiles,skinSelect.value);if(selected)setPreferred(selected.skinId);paint()};title.append(skinSelect);root.append(title,node("p",fmt(selected.maxHp)+" HP · "+fmt(selected.maxStamina)+" stamina · "+fmt(selected.light)+" quick / "+fmt(selected.heavy)+" heavy / "+fmt(selected.riposte)+" riposte damage","tiny"),node("p",fmt(selected.accuracy*100)+"% full-hit chance · "+fmt(selected.mitigation*100)+"% mitigation"+(selected.perk?" · "+selected.perk:"")+" · locked when battle starts","tiny"));}
  const select=node("select");select.setAttribute("aria-label","Choose region");select.style.cssText="width:100%;min-height:44px;margin:6px 0";select.disabled=busy;
  for(const g of groups){let o=node("option",g.region+" · "+g.rows.filter(r=>r.won).length+"/"+g.rows.length+" defeated");o.value=g.region;o.selected=g.region===region;select.append(o)}
  select.onchange=()=>{region=select.value;paint()};root.append(select);
  for(const r of groups.find(g=>g.region===region).rows){
   const b=button(r.name+(r.boss?" · Boss":"")+" · Lv "+r.level,()=>send("start",r.id),busy||!r.allowed);b.style.cssText+=";width:100%;text-align:left;margin:4px 0";
   const status=r.allowed?opponentReward(r)+" · "+r.hp+" HP":r.boss?"Locked · "+r.loreDone+"/4 lore · "+(r.reviewed?"reviewed":"review needed"):"Region locked";
   const small=node("small",status);small.style.display="block";b.append(small);const hint=encounterHint(r,selected);if(hint){const detail=node("small",hint);detail.style.cssText="display:block;opacity:.8";b.append(detail)}root.append(b);
  }root.append(button("Offline training",openPractice,busy));
 }
 async function rpc(args){
  const c=store();if(!alive()||!c?.client||c.owner!==owner)throw Error("Account unavailable");
  const data=await call(args);if(!data)throw Error("Combat server unavailable");return data;
 }
 async function load(show=true){
  if(!owner||busy)return;busy=true;failed=false;notice="";paint();
  try{const r=await rpc(commandArgs("list",null));if(!alive())return;if(!Array.isArray(r.opponents))throw Error("Invalid catalogue");rows=r.opponents;profiles=Array.isArray(r.profiles)?r.profiles:[];selected=chooseProfile(profiles,preferred());encounter=r.encounter??null;showTerminal=show;}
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
 paint();if(owner)load();
}
