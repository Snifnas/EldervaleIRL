// FC2 regional arena: server owns HP, turn, revision, eligibility and outcome.
// FC1 practice is deliberately independent and never writes an account.
import {actions,openArena as practice} from "./mobile-combat-fc1.mjs";
const labels={strike:"Quick attack incoming. Guard or trade damage.",heavy:"Heavy blow incoming. Evade to open a riposte.",guard:"Enemy guard raised. Heavy strike breaks it.",feint:"Feint incoming. Guard instead of evading.",recover:"Enemy is exposed. Attack or recover stamina."};
const help={light:"9 damage · +1 stamina",heavy:"19 damage · 3 stamina",guard:"Reduce damage and parry quick attacks",evade:"Avoid strikes · 2 stamina",riposte:"24 damage · opening required",rest:"Restore up to 4 stamina · no defence"};
const terminal={victory:"Victory",defeat:"Defeated",draw:"Draw",retreated:"Retreated / expired"};
export function commandArgs(op,state,id=null,action=null,request=null){
 return {p_op:op,p_creature:id,p_session:state?.session??null,p_revision:state?.revision??0,p_request:request,p_action:action};
}
export function actionReady(s,key){return s?.status==="active"&&Object.hasOwn(actions,key)&&s.stamina>=actions[key].cost&&(key!=="riposte"||s.opening===true);}
export function catalogueGroups(rows){return [...new Set(rows.map(r=>r.region))].map(region=>({region,rows:rows.filter(r=>r.region===region)}));}
let current=null;
export function openRegionalArena({live=()=>true,store=()=>window.irlWritingStore?.()}={}){
 current?.();if(!live())return;
 const initial=store(),owner=initial?.owner??null;
 const alive=()=>!closed&&live()&&(store()?.owner??null)===owner;
 const dlg=document.createElement("dialog");dlg.className="ec7-character";dlg.dataset.regionalCombat="1";dlg.setAttribute("aria-label","Regional combat");
 dlg.style.cssText="width:min(94vw,540px);max-height:88dvh;overflow:auto;background:#202927;color:#e3e5dc;border:1px solid #68735e;padding:14px;border-radius:8px;box-sizing:border-box";
 let closed=false,busy=false,failed=false,rows=[],encounter=null,region="",showTerminal=true,notice="";
 const node=(tag,content,cls)=>{let n=document.createElement(tag);if(content!=null)n.textContent=content;if(cls)n.className=cls;return n};
 const button=(label,fn,disabled=false)=>{let b=node("button",label,"btn");b.type="button";b.style.cssText="min-height:44px;white-space:normal";b.disabled=disabled;b.onclick=()=>{if(!alive()){close();return}if(!busy)fn()};return b};
 const close=()=>{if(closed)return;closed=true;window.removeEventListener("irl-profile-change",close);dlg.close();dlg.remove();if(current===close)current=null};
 current=close;
 const header=node("header");header.style.cssText="display:flex;justify-content:space-between;align-items:center;gap:8px";
 header.append(node("h2","Combat Arena"),button("Close",close));header.lastChild.onclick=close;
 const info=node("p","Regional mode · persistent online encounters. No XP, coins, trophies or skin unlocks in this phase.","tiny"),root=node("section");
 dlg.append(header,info,root);document.body.append(dlg);dlg.addEventListener("cancel",e=>{e.preventDefault();close()});dlg.addEventListener("close",close);window.addEventListener("irl-profile-change",close);dlg.showModal();
 const openPractice=()=>{close();practice({live})};
 const meter=(label,value,max,color)=>{let box=node("div");box.style.margin="8px 0";const caption=node("div",label+" · "+value+" / "+max);caption.style.cssText="font-size:.9em;margin-bottom:4px";let track=node("div");track.setAttribute("role","meter");track.setAttribute("aria-label",label);track.setAttribute("aria-valuemin","0");track.setAttribute("aria-valuemax",String(max));track.setAttribute("aria-valuenow",String(value));track.style.cssText="height:10px;background:#101813;border-radius:4px;overflow:hidden";let fill=node("div");fill.style.cssText="height:100%;width:"+Math.max(0,Math.min(100,100*value/max))+"%;background:"+color;track.append(fill);box.append(caption,track);return box};
 function paint(){
  if(!alive()){close();return}root.replaceChildren();
  if(notice||busy){const p=node("p",busy?"Contacting combat server…":notice,"tiny");p.setAttribute("role","status");root.append(p)}
  if(!owner){root.append(node("p","Sign in and sync to fight regional creatures."),button("Offline training",openPractice));return}
  if(failed){root.append(button("Refresh encounter",load,busy),button("Offline training",openPractice,busy));return}
  if(!rows.length){root.append(button("Offline training",openPractice,busy));return}
  if(encounter&&(encounter.status==="active"||showTerminal)){
   const s=encounter,e=rows.find(r=>r.id===s.id);
   root.append(node("h3",e?.name??s.id),node("p",e?.region+(s.phase===2?" · Phase II":"")+(e?.boss?" · Regional boss":""),"tiny"),meter("Enemy health",s.enemyHp,s.maxHp,"#bd7364"),meter("Your health",s.hp,80,"#86bc83"),meter("Stamina",s.stamina,6,"#d4b16a"),node("p","Turn "+s.turn+" / 30"+(s.opening?" · Riposte available":""),"tiny"));
   const p=node("p",s.status==="active"?labels[s.intent]:terminal[s.status]??"Encounter ended");p.style.cssText="padding:10px;border:1px solid #ac925e;border-radius:6px;color:#e4c68d";p.setAttribute("role","status");root.append(p);
   if(s.status==="active"){
    const grid=node("div");grid.style.cssText="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px";
    for(const [key,a] of Object.entries(actions)){const b=button(a.label,()=>send("act",null,key),busy||!actionReady(s,key));const small=node("small",help[key]);small.style.cssText="display:block;font-weight:normal";b.append(small);grid.append(b)}root.append(grid,button("Retreat",()=>{if(confirm("End this encounter?"))send("act",null,"retreat")},busy));
   }else root.append(button("Choose another opponent",()=>{showTerminal=false;paint()},busy));
   const log=node("section");log.append(node("h4","Last turn"));for(const line of s.notes??[])log.append(node("p",line,"tiny"));root.append(log);return;
  }
  const groups=catalogueGroups(rows);if(!groups.some(g=>g.region===region))region=groups.find(g=>g.rows.some(r=>r.allowed))?.region??groups[0].region;
  root.append(node("h3","Regional bestiary"));
  const select=node("select");select.setAttribute("aria-label","Choose region");select.style.cssText="width:100%;min-height:44px;margin:6px 0";select.disabled=busy;
  for(const g of groups){let o=node("option",g.region+" · "+g.rows.filter(r=>r.allowed).length+"/4 open");o.value=g.region;o.selected=g.region===region;select.append(o)}
  select.onchange=()=>{region=select.value;paint()};root.append(select);
  for(const r of groups.find(g=>g.region===region).rows){
   const b=button(r.name+(r.boss?" · Boss":"")+" · Lv "+r.level,()=>send("start",r.id),busy||!r.allowed);b.style.cssText+=";width:100%;text-align:left;margin:4px 0";
   const status=r.allowed?(r.won?"Previously defeated · rematch":"Available · "+r.hp+" HP"):r.boss?"Locked · "+r.loreDone+"/4 lore · "+(r.reviewed?"reviewed":"review needed"):"Region locked";
   const small=node("small",status);small.style.display="block";b.append(small);root.append(b);
  }root.append(button("Offline training",openPractice,busy));
 }
 async function rpc(args){
  const c=store();if(!alive()||!c?.client||c.owner!==owner)throw Error("Account unavailable");
  const {data,error}=await c.client.rpc("fc2_combat",args);if(error||!data)throw Error("Combat server unavailable");return data;
 }
 async function load(){
  if(!owner||busy)return;busy=true;failed=false;notice="";paint();
  try{const r=await rpc(commandArgs("list",null));if(!alive())return;if(!Array.isArray(r.opponents))throw Error("Invalid catalogue");rows=r.opponents;encounter=r.encounter??null;showTerminal=true;}
  catch{failed=true;notice="Unable to load regional combat. Refresh or use offline training."}
  finally{busy=false;if(alive())paint()}
 }
 async function send(op,id,action=null){
  if(busy||failed)return;busy=true;notice="";paint();
  try{
   const r=await rpc(commandArgs(op,encounter,id,action,crypto.randomUUID()));
   if(!alive())return;encounter=r.encounter??null;showTerminal=true;
   if(r.conflict){notice="Another device changed the encounter. Current server state restored.";if(!encounter)throw Error("Refresh required");}
   if(!encounter)throw Error("Invalid encounter");
  }catch{failed=true;notice="Action not confirmed. Refresh to recover the authoritative encounter before trying again."}
  finally{busy=false;if(alive())paint()}
 }
 paint();if(owner)load();
}
