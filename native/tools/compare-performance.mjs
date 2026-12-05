// Compare two actual local F7 performance reports. No upload or account data.
import {readFile} from 'node:fs/promises';
const [a,b]=process.argv.slice(2);
if(!a||!b){console.error('Usage: node native/tools/compare-performance.mjs before.json after.json');process.exit(2)}
const before=JSON.parse(await readFile(a,'utf8')),after=JSON.parse(await readFile(b,'utf8'));
for(const r of [before,after])if(r.schema!==1||r.reason!=='completed'||!Array.isArray(r.samples_ms)||r.samples_ms.length<1||!r.settings||!r.summary||!Array.isArray(r.metrics))throw Error('Use completed F7 capture reports');
const mismatch=Object.keys(before.settings).filter(k=>JSON.stringify(before.settings[k])!==JSON.stringify(after.settings[k]));
if(mismatch.length)console.warn('Settings differ; not directly comparable: '+mismatch.join(', '));
const avg=(r,k)=>{const a=r.metrics.map(m=>m[k]).filter(Number.isFinite);return a.length?a.reduce((x,y)=>x+y,0)/a.length:null};
const peak=(r,k)=>{const a=r.metrics.map(m=>m[k]).filter(Number.isFinite);return a.length?Math.max(...a):null};
const rows=[];
const add=(name,x,y)=>rows.push({metric:name,before:Number.isFinite(x)?+x.toFixed(2):null,after:Number.isFinite(y)?+y.toFixed(2):null,change_pct:Number.isFinite(x)&&Number.isFinite(y)&&x!==0?+((y-x)/x*100).toFixed(2):null});
for(const k of ['fps','mean_ms','p50_ms','p95_ms','p99_ms','worst_ms','over_33ms','over_50ms','over_100ms'])add(k,before.summary[k],after.summary[k]);
for(const k of ['draw_calls','primitives','video_mib','texture_mib','static_mib','render_scale','stream_pending'])add('mean '+k,avg(before,k),avg(after,k));
add('peak streaming ms',peak(before,'stream_peak_ms'),peak(after,'stream_peak_ms'));
add('peak annex route ms',peak(before,'annex_route_ms'),peak(after,'annex_route_ms'));
for(const k of ['terrain_cache_bytes','terrain_cache_hits','terrain_cache_misses','atlas_tiles','atlas_graph_nodes','loaded_chunks','pending_chunks']){
 const highest=r=>{const values=r.metrics.map(m=>m.annex?.[k]).filter(Number.isFinite);return values.length?Math.max(...values):null};
 add('peak annex '+k,highest(before),highest(after));
}
console.table(rows);
if(mismatch.length)process.exitCode=1;
else {
 const regressions=rows.filter(r=>['p50_ms','p95_ms','p99_ms','mean_ms'].includes(r.metric)&&r.change_pct>10);
 if(regressions.length){console.warn('Matched frame-time regression >10%: '+regressions.map(r=>r.metric).join(', '));process.exitCode=1;}
}
