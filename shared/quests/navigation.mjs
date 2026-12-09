// QO3: UI-only navigation; account preferences are never progression state.
export const QUEST_SECTIONS=Object.freeze(['active','discover','archive']);
export const questSection=value=>QUEST_SECTIONS.includes(value)?value:'active';
export const questHash=value=>'#quests/'+questSection(value);
export function sectionFromHash(hash){const m=/^#quests\/(active|discover|archive)$/.exec(hash);return m?m[1]:null}
export function navForOwner(previous,owner){return previous?.owner===owner?previous:{owner,section:'active',scroll:{active:0,discover:0,archive:0}}}
export function navigateQuest(previous,owner,section,scroll=0){
 const s=navForOwner(previous,owner);return {...s,section:questSection(section),scroll:{...s.scroll,[s.section]:Number.isFinite(scroll)?Math.max(0,scroll):0}};
}
export function questDestination(p,id){
 if(!p?.ok||typeof id!=='string')return null;
 for(const section of QUEST_SECTIONS){const rows=section==='archive'?p.archive:p[section];if(rows?.some(r=>r.id===id))return section}
 return null;
}
