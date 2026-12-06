import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';import {chromium,webkit} from 'playwright';
const mod=await import('data:text/javascript;base64,'+Buffer.from(await readFile('mobile-character-ec7.js')).toString('base64'));
const manifest=JSON.parse(await readFile('dist/ec7/manifest.json','utf8'));assert(manifest.groups.length>=16);assert.equal(manifest.pose,'Idle frame 0');assert(Object.keys(manifest.gear).length>400);assert(manifest.bones.hand_r&&manifest.bones.Head);
const projected=mod.projection({head:'hide',weapon:'~65:indigo:Rune sword',body:'Rune platebody',neck:'Unknown',private:'secret'},n=>({c:'#555555'}));
assert.equal(projected.weapon.dye,'indigo');assert.equal(projected.weapon.name,'Rune sword');assert(!projected.head&&!projected.private);
const chosen=mod.selection(manifest,projected);assert(chosen.chosen.length>0&&chosen.pieces.some(p=>p.name==='Rune sword'));assert(chosen.approx.includes('Rune platebody')&&chosen.missing.includes('Unknown'));
assert(!mod.view('<script>',projected,()=>'<svg/>',true).includes('<script>'));
const owned=[{name:'Dragon sword',slot:'weapon',eligible:false},{name:'Iron full helm',slot:'head',eligible:true}];
const before=JSON.stringify(projected);
const draft=mod.trialGear(mod.trialGear(projected,'weapon','Dragon sword',owned,()=>({c:'#555555'})),'head','Iron full helm',owned,()=>({}));
assert.equal(draft.weapon.name,'Dragon sword');assert.equal(draft.head.name,'Iron full helm');assert.equal(JSON.stringify(projected),before);
assert.deepEqual(mod.trialGear(projected,'head','Dragon sword',owned,()=>({})),projected);
assert.deepEqual(mod.trialGear(projected,'invalid','',owned,()=>({})),projected);
assert(!mod.trialGear(draft,'weapon','',owned,()=>({})).weapon);
assert(mod.view('fixture',draft,()=>'<svg/>',true,true).includes('data-ec8-slot-button="weapon"'));
for(const engine of [chromium,webkit]){
 const browser=await engine.launch({headless:true});try{
 const ctx=await browser.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true,serviceWorkers:'block'});await ctx.route('**/*',r=>new URL(r.request().url()).hostname==='127.0.0.1'?r.continue():r.abort());
 const page=await ctx.newPage(),requests=[];page.on('request',r=>requests.push(r.url()));await page.goto('http://127.0.0.1:8765/',{waitUntil:'domcontentloaded'});await page.locator('.mc2-skill').last().waitFor();
 assert(!requests.some(r=>r.includes('/ec7/')||r.includes('mobile-character-ec7.js')));
 await page.evaluate(()=>{window.irlAccountId=()=> 'fixture';window.irlProgressReady=()=>true;S.name='fixture';S.equip={weapon:'Rune sword',body:'Rune platebody'};S.inventory={...S.inventory,'Rune sword':1,'Rune platebody':1,'Dragon sword':1,'Iron full helm':1};window.ec7Before=JSON.stringify(S)});
 await page.locator('#tabs [data-tab="More"]').click();await page.locator('[data-ec7-open]').click();await page.locator('.ec7-character').waitFor();assert((await page.locator('.ec7-slots').innerText()).includes('Rune sword'));
 await page.waitForFunction(()=>/Drag to rotate|3D preview unavailable/.test(document.querySelector('[data-ec7-status]')?.textContent||''));
 assert(requests.some(r=>r.endsWith('/ec7/manifest.json')));assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 if(await page.locator('[data-ec7-controls]').isVisible()){await page.locator('[data-ec7-control="back"]').click();await page.locator('[data-ec7-control="in"]').click();}
 await page.locator('[data-ec8-slot-button="weapon"]').click();await page.locator('[data-ec8-item]').selectOption('item:Dragon sword');assert((await page.locator('.ec7-slots').innerText()).includes('Dragon sword'));
 await page.locator('[data-ec8-slot]').selectOption('head');await page.locator('[data-ec8-item]').selectOption('item:Iron full helm');assert((await page.locator('.ec7-slots').innerText()).includes('Dragon sword'));assert((await page.locator('.ec7-slots').innerText()).includes('Iron full helm'));
 await page.locator('[data-ec8-compare]').click();assert((await page.locator('.ec7-slots').innerText()).includes('Rune sword'));assert(!(await page.locator('.ec7-slots').innerText()).includes('Iron full helm'));
 await page.locator('[data-ec8-compare]').click();assert((await page.locator('.ec7-slots').innerText()).includes('Dragon sword'));
 await page.locator('[data-ec8-showcase]').click();assert(await page.locator('.ec8-showcase').count());await page.locator('[data-ec8-showcase]').click();
 await page.locator('[data-ec8-reset]').click();assert((await page.locator('.ec7-slots').innerText()).includes('Rune sword'));
 assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 await page.evaluate(()=>window.dispatchEvent(new Event('irl-profile-change')));await page.locator('#modal').waitFor({state:'hidden'});assert.equal(await page.evaluate(()=>ec7Session===null),true);
 await ctx.close();console.log(engine.name(),'EC7 lazy preview, read-only state, controls/fallback, owner cleanup');
 }finally{await browser.close()}
}
