// QO9: archive filters, only actual timestamps; unknown remains unknown.
export function archiveDateRows(rows,month='',unknownOnly=false){
 if(!Array.isArray(rows))return [];
 return rows.filter(r=>{const at=typeof r.at==='string'&&Number.isFinite(Date.parse(r.at))?r.at:null;return unknownOnly?!at:!month||!!at&&at.slice(0,7)===month});
}
export function archiveCounts(rows){const counts={completed:0,'on-hold':0,abandoned:0,declined:0};for(const r of rows||[])if(Object.hasOwn(counts,r.status))counts[r.status]++;return counts}
export function nextRouteAction(spec,progress,canWork){
 if(!spec||!progress||spec.v?.done||!Array.isArray(spec.ids)||!Array.isArray(progress.statuses)||spec.ids.length!==progress.statuses.length)return null;
 let index=progress.statuses.findIndex((s,i)=>s==='available'&&canWork(progress,i));if(index<0)index=progress.statuses.findIndex((s,i)=>s==='skipped'&&canWork(progress,i));
 return index<0?null:{index,id:spec.ids[index],revisit:progress.statuses[index]==='skipped'};
}
