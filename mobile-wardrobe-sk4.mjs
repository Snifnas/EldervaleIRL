import {wardrobeRows,localSelection} from "./shared/skins/wardrobe.mjs";
const esc=s=>String(s??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
let current=null;
export async function openWardrobe(state){
 current?.close();
 const controller=new AbortController(),signal=controller.signal;
 const dlg=document.createElement("dialog");dlg.className="ec7-character";
 dlg.style.cssText="width:min(94vw,540px);max-height:88dvh;overflow:auto;background:#202927;color:#e3e5dc;border:1px solid #68735e;padding:16px;border-radius:8px";
 dlg.setAttribute("aria-label","Character wardrobe");
 dlg.innerHTML='<div class="row"><h2>Wardrobe</h2><button class="btn" data-close>Close</button></div><p class="tiny">Preview only. No account changes are saved.</p><div data-content role="status">Loading skins…</div>';
 document.body.append(dlg);dlg.showModal();
 let preview=null,closed=false;
 const close=()=>{if(closed)return;closed=true;controller.abort();preview?.abort();window.removeEventListener("irl-profile-change",close);dlg.close();dlg.remove();if(current?.close===close)current=null};
 current={close};dlg.querySelector("[data-close]").onclick=close;dlg.addEventListener("cancel",e=>{e.preventDefault();close()});dlg.addEventListener("close",close);window.addEventListener("irl-profile-change",close);
 try{
  const response=await fetch("./shared/skins/catalog-v1.json",{signal,credentials:"same-origin"});if(!response.ok)throw Error("Catalogue unavailable");
  const catalogue=await response.json();if(signal.aborted)return;
  // Copy only the skin sidecar; no references to live S or save methods.
  let local=state?.skinsV1===undefined?{}:{skinsV1:JSON.parse(JSON.stringify(state.skinsV1))};
  let filter="all",selected=wardrobeRows(catalogue,local).find(r=>r.active)?.id;
  const root=dlg.querySelector("[data-content]");
  function paint(){
   preview?.abort();preview=null;
   const rows=wardrobeRows(catalogue,local,filter);if(!rows.some(r=>r.id===selected))selected=rows[0]?.id;
   const row=rows.find(r=>r.id===selected);
   root.innerHTML='<label>Show <select data-filter>'+["all","owned","locked"].map(v=>'<option value="'+v+'"'+(filter===v?" selected":"")+'>'+v[0].toUpperCase()+v.slice(1)+'</option>').join("")+'</select></label><div data-list></div><section data-detail></section>';
   const list=root.querySelector("[data-list]");
   for(const r of rows){const b=document.createElement("button");b.type="button";b.className="btn";b.textContent=r.name+" · "+r.rarity+" · "+(r.active?"Active":r.owned?"Owned":"Locked");b.setAttribute("aria-pressed",String(r.id===selected));b.onclick=()=>{selected=r.id;paint()};list.append(b)}
   root.querySelector("[data-filter]").onchange=e=>{filter=e.target.value;paint()};
   const detail=root.querySelector("[data-detail]");
   if(!row){detail.textContent="No skins in this category.";return}
   detail.innerHTML='<h3>'+esc(row.name)+'</h3><p>Combat: '+esc(row.combat.style||"Unknown")+'</p><p>Weapon: '+esc(row.combat.weapon??"None")+' · Shield: '+esc(row.combat.shield??"None")+'</p><p>Perk: '+esc(row.perk??"None")+'</p><p>Unlock: '+esc(row.unlock.type??"Unknown")+' '+esc(row.unlock.id??"")+'</p><p>Boosts: '+esc(Object.entries(row.boosts).map(([k,v])=>k+" "+(typeof v==="number"?Math.round(v*100)+"%":"")).join(" · ")||"None")+'</p><div data-model></div><button class="btn" data-select'+(!row.owned||row.active?" disabled":"")+'>Preview as active</button>';
   detail.querySelector("[data-select]").onclick=()=>{const next=localSelection(catalogue,local,row.id);if(next){local=next;paint()}};
   const model=detail.querySelector("[data-model]");
   if(row.id===catalogue.base){
    const token=new AbortController();preview=token;
    model.innerHTML='<div class="ec7-stage"><canvas hidden aria-label="Base male native-source preview"></canvas><p data-ec7-status role="status">Loading base model…</p></div><div data-ec7-controls hidden><button class="btn" data-ec7-control="front">Front</button><button class="btn" data-ec7-control="back">Rear</button><button class="btn" data-ec7-control="in">Zoom +</button><button class="btn" data-ec7-control="out">Zoom −</button></div><p class="tiny" data-ec7-notes></p>';
    import("./mobile-character-ec7.js").then(m=>{if(!token.signal.aborted&&!signal.aborted)return m.mountLegacy(model,{}, {signal:token.signal,live:()=>!closed&&preview===token})}).catch(()=>{if(!token.signal.aborted)model.textContent="Base preview unavailable."});
   }else if(typeof row.preview==="string"&&/^assets\/skins\/[a-z0-9-]+\.webp$/.test(row.preview)){
    const img=document.createElement("img");img.alt=row.name;img.loading="lazy";img.src="./"+row.preview;img.style.maxWidth="100%";img.onerror=()=>{model.textContent="Preview unavailable."};model.append(img);
   }else model.textContent="Model preview not published.";
  }
  paint();
 }catch(e){if(!signal.aborted)dlg.querySelector("[data-content]").textContent="Wardrobe unavailable. Close and reopen to retry."}
}
