// QF6: separate sparse stage history, canonical legacy receipts stay contiguous.
export const ROUTE_FIELD='questRouteProgressV1';
const obj=x=>x!==null&&typeof x==='object'&&!Array.isArray(x)&&(Object.getPrototypeOf(x)===Object.prototype||Object.getPrototypeOf(x)===null);
const nat=x=>Number.isSafeInteger(x)&&x>=0;
const stamp=x=>typeof x==='string'&&Number.isFinite(Date.parse(x))&&new Date(x).toISOString()===x;
const own=(o,k)=>obj(o)&&Object.hasOwn(o,k)?o[k]:undefined;
const validKey=x=>typeof x==='string'&&/^(media|game):[a-z0-9-]{1,100}$/.test(x);
export function routeLedger(s){
 if(!obj(s))return null;if(!Object.hasOwn(s,ROUTE_FIELD))return {schema:1,revision:0,routes:{}};
 const v=s[ROUTE_FIELD];if(!obj(v)||v.schema!==1||!nat(v.revision)||!obj(v.routes)||Object.keys(v.routes).length>128)return null;
 for(const [k,r] of Object.entries(v.routes)){
  if(!validKey(k)||!obj(r)||!nat(r.total)||r.total<2||r.total>512||!nat(r.archived)||r.archived>=r.total||!obj(r.steps))return null;
  for(const [j,x] of Object.entries(r.steps))if(!/^(0|[1-9][0-9]*)$/.test(j)||Number(j)<r.archived||Number(j)>=r.total||!obj(x)||typeof x.id!=='string'||!['skipped','completed'].includes(x.status)||!stamp(x.at))return null;
 }
 return v;
}
export function routeView(s,k,ids,archived,records){
 const ledger=routeLedger(s);if(!ledger||!validKey(k)||!Array.isArray(ids)||ids.length<2||ids.length>512||new Set(ids).size!==ids.length||ids.some(x=>typeof x!=='string')||!nat(archived)||archived>ids.length||!Array.isArray(records)||archived+records.length>ids.length)return null;
 const prefix=archived+records.length,row=own(ledger.routes,k),steps=row?.steps??{};
 if(row&&(row.total!==ids.length||row.archived!==archived))return null;
 if(records.some((r,i)=>!r||r.id!==ids[archived+i]||typeof r.at!=='string'||!r.at||r.at.length>64))return null;
 for(const [j,x] of Object.entries(steps)){const i=Number(j);if(x.id!==ids[i]||i<prefix&&(x.status!=='completed'||x.at>records[i-archived].at)||i===prefix&&x.status==='completed')return null}
 let frontier=prefix;while(frontier<ids.length&&own(steps,String(frontier)))frontier++;
 if(Object.keys(steps).some(j=>Number(j)>frontier))return null;
 const statuses=ids.map((id,i)=>i<archived?'archived':i<prefix?'completed':own(steps,String(i))?.status??(i===frontier?'available':'locked'));
 return {prefix,frontier,statuses,revision:ledger.revision,hasLedger:!!row,completed:statuses.filter(x=>x==='completed').length,skipped:statuses.filter(x=>x==='skipped').length,history:ids.flatMap((id,i)=>{
  const status=statuses[i];return ['archived','completed','skipped'].includes(status)?[{id,index:i,status,at:own(steps,String(i))?.at??(i>=archived&&i<prefix?records[i-archived].at:null)}]:[];
 })};
}
export function routeCanWork(v,i){return !!v&&nat(i)&&['available','skipped'].includes(v.statuses[i])&&(i!==v.statuses.length-1||v.prefix===i)}
export function routeCanSkip(v,i){return !!v&&nat(i)&&i===v.frontier&&i<v.statuses.length-1&&v.statuses[i]==='available'}
function put(s,k,ids,archived,i,status,at){
 const v=routeLedger(s),old=own(v?.routes,k);if(!v||v.revision===Number.MAX_SAFE_INTEGER||!stamp(at)||!old&&Object.keys(v.routes).length>=128)return null;
 return {schema:1,revision:v.revision+1,routes:{...v.routes,[k]:{total:ids.length,archived,steps:{...(old?.steps||{}),[i]:{id:ids[i],status,at}}}}};
}
export function skipRoute(s,k,ids,archived,records,i,revision,at){
 const v=routeView(s,k,ids,archived,records);if(!v||v.revision!==revision||!routeCanSkip(v,i))return null;
 const ledger=put(s,k,ids,archived,i,'skipped',at);return ledger?{...s,[ROUTE_FIELD]:ledger}:null;
}
// Returns a write plan, never touches the input or rewards. Canonical at is the
// reconciliation time for deferred receipts; the sparse ledger retains original at.
export function finishRoute(s,k,ids,archived,records,i,at){
 const v=routeView(s,k,ids,archived,records);if(!routeCanWork(v,i)||!stamp(at)||records.length&&Number.isFinite(Date.parse(records.at(-1).at))&&Date.parse(at)<Date.parse(records.at(-1).at))return null;
 if(!v.hasLedger&&i===v.prefix)return {ledger:null,append:[{id:ids[i],at}],before:v.prefix,after:i+1};
 const ledger=put(s,k,ids,archived,i,'completed',at);if(!ledger)return null;
 const rows=ledger.routes[k].steps,append=[];let prefix=v.prefix;
 while(prefix<ids.length&&own(rows,String(prefix))?.status==='completed'){append.push({id:ids[prefix],at});prefix++}
 return {ledger,append,before:v.prefix,after:prefix};
}
