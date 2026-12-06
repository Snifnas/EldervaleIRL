import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';
const w={};for(const p of ['mobile-skills-mc2.js','mobile-quest-sync-mc9.js','mobile-archive-va7.js','mobile-archive-va4.js','mobile-archive-va5.js','mobile-archive-va6.js','mobile-progress-mc6.js','mobile-reward-mc5.js'])new Function('window',await readFile(p,'utf8'))(w);
const M=w.irlQuestSyncMC9,I=w.irlSkillsMC2,J=w.irlProgressMC6;
const s={name:'nuninhooo',quests:{'Beyond the Veil':1,'The Art of Understanding':4,'Future native quest':2},questCompletions:{'The Art of Understanding':{t:'2026-12-01'}},discoveredQuests:{'Beyond the Veil':true,'Future native quest':true},questMinutes:{'Beyond the Veil':{1:12}},trackedQuest:'Beyond the Veil',log:[{quest:'Future native quest',k:'Crafting'}]};
const before=JSON.stringify(s),base=new Set(['Known shared quest']),all=M.models(s,base),get=n=>all.find(q=>q.name===n);
const unread=M.models({name:'nuninhooo'},base);const book=unread.find(q=>q.name==='Beyond the Veil');assert.equal(book.book,'The Law of the Sublime · Robert Greene');assert.equal(book.p,0);assert(!book.locked);assert(!book.known);assert(M.readingShortcut(unread,x=>x).includes('The Law of the Sublime'));assert(M.readingShortcut(unread,x=>x).includes('data-mc9-reading'));assert.equal(M.readingShortcut(M.models({name:'other'},base),x=>x),'');assert.equal(M.addOpportunities({Magic:0},[book]).Magic,1);assert(J.questCard(book).includes(book.book));assert(M.definitions.length>=13);assert.equal(get('Beyond the Veil').total,13);assert.equal(get('Beyond the Veil').p,1);assert.equal(get('Beyond the Veil').logged,12);assert(get('Beyond the Veil').tracked);assert(get('Beyond the Veil').canTrack);assert(get('The Art of Understanding').done);assert(get('The Familiar Stranger').locked);assert(!get('Beyond the Words I: The Guarded Patient').locked);assert.equal(get('Future native quest').total,null);assert(M.preserve(s,'Beyond the Veil',base));assert(M.preserve(s,'Future native quest',base));assert(!M.preserve(s,'The Art of Understanding',base));assert(!M.preserve(s,'Known shared quest',base));assert.equal(M.models({name:'other'},base).length,0);assert.equal(JSON.stringify(s),before);
for(const k of I.skillNames){assert(I.icon(k).includes('<svg'));assert(J.questCard({name:'x',skill:k,p:0,total:1,step:'x',nativeOnly:true,description:'native'}).includes(I.icon(k)));assert(w.irlRewardMC5.markup({skill:k,kind:'action',xp:[{skill:k,amount:1}],details:[]},{reduce:true,intensity:'off'}).includes(I.icon(k)))}
assert.equal(I.icon('unknown'),'');let card=J.questCard(get('Beyond the Veil'));assert(card.includes('data-mc9-complete'));assert(card.includes('+165 Magic XP'));assert(card.includes('Actual reading minutes'));assert(!card.includes('data-mc6-log'));assert(!J.questCard(book).includes('data-mc9-complete'));assert(!J.questCard(get('Future native quest')).includes('NaN'));assert(!J.questCard(get('Future native quest')).includes('/null'));
const h=await readFile('index.html','utf8'),sw=await readFile('sw.js','utf8');assert(h.includes('preserveNativeQuestMC9(S.trackedQuest)'));assert(h.includes('mobileSkillIconMC9(k)'));assert(sw.includes('./mobile-quest-sync-mc9.js'));console.log('MC9 native quest projection, owner isolation, progress preservation and canonical skill icon checks passed.');

// DR3: actual native fixed chapter budget and completion receipt, including stale command and final reward replay protection.
const stamp='2026-12-05T12:00:00.000Z',makeState=()=>({name:'nuninhooo',quests:{'Beyond the Veil':1},discoveredQuests:{'Beyond the Veil':true},questMinutes:{'Beyond the Veil':{1:12}},questCompletions:{},xp:{Magic:0,Prayer:0,Runecraft:0,Crafting:0},inventory:{},collection:[],log:[],coins:0,qp:0,trackedQuest:'Beyond the Veil',milestones:{}});
const fixture=makeState(),digest='a'.repeat(64),hooks=z=>({gain:(k,x)=>z.xp[k]+=x,message:()=>{},grant:n=>{z.inventory[n]=(z.inventory[n]||0)+1;if(!z.collection.includes(n))z.collection.push(n)},milestone:(id,kind,name,detail,t)=>z.milestones[id]={kind,name,detail,t},objective:()=>{}});
let cmd=M.prepareReading(fixture,'Beyond the Veil',1,63,stamp);assert.equal(cmd.record.xp,165);assert.equal(cmd.record.credited,63);assert.equal(M.prepareReading(fixture,'Beyond the Veil',2,63,stamp),null);assert.equal(M.prepareReading({...fixture,name:'other'},'Beyond the Veil',1,63,stamp),null);assert.equal(M.prepareReading({...fixture,discoveredQuests:{}},'Beyond the Veil',1,63,stamp),null);assert.equal(M.prepareReading(fixture,'Beyond the Veil',1,0,stamp),null);
let stale=makeState();stale.questMinutes['Beyond the Veil'][1]=13;assert.equal(M.applyReading(stale,cmd,digest,hooks(stale)),null);assert.equal(stale.xp.Magic,0);
assert(M.applyReading(fixture,cmd,digest,hooks(fixture)));assert.equal(fixture.quests['Beyond the Veil'],2);assert.equal(fixture.xp.Magic,165);assert.equal(fixture.questMinutes['Beyond the Veil'][1],75);assert.equal(fixture.sublimeChronicleV1['Beyond the Veil'][1].id,'activity:'+digest);assert.equal(fixture.trackedQuest,'Beyond the Veil');assert.equal(M.applyReading(fixture,cmd,digest,hooks(fixture)),null);assert.equal(fixture.xp.Magic,165);
let final=makeState();final.quests['Beyond the Veil']=12;let end=M.prepareReading(final,'Beyond the Veil',12,90,stamp);assert(M.applyReading(final,end,digest,hooks(final)).finished);assert.equal(final.quests['Beyond the Veil'],13);assert.equal(final.xp.Prayer,410);assert.equal(final.xp.Magic,400);assert.equal(final.xp.Runecraft,120);assert.equal(final.xp.Crafting,80);assert.equal(final.coins,1800);assert.equal(final.qp,3);assert.equal(final.trackedQuest,null);assert.equal(final.questCompletions['Beyond the Veil'].item,'The Law of the Sublime');for(const n of ['The Law of the Sublime','Pendant of the Sublime','Mantle of Wonder','The Celestial Sphere']){assert.equal(final.inventory[n],1);assert.equal(final.boundRewards[n],1)}assert.equal(final.inventory['Masterwork Seal'],1);assert.equal(final.milestones['scholar:greene:sl2'].name,'Beyond the Ordinary');assert.equal(M.applyReading(final,end,digest,hooks(final)),null);assert.equal(final.coins,1800);
assert(!h.includes('panel.innerHTML=window.irlQuestSyncMC9.readingShortcut(native,esc)+M.board'));assert(h.includes('nativeReadingCompleteMC9'));console.log('DR3 reading reward, owner, stale time, duplicate, final receipt and clean Skills tests passed.');


 // VA2: archive-specific mobile actions share native receipts and budgets.
const aDefs=M.definitions.filter(q=>q.archive&&!q.archive.branch);
assert.equal(aDefs.length,7);
const v=makeState();v.quests={};v.discoveredQuests={};v.questMinutes={};v.trackedQuest='Beyond the Veil';
let va=M.models(v,base).filter(q=>q.archive);
assert.equal(va.filter(q=>q.canAccept).length,1);assert.equal(va[0].name,aDefs[0].name);
assert(J.questCard(va[0]).includes('data-va2-accept'));assert(!J.questCard(va[0]).includes('data-mc9-complete'));
assert(M.archivePanel(va,v,x=>x).includes('Resume on YouTube'));
assert(!M.archivePanel(M.models({...v,name:'other'},base),v,x=>x));
assert(!M.acceptArchive(v,aDefs[1].name,stamp));assert(!M.acceptArchive({...v,name:'other'},aDefs[0].name,stamp));
assert(M.setArchivePosition(v,3140,0));assert.equal(M.archivePosition(JSON.parse(JSON.stringify(v))),3140);
assert(!M.setArchivePosition(v,100,0));assert(!M.setArchivePosition(v,9121,3140));
assert(M.archivePanel(va,v,x=>x).includes('&t=3140s'));
assert.equal(v.xp.Magic,0);
for(const q of aDefs){
 assert(M.acceptArchive(v,q.name,stamp));assert(!M.acceptArchive(v,q.name,stamp));assert.equal(v.trackedQuest,'Beyond the Veil');
 let partial=M.prepareArchive(v,q.name,10,false,stamp);
 assert.equal(partial.record.xp,0);assert(M.applyArchive(v,partial,hooks(v)));assert.equal(M.applyArchive(v,partial,hooks(v)),null);
 assert.equal(v.questMinutes[q.name][0],10);assert.equal(v.quests[q.name]||0,0);
 const model=M.models(v,base).find(x=>x.name===q.name);assert(model.canLog);assert(J.questCard(model).includes('data-va2-session'));assert(!J.questCard(model).includes('data-mc9-complete'));
 const cmd=M.prepareArchive(v,q.name,30,true,stamp),before=v.xp.Magic;
 assert(M.applyArchive(v,cmd,hooks(v)).finished);assert.equal(v.xp.Magic-before,q.archive.xp);assert.equal(v.questCompletions[q.name].item,q.archive.reward);assert.equal(v.inventory[q.archive.reward],1);assert.equal(M.applyArchive(v,cmd,hooks(v)),null);
}
assert.equal(v.xp.Magic,660);assert.equal(v.qp,2);assert.equal(v.coins,300);assert.equal(v.inventory['Masterwork Seal'],1);assert.equal(v.trackedQuest,'Beyond the Veil');assert.equal(M.models(v,base).filter(q=>q.archive&&q.done).length,7);
assert(h.includes('archiveActionVA2'));assert(h.includes('archivePanel(native,S,esc)'));assert(h.includes('bindArchiveVA2(root)'));
console.log('VA2: owner, order, partial sessions, stale commands, bookmark, cross-device tracking and exact completion budgets passed.');


 // VA3: private case files are isolated, bounded, safe to render and reward-neutral.
const ds=makeState();ds.veiledArchiveV1={position:3140,futureField:{keep:true}};
const fresh=M.dossier(ds);assert.equal(fresh.revision,0);assert.equal(M.dossier({...ds,name:'other'}),null);
const edit=(c)=>M.editDossier(ds,{revision:M.dossier(ds).revision,stamp,...c});
const quest=aDefs[0].name,claim={quest,claim:'A claim <script>alert(1)</script>',classification:'Speculative',reference:'Documentary, 12:10',url:'https://example.org/source',reasoning:'Independent corroboration needed.',reason:''};
const xp0=JSON.stringify(ds.xp),log0=JSON.stringify(ds.log);
assert(edit({kind:'note',quest,body:'My private observation <img src=x>'}));
assert(edit({kind:'claim',claim}));let ledger=M.dossier(ds);const cid=ledger.claims[0].id;
assert.equal(ledger.revision,2);assert.equal(ledger.claims[0].classification,'Speculative');
assert(!M.editDossier(ds,{kind:'conclusion',revision:1,stamp,body:'stale'}));
assert(!edit({kind:'claim',id:cid,claim:{...claim,classification:'Documented'}}));
assert(!edit({kind:'claim',id:cid,claim:{...claim,classification:'Documented',reference:'',url:'',reason:'new evidence'}}));
assert(!edit({kind:'claim',claim:{...claim,url:'javascript:alert(1)'}}));
assert(!edit({kind:'claim',claim:{...claim,url:'https://user:password@example.org/'}}));
assert(edit({kind:'claim',id:cid,claim:{...claim,classification:'Documented',reason:'Independent primary source.'}}));
assert.equal(M.dossier(ds).claims[0].history[0].from,'Speculative');assert.equal(M.dossier(ds).claims[0].history[0].to,'Documented');
assert(edit({kind:'conclusion',body:'I changed my view, but uncertainty remains.'}));
assert.equal(ds.veiledArchiveV1.position,3140);assert(ds.veiledArchiveV1.futureField.keep);
assert.equal(JSON.stringify(ds.xp),xp0);assert.equal(JSON.stringify(ds.log),log0);
assert(!edit({kind:'note',quest,body:'x'.repeat(1201)}));assert(!edit({kind:'note',quest:'Unknown quest',body:'wrong'}));
const markup=M.dossierMarkup(ds,x=>String(x).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c])),{quest});
assert(markup.includes('Case 001'));assert(markup.includes('&lt;script&gt;'));assert(!markup.includes('<script>'));assert(!markup.includes('<img src=x>'));assert(markup.includes('noopener noreferrer'));assert(markup.includes('Classification history'));
assert.equal(M.dossier(JSON.parse(JSON.stringify(ds))).claims[0].id,cid);
assert(!M.editDossier({...ds,name:'another_player'},{kind:'delete',id:cid,revision:M.dossier(ds).revision,stamp}));
for(let i=0;i<6;i++)assert(edit({kind:'claim',id:cid,claim:{...claim,classification:i%2?'Documented':'Disputed',reason:'Reassessment '+i}}));
assert.equal(M.dossier(ds).claims[0].history.length,5);assert.equal(M.dossier(ds).claims[0].revisions,7);
assert(edit({kind:'delete',id:cid}));assert(!edit({kind:'delete',id:cid}));assert(edit({kind:'note',quest,body:''}));assert(!Object.hasOwn(M.dossier(ds).notes,quest));
assert(!M.editDossier({name:'nuninhooo',veiledArchiveV1:{dossiers:{'jung-001':{revision:'corrupt'}}}},{kind:'conclusion',revision:0,stamp,body:'do not overwrite'}));
for(let i=0;i<40;i++)assert(edit({kind:'claim',claim:{...claim,claim:'Claim '+i}}));assert(!edit({kind:'claim',claim}));
assert(h.includes('openDossierVA3'));assert(h.includes('M.editDossier(S,'));
console.log('VA3 private dossier: stale revisions, source safety, escaped notes, classification changes, limits, round-trip and reward neutrality passed.');


 // VA4: reusable template backlog, owner isolation, canonical URL and reward bounds.
const sub=makeState();sub.veiledArchiveV1={position:1872,dossiers:{'jung-001':{revision:0,notes:{},claims:[],conclusion:'',updated:''}}};
const se=c=>M.submissionEdit(sub,{revision:M.submissions(sub).revision,stamp,...c},hooks(sub));
const source={kind:'submit',title:'A new documentary',type:'Documentary',url:'https://youtu.be/abcdefghijk?t=42',scope:'Whole documentary',reason:'A recommendation'};
assert.equal(M.TEMPLATE_TYPES.length,5);for(const type of M.TEMPLATE_TYPES)assert.equal(M.submittedSteps(type).length,3);
assert.equal(M.canonicalSubmissionURL(source.url),'https://www.youtube.com/watch?v=abcdefghijk');
assert.equal(M.canonicalSubmissionURL('https://example.org/a?utm_source=x&z=2&a=1#ref'),'https://example.org/a?a=1&z=2');
assert.equal(M.canonicalSubmissionURL('javascript:alert(1)'),null);assert.equal(M.canonicalSubmissionURL('http://example.org'),null);
assert.equal(M.submissions({...sub,name:'other'}),null);
assert(se(source));const sid=M.submissions(sub).entries[0].id;
assert.equal(sub.xp.Magic,0);assert.equal(sub.log.length,0);
assert(!se({...source,url:'https://www.youtube.com/watch?v=abcdefghijk&si=xyz'}));
assert(!se({...source,url:aDefs[0].archive.source}));
assert(!M.submissionEdit(sub,{kind:'start',id:sid,revision:0,stamp},hooks(sub)));
assert(!se({kind:'finish',id:sid,step:0,minutes:20,body:'A sufficiently detailed observation.',reference:'',classification:''}));
assert(se({kind:'start',id:sid}));assert(!se({kind:'start',id:sid}));
const work={kind:'finish',id:sid,step:0,minutes:60,body:'A sufficiently detailed observation about the work.',reference:'12:00',classification:''};
assert(!se({...work,step:1}));assert(!se({...work,body:'too short'}));assert(se(work));assert.equal(sub.xp.Magic,60);
assert(!se(work));assert(!se({...work,step:1,classification:'Speculative',reference:''}));
assert(se({...work,step:1,minutes:25,classification:'Speculative',reference:'Independent source unavailable; searched catalogue.'}));
assert(se({...work,step:2,minutes:20}));assert.equal(sub.xp.Magic,150);assert.equal(sub.coins,0);assert.equal(sub.qp,0);assert.equal(sub.log.length,3);
assert.equal(M.submissions(sub).entries[0].status,'complete');assert(!se({...work,step:2}));assert(!se({kind:'retire',id:sid}));
assert.equal(sub.veiledArchiveV1.position,1872);assert.equal(M.dossier(sub).revision,0);assert.equal(M.submissions(JSON.parse(JSON.stringify(sub))).entries[0].receipts.length,3);
for(let i=0;i<5;i++)assert(se({...source,title:'Article '+i,type:'Article',url:'https://example.org/article-'+i}));
const backlog=M.submissions(sub).entries.slice(1);for(let i=0;i<4;i++)assert(se({kind:'start',id:backlog[i].id}));
assert(!se({kind:'start',id:backlog[4].id}));assert(se({kind:'retire',id:backlog[0].id}));assert(se({kind:'start',id:backlog[4].id}));assert(!se({...source,url:backlog[0].url}));
assert(!M.submissionEdit({...sub,name:'other'},{kind:'retire',id:backlog[1].id,revision:M.submissions(sub).revision,stamp},hooks(sub)));
assert(M.submissionMarkup(sub,x=>String(x),{id:sid}).includes('The Recorded Judgment'));assert(h.includes('openSubmissionsVA4'));assert(h.includes('M.submissionEdit(S,'));
console.log('VA4 templates: canonical sources, no duplicate or premature XP, sequential receipts, account isolation, active cap and save round-trip passed.');


// VA5: graph projection, explicit relationships, isolated revisions and deletion.
const graph=makeState();graph.veiledArchiveV1={position:3140};
let gm=M.graphModel(graph);assert(gm.nodes.some(n=>n.id==='case:jung-001'));assert.equal(gm.nodes.filter(n=>n.type==='Source').length,15);assert.equal(gm.nodes.filter(n=>n.type==='Concept').length,6);
assert.equal(M.graphModel({...graph,name:'other'}),null);
const ge=c=>M.graphEdit(graph,{revision:M.graphStore(graph).revision,stamp,...c});
assert(ge({kind:'concept',title:'Symbolic interpretation',note:'A personal question, not a fact.'}));
const concept=M.graphStore(graph).concepts[0].id,conceptNode='concept:'+concept;
assert(!ge({kind:'concept',title:' SYMBOLIC INTERPRETATION ',note:''}));
assert(!ge({kind:'concept',title:'Persona',note:''}));
assert(!ge({kind:'link',from:conceptNode,to:conceptNode,relation:'Related to',reason:'self'}));
assert(!ge({kind:'link',from:conceptNode,to:'missing',relation:'Related to',reason:'missing'}));
assert(!ge({kind:'link',from:conceptNode,to:'concept:alchemy',relation:'Related to',reason:''}));
assert(ge({kind:'link',from:conceptNode,to:'concept:alchemy',relation:'Related to',reason:'Compare symbolic uses.'}));
assert(!ge({kind:'link',from:'concept:alchemy',to:conceptNode,relation:'Related to',reason:'same'}));
assert(!M.graphEdit(graph,{kind:'concept',revision:0,stamp,title:'Stale',note:''}));
assert(M.editDossier(graph,{kind:'claim',revision:0,stamp,claim:{...claim,claim:'An unverified historical interpretation.'}}));
gm=M.graphModel(graph);const gc=gm.nodes.find(n=>n.type==='Claim');assert(gc);assert(gm.edges.some(l=>l.to===gc.id&&l.relation==='Recorded claim'));
assert(ge({kind:'link',from:conceptNode,to:gc.id,relation:'Challenges',reason:'Unresolved contradiction.'}));
assert(M.submissionEdit(graph,{revision:0,stamp,...source},hooks(graph)));
gm=M.graphModel(graph);assert(gm.nodes.some(n=>n.id.startsWith('submission:')));assert(gm.edges.some(l=>l.to.startsWith('submission-source:')));
assert.equal(M.neighborhood(gm,conceptNode).neighbors.length,2);
assert(M.graphSVG(gm,conceptNode,x=>String(x)).includes('data-va5-node'));
assert(M.graphMarkup(graph,x=>String(x),{focus:conceptNode}).includes('Compare symbolic uses.'));
assert(M.editDossier(graph,{kind:'delete',revision:1,stamp,id:gc.id.slice(6)}));
assert.equal(M.graphModel(graph).orphaned.length,1);
assert(ge({kind:'deleteLink',id:M.graphModel(graph).orphaned[0].id}));
assert(ge({kind:'concept',id:concept,title:'Symbolic reading',note:'Revised question.'}));
assert.equal(M.graphStore(graph).concepts[0].id,concept);
assert.equal(M.graphStore(JSON.parse(JSON.stringify(graph))).links.length,1);
assert(ge({kind:'deleteConcept',id:concept}));assert.equal(M.graphStore(graph).links.length,0);
assert.equal(graph.xp.Magic,0);assert.equal(graph.log.length,0);assert.equal(graph.veiledArchiveV1.position,3140);
assert(h.includes('openGraphVA5'));assert(h.includes('M.graphEdit(S,'));
console.log('VA5 graph: derived relationships, personal concepts, duplicate and stale rejection, deleted references, persistence and reward neutrality passed.');

// VA6: all seven artefacts, titles, canonical receipts, no extra XP and no repeated awards.
assert.equal(M.earnedCount(v),7);assert.equal(M.titlesEarned(v).length,3);assert.equal(M.archiveItems().length,20);
for(const q of aDefs){assert.equal(v.boundRewards[q.archive.reward],1);assert.equal(v.inventory[q.archive.reward],1);assert(M.archiveIcon(q.archive.reward).includes('<svg'))}
assert.equal(v.milestones['archive:jung:keeper'].detail,'Title unlocked: Keeper of the Archive');
assert.equal(M.awardArchive(v,hooks(v)).length,0);assert.equal(v.inventory['Masterwork Seal'],1);assert.equal(v.xp.Magic,660);
const forged=makeState();forged.quests={[aDefs[6].name]:1};forged.questCompletions={[aDefs[6].name]:{item:aDefs[6].archive.reward,t:stamp}};
assert.equal(M.earnedCount(forged),0);assert.equal(M.awardArchive(forged,hooks(forged)).length,0);assert.equal(M.earnedCount({...v,name:'other'}),0);
assert(M.archiveCollectionMarkup(v,x=>String(x)).includes('7/7 artefacts earned'));assert.equal(M.archiveCollectionMarkup({...v,name:'other'},x=>String(x)),'');
const restoredVA6=JSON.parse(JSON.stringify(v));assert.equal(M.earnedCount(restoredVA6),7);assert.equal(restoredVA6.boundRewards[aDefs[6].archive.reward],1);
console.log('VA6 artefacts, title receipts, owner and sequential entitlement, fixed budget, single seal and replay safety passed.');

// VA7: independently available branches, branch-bound receipts and synthesis.
const branchDefs=M.branchDefinitions;assert.equal(branchDefs.length,13);
const freshVA7=makeState();assert(M.models(freshVA7,base).filter(q=>q.archive?.branch).every(q=>q.locked));
const followVA7=makeState();followVA7.quests={};followVA7.questCompletions={};followVA7.discoveredQuests={};followVA7.questMinutes={};followVA7.trackedQuest=null;
assert(!M.acceptArchive(followVA7,branchDefs[0].name,stamp));
function finishVA7(s,q){assert(M.acceptArchive(s,q.name,stamp));const p=M.prepareArchive(s,q.name,10,false,stamp);assert.equal(p.record.xp,0);assert(M.applyArchive(s,p,hooks(s)));const f=M.prepareArchive(s,q.name,q.steps[0][2],true,stamp);assert(M.applyArchive(s,f,hooks(s)).finished);assert.equal(M.applyArchive(s,f,hooks(s)),null);assert.equal(s.boundRewards[q.archive.reward],1);assert.equal(s.inventory[q.archive.reward],1);}
finishVA7(followVA7,aDefs[0]);
assert.equal(followVA7.followupQuest,aDefs[1].name);
assert.equal(M.models(followVA7,base).filter(q=>q.archive?.branch&&q.canAccept).length,6);
assert(!M.acceptArchive(followVA7,branchDefs[1].name,stamp));
assert(!M.acceptArchive(followVA7,branchDefs.at(-1).name,stamp));
assert(M.branchPanel(M.models(followVA7,base),followVA7,x=>String(x)).includes('Other paths of inquiry'));
for(const q of branchDefs.slice(0,-1))finishVA7(followVA7,q);
assert(!M.acceptArchive(followVA7,branchDefs.at(-1).name,stamp));
for(const q of aDefs.slice(1))finishVA7(followVA7,q);
finishVA7(followVA7,branchDefs.at(-1));
assert.equal(followVA7.xp.Magic,1590);assert.equal(followVA7.coins,640);assert.equal(followVA7.qp,2);assert.equal(followVA7.inventory['Masterwork Seal'],1);
assert.equal(M.models(followVA7,base).filter(q=>q.archive&&q.done).length,20);
assert.equal(M.earnedCount(followVA7),7);
assert(M.editDossier(followVA7,{kind:'note',revision:0,stamp,quest:branchDefs[0].name,body:'A historical observation.'}));
assert(M.editDossier(followVA7,{kind:'claim',revision:1,stamp,claim:{...claim,quest:branchDefs[0].name}}));
assert(M.graphModel(followVA7).edges.some(l=>l.from==='quest:7'&&l.relation==='Recorded claim'));
assert.equal(M.dossier(JSON.parse(JSON.stringify(followVA7))).notes[branchDefs[0].name],'A historical observation.');
assert(!M.submissionEdit(followVA7,{kind:'submit',revision:0,stamp,...source,url:branchDefs[0].archive.source},hooks(followVA7)));
assert(M.archiveCollectionMarkup(followVA7,x=>String(x)).includes('Codex of Open Questions'));
assert(M.models({...followVA7,name:'other'},base).every(q=>!q.archive));
console.log('VA7 branches: six independent starts, fixed budgets, prerequisite synthesis, bound records, dossier/graph integration and replay safety passed.');

// VA9: no generic crafting materials, private submission text absent from shared activity records.
const auditVA9=makeState();auditVA9.quests={};auditVA9.discoveredQuests={};auditVA9.questMinutes={};auditVA9.trackedQuest=null;auditVA9.followupQuest=null;
const guardHooks={...hooks(auditVA9),objective:()=>{throw Error('Archive granted generic materials')}};
assert(M.acceptArchive(auditVA9,aDefs[0].name,stamp));const audited=M.prepareArchive(auditVA9,aDefs[0].name,30,true,stamp);assert(M.applyArchive(auditVA9,audited,guardHooks).finished);assert.equal(auditVA9.xp.Magic,90);
assert.equal(auditVA9.inventory['Masterwork Seal'],undefined);assert.equal(auditVA9.boundRewards[aDefs[0].archive.reward],1);
assert(M.submissionEdit(auditVA9,{...source,kind:'submit',revision:0,stamp,title:'VA9 sensitive test title',url:'https://example.org/private-test'},guardHooks));const auditId=M.submissions(auditVA9).entries[0].id;
assert(M.submissionEdit(auditVA9,{kind:'start',id:auditId,revision:1,stamp},guardHooks));assert(M.submissionEdit(auditVA9,{kind:'finish',id:auditId,step:0,minutes:20,body:'VA9 private fixture observation, not an activity title.',reference:'',classification:'',revision:2,stamp},guardHooks));
assert(!JSON.stringify(auditVA9.log).includes('VA9 sensitive test title'));assert(!JSON.stringify(auditVA9.log).includes('VA9 private fixture observation'));assert.equal(M.submissions(auditVA9).entries[0].title,'VA9 sensitive test title');
console.log('VA9 reward neutrality and private activity projection passed.');
