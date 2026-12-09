import assert from 'node:assert/strict';

// QO1: visibility is derived from lifecycle, not historical receipts. Archived
// records stay accessible via QF5; no save fields or progression reducers change.
export function patchQuestVisibilityQO1(html){
 const replace=(a,b)=>{assert(html.includes(a),'QO1 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 // Completed chapters in an inactive line are history, not journal entries.
 replace('function qf3Visible(name,done=false){if(done)return true;try{','function qf3Visible(name,done=false){try{');
 const helpers = `
function qo1ArchiveShortcut(native){
 return native.some(q=>q.archive&&!q.archive.branch&&!q.done&&!q.locked&&qf3Visible(q.name))?window.irlQuestSyncMC9.archivePanel(native,S,esc):'';
}
function qo1ArchiveRecordsRow(r){
 return window.irlQuestSyncMC9.definitions.some(q=>q.archive&&qf2Id(q.name)===r.id);
}
function qo1OpenArchiveRecords(){
 const owner=window.irlAccountId?.();
 if(!owner||!window.irlProgressReady?.())return;
 // Read-only quest context: never pass live investigation actions to this view.
 const content=window.irlQuestSyncMC9.archivePanel([],S,esc);
 if(!content){toast('Investigation records unavailable.');return}
 showDialog('<section id="qo1-archive-records" class="mc4-dialog" aria-label="Archived investigation records"><h2>Archived investigation records</h2>'+content.replace('No active investigation. Resume an inactive path in the adventure archive.','Saved research and private records. Resume a questline from the adventure archive to continue investigations.')+'<button type="button" class="btn" id="qo1-archive-back">Back to adventure archive</button></section>');
 const host=el('qo1-archive-records');
 if(!host||window.irlAccountId?.()!==owner)return;
 bindArchiveVA2(host);
 el('qo1-archive-back').onclick=()=>{if(host.isConnected&&window.irlAccountId?.()===owner)qf5Open()};
}
window.addEventListener('irl-profile-change',()=>{if(el('qo1-archive-records'))closeDialog()});
`;
 replace('function renderMobileQuestsMC6(){',helpers+'\nfunction renderMobileQuestsMC6(){');
 replace('window.irlQuestSyncMC9.archivePanel(native,S,esc)+window.irlProgressMC6.journal','qo1ArchiveShortcut(native)+window.irlProgressMC6.journal');
 // A paused or abandoned Sims line must not leave a curriculum shortcut behind.
 replace("if(!qf7Catalogue()||!qf7Started())return;","if(!qf7Catalogue()||!qf7Started()||!qf7LineAllowed())return;");
 replace("if(!owner||!qf3Ready()||!qf7Catalogue()||!qf7Started())return;","if(!owner||!qf3Ready()||!qf7Catalogue()||!qf7Started()||!qf7LineAllowed())return;");
 // Only offer the historical panel on actual investigation rows of QF5.
 replace("card.dataset.qf5Id=r.id;","card.dataset.qf5Id=r.id;\n   if(qo1ArchiveRecordsRow(r)){const records=node('button','Open investigation records','btn');records.type='button';records.dataset.qo1Records='true';records.onclick=()=>{if(live()&&!busy)qo1OpenArchiveRecords()};card.append(records)}");
 return html;
}

// Runs during production publishing against the actual QF-patched HTML and
// delivered investigation module, in addition to the pre-existing QF fixtures.
export function verifyQuestVisibilityQO1(html,js){
 const w={};new Function('window',js)(w);
 const M=w.irlQuestSyncMC9,defs=M.definitions.filter(q=>q.archive&&!q.archive.branch),first=defs[0];
 assert(first&&defs.length===7);
 const state={name:first.owner,quests:{},discoveredQuests:{}};
 const native=M.models(state,new Set());
 const visible=html.match(/function qf3Visible\(name,done=false\)\{[^\n]+/)[0];
 const shortcut=html.match(/function qo1ArchiveShortcut\(native\)\{[\s\S]*?\n\}/)[0];
 const row=html.match(/function qo1ArchiveRecordsRow\(r\)\{[\s\S]*?\n\}/)[0];
 const harness=new Function('window','S','esc','qf2Id','qf2Allowed',visible+'\n'+shortcut+'\n'+row+'\nreturn {qf3Visible,qo1ArchiveShortcut,qo1ArchiveRecordsRow}');
 const qf2Id=n=>M.definitions.find(q=>q.name===n)?.line||null;
 let allowed=true;
 const h=harness(w,state,String,qf2Id,()=>allowed);
 assert(h.qf3Visible(first.name,true));
 assert(h.qo1ArchiveShortcut(native).includes('Open current investigation'));
 allowed=false;
 assert(!h.qf3Visible(first.name,true),'completed chapter must not resurrect an abandoned line');
 assert(!h.qf3Visible(first.name,false));
 assert.equal(h.qo1ArchiveShortcut(native),'');
 assert.equal(h.qo1ArchiveShortcut([]),'');
 assert(h.qo1ArchiveRecordsRow({id:first.line}));
 assert(!h.qo1ArchiveRecordsRow({id:'unrelated'}));
 const archived=M.archivePanel([],state,String);
 for(const label of ['Open private dossier','Submitted investigations','Knowledge graph','Collection','Documentary bookmark'])assert(archived.includes(label));
 assert(!archived.includes('data-va2-open='));
 assert(html.includes('qo1ArchiveShortcut(native)+window.irlProgressMC6.journal'));
 assert(html.includes('bindArchiveVA2(host)'));
 assert(html.includes('!qf7Started()||!qf7LineAllowed()'));

 assert(html.includes('if(S[key]&&!qf3Visible(S[key]))'));
 for(const m of html.matchAll(/<script>([\s\S]*?)<\/script>/g))new Function(m[1]);
 console.log('QO1 lifecycle visibility, archive-only research tools, stale tracker guard and published syntax passed');
}
