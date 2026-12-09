// QO7: one eligible adventure catalogue, no progression writes.
export const DISCOVER_PAGE_SIZE=12;
const norm=x=>String(x??'').trim().toLowerCase();
const uniq=xs=>[...new Set(xs.filter(x=>typeof x==='string'&&x.length))].sort((a,b)=>a.localeCompare(b));
export function discoverRows(projection,metadata=[]){
 if(!projection?.ok)return [];
 const meta=new Map(metadata.map(x=>[x.name,x])),rows=[];
 for(const r of projection.discover||[]){
  if(r.status!=='available'||!r.eligible||!r.next)continue;
  const n=r.next,c=projection.candidates.find(c=>c.id===r.id&&c.name===n.member&&c.allowed===true&&c.eligible===true&&c.visible===true&&c.completed===false);
  if(!c)continue;
  const m=meta.get(n.member)||{};
  // Only metadata for already eligible, projected members can enter results.
  if(m.hidden===true||m.regionOpen===false)continue;
  rows.push({id:r.id,title:r.title,member:n.member,objective:n.label,skill:n.skill||c.skill,skills:uniq(r.skills||[]),activity:r.category||c.activity,region:m.region||null,regionName:m.regionName||null,keeper:m.keeper||null,environment:m.environment||null,difficulty:m.difficulty||null,minutes:Number.isFinite(n.minutes)&&n.minutes>=0?n.minutes:null,kind:c.kind});
 }
 return rows;
}
export function discoverFacets(rows){
 return {skills:uniq(rows.flatMap(r=>r.skills)),activities:uniq(rows.map(r=>r.activity)),environments:uniq(rows.map(r=>r.environment)),difficulties:uniq(rows.map(r=>r.difficulty)),regions:[...new Map(rows.filter(r=>r.region).map(r=>[r.region,r.regionName||r.region])).entries()].sort((a,b)=>a[1].localeCompare(b[1]))};
}
export function discoverPage(rows,filter={}){
 const q=norm(filter.query),max=Number(filter.maximum)||0,match=(value,expected)=>!expected||expected==='all'||value===expected;
 const selected=rows.filter(r=>r.id!==filter.exclude&&match(r.activity,filter.activity)&&match(r.region,filter.region)&&match(r.difficulty,filter.difficulty)&&(!filter.environment||filter.environment==='all'||r.environment===filter.environment||r.environment==='Flexible')&&(!filter.skill||filter.skill==='all'||r.skills.includes(filter.skill))&&(!max||r.minutes!==null&&r.minutes<=max)&&(!q||[r.title,r.member,r.objective,r.skill,r.activity,r.regionName,r.keeper].some(v=>norm(v).includes(q))));
 const recommended=filter.mode==='recommended';
 // Transparent ordering only: explicit filters, short known next tasks, then title.
 selected.sort((a,b)=>(recommended||filter.sort==='time'?(a.minutes??Infinity)-(b.minutes??Infinity):0)||a.title.localeCompare(b.title)||a.id.localeCompare(b.id));
 const pages=Math.max(1,Math.ceil(selected.length/DISCOVER_PAGE_SIZE)),page=Math.min(pages-1,Math.max(0,Number.isInteger(filter.page)?filter.page:0));
 return {rows:selected.slice(page*DISCOVER_PAGE_SIZE,(page+1)*DISCOVER_PAGE_SIZE),count:selected.length,pages,page};
}
export function discoverDefaults(){return {mode:'all',query:'',skill:'all',activity:'all',region:'all',environment:'all',difficulty:'all',maximum:0,sort:'title',exclude:null,page:0}}
