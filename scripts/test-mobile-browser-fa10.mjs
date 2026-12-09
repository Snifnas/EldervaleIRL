import assert from 'node:assert/strict';import {chromium,webkit} from 'playwright';
for(const engine of [chromium,webkit]){
 const browser=await engine.launch({headless:true});
 try{
  const context=await browser.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true,serviceWorkers:'block'});
  await context.addInitScript(()=>Object.defineProperty(navigator,'standalone',{configurable:true,value:true}));
  await context.route('**/*',r=>new URL(r.request().url()).hostname==='127.0.0.1'?r.continue():r.abort());
  const page=await context.newPage();await page.goto('http://127.0.0.1:8765/',{waitUntil:'domcontentloaded'});await page.locator('.mc2-skill').last().waitFor();
  await page.evaluate(()=>{window.irlAccountId=()=> 'fa10-fixture';window.irlProgressReady=()=>true;save=()=>{};S.discoveredQuests={};S.quests={};S.questMinutes={};S.trackedQuest=null;});
  await page.locator('#tabs [data-tab="Quests"]').click();
  const before=await page.evaluate(()=>JSON.stringify({quests:S.quests,known:S.discoveredQuests,track:S.trackedQuest,xp:S.xp,coins:S.coins}));
  await page.locator('#qo3-discover').click();await page.locator('#qo7-results').waitFor();
  assert(await page.locator('#qo7-results [data-qo3-adventure]').count()<=12);
  await page.locator('#qo7-search').fill('The Evidence of an Empty Box');assert.equal(await page.locator('#qo7-results [data-qo3-adventure]').count(),0);
  await page.locator('#qo7-search').fill('The Compass of Borrowed Streets');
  const match=page.locator('#qo7-results [data-qo3-adventure]');await match.first().waitFor();
  await match.first().locator('[data-qo5-open]').click();await page.locator('#qo5-detail').waitFor();
  await page.locator('#qo5-back').click();await page.locator('#qo7-results').waitFor();
  assert.equal(await page.locator('#qo7-search').inputValue(),'The Compass of Borrowed Streets');
  await page.locator('#qo7-search').fill('');
  await page.locator('[data-qo7-mode="recommended"]').click();
  assert.equal(await page.locator('[data-qo7-mode="recommended"][aria-pressed="true"]').count(),1);
  await page.locator('.qo7-discover .qo4-filters summary').click();await page.locator('#qo7-maximum').selectOption('15');
  const durations=await page.evaluate(()=>window.irlQO7.discoverPage(window.irlQuestDiscoveryQO7.view(),window.irlQuestDiscoveryQO7.filters()).rows.map(r=>r.minutes));
  assert(durations.every(m=>m!==null&&m<=15));
  await page.locator('[data-qo7-mode="regions"]').click();await page.locator('.qo7-region').first().waitFor();
  await page.locator('.qo7-region').first().getByRole('button',{name:'Browse region'}).click();assert.equal(await page.locator('#qo7-region').inputValue(),'alderwick');
  assert.equal(await page.evaluate(()=>JSON.stringify({quests:S.quests,known:S.discoveredQuests,track:S.trackedQuest,xp:S.xp,coins:S.coins})),before);
  await page.locator('#fa10-board').click();await page.locator('#fa10-results').waitFor();
  assert.equal(await page.locator('#fa10-results [data-fa10-open]').count(),8);
  await page.locator('#fa10-next').click();assert.equal(await page.locator('#fa10-results [data-fa10-open]').count(),8);
  await page.locator('#fa10-search').fill('The Evidence of an Empty Box');assert.equal(await page.locator('#fa10-results [data-fa10-open]').count(),0);
  await page.locator('#fa10-env').selectOption('Outdoors');await page.locator('#fa10-search').fill('The Compass of Borrowed Streets');
  const quest=page.locator('[data-fa10-open="The Compass of Borrowed Streets"]');await quest.waitFor();
  assert.equal(await page.evaluate(()=>JSON.stringify({quests:S.quests,known:S.discoveredQuests,track:S.trackedQuest,xp:S.xp,coins:S.coins})),before);
  await quest.click();await page.locator('[data-mobile-quest="The Compass of Borrowed Streets"]').waitFor();assert(await page.locator('[data-mobile-quest]').count()<=12);
  await page.evaluate(()=>{mobileFocusQuest(QUESTS.find(q=>q[0]==='The Galaxy in a Spreadsheet'))});
  await page.locator('[data-mobile-quest="The Galaxy in a Spreadsheet"]').waitFor();assert(await page.locator('[data-mobile-quest]').count()<=12);
  assert.equal(await page.evaluate(()=>JSON.stringify({quests:S.quests,known:S.discoveredQuests,track:S.trackedQuest,xp:S.xp,coins:S.coins})),before);
  console.log(engine.name(),'FA10 real mobile board filters, secrets, pagination, skill focus and read-only state');await context.close();
 }finally{await browser.close()}
}
