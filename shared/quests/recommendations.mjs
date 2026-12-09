// QF9: read-only suggestions; explicit interests and existing eligibility only.
export const RECOMMENDATION_LIMIT=8;
const text=(x,n=256)=>typeof x==='string'&&x.length>0&&x.length<=n;
const minutes=x=>x===null||Number.isFinite(x)&&x>=0;
const identity=x=>text(x,4096)&&/^(ordinary|specialist|media|game):(line|quest|route):[^\s]+$/.test(x);
export function recommendAdventures(candidates,{exclude=null,skill='all',activity='all',maximum=0,query=''}={}){
 if(!Array.isArray(candidates)||!Number.isFinite(maximum)||maximum<0)return [];
 const needle=String(query).trim().toLowerCase(),seen=new Set(),rows=[];
 for(const c of candidates){
  if(!c||!identity(c.id)||!text(c.name)||!text(c.title)||!text(c.skill)||!text(c.activity)||!minutes(c.minutes)||!['ordinary','specialist','media','game'].includes(c.kind)||c.allowed!==true||c.eligible!==true||c.completed!==false||c.visible!==true||c.id===exclude||seen.has(c.kind+':'+c.name))continue;
  if(skill!=='all'&&c.skill!==skill||activity!=='all'&&c.activity!==activity||maximum>0&&(c.minutes===null||c.minutes>maximum)||needle&&![c.name,c.title,c.skill,c.activity].some(t=>t.toLowerCase().includes(needle)))continue;
  seen.add(c.kind+':'+c.name);
  const known=c.known===true,progress=c.progress===true;
  rows.push({...c,known,progress,reason:skill!=='all'?'Matches '+skill:activity!=='all'?'Matches '+activity:progress?'Continue saved progress':known?'Already in your journal':'Explore a different adventure'});
 }
 rows.sort((a,b)=>Number(b.progress)-Number(a.progress)||Number(b.known)-Number(a.known)||(a.minutes??Infinity)-(b.minutes??Infinity)||a.name.localeCompare(b.name)||a.id.localeCompare(b.id));
 const groups=new Set(),first=[],rest=[];
 for(const r of rows){if(groups.has(r.id))rest.push(r);else{groups.add(r.id);first.push(r)}}
 return [...first,...rest].slice(0,RECOMMENDATION_LIMIT);
}
