import assert from 'node:assert/strict';import {chromium,webkit} from 'playwright';
for(const engine of [chromium,webkit]){
 const browser=await engine.launch({headless:true});
 try{
  const context=await browser.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true,serviceWorkers:'block'});
  await context.addInitScript(()=>Object.defineProperty(navigator,'standalone',{configurable:true,value:true}));
  await context.route('**/*',r=>new URL(r.request().url()).hostname==='127.0.0.1'?r.continue():r.abort());
  const page=await context.newPage();await page.goto('http://127.0.0.1:8765/',{waitUntil:'domcontentloaded'});await page.locator('.mc2-skill').last().waitFor();
  await page.evaluate(()=>{window.irlAccountId=()=> 'nuninhooo';window.irlProgressReady=()=>true;window.irlClaimHabitMC1=async apply=>apply()?'confirmed':'duplicate';save=()=>{};S.name='nuninhooo';S.discoveredQuests={'Beyond the Veil':true,'Uncatalogued quest':true};S.quests={'Beyond the Veil':1,'The Art of Understanding':4,'Uncatalogued quest':2};S.questMinutes={'Beyond the Veil':{1:12}};S.questCompletions={'The Art of Understanding':{t:'2026-12-01T12:00:00Z'}};S.trackedQuest='Beyond the Veil';syncDiscoveries();});
  await page.evaluate(()=>{S.discoveredQuests={};S.quests={};S.questCompletions={};S.trackedQuest=null;renderMobileViewMC7()});
  // Unaccepted specialist reading is a discovery preview, never an active journal card.
  assert.equal(await page.locator('[data-mc9-reading]').count(),0);
  await page.locator('#tabs [data-tab="Quests"]').click();
  assert.equal(await page.locator('[data-mc9-reading]').count(),0);
  await page.locator('#qo3-discover').click();await page.locator('[data-qo3-preview="Beyond the Veil"]').waitFor();
  await page.evaluate(()=>{S.discoveredQuests={'Beyond the Veil':true,'Uncatalogued quest':true};S.quests={'Beyond the Veil':1,'The Art of Understanding':4,'Uncatalogued quest':2};S.questMinutes={'Beyond the Veil':{1:12}};S.questCompletions={'The Art of Understanding':{t:'2026-12-01T12:00:00Z'}};S.trackedQuest='Beyond the Veil';qo3Navigate('active')});
  const openMember=async name=>{const id=await page.evaluate(name=>qf2Id(name),name),card=page.locator('[data-qo4-card="'+id+'"]');await card.waitFor();if(await card.getAttribute('open')===null)await card.locator(':scope > summary').click();return card};
  await openMember('Beyond the Veil');const shortcut=page.locator('[data-mc9-reading]');await shortcut.waitFor();assert((await page.locator('.mc9-reading-shortcut').innerText()).includes('The Law of the Sublime'));await shortcut.click();await page.locator('[data-quest-name="Beyond the Veil"]').waitFor();assert((await page.locator('[data-quest-name="Beyond the Veil"]').innerText()).includes('Robert Greene'));
  await page.locator('.qo4-filters summary').click();await page.locator('#qo4-status').selectOption('started');await shortcut.click();await page.locator('[data-quest-name="Beyond the Veil"]').waitFor();
  await page.locator('#tabs [data-tab="Skills"]').click();
  assert.equal(await page.locator('[data-mc9-reading]').count(),0);const gridIcon=await page.locator('[data-skill="Magic"] svg').evaluate(n=>n.innerHTML);
  await page.locator('[data-skill="Magic"]').click();await page.locator('#mobile-back').waitFor();
  assert.equal(await page.locator('.detail h3 svg').evaluate(n=>n.innerHTML),gridIcon);
  const reading=page.locator('[data-quest-name="Beyond the Veil"]');await reading.waitFor();
  assert.equal(await reading.locator('svg').evaluate(n=>n.innerHTML),gridIcon);
  assert((await reading.innerText()).includes('12 min logged'));assert.equal(await reading.locator('[data-mc6-log]').count(),0);assert.equal(await reading.locator('[data-mc9-complete]').count(),1);
  await page.locator('#tabs [data-tab="Quests"]').click();
  await openMember('Beyond the Veil');await reading.waitFor();assert((await reading.innerText()).includes('Tracked objective'));assert((await page.locator('[data-qo4-hero]').innerText()).includes('Beyond the Veil'));
  assert.equal(await page.evaluate(()=>S.trackedQuest),'Beyond the Veil');
  await reading.locator('[data-mc9-track]').click();await page.waitForFunction(()=>S.trackedQuest===null);
  await openMember('Beyond the Veil');await reading.waitFor();await reading.locator('[data-mc9-track]').click();await page.waitForFunction(()=>S.trackedQuest==='Beyond the Veil');
  const shea=await openMember('The Art of Understanding');await shea.locator('.qo4-past > summary').click();const completed=page.locator('[data-quest-name="The Art of Understanding"]');await completed.waitFor();assert((await completed.innerText()).includes('Completed'));
  assert(await page.evaluate(()=>historyEntries('quests').some(x=>x.name==='The Art of Understanding')));
  await page.locator('.qo4-journal > .qo4-past > summary').click();const unknown=page.locator('[data-quest-name="Uncatalogued quest"]');await unknown.waitFor();assert((await unknown.innerText()).includes('2 recorded steps'));await openMember('Beyond the Veil');
  assert.equal(await page.evaluate(()=>S.quests['Uncatalogued quest']),2);
  await page.evaluate(()=>{S.xp.Magic=0;S.audioPrefs={rewardIntensity:'off',reduce:true};});await reading.locator('input[name=minutes]').fill('63');await reading.locator('[data-mc9-complete] button').click();await page.waitForFunction(()=>S.quests['Beyond the Veil']===2);assert.equal(await page.evaluate(()=>S.xp.Magic),165);assert.equal(await page.evaluate(()=>S.questMinutes['Beyond the Veil'][1]),75);assert.equal(await page.evaluate(()=>S.sublimeChronicleV1['Beyond the Veil'][1].id.length),73);assert.equal(await reading.locator('[data-mc9-complete]').getAttribute('data-mc9-step'),'2');assert((await reading.innerText()).includes('The Living World'));
  // VA2: exercise the actual mobile forms, not just the pure reducers.
  // Accept the first investigation in Discover; the existing claim bridge opens Active.
  assert.equal(await page.locator('.va2-archive-shortcut').count(),0);
  assert(await page.evaluate(()=>qo3OpenAdventure(qf2Id('The Sealed Manuscript'))));
  await page.locator('#qo3-content [data-va2-accept="The Sealed Manuscript"]').click();await page.waitForFunction(()=>S.discoveredQuests['The Sealed Manuscript']===true);
  await page.locator('[data-qo3-section="active"][aria-current="page"]').waitFor();
  const archive=page.locator('.va2-archive-shortcut');await archive.waitFor();
  await archive.locator('summary').click();await archive.locator('input[name=minute]').fill('31');await archive.locator('input[name=second]').fill('12');
  await archive.locator('[data-va2-bookmark] button').click();await page.waitForFunction(()=>S.veiledArchiveV1?.position===1872);
  assert((await archive.locator('a').getAttribute('href')).endsWith('&t=1872s'));
  await archive.locator('[data-va2-open]').click();
  const first=page.locator('[data-quest-name="The Sealed Manuscript"]');
  assert.equal(await page.evaluate(()=>S.trackedQuest),'Beyond the Veil');
  const session=first.locator('[data-va2-session]');
  await session.locator('input[name=minutes]').fill('20');await session.locator('button[value=partial]').click();
  await page.waitForFunction(()=>S.questMinutes['The Sealed Manuscript']?.[0]===20);assert.equal(await page.evaluate(()=>S.xp.Magic),165);
  await session.locator('input[name=minutes]').fill('30');await session.locator('button[value=finish]').click();
  await page.waitForFunction(()=>S.quests['The Sealed Manuscript']===1);assert.equal(await page.evaluate(()=>S.xp.Magic),255);
  assert.equal(await page.evaluate(()=>S.questCompletions['The Sealed Manuscript'].item),'Unopened Black Notebook');
  assert.equal(await page.evaluate(()=>S.trackedQuest),'Beyond the Veil');
  await page.locator('[data-quest-name="Behind the Persona"] [data-va2-accept]').waitFor();
  // VA3: private dossier editor, revision, classification and persistence in the real UI.
  await archive.locator('[data-va3-open]').click();const dossier=page.locator('.va3-dossier');await dossier.waitFor();
  await dossier.locator('[data-va3-note-select]').selectOption('The Sealed Manuscript');
  await dossier.locator('[data-va3-form=note] textarea').fill('A private observation.');
  await dossier.locator('[data-va3-form=note] button').click();
  await page.waitForFunction(()=>S.veiledArchiveV1?.dossiers?.['jung-001']?.notes?.['The Sealed Manuscript']==='A private observation.');
  const form=dossier.locator('[data-va3-form=claim]');await form.locator('textarea[name=claim]').fill('A historical claim.');
  await form.locator('select[name=classification]').selectOption('Speculative');
  await form.locator('input[name=reference]').fill('Video, 12:10');
  await form.locator('input[name=url]').fill('https://example.org/source');
  await form.locator('button[type=submit]').click();
  await dossier.locator('[data-va3-edit]').waitFor();await dossier.locator('[data-va3-edit]').click();
  await form.locator('select[name=classification]').selectOption('Disputed');await form.locator('textarea[name=reason]').fill('A conflicting source.');
  await form.locator('button[type=submit]').click();
  await page.waitForFunction(()=>S.veiledArchiveV1.dossiers['jung-001'].claims[0].classification==='Disputed');
  assert.equal(await page.evaluate(()=>S.veiledArchiveV1.dossiers['jung-001'].claims[0].history[0].from),'Speculative');
  assert.equal(await page.evaluate(()=>S.xp.Magic),255);assert.equal(await page.evaluate(()=>S.veiledArchiveV1.position),1872);
  await dossier.locator('[data-va3-close]').click();await archive.locator('[data-va3-open]').click();
  assert((await dossier.innerText()).includes('A historical claim.'));await dossier.locator('[data-va3-close]').click();
  // VA4: submit a new source, start its template, complete the three objectives.
  await archive.locator('[data-va4-open]').click();const submitted=page.locator('.va4-submissions');await submitted.waitFor();
  const add=submitted.locator('[data-va4-form=submit]');
  await add.locator('input[name=title]').fill('An example article');
  await add.locator('select[name=type]').selectOption('Article');
  await add.locator('input[name=url]').fill('https://example.org/article?utm_source=fixture');
  await add.locator('input[name=scope]').fill('Entire article');
  await add.locator('textarea[name=reason]').fill('A friend recommended it.');
  await add.locator('button[type=submit]').click();
  await submitted.locator('[data-va4-case]').waitFor();assert.equal(await page.evaluate(()=>S.xp.Magic),255);
  await submitted.locator('[data-va4-case]').click();await submitted.locator('[data-va4-start]').click();
  const work=submitted.locator('[data-va4-form=finish]');
  await work.waitFor();
  for(let i=0;i<3;i++){
   await work.locator('input[name=minutes]').fill('25');
   await work.locator('textarea[name=body]').fill('An original observation about the source and its argument.');
   if(i===1){await work.locator('input[name=reference]').fill('Independent source, page 12');await work.locator('select[name=classification]').selectOption('Speculative')}
   await work.locator('button[type=submit]').click();
   await page.waitForFunction(n=>S.veiledArchiveV1.submissions.entries[0].receipts.length===n,i+1);
   if(i<2)await page.waitForFunction(n=>document.querySelector('.va4-submissions')?.dataset.step===String(n),i+1);
  }
  assert.equal(await page.evaluate(()=>S.xp.Magic),380);assert.equal(await page.evaluate(()=>S.veiledArchiveV1.submissions.entries[0].status),'complete');
  assert.equal(await page.evaluate(()=>S.veiledArchiveV1.position),1872);assert.equal(await page.evaluate(()=>S.trackedQuest),'Beyond the Veil');
  await submitted.locator('[data-va4-close]').click();
  // VA5: navigate the actual graph, create a concept and connect it to a curated topic.
  await archive.locator('[data-va5-open]').click();const graph=page.locator('.va5-graph');await graph.waitFor();
  assert((await graph.innerText()).includes('Knowledge graph'));
  const conceptForm=graph.locator('[data-va5-form=concept]');await conceptForm.locator('xpath=..').locator('summary').click();
  await conceptForm.locator('input[name=title]').fill('A private concept');
  await conceptForm.locator('textarea[name=note]').fill('A question rather than an assertion.');
  await conceptForm.locator('button[type=submit]').click();
  await page.waitForFunction(()=>document.querySelector('.va5-graph')?.dataset.focus.startsWith('concept:u'));
  const linkForm=graph.locator('[data-va5-form=link]');await linkForm.locator('xpath=..').locator('summary').click();
  await linkForm.locator('select[name=to]').selectOption('concept:alchemy');await linkForm.locator('textarea[name=reason]').fill('Compare interpretations of symbols.');
  await linkForm.locator('button[type=submit]').click();
  await graph.getByText('Compare interpretations of symbols.',{exact:true}).waitFor();
  assert.equal(await page.evaluate(()=>S.xp.Magic),380);assert.equal(await page.evaluate(()=>S.veiledArchiveV1.graph.links.length),1);
  await graph.locator('svg [data-va5-node="concept:alchemy"]').click();
  await page.waitForFunction(()=>document.querySelector('.va5-graph')?.dataset.focus==='concept:alchemy');
  await graph.locator('[data-va5-close]').click();
  // VA6: first earned artefact/title, no seal until final completion, real collection UI.
  await archive.locator('[data-va6-open]').click();const rewards=page.locator('.va6-collection');await rewards.waitFor();
  assert((await rewards.innerText()).includes('1/7 artefacts earned'));
  assert((await rewards.innerText()).includes('Initiate of the Archive'));
  assert.equal(await rewards.locator('.va6-artefact svg').count(),7);
  assert.equal(await page.evaluate(()=>S.boundRewards['Unopened Black Notebook']),1);
  assert.equal(await page.evaluate(()=>S.milestones['archive:jung:initiated'].detail),'Title unlocked: Initiate of the Archive');
  assert.equal(await page.evaluate(()=>item('Unopened Black Notebook').rewardOnly),true);
  assert.equal(await page.evaluate(()=>S.xp.Magic),380);
  await rewards.locator('[data-va6-close]').click();
  // VA7: new eligible branches are discoverable; the locked synthesis stays hidden.
  const availableBranches=await page.evaluate(()=>qo2Snapshot().discover.filter(r=>r.title.startsWith('The Veiled Archive')).map(r=>r.title));
  assert(availableBranches.some(t=>t.includes('The Hermetic Tradition')));assert(!availableBranches.some(t=>t.includes('The Great Synthesis')));
  assert(await page.evaluate(()=>qo3OpenAdventure(qf2Id('The Library of Hermes'))));
  await page.locator('#qo3-content [data-va2-accept="The Library of Hermes"]').click();
  await page.waitForFunction(()=>S.discoveredQuests['The Library of Hermes']===true);
  await page.locator('[data-qo3-section="active"][aria-current="page"]').waitFor();
  const hermes=page.locator('[data-quest-name="The Library of Hermes"]');
  const study=hermes.locator('[data-va2-session]');
  await study.locator('input[name=minutes]').fill('35');
  await study.locator('button[value=finish]').click();
  await page.waitForFunction(()=>S.quests['The Library of Hermes']===1);
  assert.equal(await page.evaluate(()=>S.xp.Magic),445);
  assert.equal(await page.evaluate(()=>S.boundRewards['Hermetic Index']),1);
  assert.equal(await page.evaluate(()=>S.trackedQuest),'Beyond the Veil');
  await page.locator('[data-quest-name="The Furnace of Symbols"] [data-va2-accept]').waitFor();
  console.log(engine.name(),'MC9 actual mobile quest and canonical icon integration');await context.close();
 }finally{await browser.close()}
}
