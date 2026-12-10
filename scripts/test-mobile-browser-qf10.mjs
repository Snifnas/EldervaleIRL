// QF10 actual published mobile DOM; isolated, in-memory account and CAS fixture.
// All remote requests are blocked. Never touches a production player or cloud row.
import assert from 'node:assert/strict';
import {chromium,webkit} from 'playwright';
for(const engine of [chromium,webkit]){
 const browser=await engine.launch({headless:true});
 try{
  const context=await browser.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true,serviceWorkers:'block'});
  await context.addInitScript(()=>Object.defineProperty(navigator,'standalone',{configurable:true,value:true}));
  await context.route('**/*',r=>new URL(r.request().url()).hostname==='127.0.0.1'?r.continue():r.abort());
  const page=await context.newPage();page.on('dialog',d=>d.accept());page.setDefaultTimeout(15000);
  await page.goto('http://127.0.0.1:8765/',{waitUntil:'domcontentloaded'});await page.locator('.mc2-skill').last().waitFor();
  const ids=await page.evaluate(()=>{
   window.__qf10Owner='nuninhooo';window.__qf10ClaimMode='confirmed';
   window.irlAccountId=()=>window.__qf10Owner;window.irlProgressReady=()=>true;window.irlHabitSyncMC3=()=> 'ready';save=()=>{};
   window.irlClaimHabitMC1=async apply=>{
    if(window.__qf10ClaimMode==='conflict')return 'conflict';
    if(window.__qf10ClaimMode==='pending')return 'pending';
    if(window.__qf10ClaimMode==='owner-switch'){window.__qf10Owner='fixture_other';return apply()?'confirmed':'duplicate'}
    const previous=JSON.stringify(S);try{return apply()?'confirmed':'duplicate'}catch(e){S=JSON.parse(previous);throw e}
   };
   S.name='nuninhooo';S.discoveredQuests={'Lantern of Attention':true,'Beyond the Veil':true};S.quests={'Lantern of Attention':0,'Beyond the Veil':0};S.questMinutes={};S.questCompletions={};S.trackedQuest='Lantern of Attention';S.followupQuest=null;
   S.audioPrefs={rewardIntensity:'off',reduce:true};
   for(const k of ['questLifecycleV1','questObjectivesV1','questRouteProgressV1','questElectivesV1','questDecisionHistoryV1','sublimeChronicleV1'])delete S[k];
   const at='2026-12-09T01:00:00.000Z',G=window.irlGamesVG9;
   S.nativeMediaV1={[mobileMediaID]:{owner:S.name,schema:1,route:mobileMediaID,route_version:1,accepted_at:at,archived_through:mobileMediaRoute.at(-5).id,viewed:[]}};
   S[G.FIELD]={[G.ID]:{owner:S.name,version:1,accepted_at:at,archived:0,completed:[]}};
   return {sims:qf2Id('Lantern of Attention'),reading:qf2Id('Beyond the Veil'),media:mobileMediaName,game:G.NAME};
  });
  const rewards=()=>page.evaluate(()=>JSON.stringify({xp:S.xp,coins:S.coins,qp:S.qp,inventory:S.inventory,quests:S.quests,questMinutes:S.questMinutes,questCompletions:S.questCompletions,daily:S.daily}));
  const journal=async()=>{await page.evaluate(()=>{if(el('modal').open)closeDialog();mc6Filter='All';qo3Navigate('active');renderMobileQuestsMC6()});await page.locator('#qf3-open').waitFor()};
  const openCard=async id=>{const card=page.locator('[data-qo4-card="'+id+'"]');await card.waitFor();if(await card.getAttribute('open')===null)await card.locator(':scope > summary').click();await page.locator('[data-qo4-card="'+id+'"][open]').waitFor();return card};
  const state=()=>page.evaluate(()=>JSON.parse(JSON.stringify(S)));
  const row= id=>page.locator('[data-qf3-id]').filter({has:page.locator('[data-qf3-action]')}).and(page.locator('[data-qf3-id="'+id+'"]'));
  const manage=async(id,action,reason='')=>{await page.evaluate(id=>qf3Manage(id),id);await row(id).locator('[data-qf3-action="'+action+'"]').click();if(reason)await page.locator('#qf3-confirm textarea').fill(reason);await page.locator('[data-qf3-confirm="'+action+'"]').click();};
  await journal();
  // QO11: a single projection per synchronous render, never cached across saves.
  const paintStats=await page.evaluate(()=>window.irlQuestRenderQO11.stats());
  assert.equal(paintStats.builds,1);assert(paintStats.requests>=2);
  assert(await page.evaluate(()=>{const a=qo2Snapshot(),b=qo2Snapshot();return a!==b&&qo11Paint===null}));
  assert.equal(await page.locator('#qo11-style').count(),1);
  const polishBaseline=await rewards();
  await page.locator('.qo5-list-card .qo8-card-bar > [data-qo5-open="'+ids.reading+'"]').click();
  await page.locator('#qo5-detail').waitFor();
  assert.equal(await page.evaluate(()=>window.irlQuestRenderQO11.stats().builds),1);
  assert.equal(await page.locator('#qo5-detail [data-quest-name="Lantern of Attention"]').count(),0);
  assert.equal(await page.locator('#qo5-detail [data-mc9-complete="Beyond the Veil"]').count(),1);
  await page.locator('#qo5-back').click();
  assert.equal(await rewards(),polishBaseline);
  await page.setViewportSize({width:320,height:740});
  assert(await page.evaluate(()=>{const p=el('panel');return p.scrollWidth<=p.clientWidth+2}));
  await page.setViewportSize({width:390,height:844});
  // QO10 preferences are scoped to this device/account and read-only.
  const preferenceBaseline=await rewards();
  await page.locator('#qf3-open').click();
  await page.locator('#qo10-layout').selectOption('detailed');await page.locator('#qo10-sort').selectOption('recent');
  await page.locator('#qo10-review').check();await page.locator('#qo10-save').click();
  assert.equal(await page.locator('.qo4-journal').getAttribute('data-qo10-layout'),'detailed');
  assert.equal(await page.locator('.qo4-journal').getAttribute('data-qo10-sort'),'recent');
  assert(await page.locator('.qo10-meta').count()>0);
  await page.locator('.qo5-list-card .qo8-card-bar > [data-qo5-open="'+ids.reading+'"]').click();await page.locator('#qo5-detail').waitFor();
  await page.locator('#qo5-back').click();
  assert(await page.evaluate(id=>!!qo4State().recent[id],ids.reading));
  assert(await page.evaluate(()=>{const raw=JSON.parse(localStorage.getItem('eldervale-qo4:'+encodeURIComponent(qo3Owner())));return raw.layout==='detailed'&&raw.sort==='recent'&&raw.review===true}));
  assert.equal(await rewards(),preferenceBaseline);
  await page.evaluate(()=>{qo4OwnerKey=null;qo4Prefs=null;renderMobileQuestsMC6()});
  assert.equal(await page.locator('.qo4-journal').getAttribute('data-qo10-layout'),'detailed');
  await page.locator('#qf3-open').click();await page.locator('#qo10-layout').selectOption('compact');await page.locator('#qo10-sort').selectOption('manual');await page.locator('#qo10-review').uncheck();await page.locator('#qo10-save').click();
  assert.equal(await page.locator('.qo4-journal').getAttribute('data-qo10-layout'),'compact');
  assert.equal(await rewards(),preferenceBaseline);
  // QO2: actual adapter parity before changing fixture progress.
  const baseline=await rewards();
  const projection=await page.evaluate(()=>{
   const before=JSON.stringify(S),p=window.irlQuestPresentationQO2.view();
   return {ok:p.ok,unchanged:before===JSON.stringify(S),active:p.active.map(r=>({id:r.id,category:r.category,progress:r.progress})),sims:qf2Id('Lantern of Attention'),reading:qf2Id('Beyond the Veil'),media:qf2Id(mobileMediaName),game:qf2Id(window.irlGamesVG9.NAME)};
  });
  assert(projection.ok,'QO2 actual projection must resolve');
  assert(projection.unchanged,'Presentation may not mutate the save');
  // QO4 real compact journal: one card per active adventure, no visible duplicate forms.
  assert.equal(await page.locator('[data-qo4-hero]').count(),1);
  assert.equal(await page.locator('[data-qo4-card][open]').count(),0);
  assert.equal(await page.locator('[data-qf4-open]:visible').count(),0);
  const compact=await openCard(ids.reading);
  const baselinePin=await rewards();await compact.locator('..').locator('[data-qo8-menu] > summary').click();await page.locator('[data-qo4-pin="'+ids.reading+'"]').click();
  assert.equal(await page.locator('[data-qo4-card]').first().getAttribute('data-qo4-card'),ids.reading);
  await page.locator('.qo4-filters summary').click();await page.locator('#qo4-status').selectOption('pinned');
  assert.equal(await page.locator('[data-qo4-card]').count(),1);
  assert.equal(await page.locator('[data-qo4-hero]').count(),1);
  await page.locator('#qo4-status').selectOption('all');await openCard(ids.reading);
  await page.locator('[data-qo8-menu="'+ids.reading+'"] > summary').click();await page.locator('[data-qo4-pin="'+ids.reading+'"]').click();assert.equal(await rewards(),baselinePin);
  await page.evaluate(()=>{qo4Expanded=null;qo4Repaint()});
  assert.equal(await page.locator('[data-qo4-card][open]').count(),0);
  // QO5: a dedicated page, canonical timeline and controls, with no mutation.
  const beforeDetail=await rewards();
  await page.locator('.qo5-list-card .qo8-card-bar > [data-qo5-open="'+ids.reading+'"]').click();
  const detail=page.locator('#qo5-detail');await detail.waitFor();
  assert.equal(await detail.getAttribute('data-qo5-id'),ids.reading);
  assert.equal(await page.locator('[data-qo4-card]').count(),0);
  assert((await detail.innerText()).includes('The Law of the Sublime'));
  assert.equal(await detail.locator('[data-qf4-open="Beyond the Veil"]').count(),1);
  assert.equal(await detail.locator('.qo5-objectives').count()>0,true);
  await detail.locator('.qo5-objectives summary').first().click();
  assert((await detail.locator('.qo5-objective').first().innerText()).includes('Preface'));
  await page.goBack();await page.locator('.qo4-journal').waitFor();
  await page.goForward();await detail.waitFor();
  await page.locator('#qo5-back').click();await page.locator('.qo4-journal').waitFor();
  assert.equal(await rewards(),beforeDetail);
  for(const id of [projection.sims,projection.reading,projection.media,projection.game])assert(projection.active.some(r=>r.id===id),'Missing active adventure '+id);
  assert.equal(projection.active.find(r=>r.id===projection.media).progress.unit,'episodes');
  assert(projection.active.find(r=>r.id===projection.media).progress.imported>0);
  assert.equal(projection.active.find(r=>r.id===projection.media).progress.completed,0);
  assert.equal(projection.active.find(r=>r.id===projection.game).progress.unit,'stages');
  assert(await page.evaluate(()=>qf7Catalogue()),'Actual Sims catalogue must match authored navigation');
  assert(await page.evaluate(()=>qf3Views()?.every(v=>v.ok)),'Actual catalogue must resolve all lifecycle rows');
  await manage(ids.sims,'pause','A device-local fixture reason');
  await page.waitForFunction(id=>S.questLifecycleV1?.rows[id]?.status==='on-hold',ids.sims);
  assert.equal(await rewards(),baseline);assert.equal((await state()).trackedQuest,null);
  assert.equal(await page.evaluate(id=>window.irlQF8.getNotes(localStorage,'nuninhooo')['lifecycle:1'],ids.sims),'A device-local fixture reason');
  assert(!JSON.stringify(await state()).includes('A device-local fixture reason'));
  assert(await page.evaluate(()=>!qf2Allowed('Lantern of Attention')&&!mobileQuestEligible(QUESTS.find(q=>q[0]==='Lantern of Attention'))));
  assert(await page.evaluate(id=>!qf9Candidates().some(r=>r.id===id),ids.sims));
  await page.locator('#qf3-close').click();await page.locator('#qf5-open').click();
  const archived=page.locator('[data-qf5-id="'+ids.sims+'"]');await archived.waitFor();assert((await archived.innerText()).includes('On hold'));
  await archived.locator('[data-qo8-menu] > summary').click();await archived.getByRole('button',{name:'Find alternatives',exact:true}).click();
  await page.locator('#qo7-results').waitFor();assert.equal(await page.locator('[data-qo7-mode="recommended"][aria-pressed="true"]').count(),1);assert.equal(await page.evaluate(()=>window.irlQuestDiscoveryQO7.filters().exclude),ids.sims);assert.equal(await page.locator('[data-qo3-adventure="'+ids.sims+'"]').count(),0);await page.locator('#qf5-open').click();
  await manage(ids.sims,'abandon');await page.waitForFunction(id=>S.questLifecycleV1.rows[id].status==='abandoned',ids.sims);
  await page.locator('#qf3-close').click();await page.locator('#qf5-open').click();await archived.locator('[data-qo8-menu] > summary').click();await archived.locator('[data-qo8-action="resume"]').click();await page.locator('[data-qo8-confirm="resume"]').click();
  await page.waitForFunction(id=>S.questLifecycleV1.rows[id].status==='active',ids.sims);assert.equal(await rewards(),baseline);
  await journal();await page.locator('#qf5-open').click();await page.locator('#qf8-open').click();await page.locator('[data-qf8-event="lifecycle:1"]').waitFor();assert.equal(await page.locator('[data-qf8-event]').count(),3);await page.locator('#qf8-close').click();
  // Stale command and owner switch are rejected by the real lifecycle bridge.
  const stale=await page.evaluate(async id=>window.irlQuestLifecycleQF2.commit({id,action:'pause',expectedRevision:0,at:new Date().toISOString()}),ids.sims);assert.equal(stale.status,'duplicate');
  await page.evaluate(()=>window.__qf10ClaimMode='conflict');await manage(ids.sims,'pause','This must not be stored');
  assert.equal((await state()).questLifecycleV1.rows[ids.sims].status,'active');assert.equal((await state()).questDecisionHistoryV1.events.length,3);assert.equal(await rewards(),baseline);
  await page.evaluate(()=>{window.__qf10ClaimMode='owner-switch';closeDialog()});
  const foreign=await page.evaluate(async id=>window.irlQuestLifecycleQF2.commit({id,action:'pause',expectedRevision:S.questLifecycleV1.revision,at:new Date().toISOString()}),ids.sims);assert.equal(foreign.status,'unavailable');
  await page.evaluate(()=>{window.__qf10Owner='nuninhooo';window.__qf10ClaimMode='confirmed';window.dispatchEvent(new Event('irl-profile-change'))});
  // Real available quest decline and restore, without accepting it.
  const available=await page.evaluate(()=>qf3Views().find(v=>v.ok&&v.status==='available'&&v.eligible&&v.id.startsWith('ordinary:')&&v.members.every(n=>!S.discoveredQuests[n]))?.id);
  assert(available,'Expected eligible unstarted adventure');await manage(available,'decline');await page.waitForFunction(id=>S.questLifecycleV1.rows[id]?.status==='declined',available);
  await page.locator('#qf3-close').click();await manage(available,'restore');await page.waitForFunction(id=>S.questLifecycleV1.rows[id]?.status==='available',available);assert.equal(await rewards(),baseline);
  await journal();
  // Curriculum defer/resume keeps mastery and reward counters intact.
  await openCard(ids.sims);await page.locator('#qf7-open').click();const first=page.locator('#qf7-chapters article').filter({has:page.getByText('Lantern of Attention',{exact:true})});
  await first.locator('[data-qf7-action="defer"]').click();await page.waitForFunction(()=>S.questElectivesV1?.chapters['Lantern of Attention']?.status==='deferred');
  assert(await page.evaluate(()=>!qf2Allowed('Lantern of Attention')&&!questIsLocked(QUESTS.find(q=>q[0]==='Waking Threshold'))&&questIsLocked(QUESTS.find(q=>q[0]==='Grand Formulation'))&&!done66('Lantern of Attention')));
  assert.equal(await rewards(),baseline);await first.locator('[data-qf7-action="resume"]').click();await page.waitForFunction(()=>S.questElectivesV1.chapters['Lantern of Attention'].status==='resumed');await page.locator('#qf7-close').click();
  // Actual specialist reading form: skip, later genuine claim, duplicate and revisit.
  await journal();await openCard(ids.reading);await page.locator('[data-qf4-open="Beyond the Veil"]').click();await page.locator('[data-qf4-skip="0"]').click();
  await page.waitForFunction(()=>window.irlQF4.objectiveView(S,'Beyond the Veil',window.irlQuestSyncMC9.definitions.find(q=>q.name==='Beyond the Veil').steps.length)?.statuses[0]==='skipped');
  assert.equal(await rewards(),baseline);
  await page.locator('[data-qf4-log="1"]').click();await page.locator('#qf4-minutes').fill('30');await page.locator('#qf4-reading button[type=submit]').click();
  await page.waitForFunction(()=>S.sublimeChronicleV1?.['Beyond the Veil']?.[1]);assert.equal((await state()).quests['Beyond the Veil'],0);assert(!(await state()).questCompletions['Beyond the Veil']);
  const afterReading=await rewards();await page.evaluate(()=>nativeReadingCompleteMC9('Beyond the Veil',1,30));assert.equal(await rewards(),afterReading);
  await journal();await openCard(ids.reading);await page.locator('[data-qf4-open="Beyond the Veil"]').click();await page.locator('[data-qf4-log="0"]').click();await page.locator('#qf4-minutes').fill('30');await page.locator('#qf4-reading button[type=submit]').click();await page.waitForFunction(()=>S.quests['Beyond the Veil']===2);
  // Real media/game stage chooser and claim reducer. No finale reward while deferred.
  for(const name of [ids.media,ids.game]){
   await journal();const beforeSkip=await rewards();
   await openCard(await page.evaluate(name=>qf2Id(name),name));assert(await page.locator('[data-qf6-open="'+name+'"]').isVisible());await page.locator('[data-qo12-stages="'+name+'"]').click();
   await page.locator('#qf6-stages').getByRole('button',{name:'Skip stage',exact:true}).first().click();
   await page.waitForFunction(name=>qf6Progress(S,qf6Spec(name))?.skipped===1,name);assert.equal(await rewards(),beforeSkip);
   const p=await page.evaluate(name=>qf6Progress(S,qf6Spec(name)).prefix,name);
   await page.locator('#qf6-stages').getByRole('button',{name:'Confirm completed',exact:true}).first().click();
   await page.waitForFunction(name=>qf6Progress(S,qf6Spec(name))?.completed===1,name);
   assert.equal(await page.evaluate(name=>qf6Progress(S,qf6Spec(name)).prefix,name),p);
   await journal();await openCard(await page.evaluate(name=>qf2Id(name),name));assert(await page.locator('[data-qf6-open="'+name+'"]').isVisible());await page.locator('[data-qo12-stages="'+name+'"]').click();
   await page.locator('#qf6-stages').getByRole('button',{name:'Revisit and confirm',exact:true}).first().click();
   await page.waitForFunction(({name,p})=>qf6Progress(S,qf6Spec(name))?.prefix===p+2,{name,p});
  }
  await journal();await page.locator('#qf5-open').click();await page.locator('#qf8-open').click();await page.locator('#qf8-action').selectOption('skip');assert.equal(await page.locator('[data-qf8-event]').count(),3);
  assert(await page.evaluate(()=>!JSON.stringify(S).includes('This must not be stored')));
  await page.locator('#qf8-close').click();
  const final=await state();assert.equal(final.questElectivesV1.chapters['Lantern of Attention'].status,'resumed');assert.equal(final.quests['Beyond the Veil'],2);assert.equal(final.questDecisionHistoryV1.events.length,10);
  // Round-trip the actual save without writing to a cloud account.
  await page.evaluate(()=>{S=JSON.parse(JSON.stringify(S));renderMobileQuestsMC6()});
  assert.equal((await state()).quests['Beyond the Veil'],2);assert(await page.evaluate(()=>qf3Views()?.every(v=>v.ok)));
  console.log(engine.name(),'QF10 actual published mobile management, archive, chronicle, alternatives, stale/owner guards, curriculum, reading and media/game skip/revisit passed');
  // QO6: focused reading uses the real claim handler. Failed saves never
  // show a reward or offer advancement. A confirmed save exposes the next task.
  await journal();const focusBaseline=await rewards();
  await page.locator('.qo5-list-card .qo8-card-bar > [data-qo5-open="'+ids.reading+'"]').click();
  await page.locator('#qo6-open').click();
  const focus=page.locator('#qo6-focus');
  await focus.waitFor();assert.equal(await focus.getAttribute('data-qo6-index'),'2');
  assert.equal(await page.locator('[data-qo4-card]').count(),0);
  assert((await focus.innerText()).includes('The Living World'));
  assert.equal(await rewards(),focusBaseline);
  await page.evaluate(()=>window.__qf10ClaimMode='conflict');
  await focus.locator('#qo6-minutes').fill('40');await focus.getByRole('button',{name:'Finish chapter',exact:true}).click();
  await focus.locator('[data-qo6-outcome="conflict"]').waitFor();assert.equal(await rewards(),focusBaseline);
  assert.equal(await focus.locator('.qo6-earned').count(),0);assert.equal(await focus.locator('#qo6-next').count(),0);
  await page.evaluate(()=>window.__qf10ClaimMode='pending');
  assert(await page.evaluate(id=>window.irlQuestFocusQO6.open(id),ids.reading));
  await focus.locator('#qo6-minutes').fill('40');await focus.getByRole('button',{name:'Finish chapter',exact:true}).click();
  await focus.locator('[data-qo6-outcome="pending"]').waitFor();assert.equal(await rewards(),focusBaseline);
  assert.equal(await focus.locator('#qo6-form').count(),0);assert.equal(await focus.locator('#qo6-next').count(),0);
  await page.evaluate(()=>window.__qf10ClaimMode='confirmed');
  assert(await page.evaluate(id=>window.irlQuestFocusQO6.open(id),ids.reading));
  await focus.locator('#qo6-minutes').fill('40');await focus.getByRole('button',{name:'Finish chapter',exact:true}).click();
  await focus.locator('[data-qo6-outcome="completed"]').waitFor();
  assert.equal(await page.evaluate(()=>S.quests['Beyond the Veil']),3);
  assert((await focus.locator('#qo6-result').innerText()).includes('Magic XP'));
  const focusAfter=await rewards();await focus.locator('#qo6-next').click();
  assert.equal(await focus.getAttribute('data-qo6-index'),'3');assert((await focus.innerText()).includes('The Ancient Fire'));
  assert.equal(await rewards(),focusAfter);await focus.locator('#qo6-back').click();await page.locator('#qo5-detail').waitFor();
  for(const name of [ids.media,ids.game]){
   await journal();const id=await page.evaluate(name=>qf2Id(name),name);
   assert(await page.evaluate(id=>window.irlQuestFocusQO6.open(id),id));
   const previous=await page.evaluate(name=>qf6Progress(S,qf6Spec(name)).completed,name);
   await focus.locator('#qo6-confirm').click();await focus.locator('[data-qo6-outcome="completed"]').waitFor();
   assert.equal(await page.evaluate(name=>qf6Progress(S,qf6Spec(name)).completed,name),previous+1);
   assert(await focus.locator('.qo6-earned').count()>0);
   await focus.locator('#qo6-back').click();
  }
  await journal();
  console.log(engine.name(),'QO6 focused reading, conflict, pending, genuine reward, next objective and route confirmation');
  // QO1: real reported scenario, isolated save fixture.
  const va=await page.evaluate(()=>{
   const definitions=window.irlQuestSyncMC9.definitions.filter(q=>q.archive);
   const main=definitions.find(q=>!q.archive.branch),at=new Date().toISOString();
   S.discoveredQuests[main.name]=true;S.quests[main.name]=main.steps.length;
   S.questCompletions[main.name]={t:at};
   const mainId=qf2Id(main.name),ids=[...new Set(definitions.map(q=>qf2Id(q.name)))];
   for(const id of ids){S.questLifecycleV1.rows[id]={at,status:id===mainId?'abandoned':'declined'};S.questLifecycleV1.revision++}
   return {id:mainId,title:main.line,names:definitions.map(q=>q.name)};
  });
  const archivedRewards=await rewards();
  const archivedProjection=await page.evaluate(({id,names})=>{
   const p=window.irlQuestPresentationQO2.view();return {ok:p.ok,active:p.active.some(r=>r.id===id),archived:p.archive.some(r=>r.id===id),leak:p.candidates.some(r=>names.includes(r.name))||p.journalNames.some(n=>names.includes(n))};
  },va);
  assert(archivedProjection.ok);assert(!archivedProjection.active);assert(archivedProjection.archived);assert(!archivedProjection.leak);
  await journal();
  assert.equal(await page.locator('#panel .va2-archive-shortcut').count(),0);
  assert(await page.evaluate(names=>![...el('panel').querySelectorAll('[data-quest-name]')].some(card=>names.includes(card.dataset.questName)),va.names));
  await page.locator('#qf5-open').click();
  await page.locator('#qf5-search').fill(va.title);
  await page.locator('[data-qf5-id="'+va.id+'"] [data-qo1-records]').click();
  const research=page.locator('#qo1-archive-records');
  await research.waitFor();
  for(const name of ['Open private dossier','Submitted investigations','Knowledge graph','Collection'])assert(await research.getByRole('button',{name,exact:true}).isVisible());
  assert.equal(await research.locator('[data-va2-open]').count(),0);
  assert.equal(await research.locator('[data-va2-bookmark]').count(),1);
  await page.locator('#qo1-archive-back').click();await page.locator('#qf5-archive').waitFor();
  assert.equal(await rewards(),archivedRewards);
  // Archived detail is read-only except the existing recovery/records actions.
  assert(await page.evaluate(id=>window.irlQuestAdventureQO5.open(id),va.id));
  await page.locator('#qo5-detail').waitFor();
  assert.equal(await page.locator('#qo5-detail [data-qf5-id]').count(),1);
  assert.equal(await page.locator('#qo5-detail [data-va2-session]').count(),0);
  assert.equal(await page.locator('#qo5-detail [data-qo1-records]').count(),1);
  await page.locator('#qo5-back').click();
  assert.equal(await rewards(),archivedRewards);
  await journal();assert.equal(await page.locator('#panel .va2-archive-shortcut').count(),0);
  console.log(engine.name(),'QO1 inactive investigations absent, historical controls preserved, rewards unchanged');
  // QO3 navigation, separate page contents, history and account isolation.
  await page.locator('#qo3-discover').click();await page.locator('#qo3-content h2').waitFor();
  assert(await page.evaluate(()=>!window.irlQuestDiscoveryQO7.view().some(r=>r.title.startsWith('The Veiled Archive'))));
  await page.locator('#qo7-search').fill('The Sealed Manuscript');assert.equal(await page.locator('#qo7-results [data-qo3-adventure]').count(),0);
  await page.locator('#qo7-search').fill('');
  assert.equal(await page.locator('#panel #fa10-board').count(),1);
  assert.equal(await page.locator('#panel .va2-archive-shortcut').count(),0);
  assert.equal(await page.locator('#panel [data-qo3-section="discover"][aria-current="page"]').count(),1);
  assert(page.url().endsWith('#quests/discover'));
  await page.locator('#qf5-open').click();await page.locator('#panel #qf5-archive').waitFor();
  assert.equal(await page.locator('#modal #qf5-archive').count(),0);
  assert.equal(await page.locator('#panel #qf8-open').count(),1);
  assert.equal(await page.locator('#panel #fa10-board').count(),0);
  await page.goBack();await page.locator('[data-qo3-section="discover"][aria-current="page"]').waitFor();
  await page.goForward();await page.locator('[data-qo3-section="archive"][aria-current="page"]').waitFor();
  await page.evaluate(()=>{window.__qf10Owner='other';window.dispatchEvent(new Event('irl-profile-change'))});
  await page.locator('[data-qo3-section="active"][aria-current="page"]').waitFor();
  await page.evaluate(()=>{window.__qf10Owner='nuninhooo';window.dispatchEvent(new Event('irl-profile-change'))});
  assert.equal(await page.evaluate(()=>window.irlQuestNavigationQO3.section()),'active');
  // QO8: contextual lifecycle actions and deliberately selected bulk changes.
  await journal();const managementBaseline=await rewards();
  const readingMenu=page.locator('[data-qo8-menu="'+ids.reading+'"]');
  await readingMenu.locator('summary').click();
  await readingMenu.locator('[data-qo8-action="pause"]').click();
  await page.locator('#qo8-confirm').waitFor();
  await page.locator('#qo8-confirm').getByRole('button',{name:'Cancel',exact:true}).click();
  assert.equal(await rewards(),managementBaseline);
  await page.locator('#qf3-open').click();await page.locator('#qo10-bulk').click();
  const bulk=page.locator('#qo8-bulk');await bulk.waitFor();
  await bulk.locator('input[type=checkbox][value="'+ids.reading+'"]').check();
  await bulk.locator('input[type=checkbox][value="'+ids.sims+'"]').check();
  await bulk.locator('#qo8-bulk-review').click();
  await page.evaluate(()=>window.__qf10ClaimMode='conflict');
  await bulk.locator('#qo8-bulk-confirm').click();
  await bulk.getByText('0 of 2 changes confirmed.',{exact:true}).waitFor();
  assert.equal(await rewards(),managementBaseline);
  await bulk.getByRole('button',{name:'Return to journal'}).click();
  await page.evaluate(()=>window.__qf10ClaimMode='confirmed');
  await page.locator('#qf3-open').click();await page.locator('#qo10-bulk').click();
  await bulk.locator('input[type=checkbox][value="'+ids.reading+'"]').check();
  await bulk.locator('input[type=checkbox][value="'+ids.sims+'"]').check();
  await bulk.locator('#qo8-bulk-review').click();await bulk.locator('#qo8-bulk-confirm').click();
  await bulk.getByText('2 of 2 changes confirmed.',{exact:true}).waitFor();
  assert.equal(await rewards(),managementBaseline);
  assert(await page.evaluate(ids=>[ids.reading,ids.sims].every(id=>S.questLifecycleV1.rows[id].status==='on-hold'),ids));
  await bulk.getByRole('button',{name:'Return to journal'}).click();
  assert.equal(await page.locator('[data-qo4-card="'+ids.reading+'"]').count(),0);
  assert.equal(await page.locator('[data-qo4-card="'+ids.sims+'"]').count(),0);
  console.log(engine.name(),'QO8 contextual cancel, bulk confirmation, conflict stop and preserved rewards');
  // QO9: recreate the reported mid-series route with synthetic dates.
  await page.evaluate(()=>{
   const at='2026-12-08T11:00:00.000Z';
   S.nativeMediaV1[mobileMediaID]={owner:S.name,schema:1,route:mobileMediaID,route_version:1,accepted_at:at,archived_through:'s04e11',viewed:['s04e13','s04e16','s04e17','s04e23','s04e24','s05e01','s05e05','s05e06','s05e07','s05e08'].map(id=>({id,at}))};
   if(S.questRouteProgressV1?.routes)delete S.questRouteProgressV1.routes['media:'+mobileMediaID];
   S.trackedQuest=mobileMediaName;S.followupQuest=null;qo4Expanded=null;qo3Navigate('active');
  });
  const episode=page.locator('[data-qo9-route="The Scarlet Archive"] [data-qo9-complete="s05e13"]');
  await episode.waitFor();assert(await episode.isEnabled());assert.equal(await page.locator('[data-qo4-card][open]').count(),0);
  // The actual collapsed card must show the original authored one-sentence recaps.
  const recaps=page.locator('[data-qo9-route="The Scarlet Archive"] [data-qo9-recaps="s05e13"]');
  assert(await recaps.isVisible());assert.equal(await recaps.getAttribute('open'),'');
  const expected=await page.evaluate(()=>mobileMediaRecaps(mobileMediaView(S)));
  assert.deepEqual(expected.map(r=>r.id),['s05e09','s05e10','s05e11','s05e12']);
  for(const r of expected){const note=recaps.locator('[data-qo9-recap-episode="'+r.id+'"]');assert(await note.isVisible());assert.equal(await note.innerText(),r.id.toUpperCase()+' · '+r.note)}
  assert.equal(await recaps.locator('[data-qo9-recap-episode]').count(),4);
  const mediaID=await page.evaluate(()=>qf2Id(mobileMediaName));
  assert(await page.evaluate(id=>window.irlQuestFocusQO6.open(id),mediaID));
  const focusRecaps=page.locator('#qo6-focus [data-qo9-recaps="s05e13"]');assert(await focusRecaps.isVisible());assert.equal(await focusRecaps.locator('[data-qo9-recap-episode]').count(),4);
  await journal();await episode.waitFor();
  const mediaBefore=await page.evaluate(()=>({xp:S.xp.Thieving,coins:S.coins,count:mobileMediaView(S).r.viewed.length}));
  await episode.click();await page.waitForFunction(()=>mobileMediaView(S).r.viewed.at(-1)?.id==='s05e13');
  const mediaAfter=await page.evaluate(()=>({xp:S.xp.Thieving,coins:S.coins,count:mobileMediaView(S).r.viewed.length}));
  assert.equal(mediaAfter.count,mediaBefore.count+1);assert.equal(mediaAfter.coins,mediaBefore.coins+10);assert(mediaAfter.xp>mediaBefore.xp);
  await page.locator('[data-qo9-route="The Scarlet Archive"] [data-qo9-complete]').waitFor();
  assert.equal(await episode.count(),0);
  await journal();const archiveBaseline=await rewards();
  await page.locator('#qf5-open').click();await page.locator('#qo9-month').waitFor();
  await page.locator('#qo9-month').fill('1900-01');assert.equal(await page.locator('#qf5-results [data-qf5-id]').count(),0);
  await page.locator('#qo9-month').fill('');
  const history=page.locator('[data-qo11-history]').first();
  if(await history.count()){
   assert.equal(await history.locator('p').count(),0);
   const parent=history.locator('xpath=ancestor::details[1]');await parent.locator(':scope > summary').click();
   await history.locator(':scope > summary').click();
   await history.locator('p').first().waitFor();
   assert.equal(await history.getAttribute('data-loaded'),'true');
  }
  assert.equal(await rewards(),archiveBaseline);
  await page.locator('[data-qo9-mode="history"]').click();await page.locator('#panel #qf8-chronicle').waitFor();assert.equal(await page.locator('#modal #qf8-chronicle').count(),0);
  await page.locator('[data-qo9-mode="collections"]').click();
  assert(await page.locator('[data-writing-archive]').isVisible());assert(await page.locator('[data-photo-archive]').isVisible());
  assert(await page.locator('#panel').getByRole('button',{name:'Open investigation records',exact:true}).isVisible());
  assert.equal(await rewards(),archiveBaseline);
  console.log(engine.name(),'QO9 direct Scarlet Archive completion, archive dates, inline history and collections passed');
  await context.close();
 }finally{await browser.close()}
}
