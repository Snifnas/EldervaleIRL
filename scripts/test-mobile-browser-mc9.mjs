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
  assert.equal(await page.locator('[data-mc9-reading]').count(),0);await page.locator('#tabs [data-tab="Quests"]').click();const shortcut=page.locator('[data-mc9-reading]');await shortcut.waitFor();assert((await page.locator('.mc9-reading-shortcut').innerText()).includes('The Law of the Sublime'));await shortcut.click();await page.locator('[data-quest-name="Beyond the Veil"]').waitFor();assert((await page.locator('[data-quest-name="Beyond the Veil"]').innerText()).includes('Robert Greene'));
  await page.locator('#qfilter').selectOption('Completed');await shortcut.click();await page.locator('[data-quest-name="Beyond the Veil"]').waitFor();
  await page.evaluate(()=>{S.discoveredQuests={'Beyond the Veil':true,'Uncatalogued quest':true};S.quests={'Beyond the Veil':1,'The Art of Understanding':4,'Uncatalogued quest':2};S.questMinutes={'Beyond the Veil':{1:12}};S.questCompletions={'The Art of Understanding':{t:'2026-12-01T12:00:00Z'}};S.trackedQuest='Beyond the Veil';});
  await page.locator('#tabs [data-tab="Skills"]').click();
  assert.equal(await page.locator('[data-mc9-reading]').count(),0);const gridIcon=await page.locator('[data-skill="Magic"] svg').evaluate(n=>n.innerHTML);
  await page.locator('[data-skill="Magic"]').click();await page.locator('#mobile-back').waitFor();
  assert.equal(await page.locator('.detail h3 svg').evaluate(n=>n.innerHTML),gridIcon);
  const reading=page.locator('[data-quest-name="Beyond the Veil"]');await reading.waitFor();
  assert.equal(await reading.locator('svg').evaluate(n=>n.innerHTML),gridIcon);
  assert((await reading.innerText()).includes('12 min logged'));assert.equal(await reading.locator('[data-mc6-log]').count(),0);assert.equal(await reading.locator('[data-mc9-complete]').count(),1);
  await page.locator('#tabs [data-tab="Quests"]').click();
  await page.locator('#qfilter').selectOption('Tracked');await reading.waitFor();assert((await reading.innerText()).includes('Tracked objective'));
  assert.equal(await page.evaluate(()=>S.trackedQuest),'Beyond the Veil');
  await reading.locator('[data-mc9-track]').click();await page.waitForFunction(()=>S.trackedQuest===null);
  await page.locator('#qfilter').selectOption('All');await reading.waitFor();await reading.locator('[data-mc9-track]').click();await page.waitForFunction(()=>S.trackedQuest==='Beyond the Veil');
  await page.locator('#qfilter').selectOption('Completed');assert((await page.locator('[data-quest-name="The Art of Understanding"]').innerText()).includes('Completed'));
  assert(await page.evaluate(()=>historyEntries('quests').some(x=>x.name==='The Art of Understanding')));
  await page.locator('#qfilter').selectOption('All');assert((await page.locator('[data-quest-name="Uncatalogued quest"]').innerText()).includes('2 recorded steps'));
  assert.equal(await page.evaluate(()=>S.quests['Uncatalogued quest']),2);
  await page.evaluate(()=>{S.xp.Magic=0;S.audioPrefs={rewardIntensity:'off',reduce:true};});await reading.locator('input[name=minutes]').fill('63');await reading.locator('[data-mc9-complete] button').click();await page.waitForFunction(()=>S.quests['Beyond the Veil']===2);assert.equal(await page.evaluate(()=>S.xp.Magic),165);assert.equal(await page.evaluate(()=>S.questMinutes['Beyond the Veil'][1]),75);assert.equal(await page.evaluate(()=>S.sublimeChronicleV1['Beyond the Veil'][1].id.length),73);assert.equal(await reading.locator('[data-mc9-complete]').getAttribute('data-mc9-step'),'2');assert((await reading.innerText()).includes('The Living World'));
  console.log(engine.name(),'MC9 actual mobile quest and canonical icon integration');await context.close();
 }finally{await browser.close()}
}
