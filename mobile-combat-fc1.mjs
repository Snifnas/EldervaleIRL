// FC1: companion-only, isolated practice arena. No account or economy mutation.
export const opponents=Object.freeze({
 sentinel:Object.freeze({name:"Alderwick training sentinel",hp:56,power:10,pattern:Object.freeze(["strike","heavy","guard","strike","recover"])}),
 stalker:Object.freeze({name:"Wildwood training stalker",hp:72,power:13,pattern:Object.freeze(["strike","feint","heavy","recover","strike"])}),
 warden:Object.freeze({name:"Winter training warden",hp:96,power:15,pattern:Object.freeze(["guard","heavy","strike","feint","recover"])})
});
export const actions=Object.freeze({light:{label:"Quick strike",cost:0},heavy:{label:"Heavy strike",cost:3},guard:{label:"Guard",cost:0},evade:{label:"Evade",cost:2},riposte:{label:"Riposte",cost:2},rest:{label:"Recover",cost:0}});
const clamp=(v,lo,hi)=>Math.max(lo,Math.min(hi,v));
export function start(id="sentinel",seed=0){
 if(!Object.hasOwn(opponents,id)||!Number.isSafeInteger(seed))return null;
 return {id,seed:Math.abs(seed%1000000),turn:0,hp:80,enemyHp:opponents[id].hp,stamina:6,opening:false,status:"active",log:["The opponent enters the arena."]};
}
export function intent(s){
 const e=opponents[s.id],phase=s.id==="warden"&&s.enemyHp<=e.hp/2;
 return phase?["heavy","strike","feint","heavy","recover"][(s.turn+s.seed)%5]:e.pattern[(s.turn+s.seed)%e.pattern.length];
}
export function available(s,a){return s?.status==="active"&&Object.hasOwn(actions,a)&&s.stamina>=actions[a].cost&&(a!=="riposte"||s.opening);}
export function step(s,a){
 if(!available(s,a))return null;
 const e=opponents[s.id],i=intent(s),next={...s,turn:s.turn+1,stamina:s.stamina-actions[a].cost,opening:false};
 let hit=0,damage=0,notes=[];
 if(a==="light")hit=9;
 if(a==="heavy")hit=19;
 if(a==="riposte")hit=24;
 if(a==="rest")next.stamina+=3;
 if(i==="guard"&&hit){if(a==="heavy"||a==="riposte"){next.opening=true;notes.push("Enemy guard broken.");}else{hit=3;notes.push("Enemy blocks your strike.");}}
 if(i==="recover"&&hit)hit+=4;
 next.enemyHp=Math.max(0,s.enemyHp-hit);
 if(hit)notes.push("You deal "+hit+" damage.");
 if(next.enemyHp===0){next.status="victory";notes.push("Victory.");}
 else{
  if(i==="strike")damage=e.power;
  if(i==="heavy")damage=e.power+7+(s.id==="warden"&&s.enemyHp<=e.hp/2?3:0);
  if(i==="feint")damage=e.power-2;
  if(a==="evade"&&i!=="feint"&&damage){damage=0;next.opening=true;notes.push("Clean evade. Riposte ready.");}
  else if(a==="evade"&&i==="feint")notes.push("The feint catches your evade.");
  if(a==="guard"&&damage){damage=Math.ceil(damage*(i==="heavy"?.45:.25));if(i!=="heavy"){next.opening=true;notes.push("Parry opening.");}}
  if(damage){next.hp=Math.max(0,s.hp-damage);notes.push("You take "+damage+" damage.");}
  if(i==="recover")notes.push("Enemy recovers its footing.");
  if(i==="guard"&&!hit)notes.push("Enemy holds its guard.");
  if(next.hp===0){next.status="defeat";notes.push("Defeat.");}
  if(next.status==="active"&&next.turn>=30){next.status="draw";notes.push("Training round ends at the turn limit.");}
 }
 next.stamina=clamp(next.stamina+1,0,6);
 next.log=[...s.log,...notes].slice(-30);
 return next;
}
export function retreat(s){return s?.status==="active"?{...s,status:"retreated",log:[...s.log,"You leave the training arena."]}:null;}
const descriptions={strike:"Quick attack incoming. Guard or trade damage.",heavy:"Heavy blow incoming. Evade to open a riposte.",guard:"Enemy is guarding. Heavy strike breaks its defence.",feint:"Feint incoming. Guard instead of evading.",recover:"Enemy is exposed. Attack or recover stamina."};
const help={light:"9 damage · restores 1 stamina",heavy:"19 damage · costs 3 stamina",guard:"Reduces damage · parry quick attacks",evade:"Avoids normal or heavy strikes · costs 2",riposte:"24 damage · needs opening · costs 2",rest:"Restore up to 4 stamina · no defence"};
let active=null;
export function openArena({live=()=>true,initialOpponent=null,routeSignal=null}={}){
 active?.();if(!live()||routeSignal?.aborted)return;
 const dlg=document.createElement("dialog");dlg.className="ec7-character";dlg.dataset.combatArena="1";dlg.setAttribute("aria-label","Combat arena");
 dlg.style.cssText="width:min(94vw,540px);max-height:88dvh;overflow:auto;background:#202927;color:#e3e5dc;border:1px solid #68735e;padding:14px;border-radius:8px;box-sizing:border-box";
 dlg.innerHTML='<header style="display:flex;justify-content:space-between;align-items:center"><h2 style="margin:0">Combat Arena</h2><button class="btn" data-close>Close</button></header><p class="tiny">Training mode · no XP, gold, loot or unlocks. World health is unchanged.</p><div data-arena></div>';
 document.body.append(dlg);let closed=false,state=initialOpponent&&Object.hasOwn(opponents,initialOpponent)?start(initialOpponent,Math.floor(Math.random()*5)):null;
 const close=()=>{if(closed)return;closed=true;routeSignal?.removeEventListener("abort",close);window.removeEventListener("irl-profile-change",close);dlg.close();dlg.remove();if(active===close)active=null};
 active=close;routeSignal?.addEventListener("abort",close,{once:true});dlg.querySelector("[data-close]").onclick=close;dlg.addEventListener("cancel",e=>{e.preventDefault();close()});dlg.addEventListener("close",close);window.addEventListener("irl-profile-change",close);
 const root=dlg.querySelector("[data-arena]");
 const button=(label,fn,disabled=false)=>{const b=document.createElement("button");b.type="button";b.className="btn";b.style.cssText="min-height:44px;white-space:normal";b.textContent=label;b.disabled=disabled;b.onclick=()=>{if(!live()){close();return}fn()};return b};
 const meter=(label,value,max,color)=>'<div style="margin:6px 0"><div style="display:flex;justify-content:space-between"><span>'+label+'</span><b>'+value+' / '+max+'</b></div><div role="meter" aria-label="'+label+'" aria-valuemin="0" aria-valuemax="'+max+'" aria-valuenow="'+value+'" style="height:9px;background:#101813;border-radius:4px;overflow:hidden"><div style="height:100%;width:'+100*value/max+'%;background:'+color+'"></div></div></div>';
 function paint(){
  if(!live()){close();return}root.replaceChildren();
  if(!state){const h=document.createElement("h3");h.textContent="Choose an opponent";root.append(h);for(const [id,e] of Object.entries(opponents)){const b=button(e.name+" · "+e.hp+" HP",()=>{state=start(id,Math.floor(Math.random()*5));paint()});b.style.width="100%";b.style.marginBottom="6px";root.append(b)}return;}
  const e=opponents[state.id],panel=document.createElement("section");
  panel.innerHTML='<div style="padding:18px 10px;text-align:center;background:radial-gradient(ellipse at bottom,#485344,#17231d);border:1px solid #68735e;border-radius:6px"><h3 style="margin:0 0 6px">'+e.name+'</h3><span class="tiny">'+(state.id==="warden"&&state.enemyHp<=e.hp/2?"Phase II · Enraged":"Training encounter")+'</span></div>'+meter("Enemy health",state.enemyHp,e.hp,"#bd7364")+meter("Your health",state.hp,80,"#86bc83")+meter("Stamina",state.stamina,6,"#d4b16a")+'<p class="tiny">Turn '+state.turn+' / 30'+(state.opening?" · Riposte available":"")+'</p>';
  root.append(panel);
  const announce=document.createElement("p");announce.setAttribute("role","status");announce.style.cssText="padding:10px;border:1px solid #ac925e;border-radius:6px;color:#e4c68d";
  announce.textContent=state.status==="active"?descriptions[intent(state)]:({victory:"Victory!",defeat:"Defeated",draw:"Training draw",retreated:"Retreated"})[state.status];root.append(announce);
  if(state.status==="active"){const grid=document.createElement("div");grid.style.cssText="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px";
   for(const [a,info] of Object.entries(actions)){const b=button(info.label,()=>{const n=step(state,a);if(n){state=n;paint()}},!available(state,a));const small=document.createElement("small");small.style.cssText="display:block;font-weight:normal";small.textContent=help[a];b.append(small);grid.append(b)}root.append(grid,button("Retreat",()=>{state=retreat(state);paint()}));
  }else root.append(button("Choose another opponent",()=>{state=null;paint()}));
  const history=document.createElement("details");history.open=true;const sum=document.createElement("summary");sum.textContent="Battle log";history.append(sum);for(const line of state.log.slice(-6).reverse()){const p=document.createElement("div");p.className="tiny";p.textContent=line;history.append(p)}root.append(history);
 }
 dlg.showModal();paint();return close;
}
