import {wardrobeRows,previewModel,canPreview,canDisplay,displayedSkin,appearanceKey} from "./shared/skins/wardrobe.mjs";
const esc=s=>String(s??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
let current=null;
const buttonStyle="text-align:left;white-space:normal;min-height:44px";
export async function openWardrobe(state,{owner=null,live=()=>true}={}){
 current?.close();
 if(!live())return;
 const controller=new AbortController(),signal=controller.signal;
 const dlg=document.createElement("dialog");dlg.className="ec7-character";dlg.dataset.skinWardrobe="1";
 dlg.style.cssText="width:min(94vw,540px);max-height:88dvh;overflow:auto;background:#202927;color:#e3e5dc;border:1px solid #68735e;padding:14px;border-radius:8px;box-sizing:border-box";
 dlg.setAttribute("aria-label","Character skins");
 dlg.innerHTML='<div style="display:flex;align-items:center;justify-content:space-between;gap:8px"><h2 style="margin:0">Character</h2><button class="btn" data-close>Close</button></div><div data-content role="status">Loading skins…</div>';
 document.body.append(dlg);dlg.showModal();
 let preview=null,closed=false;
 const close=()=>{if(closed)return;closed=true;controller.abort();preview?.abort();window.removeEventListener("irl-profile-change",close);dlg.close();dlg.remove();if(current?.close===close)current=null};
 const alive=()=>!closed&&!signal.aborted&&live()&&dlg.isConnected;
 current={close};dlg.querySelector("[data-close]").onclick=close;dlg.addEventListener("cancel",e=>{e.preventDefault();close()});dlg.addEventListener("close",close);window.addEventListener("irl-profile-change",close);
 try{
  const response=await fetch("./shared/skins/catalog-v1.json",{signal,credentials:"same-origin"});if(!response.ok)throw Error("Catalogue unavailable");
  const catalogue=await response.json();let models=null;try{const r=await fetch("./ma/skin-previews.json",{signal,credentials:"same-origin"});if(r.ok)models=await r.json()}catch{}if(!alive()){close();return}
  const local=state?.skinsV1===undefined?{}:{skinsV1:JSON.parse(JSON.stringify(state.skinsV1))};
  const key=appearanceKey(owner);let preferred=null;
  try{if(key)preferred=localStorage.getItem(key)}catch{}
  let active=displayedSkin(catalogue,local,preferred,models),selected=active,filter="owned";
  const root=dlg.querySelector("[data-content]");root.removeAttribute("role");
  let renderedId=null;
  root.innerHTML='<section data-skin-current style="margin:8px 0"><h3 data-current-name style="margin:4px 0"></h3><div data-model></div></section><div style="display:flex;gap:6px;margin:12px 0 8px"><button class="btn" style="flex:1" data-filter="owned">Unlocked skins</button><button class="btn" style="flex:1" data-filter="locked">Locked skins</button></div><p data-skin-count class="tiny"></p><div data-list style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:6px"></div><section data-detail style="margin-top:10px"></section><p class="tiny">Appearance on this device only. Combat and cloud equipment are unchanged.</p>';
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
  function paint(){
   if(!alive()){close();return}
   const all=wardrobeRows(catalogue,local),owned=all.filter(r=>r.owned),locked=all.filter(r=>!r.owned);
   const rows=filter==="owned"?owned:locked;
   if(!rows.some(r=>r.id===selected))selected=filter==="owned"?active:rows[0]?.id;
   const row=rows.find(r=>r.id===selected),shown=all.find(r=>r.id===active);
   const viewing=row??shown;
   root.querySelector("[data-current-name]").textContent=viewing?viewing.name+(viewing.id===active?" · Active skin":" · Preview"):"No available skin";
   root.querySelector("[data-skin-count]").textContent=(filter==="owned"?owned.length+" unlocked":locked.length+" locked or in development")+(viewing&&viewing.id!==active&&shown?" · Active: "+shown.name:"");
   for(const b of root.querySelectorAll("[data-filter]"))b.setAttribute("aria-pressed",String(b.dataset.filter===filter));
   const list=root.querySelector("[data-list]");list.replaceChildren();
   for(const r of rows){
    const b=document.createElement("button");b.type="button";b.className="btn";b.style.cssText=buttonStyle;b.dataset.skinId=r.id;
    b.setAttribute("aria-pressed",String(r.id===selected));
    b.textContent=r.name+" · "+(r.id===active?"Selected":r.owned?"Unlocked":r.status==="candidate"?"In development":"Locked");
    b.onclick=()=>{selected=r.id;paint()};list.append(b)
   }
   const detail=root.querySelector("[data-detail]");
   if(!row){detail.textContent="No skins in this category.";renderModel(shown);return}
   renderModel(row);
   const available=canDisplay(catalogue,local,row.id,models),same=row.id===active;
   const unlock=row.unlock.label||[row.unlock.type,row.unlock.id].filter(Boolean).join(" ");
   detail.innerHTML='<h3 style="margin:5px 0">'+esc(row.name)+'</h3><p class="tiny">'+esc(row.rarity)+' · '+esc(row.owned?"Unlocked":row.status==="candidate"?"In development":"Locked")+'</p>'+(row.owned?'':'<p class="tiny">Unlock: '+esc(unlock||"Not announced")+'</p>')+(row.owned&&!available?'<p class="tiny">Appearance asset not published.</p>':'')+'<button class="btn" style="width:100%" data-select'+(!available||same?" disabled":"")+'>'+esc(same?"Selected skin":available?"Use skin":row.owned?"Unavailable":"Locked")+'</button>';
   detail.querySelector("[data-select]").onclick=()=>{if(!alive()||!canDisplay(catalogue,local,row.id,models))return;active=row.id;try{if(key)localStorage.setItem(key,active)}catch{}paint()};
  }
  for(const b of root.querySelectorAll("[data-filter]"))b.onclick=()=>{filter=b.dataset.filter;selected=filter==="owned"?active:null;paint()};
  paint();
 }catch(e){if(alive())dlg.querySelector("[data-content]").textContent="Wardrobe unavailable. Close and reopen to retry.";else close()}
}
