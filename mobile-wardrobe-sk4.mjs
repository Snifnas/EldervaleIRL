import {wardrobeRows,previewModel,canPreview,canDisplay,displayedSkin,appearanceKey,purchaseSkin,skinBoostDetails,equipCompanionSkin,equippedCompanionSkin} from "./shared/skins/wardrobe.mjs";
const esc=s=>String(s??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
let current=null;
const buttonStyle="text-align:left;white-space:normal;min-height:44px";
export async function openWardrobe(state,{owner=null,live=()=>true,buy=null,initialFilter='owned',host=null,onBack=null,routeSignal=null}={}){
 current?.close();
 if(!live()||routeSignal?.aborted)return;
 const controller=new AbortController(),signal=controller.signal;
 const embedded=!!host,shop=initialFilter==="shop";
 const dlg=document.createElement(embedded?"section":"dialog");dlg.className="ec7-character";dlg.dataset.skinWardrobe="1";
 dlg.style.cssText="width:min(94vw,540px);max-height:88dvh;overflow:auto;background:#202927;color:#e3e5dc;border:1px solid #68735e;padding:14px;border-radius:8px;box-sizing:border-box";
 if(embedded)dlg.style.cssText="width:100%;max-width:1000px;margin:0 auto;padding:4px 0;box-sizing:border-box";
 dlg.setAttribute("aria-label",shop?"Skin Shop":"Character skins");
 dlg.innerHTML='<div style="display:flex;align-items:center;justify-content:space-between;gap:8px"><h2 style="margin:0">'+(shop?'Skin Shop':'Character')+'</h2><button class="btn" data-close>'+(embedded?'Back to More':'Close')+'</button></div><div data-content role="status">Loading skins…</div>';
 if(embedded)host.append(dlg);else {document.body.append(dlg);dlg.showModal()}
 let preview=null,closed=false;
 const close=()=>{if(closed)return;closed=true;controller.abort();preview?.abort();window.removeEventListener("irl-profile-change",close);routeSignal?.removeEventListener("abort",close);if(!embedded)dlg.close();dlg.remove();if(current?.close===close)current=null};
 const alive=()=>!closed&&!signal.aborted&&live()&&dlg.isConnected;
 current={close};routeSignal?.addEventListener("abort",close,{once:true});dlg.querySelector("[data-close]").onclick=()=>{if(embedded&&onBack)onBack();else close()};dlg.addEventListener("cancel",e=>{e.preventDefault();close()});dlg.addEventListener("close",close);window.addEventListener("irl-profile-change",close);
 try{
  const response=await fetch("./shared/skins/catalog-v1.json",{signal,credentials:"same-origin"});if(!response.ok)throw Error("Catalogue unavailable");
  const catalogue=await response.json();let models=null;try{const r=await fetch("./ma/skin-previews.json",{signal,credentials:"same-origin"});if(r.ok)models=await r.json()}catch{}if(!alive()){close();return}
  let local=JSON.parse(JSON.stringify(state??{})),purchasing=false,purchaseBlocked=false,notice="";
  const key=appearanceKey(owner);
  let active=displayedSkin(catalogue,local,equippedCompanionSkin(catalogue,local)??catalogue.base,models),selected=active,filter=initialFilter==="shop"?"shop":"owned";
  const root=dlg.querySelector("[data-content]");root.removeAttribute("role");
  let renderedId=null;
  root.innerHTML='<section data-skin-current style="margin:8px 0"><h3 data-current-name style="margin:4px 0"></h3><div data-model></div><section data-skin-boosts aria-label="Skin boosts" style="margin-top:8px;padding:10px;border:1px solid #68735e;border-radius:6px"></section></section><div style="display:flex;gap:6px;margin:12px 0 8px"><button class="btn" style="flex:1" data-filter="owned">Unlocked</button><button class="btn" style="flex:1" data-filter="locked">Locked</button><button class="btn" style="flex:1" data-filter="shop">Skin Shop</button></div><p class="tiny" data-shop-balance></p><p class="tiny" role="status" data-shop-notice></p><p data-skin-count class="tiny"></p><div data-list style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:6px"></div><section data-detail style="margin-top:10px"></section><p class="tiny">Equipped skin is saved to your account. Skill XP bonuses apply to eligible rewards. Existing fights keep their original loadout.</p>';
  const model=root.querySelector("[data-model]");
  function renderModel(row){
   if(renderedId===row?.id)return;renderedId=row?.id;model.dataset.previewSkin=row?.id??"";
   preview?.abort();preview=null;model.replaceChildren();
   if(!row){model.textContent="No skin available.";return}
   const isBase=row.id===catalogue.base,asset=previewModel(models,row.id);
   if(!canPreview(catalogue,local,row.id,models)){model.textContent="3D preview not published yet for "+row.name+".";return}
   const token=new AbortController();preview=token;
   model.innerHTML='<div class="ec7-stage" data-light="studio"><canvas hidden style="height:min(38dvh,320px);width:100%" aria-label="'+esc(row.name)+' 3D preview"></canvas><p data-ec7-status role="status">Loading 3D model…</p></div><div data-ec7-controls hidden><button class="btn" data-ec7-control="front">Front</button><button class="btn" data-ec7-control="back">Rear</button><button class="btn" data-ec7-control="in">Zoom +</button><button class="btn" data-ec7-control="out">Zoom −</button></div><p class="tiny" data-ec7-notes></p>';
   const options={signal:token.signal,live:()=>alive()&&preview===token};
   (isBase?import("./mobile-character-ec7.js").then(m=>{if(options.live()&&!token.signal.aborted)return m.mount(model,{},options)}):import("./mobile-avatar-tripo.mjs").then(m=>{if(options.live()&&!token.signal.aborted)return m.mountSkinPreview(model,asset,options)})).catch(()=>{if(!token.signal.aborted&&options.live()){model.replaceChildren();model.textContent="3D preview unavailable for "+row.name+". Close and reopen to retry."}});

  }
  function paintBoosts(row){
   const section=root.querySelector("[data-skin-boosts]"),info=skinBoostDetails(row);
   const chips=entries=>'<div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(110px,1fr));gap:5px;margin:6px 0">'+entries.map(v=>'<div style="padding:6px;background:#17241e;border-radius:4px"><small>'+esc(v.label)+'</small><br><b style="color:#a7d5a0">+'+esc(v.percent)+'%</b></div>').join("")+'</div>';
   const xpStatus=!info.xpBoosts.length?'<p class="tiny">No XP bonuses</p>':row.xpRewardEnabled?'<p class="tiny">Skill XP bonuses apply to eligible quest, daily and habit rewards while this skin is equipped. No combat XP.</p>':'<p class="tiny">Listed skill XP bonuses are not enabled for rewards yet.</p>';
   section.innerHTML='<h3 style="margin:0 0 4px;font-size:1em">Combat boosts</h3>'+(info.boosts.length?chips(info.boosts):'<p class="tiny">No bonus stats</p>')+(info.perk?'<h4 style="margin:8px 0 3px;color:#e4c68d">Passive · '+esc(info.perk.name)+'</h4>'+ (info.perk.effects.length?chips(info.perk.effects):'<p class="tiny">Effects capped by other boosts.</p>'):'<p class="tiny">No passive perk</p>')+'<h4 style="margin:8px 0 3px;color:#e4c68d">Skill XP boosts</h4>'+(info.xpBoosts.length?chips(info.xpBoosts):'')+xpStatus+(info.weapon?'<p class="tiny">Weapon: '+esc(info.weapon)+'</p>':'')+(info.boosts.length||info.perk?'<p class="tiny">Regional combat applies supported bonuses on the server when a new fight starts. No combat XP.</p>':'');
  }
  function paint(){
   if(!alive()){close();return}
   const all=wardrobeRows(catalogue,local),owned=all.filter(r=>r.owned),locked=all.filter(r=>!r.owned);
   const rows=filter==="owned"?owned:filter==="shop"?all.filter(r=>r.priceGP!==null):locked;
   if(!rows.some(r=>r.id===selected))selected=filter==="owned"?active:rows[0]?.id;
   const row=rows.find(r=>r.id===selected),shown=all.find(r=>r.id===active);
   const viewing=row??shown;
   paintBoosts(viewing);
   root.querySelector("[data-current-name]").textContent=viewing?viewing.name+(viewing.id===active?" · Active skin":" · Preview"):"No available skin";
   root.querySelector("[data-skin-count]").textContent=(filter==="owned"?owned.length+" unlocked":filter==="shop"?rows.length+" shop skins":locked.length+" locked")+(viewing&&viewing.id!==active&&shown?" · Active: "+shown.name:"");
   root.querySelector("[data-shop-balance]").textContent=filter==="shop"?"Gold balance: "+(Number.isFinite(local.coins)?local.coins.toLocaleString("en-GB")+" gp":"Sync required"):"";
   root.querySelector("[data-shop-notice]").textContent=notice;
   for(const b of root.querySelectorAll("[data-filter]"))b.setAttribute("aria-pressed",String(b.dataset.filter===filter));
   const list=root.querySelector("[data-list]");list.replaceChildren();
   for(const r of rows){
    const b=document.createElement("button");b.type="button";b.className="btn";b.style.cssText=buttonStyle;b.dataset.skinId=r.id;
    b.setAttribute("aria-pressed",String(r.id===selected));
    b.textContent=r.name+" · "+(r.id===active?"Selected":r.owned?"Unlocked":filter==="shop"?r.priceGP.toLocaleString("en-GB")+" gp":"Locked");
    b.onclick=()=>{if(purchasing)return;selected=r.id;paint()};list.append(b)
   }
   const detail=root.querySelector("[data-detail]");
   if(!row){detail.textContent="No skins in this category.";renderModel(shown);return}
   renderModel(row);
   const available=canDisplay(catalogue,local,row.id,models),same=row.id===active;
   const unlock=row.unlock.label||[row.unlock.type,row.unlock.id].filter(Boolean).join(" ");
   const sale=filter==="shop"&&row.priceGP!==null&&!row.owned;
   const price=row.priceGP,modelReady=canPreview(catalogue,local,row.id,models);
   const mayBuy=sale&&!row.salePaused&&modelReady&&!!owner&&typeof buy==="function"&&!purchasing&&!purchaseBlocked&&Number.isFinite(local.coins)&&local.coins>=price;
   const action=sale?(row.salePaused?"Sales paused":purchasing?"Purchasing…":purchaseBlocked?"Sync required":!modelReady?"Unavailable":!owner||!buy?"Sign in to purchase":local.coins<price?"Insufficient gold":"Buy for "+price.toLocaleString("en-GB")+" gp"):same?"Selected skin":available?"Use skin":row.owned?"Unavailable":"Locked";
   detail.innerHTML='<h3 style="margin:5px 0">'+esc(row.name)+'</h3><p class="tiny">'+esc(row.rarity)+' · '+esc(row.owned?"Unlocked":sale?"Shop exclusive":"Locked")+'</p>'+(row.owned?'':'<p class="tiny">Unlock: '+esc(unlock||"Not announced")+'</p>')+(row.owned&&!available?'<p class="tiny">Appearance asset not published.</p>':'')+'<button class="btn" style="width:100%" data-select'+(sale?!mayBuy?" disabled":"":!available||same?" disabled":"")+'>'+esc(action)+'</button>';
   detail.querySelector("[data-select]").onclick=async()=>{
    if(!alive())return;
    if(sale){
     if(!mayBuy||purchasing||purchaseBlocked||!confirm("Purchase "+row.name+" for "+price.toLocaleString("en-GB")+" gp?"))return;
     purchasing=true;notice="Confirming purchase…";paint();
     try{
      const result=await buy(fresh=>purchaseSkin(catalogue,fresh,row.id,models,price));
      if(!alive())return;
      if(result?.status==="confirmed"&&result.state){local=result.state;notice=row.name+" purchased.";filter="owned";selected=row.id;}
      else {notice=result?.status==="pending"?"Purchase awaiting cloud confirmation. Reopen after sync.":result?.status==="conflict"?"Cloud save conflict. Resolve before purchasing.":"Purchase not confirmed. Reopen to refresh your balance.";purchaseBlocked=true;}
     }catch{notice="Purchase not confirmed. Reopen to refresh.";purchaseBlocked=true;}
     finally{purchasing=false;if(alive())paint()}
     return;
    }
    if(!canDisplay(catalogue,local,row.id,models)||purchasing||purchaseBlocked)return;
    if(!buy||!owner)return;
    purchasing=true;notice="Confirming equipped skin…";paint();
    try{
     const result=await buy(fresh=>equipCompanionSkin(catalogue,fresh,row.id,models));
     if(!alive())return;
     if(result?.status==="confirmed"&&result.state){local=result.state;active=displayedSkin(catalogue,local,equippedCompanionSkin(catalogue,local),models);try{if(key)localStorage.setItem(key,active)}catch{}notice=row.name+" equipped.";}
     else {notice="Selection not confirmed. Reopen after sync.";purchaseBlocked=true;}
    }catch{notice="Selection not confirmed. Reopen after sync.";purchaseBlocked=true;}
    finally{purchasing=false;if(alive())paint()}
   };
  }
  for(const b of root.querySelectorAll("[data-filter]"))b.onclick=()=>{if(purchasing)return;filter=b.dataset.filter;selected=filter==="owned"?active:null;paint()};
  paint();
 }catch(e){if(alive())dlg.querySelector("[data-content]").textContent="Wardrobe unavailable. Close and reopen to retry.";else close()}
}
