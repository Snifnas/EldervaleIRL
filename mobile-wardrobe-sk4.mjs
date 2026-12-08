import {wardrobeRows,previewModel,canPreview,canDisplay,displayedSkin,appearanceKey,purchaseSkin,skinBoostDetails,equipCompanionSkin,equippedCompanionSkin,SKIN_RARITIES,skinRarity,filterSortSkinRarities} from "./shared/skins/wardrobe.mjs";
const esc=s=>String(s??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
let current=null;
const buttonStyle="text-align:left;white-space:normal;min-height:60px";
function rarityMarkup(id){
 const r=skinRarity(id);
 return '<span data-skin-rarity="'+r.id+'" style="display:inline-flex;align-items:center;gap:5px;width:fit-content;max-width:100%;padding:2px 7px;border:1px solid '+r.color+';border-radius:4px;background:'+r.background+';color:'+r.color+';font:600 11px/1.5 system-ui,sans-serif;letter-spacing:.04em"><span aria-hidden="true">'+r.symbol+'</span>'+r.label+(r.rank?'<span aria-label="Tier '+r.rank+' of 6" style="font-size:10px">'+r.rank+'/6</span>':'')+'</span>';
}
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
  let renderedId=null,rarityFilter="all",rarityOrder="catalogue";
  root.innerHTML='<section data-skin-current style="margin:8px 0"><h3 data-current-name style="margin:4px 0"></h3><div data-current-rarity style="margin:0 0 8px"></div><div data-model></div><section data-skin-boosts aria-label="Skin boosts" style="margin-top:8px;padding:10px;border:1px solid #68735e;border-radius:6px"></section></section><div style="display:flex;gap:6px;margin:12px 0 8px"><button class="btn" style="flex:1" data-filter="owned">Unlocked</button><button class="btn" style="flex:1" data-filter="locked">Locked</button><button class="btn" style="flex:1" data-filter="shop">Skin Shop</button></div><div style="display:flex;flex-wrap:wrap;gap:8px;margin:8px 0"><label style="flex:1;min-width:120px;font-size:12px">Rarity<select data-rarity-filter aria-label="Filter by rarity" style="display:block;width:100%;min-height:44px;margin-top:3px"><option value="all">All rarities</option></select></label><label style="flex:1;min-width:120px;font-size:12px">Order<select data-rarity-order aria-label="Sort by rarity" style="display:block;width:100%;min-height:44px;margin-top:3px"><option value="catalogue">Catalogue order</option><option value="highest">Highest rarity</option><option value="lowest">Lowest rarity</option></select></label></div><p class="tiny" data-shop-balance></p><p class="tiny" role="status" data-shop-notice></p><p data-skin-count class="tiny"></p><div data-list style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:6px"></div><section data-detail style="margin-top:10px"></section><p class="tiny">Equipped skin is saved to your account. Skill XP bonuses apply to eligible rewards. Existing fights keep their original loadout.</p>';
  const model=root.querySelector("[data-model]"),raritySelect=root.querySelector("[data-rarity-filter]"),orderSelect=root.querySelector("[data-rarity-order]");
  for(const r of SKIN_RARITIES){const option=document.createElement("option");option.value=r.id;option.textContent=r.label;raritySelect.append(option)}
  raritySelect.onchange=()=>{if(purchasing){raritySelect.value=rarityFilter;return}rarityFilter=raritySelect.value;paint()};
  orderSelect.onchange=()=>{if(purchasing){orderSelect.value=rarityOrder;return}rarityOrder=orderSelect.value;paint()};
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
   const category=filter==="owned"?owned:filter==="shop"?all.filter(r=>r.priceGP!==null):locked;
   const rows=filterSortSkinRarities(category,{rarity:rarityFilter,order:rarityOrder});
   if(!rows.some(r=>r.id===selected))selected=filter==="owned"&&rows.some(r=>r.id===active)?active:rows[0]?.id;
   const row=rows.find(r=>r.id===selected),shown=all.find(r=>r.id===active);
   const viewing=row??shown;
   paintBoosts(viewing);
   root.querySelector("[data-current-name]").textContent=viewing?viewing.name+(viewing.id===active?" · Active skin":" · Preview"):"No available skin";
   root.querySelector("[data-current-rarity]").innerHTML=viewing?rarityMarkup(viewing.rarity):"";
   raritySelect.value=rarityFilter;orderSelect.value=rarityOrder;raritySelect.disabled=orderSelect.disabled=purchasing;
   root.querySelector("[data-skin-count]").textContent=(filter==="owned"?rows.length+" unlocked":filter==="shop"?rows.length+" shop skins":rows.length+" locked")+(rarityFilter!=="all"?" · "+skinRarity(rarityFilter).label:"")+(viewing&&viewing.id!==active&&shown?" · Active: "+shown.name:"");
   root.querySelector("[data-shop-balance]").textContent=filter==="shop"?"Gold balance: "+(Number.isFinite(local.coins)?local.coins.toLocaleString("en-GB")+" gp":"Sync required"):"";
   root.querySelector("[data-shop-notice]").textContent=notice;
   for(const b of root.querySelectorAll("[data-filter]"))b.setAttribute("aria-pressed",String(b.dataset.filter===filter));
   const list=root.querySelector("[data-list]");list.replaceChildren();
   for(const r of rows){
    const b=document.createElement("button");b.type="button";b.className="btn";b.style.cssText=buttonStyle;b.dataset.skinId=r.id;
    b.setAttribute("aria-pressed",String(r.id===selected));
    const tier=skinRarity(r.rarity),status=r.id===active?"Selected":r.owned?"Unlocked":filter==="shop"?r.priceGP.toLocaleString("en-GB")+" gp":"Locked";
    b.style.borderColor=tier.color;b.style.background="linear-gradient(135deg,"+tier.background+",#202927)";b.style.boxShadow=r.id===selected?"inset 0 0 0 1px "+tier.color:"none";
    b.innerHTML=rarityMarkup(r.rarity)+'<span style="display:block;margin:4px 0 1px;font-weight:600;overflow-wrap:anywhere">'+esc(r.name)+'</span><small style="display:block;font-weight:normal;color:#D2D9CB">'+esc(status)+'</small>';
    b.onclick=()=>{if(purchasing)return;selected=r.id;paint()};list.append(b)
   }
   const detail=root.querySelector("[data-detail]");
   if(!row){detail.textContent=rarityFilter==="all"?"No skins in this category.":"No "+skinRarity(rarityFilter).label.toLowerCase()+" skins in this category.";renderModel(shown);return}
   renderModel(row);
   const available=canDisplay(catalogue,local,row.id,models),same=row.id===active;
   const unlock=row.unlock.label||[row.unlock.type,row.unlock.id].filter(Boolean).join(" ");
   const sale=filter==="shop"&&row.priceGP!==null&&!row.owned;
   const price=row.priceGP,modelReady=canPreview(catalogue,local,row.id,models);
   const mayBuy=sale&&!row.salePaused&&modelReady&&!!owner&&typeof buy==="function"&&!purchasing&&!purchaseBlocked&&Number.isFinite(local.coins)&&local.coins>=price;
   const action=sale?(row.salePaused?"Sales paused":purchasing?"Purchasing…":purchaseBlocked?"Sync required":!modelReady?"Unavailable":!owner||!buy?"Sign in to purchase":local.coins<price?"Insufficient gold":"Buy for "+price.toLocaleString("en-GB")+" gp"):same?"Selected skin":available?"Use skin":row.owned?"Unavailable":"Locked";
   detail.innerHTML='<h3 style="margin:5px 0">'+esc(row.name)+'</h3>'+rarityMarkup(row.rarity)+'<p class="tiny">'+esc(row.owned?"Unlocked":sale?"Shop exclusive":"Locked")+'</p>'+(row.owned?'':'<p class="tiny">Unlock: '+esc(unlock||"Not announced")+'</p>')+(row.owned&&!available?'<p class="tiny">Appearance asset not published.</p>':'')+'<button class="btn" style="width:100%" data-select'+(sale?!mayBuy?" disabled":"":!available||same?" disabled":"")+'>'+esc(action)+'</button>';
   detail.querySelector("[data-select]").onclick=async()=>{
    if(!alive())return;
    if(sale){
     if(!mayBuy||purchasing||purchaseBlocked||!confirm("Purchase "+row.name+" for "+price.toLocaleString("en-GB")+" gp?"))return;
     purchasing=true;notice="Confirming purchase…";paint();
     try{
      const result=await buy(fresh=>purchaseSkin(catalogue,fresh,row.id,models,price));
      if(!alive())return;
      if(result?.status==="confirmed"&&result.state){local=result.state;notice=row.name+" purchased.";filter="owned";rarityFilter="all";selected=row.id;}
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
  for(const b of root.querySelectorAll("[data-filter]"))b.onclick=()=>{if(purchasing)return;filter=b.dataset.filter;rarityFilter="all";selected=filter==="owned"?active:null;paint()};
  paint();
 }catch(e){if(alive())dlg.querySelector("[data-content]").textContent="Wardrobe unavailable. Close and reopen to retry.";else close()}
}
