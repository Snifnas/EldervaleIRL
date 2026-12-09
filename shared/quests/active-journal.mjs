// QO4: presentation-only ordering and filters. No progression or reward mutations.
const distinct=xs=>[...new Set((Array.isArray(xs)?xs:[]).filter(x=>typeof x==='string'&&x.length<=4096))].slice(0,512);
export function journalPreferences(raw){return {pins:distinct(raw?.pins),order:distinct(raw?.order),category:'all',skill:'all',status:'all',group:'none'}}
export function orderActiveAdventures(rows,prefs){
 const p=journalPreferences(prefs),pins=new Set(p.pins),order=new Map(p.order.map((id,i)=>[id,i]));
 return rows.filter(r=>r.status==='active').slice().sort((a,b)=>Number(pins.has(b.id))-Number(pins.has(a.id))||(order.get(a.id)??Infinity)-(order.get(b.id)??Infinity)||a.title.localeCompare(b.title)||a.id.localeCompare(b.id));
}
export function activeJournalView(projection,prefs={}){
 if(!projection?.ok)return {ok:false,hero:null,groups:[],count:0,categories:[],skills:[]};
 const rows=orderActiveAdventures(projection.active,prefs),hero=rows.find(r=>r.id===projection.tracked)||rows.find(r=>r.id===projection.followup)||null;
 const categories=[...new Set(rows.map(r=>r.category))].sort(),skills=[...new Set(rows.flatMap(r=>r.skills))].sort();
 const match=r=>(!prefs.category||prefs.category==='all'||r.category===prefs.category)&&(!prefs.skill||prefs.skill==='all'||r.skills.includes(prefs.skill))&&(!prefs.status||prefs.status==='all'||prefs.status==='actionable'&&!r.blocked||prefs.status==='blocked'&&r.blocked||prefs.status==='started'&&(r.progress.completed>0||r.progress.imported>0||r.members.some(m=>m.completed>0||m.skipped>0))||prefs.status==='pinned'&&prefs.pins?.includes(r.id));
 const grouped=new Map();
 for(const r of rows.filter(match)){const key=prefs.group==='category'?r.category:prefs.group==='skill'?r.next?.skill||r.skills[0]||'Other':'My adventures';if(!grouped.has(key))grouped.set(key,[]);grouped.get(key).push(r)}
 return {ok:true,hero,groups:[...grouped].map(([title,rows])=>({title,rows})),count:rows.length,categories,skills};
}
export function toggleJournalPin(prefs,id){const p=journalPreferences(prefs);return {...prefs,pins:p.pins.includes(id)?p.pins.filter(x=>x!==id):[...p.pins,id]}}
export function moveJournalAdventure(rows,prefs,id,direction){
 const p=journalPreferences(prefs),ordered=orderActiveAdventures(rows,p).map(r=>r.id),i=ordered.indexOf(id),j=i+direction;
 if(![-1,1].includes(direction)||i<0||j<0||j>=ordered.length||p.pins.includes(ordered[i])!==p.pins.includes(ordered[j]))return prefs;
 [ordered[i],ordered[j]]=[ordered[j],ordered[i]];return {...prefs,order:[...ordered,...p.order.filter(x=>!ordered.includes(x))]};
}
export function journalProgress(p){
 if(!p||!Number.isSafeInteger(p.total)||p.total<1||!Number.isSafeInteger(p.completed)||p.completed<0||p.completed>p.total)return null;
 const imported=Number.isSafeInteger(p.imported)&&p.imported>=0&&p.completed+p.imported<=p.total?p.imported:0;
 const skipped=Number.isSafeInteger(p.skipped)&&p.skipped>=0&&p.completed+imported+p.skipped<=p.total?p.skipped:0;
 return {completed:p.completed,imported,skipped,total:p.total,unit:p.unit,completePercent:p.completed/p.total*100,importPercent:imported/p.total*100};
}
