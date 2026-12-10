// QO10: device-local portfolio preferences. Never mutates character state.
const choices=(value,allowed,fallback)=>allowed.includes(value)?value:fallback;
const bounded=x=>typeof x==='string'&&x.length>0&&x.length<=4096;
const date=x=>typeof x==='string'&&x.length<=32&&Number.isFinite(Date.parse(x))?new Date(x).toISOString():null;
const unique=xs=>[...new Set((Array.isArray(xs)?xs:[]).filter(bounded))].slice(0,512);
export function portfolioPreferences(raw){
 const recent=Object.entries(raw?.recent&&typeof raw.recent==='object'&&!Array.isArray(raw.recent)?raw.recent:{}).filter(([id,at])=>bounded(id)&&date(at)).sort((a,b)=>Date.parse(b[1])-Date.parse(a[1])).slice(0,128);
 return {pins:unique(raw?.pins),order:unique(raw?.order),category:bounded(raw?.category)?raw.category:'all',skill:bounded(raw?.skill)?raw.skill:'all',status:choices(raw?.status,['all','actionable','blocked','started','pinned'],'all'),group:choices(raw?.group,['none','category','skill'],'none'),layout:choices(raw?.layout,['compact','detailed'],'compact'),sort:choices(raw?.sort,['manual','recent'],'manual'),review:raw?.review===true,recent:Object.fromEntries(recent.map(([id,at])=>[id,date(at)]))};
}
export function normalizePortfolio(prefs,rows){
 const p=portfolioPreferences(prefs),categories=new Set(rows.map(r=>r.category)),skills=new Set(rows.flatMap(r=>r.skills||[]));
 if(p.category!=='all'&&!categories.has(p.category))p.category='all';
 if(p.skill!=='all'&&!skills.has(p.skill))p.skill='all';
 return p;
}
export function rememberAdventure(prefs,id,at,activeIds){
 const p=portfolioPreferences(prefs),stamp=date(at);
 if(!bounded(id)||!stamp||!activeIds.includes(id))return p;
 const previous=Object.hasOwn(p.recent,id)?p.recent[id]:null;
 if(previous&&previous>=stamp)return p;
 return portfolioPreferences({...p,recent:{...p.recent,[id]:stamp}});
}
export function portfolioOrder(rows,prefs){
 const p=portfolioPreferences(prefs);
 if(p.sort!=='recent')return p;
 const manual=new Map(p.order.map((id,i)=>[id,i]));
 const ordered=rows.filter(r=>r.status==='active').slice().sort((a,b)=>(p.recent[b.id]||'').localeCompare(p.recent[a.id]||'')||(manual.get(a.id)??Infinity)-(manual.get(b.id)??Infinity)||a.title.localeCompare(b.title)||a.id.localeCompare(b.id));
 return {...p,order:[...ordered.map(r=>r.id),...p.order.filter(id=>!ordered.some(r=>r.id===id))]};
}
export function reviewCandidates(rows,prefs,now,days=21){
 const p=portfolioPreferences(prefs),t=Date.parse(now);
 if(!p.review||!Number.isFinite(t)||!Number.isFinite(days)||days<1)return [];
 return rows.filter(r=>r.status==='active'&&!r.tracked&&!r.followup&&!p.pins.includes(r.id)&&Object.hasOwn(p.recent,r.id)&&t-Date.parse(p.recent[r.id])>=days*86400000).sort((a,b)=>p.recent[a.id].localeCompare(p.recent[b.id])).slice(0,3).map(r=>({id:r.id,title:r.title,lastOpened:p.recent[r.id]}));
}
