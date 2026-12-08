import {wardrobeRows,previewModel,canPreview,canDisplay,displayedSkin,appearanceKey,purchaseSkin,skinBoostDetails,equipCompanionSkin,equippedCompanionSkin,SKIN_RARITIES,skinRarity,filterSortSkinRarities,skinCatalogueRows,filterSkinCatalogue,skinThumbnail,skinInspection,compareSkins} from "./shared/skins/wardrobe.mjs";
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
  let thumbnails=null;try{const r=await fetch("./ma/skin-thumbnails.json",{signal,credentials:"same-origin"});if(r.ok)thumbnails=await r.json()}catch{}if(!alive()){close();return}
  let local=JSON.parse(JSON.stringify(state??{})),purchasing=false,purchaseBlocked=false,notice="";
  const key=appearanceKey(owner);
  let active=displayedSkin(catalogue,local,equippedCompanionSkin(catalogue,local)??catalogue.base,models),selected=active,filter=initialFilter==="shop"?"shop":"owned";
  const root=dlg.querySelector("[data-content]");root.removeAttribute("role");
  let inspecting=!shop,comparisonOpen=false,browseScroll=0,renderedId=null,rarityFilter="all",rarityOrder="catalogue",query="",skill="all",style="all",ownership="all",affordability="all";
  const filters=shop?[["shop","Shop"],["earnable","Earnable"],["all","All skins"],["owned","Owned"]]:[["owned","Unlocked"],["locked","Locked"],["shop","Skin Shop"]];
  root.innerHTML='<style>[data-ss3-layout]{display:grid;grid-template-columns:minmax(0,1fr);gap:16px}[data-ss3-controls]{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin:10px 0}[data-ss3-controls] label{min-width:0;font:12px system-ui,sans-serif}[data-ss3-controls] input,[data-ss3-controls] select{display:block;width:100%;min-width:0;min-height:44px;margin:4px 0 0}[data-ss3-tabs]{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:6px}[data-ss3-tabs] button{min-height:44px;padding:8px 4px;white-space:normal}[data-ss3-tabs] button[aria-pressed=true]{border-color:#e4c676;background:#3b4b37}[data-ss3-layout] [data-list]{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}[data-ss3-layout] [data-skin-id]{min-width:0;overflow-wrap:anywhere;display:flex;flex-direction:column;gap:5px;text-shadow:none}[data-ss3-layout] [data-skin-id]:focus-visible{outline:2px solid #f4e3a9;outline-offset:2px}[data-ss3-layout] [data-skin-rarity]{flex-wrap:wrap}[data-ss3-layout] [data-ss3-preview]{min-width:0;border:1px solid #586b59;padding:10px;border-radius:8px}@media(min-width:850px){[data-ss3-layout]{grid-template-columns:minmax(0,1.15fr) minmax(0,1fr)}[data-ss3-tabs]{grid-template-columns:repeat(4,minmax(0,1fr))}}@media(max-width:350px){[data-ss3-layout] [data-list]{grid-template-columns:minmax(0,1fr)}}[data-ss5-inspection][hidden],[data-ss5-catalogue][hidden],[data-ss3-tabs][hidden]{display:none!important}[data-ss3-layout][data-ss5-mode="browse"],[data-ss3-layout][data-ss5-mode="inspect"]{grid-template-columns:minmax(0,1fr)}[data-ss5-mode="browse"] [data-list]{grid-template-columns:repeat(auto-fit,minmax(min(100%,160px),1fr))}[data-ss5-mode="inspect"] [data-ss3-preview]{border:0;padding:0}[data-ss5-compare] table{width:100%;border-collapse:collapse;font-size:12px;table-layout:fixed}[data-ss5-compare] th,[data-ss5-compare] td{padding:7px 3px;border-bottom:1px solid #536154;text-align:right;overflow-wrap:anywhere}[data-ss5-compare] th:first-child,[data-ss5-compare] td:first-child{text-align:left;width:38%}[data-ss5-compare] th{color:#e5c78d}[data-ss5-compare] td[data-delta="up"]{color:#a8d9a5}[data-ss5-compare] td[data-delta="down"]{color:#ffb5a9}[data-ss5-compare] td[data-delta="equal"]{color:#c3cabe}</style><div data-ss3-tabs role="group" aria-label="Skin categories">'+filters.map(([id,label])=>'<button class="btn" type="button" data-filter="'+id+'">'+label+'</button>').join("")+'</div><p class="tiny" data-shop-balance></p><p class="tiny" role="status" data-shop-notice></p><div data-ss3-layout><section data-ss5-catalogue aria-label="Skin catalogue"><div data-ss3-controls><label style="grid-column:1/-1">Search skins<input type="search" data-skin-search placeholder="Name, skill, perk…" aria-label="Search skins"></label><label>Rarity<select data-rarity-filter aria-label="Filter by rarity"><option value="all">All rarities</option></select></label><label>Sort<select data-rarity-order aria-label="Sort by rarity"><option value="catalogue">Catalogue order</option><option value="highest">Highest rarity</option><option value="lowest">Lowest rarity</option><option value="price-low">Price: low to high</option><option value="price-high">Price: high to low</option><option value="name">Name A–Z</option></select></label><label>Skill XP<select data-skin-skill aria-label="Filter by boosted skill"><option value="all">All skills</option></select></label><label>Combat style<select data-skin-style aria-label="Filter by combat style"><option value="all">All styles</option></select></label><label>Ownership<select data-skin-ownership aria-label="Filter by ownership"><option value="all">All ownership</option><option value="owned">Owned</option><option value="unowned">Not owned</option></select></label><label>Affordability<select data-skin-affordability aria-label="Filter by affordability"><option value="all">Any price</option><option value="affordable">Can afford now</option><option value="unaffordable">Need more gold</option></select></label></div><button class="btn" type="button" data-skin-reset>Clear filters</button><p data-skin-count class="tiny" role="status" aria-live="polite"></p><div data-list></div><p data-empty class="tiny" hidden>No matching skins. Clear or change filters.</p></section><section data-ss3-preview data-ss5-inspection aria-label="Skin inspection"><button type="button" class="btn" data-ss5-back hidden>← Back to catalogue</button><section data-skin-current style="margin:8px 0"><h3 data-current-name style="margin:4px 0"></h3><div data-current-rarity style="margin:0 0 8px"></div><p data-ss5-meta class="tiny"></p><div data-model></div><section data-skin-boosts aria-label="Skin boosts" style="margin-top:8px;padding:10px;border:1px solid #68735e;border-radius:6px"></section></section><section data-detail style="margin-top:10px"></section><button class="btn" type="button" data-ss5-toggle aria-expanded="false" style="width:100%;margin-top:10px">Compare with equipped skin</button><section data-ss5-compare hidden aria-label="Skin comparison"></section></section></div><p class="tiny">Equipped skin is saved to your account. Skill XP bonuses apply to eligible rewards. Existing fights keep their original loadout.</p>';
  const model=root.querySelector("[data-model]"),raritySelect=root.querySelector("[data-rarity-filter]"),orderSelect=root.querySelector("[data-rarity-order]"),searchInput=root.querySelector("[data-skin-search]"),skillSelect=root.querySelector("[data-skin-skill]"),styleSelect=root.querySelector("[data-skin-style]"),ownershipSelect=root.querySelector("[data-skin-ownership]"),affordSelect=root.querySelector("[data-skin-affordability]");
  const options=(select,values)=>{for(const [id,label] of values){const option=document.createElement("option");option.value=id;option.textContent=label;select.append(option)}};
  options(raritySelect,SKIN_RARITIES.map(r=>[r.id,r.label]));
  const initialRows=wardrobeRows(catalogue,local);
  options(skillSelect,[...new Set(initialRows.filter(r=>r.xpRewardEnabled).flatMap(r=>skinBoostDetails(r).xpBoosts.map(x=>x.key)))].sort().map(x=>[x,x]));
  options(styleSelect,[...new Set(initialRows.map(r=>r.combat.style).filter(x=>typeof x==="string"&&x))].sort().map(x=>[x,x.charAt(0).toUpperCase()+x.slice(1)]));
  const controls=[raritySelect,orderSelect,searchInput,skillSelect,styleSelect,ownershipSelect,affordSelect];
  const resetFilters=()=>{rarityFilter="all";rarityOrder="catalogue";query="";skill=style=ownership=affordability="all"};
  const change=(input,set)=>input.onchange=()=>{if(!purchasing){set(input.value);paint()}};
  change(raritySelect,v=>rarityFilter=v);change(orderSelect,v=>rarityOrder=v);change(skillSelect,v=>skill=v);change(styleSelect,v=>style=v);change(ownershipSelect,v=>ownership=v);change(affordSelect,v=>affordability=v);
  searchInput.oninput=()=>{if(!purchasing){query=searchInput.value;paint()}};
  root.querySelector("[data-skin-reset]").onclick=()=>{if(!purchasing){resetFilters();paint()}};
  const availabilityText={equipped:"Equipped",owned:"Owned · ready to equip","owned-unavailable":"Owned · preview unavailable",paused:"Sales paused",unavailable:"Preview unavailable","sign-in":"Sign in to purchase","sync-required":"Sync required",purchasable:"Available to buy",unaffordable:"Insufficient gold",earnable:"Locked · earnable",locked:"Locked"};
  const priceText=r=>r.priceGP!==null?r.priceGP.toLocaleString("en-GB")+" gp":r.acquisition==="boss"?"Boss reward":r.acquisition==="quest"?"Quest reward":r.acquisition==="starter"?"Starter skin":"Unlock reward";

  const layout=root.querySelector("[data-ss3-layout]"),cataloguePane=root.querySelector("[data-ss5-catalogue]"),inspectionPane=root.querySelector("[data-ss5-inspection]"),backButton=root.querySelector("[data-ss5-back]"),compareToggle=root.querySelector("[data-ss5-toggle]"),comparePane=root.querySelector("[data-ss5-compare]");
  const scroller=()=>embedded?dlg.closest("#panel")??dlg:dlg;
  backButton.onclick=()=>{if(purchasing)return;const id=selected;inspecting=false;comparisonOpen=false;paint();const card=root.querySelector("[data-skin-id=\""+CSS.escape(id??"")+"\"]");card?.focus({preventScroll:true});scroller().scrollTop=browseScroll};
  compareToggle.onclick=()=>{comparisonOpen=!comparisonOpen;paint()};
  function renderModel(row){
   if(renderedId===row?.id)return;renderedId=row?.id;model.dataset.previewSkin=row?.id??"";
   preview?.abort();preview=null;model.replaceChildren();
   if(!row){model.textContent="No skin available.";return}
   const isBase=row.id===catalogue.base,asset=previewModel(models,row.id);
   if(!canPreview(catalogue,local,row.id,models)){model.textContent="3D preview not published yet for "+row.name+".";return}
   const token=new AbortController();preview=token;
   model.innerHTML='<div class="ec7-stage" data-light="studio"><canvas hidden style="height:min(54dvh,460px);width:100%;touch-action:none" aria-label="'+esc(row.name)+' 3D preview"></canvas><p data-ec7-status role="status">Loading 3D model…</p></div><div data-ec7-controls hidden><button class="btn" data-ec7-control="front" aria-label="Front view">Front</button><button class="btn" data-ec7-control="back" aria-label="Rear view">Rear</button><button class="btn" data-ec7-control="in" aria-label="Zoom in">Zoom +</button><button class="btn" data-ec7-control="out" aria-label="Zoom out">Zoom −</button></div><p class="tiny" data-ec7-notes></p>';
   const options={signal:token.signal,live:()=>alive()&&preview===token};
   (isBase?import("./mobile-character-ec7.js").then(m=>{if(options.live()&&!token.signal.aborted)return m.mount(model,{},options)}):import("./mobile-avatar-tripo.mjs").then(m=>{if(options.live()&&!token.signal.aborted)return m.mountSkinPreview(model,asset,options)})).catch(()=>{if(!token.signal.aborted&&options.live()){model.replaceChildren();model.textContent="3D preview unavailable for "+row.name+". Select the model again to retry.";renderedId=null}});

  }
  function paintBoosts(row){
   const section=root.querySelector("[data-skin-boosts]"),info=skinBoostDetails(row),inspection=skinInspection(row);
   const chips=entries=>'<div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(110px,1fr));gap:5px;margin:6px 0">'+entries.map(v=>'<div style="padding:6px;background:#17241e;border-radius:4px"><small>'+esc(v.label)+'</small><br><b style="color:#a7d5a0">+'+esc(v.percent)+'%</b></div>').join("")+'</div>';
   const xpStatus=!info.xpBoosts.length?'<p class="tiny">No XP bonuses</p>':row.xpRewardEnabled?'<p class="tiny">Skill XP bonuses apply to eligible quest, daily and habit rewards while this skin is equipped. No combat XP.</p>':'<p class="tiny">Listed skill XP bonuses are not enabled for rewards yet.</p>';
   section.innerHTML='<h3 style="margin:0 0 4px;font-size:1em">Combat boosts</h3>'+(info.boosts.length?chips(info.boosts):'<p class="tiny">No bonus stats</p>')+(info.perk?'<h4 style="margin:8px 0 3px;color:#e4c68d">Passive · '+esc(info.perk.name)+'</h4>'+ (info.perk.effects.length?chips(info.perk.effects):'<p class="tiny">Effects capped by other boosts.</p>'):'<p class="tiny">No passive perk</p>')+'<h4 style="margin:8px 0 3px;color:#e4c68d">Skill XP boosts</h4>'+(inspection?.xp.length?'<div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(125px,1fr));gap:6px">'+inspection.xp.map(x=>'<div style="padding:8px;background:#17241e;border-radius:4px"><div style="display:flex;align-items:center;gap:6px;min-height:32px">'+(window.irlSkillsMC2?.icon(x.key)??"")+'<small>'+esc(x.label)+'</small></div><br><b style="color:#a7d5a0">'+(row.xpRewardEnabled?'+'+esc(x.percent)+'%':esc(x.listed)+'% listed · inactive')+'</b><br><small>100 XP → '+esc(x.exampleXP)+' XP</small></div>').join("")+'</div>':'')+xpStatus+(info.weapon?'<p class="tiny">Weapon: '+esc(info.weapon)+'</p>':'')+(info.boosts.length||info.perk?'<p class="tiny">Catalogue modifiers are capped; regional combat uses server-confirmed profiles and supported effects for new fights. No combat XP.</p>':'');
  }

  function paintComparison(row,baseline){
   const cmp=compareSkins(row,baseline);compareToggle.hidden=!cmp;compareToggle.disabled=purchasing;compareToggle.setAttribute("aria-expanded",String(!!cmp&&comparisonOpen));compareToggle.textContent=comparisonOpen?"Hide comparison":"Compare with equipped skin";
   comparePane.hidden=!cmp||!comparisonOpen;if(comparePane.hidden){comparePane.replaceChildren();return}
   const value=x=>x?"+"+x+"%":"0%",delta=x=>x>0?"+"+x+" pp":x<0?x+" pp":"0 pp";
   const table=(title,rows)=>'<h4 style="color:#e5c78d;margin:12px 0 6px">'+title+'</h4>'+(rows.length?'<table><thead><tr><th scope="col">Modifier</th><th scope="col">Equipped</th><th scope="col">Selected</th><th scope="col">Change</th></tr></thead><tbody>'+rows.map(r=>'<tr data-ss5-stat="'+esc(r.key)+'"><th scope="row">'+esc(r.label)+'</th><td>'+value(r.current)+'</td><td>'+value(r.selected)+'</td><td data-delta="'+(r.delta>0?"up":r.delta<0?"down":"equal")+'">'+delta(r.delta)+'</td></tr>').join("")+'</tbody></table>':'<p class="tiny">No modifiers to compare.</p>');
   const kit=x=>'<b>'+esc(x.name)+'</b><br>'+rarityMarkup(x.rarity.id)+'<p class="tiny">'+esc(x.style??"Unknown combat style")+' · '+esc(x.weapon??"No weapon")+'<br>Passive: '+esc(x.perk??"None")+'</p>';
   comparePane.innerHTML='<h3 style="margin-top:12px">Equipped vs selected</h3><div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px"><div style="background:#17241e;padding:8px;border-radius:6px;min-width:0"><small>Equipped</small><br>'+kit(cmp.equipped)+'</div><div style="background:#17241e;padding:8px;border-radius:6px;min-width:0"><small>Selected</small><br>'+kit(cmp.selected)+'</div></div>'+(cmp.same?'<p class="tiny">This is your currently equipped skin.</p>':'')+table("Enabled skill XP bonuses",cmp.xp)+table("Capped catalogue combat modifiers",cmp.combat)+'<p class="tiny">pp = percentage points. Values include passive contributions up to existing caps. XP assumes an eligible reward and enough remaining XP capacity; regional combat may support only a subset. Neither preview nor comparison changes your equipped skin.</p>';
  }
  function paint(){
   if(!alive()){close();return}
   const all=skinCatalogueRows(catalogue,local,models,{owner,canBuy:typeof buy==="function"&&!purchaseBlocked,active});
   const rows=filterSkinCatalogue(all,{category:filter,rarity:rarityFilter,query,skill,style,ownership,affordability,order:rarityOrder});
   if(!rows.some(r=>r.id===selected))selected=filter==="owned"&&rows.some(r=>r.id===active)?active:rows[0]?.id;
   const row=rows.find(r=>r.id===selected),shown=all.find(r=>r.id===active);
   const viewing=row??(shop?null:shown);
   const baseline=all.find(r=>r.id===(equippedCompanionSkin(catalogue,local)??catalogue.base));
   layout.dataset.ss5Mode=shop?(inspecting?"inspect":"browse"):"legacy";cataloguePane.hidden=shop&&inspecting;inspectionPane.hidden=shop&&!inspecting;root.querySelector("[data-ss3-tabs]").hidden=shop&&inspecting;backButton.hidden=!shop||!inspecting;backButton.disabled=purchasing;
   paintBoosts(viewing);
   root.querySelector("[data-ss5-meta]").textContent=viewing?[(availabilityText[viewing.availability]??"Locked"),viewing.combat?.style??"Unknown style",viewing.combat?.weapon??"No weapon"].join(" · "):"";
   paintComparison(viewing,baseline);
   root.querySelector("[data-current-name]").textContent=viewing?viewing.name+(viewing.id===active?" · Active skin":" · Preview"):"No available skin";
   root.querySelector("[data-current-rarity]").innerHTML=viewing?rarityMarkup(viewing.rarity):"";
   raritySelect.value=rarityFilter;orderSelect.value=rarityOrder;if(searchInput.value!==query)searchInput.value=query;skillSelect.value=skill;styleSelect.value=style;ownershipSelect.value=ownership;affordSelect.value=affordability;for(const c of controls)c.disabled=purchasing;root.querySelector("[data-skin-reset]").disabled=purchasing;root.querySelector("[data-empty]").hidden=rows.length!==0;
   root.querySelector("[data-skin-count]").textContent=(filter==="owned"?rows.length+" unlocked":filter==="shop"?rows.length+" shop skins":filter==="earnable"?rows.length+" earnable skins":filter==="all"?rows.length+" skins":rows.length+" locked")+(rarityFilter!=="all"?" · "+skinRarity(rarityFilter).label:"")+(viewing&&viewing.id!==active&&shown?" · Active: "+shown.name:"");
   root.querySelector("[data-shop-balance]").textContent=(shop||filter==="shop")?"Gold balance: "+(Number.isFinite(local.coins)?local.coins.toLocaleString("en-GB")+" gp":"Sync required"):"";
   root.querySelector("[data-shop-notice]").textContent=notice;
   for(const b of root.querySelectorAll("[data-filter]")){b.setAttribute("aria-pressed",String(b.dataset.filter===filter));b.disabled=purchasing;}
   const list=root.querySelector("[data-list]");list.replaceChildren();
   for(const r of rows){
    const b=document.createElement("button");b.type="button";b.className="btn";b.style.cssText=buttonStyle;b.dataset.skinId=r.id;
    b.setAttribute("aria-pressed",String(r.id===selected));
    const tier=skinRarity(r.rarity),status=availabilityText[r.availability]??"Locked";b.disabled=purchasing;b.dataset.availability=r.availability;b.dataset.acquisition=r.acquisition;
    b.style.borderColor=tier.color;b.style.background="linear-gradient(135deg,"+tier.background+",#202927)";b.style.boxShadow=r.id===selected?"inset 0 0 0 1px "+tier.color:"none";
    const bonuses=r.details.xpBoosts.map(x=>'<small style="color:#A8D9A5">'+esc(x.key)+' +'+esc(x.percent)+'% XP'+(r.xpRewardEnabled?'':' (inactive)')+'</small>').join("");
    b.innerHTML=rarityMarkup(r.rarity)+'<span style="display:block;margin:4px 0 1px;font-weight:600;overflow-wrap:anywhere">'+esc(r.name)+'</span><small style="color:#d8d9cb">'+esc(r.combat.style||"Unknown style")+'</small>'+bonuses+'<span style="margin-top:auto;color:#e5c78d;font-weight:600">'+esc(priceText(r))+'</span><small style="color:#D2D9CB">'+esc(status)+(r.availability==="unaffordable"&&r.missingGP!==null?' · '+esc(r.missingGP.toLocaleString("en-GB"))+' gp short':'')+'</small>';
    const stage=document.createElement("span");stage.dataset.skinPortrait="1";stage.style.cssText="display:grid;place-items:center;aspect-ratio:1;width:100%;overflow:hidden;border-radius:6px;background:radial-gradient(ellipse at 50% 43%,"+tier.background+" 5%,#15221d 88%);border:1px solid "+tier.color+"55";
    const fallback=()=>{stage.replaceChildren();const text=document.createElement("small");text.textContent="Portrait unavailable";text.style.cssText="color:#c3cabe;text-align:center;padding:8px";stage.append(text)};
    const portrait=skinThumbnail(thumbnails,r.id,models,catalogue.base);
    if(portrait){const image=document.createElement("img");image.src="./ma/"+portrait.file;image.alt="";image.width=384;image.height=384;image.loading="lazy";image.decoding="async";image.dataset.skinThumbnail=r.id;image.style.cssText="width:100%;height:100%;display:block;object-fit:contain";image.addEventListener("error",fallback,{once:true});stage.append(image)}else fallback();
    b.prepend(stage);b.onclick=()=>{if(purchasing)return;selected=r.id;if(shop){browseScroll=scroller().scrollTop;inspecting=true;comparisonOpen=false}paint();if(shop){scroller().scrollTop=0;backButton.focus({preventScroll:true})}};list.append(b)
   }
   const detail=root.querySelector("[data-detail]");
   if(shop&&!inspecting){renderModel(null);detail.replaceChildren();return}
   if(!row){detail.textContent="No matching skin selected.";renderModel(viewing);return}
   renderModel(row);
   const available=canDisplay(catalogue,local,row.id,models),same=row.id===active;
   const unlock=row.unlock.label||[row.unlock.type,row.unlock.id].filter(Boolean).join(" ");
   const sale=(filter==="shop"||shop&&filter==="all")&&row.priceGP!==null&&!row.owned;
   const price=row.priceGP,modelReady=canPreview(catalogue,local,row.id,models);
   const mayBuy=sale&&!row.salePaused&&modelReady&&!!owner&&typeof buy==="function"&&!purchasing&&!purchaseBlocked&&Number.isFinite(local.coins)&&local.coins>=price;
   const action=sale?(row.salePaused?"Sales paused":purchasing?"Purchasing…":purchaseBlocked?"Sync required":!modelReady?"Unavailable":!owner||!buy?"Sign in to purchase":local.coins<price?"Insufficient gold":"Buy for "+price.toLocaleString("en-GB")+" gp"):same?"Selected skin":available?"Use skin":row.owned?"Unavailable":"Locked";
   detail.innerHTML='<section style="border-top:1px solid #68735e;padding:10px 0"><h3 style="margin:5px 0">Acquisition</h3><p style="color:#e5c78d;font-weight:600;margin:6px 0">'+esc(priceText(row))+'</p><p class="tiny">'+esc(availabilityText[row.availability]??"Locked")+'</p><p class="tiny">Requirement: '+esc(unlock||(row.acquisition==="starter"?"Available from the start":"Not announced"))+'</p>'+(row.priceGP!==null&&!row.owned&&row.missingGP!==null&&row.missingGP>0?'<p class="tiny">You need '+esc(row.missingGP.toLocaleString("en-GB"))+' more gp.</p>':'')+(row.owned&&!available?'<p class="tiny">Appearance asset not published.</p>':'')+'<button class="btn" style="width:100%;min-height:44px" data-select'+(sale?!mayBuy?" disabled":"":!available||same||purchasing||purchaseBlocked||!owner||!buy?" disabled":"")+'>'+esc(action)+'</button></section>';
   detail.querySelector("[data-select]").onclick=async()=>{
    if(!alive())return;
    if(sale){
     if(!mayBuy||purchasing||purchaseBlocked||!confirm("Purchase "+row.name+" for "+price.toLocaleString("en-GB")+" gp?"))return;
     purchasing=true;notice="Confirming purchase…";paint();
     try{
      const result=await buy(fresh=>purchaseSkin(catalogue,fresh,row.id,models,price));
      if(!alive())return;
      if(result?.status==="confirmed"&&result.state){local=result.state;notice=row.name+" purchased.";filter="owned";resetFilters();selected=row.id;}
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
  for(const b of root.querySelectorAll("[data-filter]"))b.onclick=()=>{if(purchasing)return;filter=b.dataset.filter;resetFilters();comparisonOpen=false;selected=filter==="owned"?active:null;paint()};
  paint();
 }catch(e){if(alive())dlg.querySelector("[data-content]").textContent="Wardrobe unavailable. Close and reopen to retry.";else close()}
}
