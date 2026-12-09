// QF3: pure view helpers shared by publication and fixtures.
export const QF3_PAGE_SIZE=8;
export function qf3Actions(v){
 if(!v?.ok)return [];
 switch(v.status){
  case 'active':return ['pause','abandon'];
  case 'on-hold':return ['resume','abandon'];
  case 'abandoned':return ['resume'];
  case 'available':return v.eligible?['decline']:[];
  case 'declined':return ['restore'];
  default:return [];
 }
}
export function qf3Rows(views,filter='active',query='',page=0){
 const needle=String(query).trim().toLowerCase();
 const rows=views.filter(v=>qf3Actions(v).length&&(
  filter==='active'?v.status==='active':
  filter==='available'?v.status==='available':
  filter==='inactive'?['on-hold','abandoned','declined'].includes(v.status):true
 )&&(!needle||v.title.toLowerCase().includes(needle)||v.members.some(n=>n.toLowerCase().includes(needle))))
 .sort((a,b)=>a.title.localeCompare(b.title)||a.id.localeCompare(b.id));
 const pages=Math.max(1,Math.ceil(rows.length/QF3_PAGE_SIZE)),current=Math.min(pages-1,Math.max(0,Number.isInteger(page)?page:0));
 return {rows:rows.slice(current*QF3_PAGE_SIZE,(current+1)*QF3_PAGE_SIZE),total:rows.length,page:current,pages};
}
export function qf3Command(view,action,at){
 if(!qf3Actions(view).includes(action)||!Number.isSafeInteger(view.revision))return null;
 return {id:view.id,action,expectedRevision:view.revision,at};
}
export const QF3_LABELS={pause:'Put on hold',abandon:'Abandon',resume:'Resume',decline:'Decline',restore:'Restore to available'};
export const QF3_STATUS={active:'Active',available:'Available','on-hold':'On hold',abandoned:'Abandoned',declined:'Declined'};
export const QF3_CONFIRM={
 pause:'Remove this adventure from active objectives until you resume. All progress and earned rewards stay.',
 abandon:'Archive this adventure indefinitely. All progress and earned rewards stay. You can reopen it later; no completion reward will be granted.',
 resume:'Return this adventure to active objectives at its saved progress. Existing prerequisites still apply.',
 decline:'Hide this unstarted adventure from available objectives. You can restore it later.',
 restore:'Return this adventure to available quests without accepting it or claiming rewards.'
};
