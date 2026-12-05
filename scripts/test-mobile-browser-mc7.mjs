import assert from 'node:assert/strict';import {chromium,webkit} from 'playwright';
for(const engine of [chromium,webkit]){let browser=await engine.launch({headless:true});try{let context=await browser.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true,serviceWorkers:'block'});await context.addInitScript(()=>{Object.defineProperty(navigator,'standalone',{configurable:true,value:true});window.mc7CanvasCalls=0;let orig=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(...a){window.mc7CanvasCalls++;return orig.apply(this,a)}});await context.route('**/*',r=>new URL(r.request().url()).hostname==='127.0.0.1'?r.continue():r.abort());let page=await context.newPage(),requests=[];page.on('request',r=>requests.push(r.url()));await page.goto('http://127.0.0.1:8765/',{waitUntil:'domcontentloaded'});await page.locator('.mc2-skill').last().waitFor();assert(!requests.some(u=>/\/(world-start|world-v8|guardian-v17|music-engine-v64|creature-library-v61|combat-effects-v61|cloth-v66|adventurer)\.js|\.glb$/.test(u)));assert.equal(await page.evaluate(()=>window.mc7CanvasCalls),0);
await page.evaluate(()=>{window.mc7Counts={daily:0,log:0,repair:0};let d=renderDaily,l=renderHistory,r=repairRewardState;renderDaily=function(...args){window.mc7Counts.daily++;return d(...args)};renderHistory=function(...args){window.mc7Counts.log++;return l(...args)};repairRewardState=function(...args){window.mc7Counts.repair++;return r(...args)}});
await page.locator('#tabs [data-tab="Quests"]').click();await page.locator('#tabs [data-tab="Habits"]').click();await page.locator('#tabs [data-tab="Skills"]').click();assert.deepEqual(await page.evaluate(()=>window.mc7Counts),{daily:0,log:0,repair:0});
await page.locator('#tabs [data-tab="Daily"]').click();assert.equal(await page.evaluate(()=>window.mc7Counts.daily),1);await page.locator('#tabs [data-tab="More"]').click();await page.locator('[data-mc4-action="Log"]').click();assert.equal(await page.evaluate(()=>window.mc7Counts.log),1);let before=await page.evaluate(()=>({...window.mc7Counts}));await page.evaluate(()=>mobileRolloverMC7());assert.deepEqual(await page.evaluate(()=>window.mc7Counts),before);console.log(engine.name(),'MC7 no world requests, no canvas context, no hidden-panel builds on navigation, idle rollover no-op');await context.close()}finally{await browser.close()}}

 // Production desktop browsers must also open the companion, not the archived 3D world.
for(const engine of [chromium,webkit]){
 const browser=await engine.launch({headless:true});
 try{
  const context=await browser.newContext({viewport:{width:1366,height:768},serviceWorkers:'block'});
  await context.addInitScript(()=>{window.mc10CanvasCalls=0;const get=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(...a){window.mc10CanvasCalls++;return get.apply(this,a)}});
  await context.route('**/*',r=>new URL(r.request().url()).hostname==='127.0.0.1'?r.continue():r.abort());
  const page=await context.newPage(),requests=[];page.on('request',r=>requests.push(r.url()));
  await page.goto('http://127.0.0.1:8765/?companion=0',{waitUntil:'domcontentloaded'});
  await page.locator('.mc2-skill').last().waitFor();
  assert.equal(await page.locator('.mc2-skill').count(),24);
  assert.equal(await page.evaluate(()=>window.irlMobileSkills),true);
  assert.equal(await page.evaluate(()=>window.mc10CanvasCalls),0);
  assert(!requests.some(u=>/\/(world-start|world-v8|guardian-v17|music-engine-v64|creature-library-v61|combat-effects-v61|cloth-v66|adventurer)\.js|\.glb$/.test(u)));
  assert.equal((await context.request.get('http://127.0.0.1:8765/world-start.js')).status(),404);
  console.log(engine.name(),'MC10 desktop companion only');
 }finally{await browser.close()}
}
