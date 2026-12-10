import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';import {chromium,webkit} from 'playwright';
const mod=await import('data:text/javascript;base64,'+Buffer.from(await readFile('mobile-character-ec7.js')).toString('base64'));
const tripo=JSON.parse(await readFile('dist/ma/catalog.json','utf8'));const manifest=JSON.parse(await readFile('dist/ec7/manifest.json','utf8'));assert(manifest.groups.length>=16);assert.equal(manifest.pose,'Idle frame 0');assert(Object.keys(manifest.gear).length>400);assert(manifest.bones.hand_r&&manifest.bones.Head);
const projected=mod.projection({head:'hide',weapon:'~65:indigo:Rune sword',body:'Rune platebody',neck:'Unknown',private:'secret'},n=>({c:'#555555'}));
assert.equal(projected.weapon.dye,'indigo');assert.equal(projected.weapon.name,'Rune sword');assert(!projected.head&&!projected.private);
const chosen=mod.selection(manifest,projected);assert(chosen.chosen.length>0&&chosen.pieces.some(p=>p.name==='Rune sword'));assert(!chosen.approx.includes('Rune platebody')&&chosen.missing.includes('Unknown'));
assert.equal(Object.keys(manifest.authored).length,32);assert(chosen.pieces.some(p=>p.name==='Rune platebody'&&p.format==='ec9-v1'));
const authored=Object.values(manifest.authored).flatMap(Object.values);assert.equal(authored.length,36);
const cache=new Map([['manifest.json',manifest]]);mod.cachePacket(cache,'one.bin',new ArrayBuffer(7),12);mod.cachePacket(cache,'two.bin',new ArrayBuffer(5),12);mod.cachePacket(cache,'three.bin',new ArrayBuffer(6),12);
assert(cache.has('manifest.json')&&!cache.has('one.bin')&&cache.has('two.bin')&&cache.has('three.bin'));mod.cachePacket(cache,'oversize.bin',new ArrayBuffer(13),12);assert(!cache.has('oversize.bin'));
mod.cachePacket(cache,'../invalid.bin',new ArrayBuffer(1),12);assert(!cache.has('../invalid.bin'));
const packet=new ArrayBuffer(8+3*24+3*4),pv=new DataView(packet);pv.setUint32(0,3,true);pv.setUint32(4,3,true);pv.setUint32(8+3*24+4,1,true);pv.setUint32(8+3*24+8,2,true);assert.equal(mod.meshBase(packet).indices.length,3);pv.setUint32(8+3*24+8,3,true);assert.throws(()=>mod.meshBase(packet));pv.setUint32(8+3*24+8,2,true);pv.setFloat32(8,NaN,true);assert.throws(()=>mod.meshBase(packet));
let bytes=0;
for(const g of authored){const b=await readFile('dist/ec7/'+g.file);bytes+=b.length;const decoded=mod.authoredMesh(b.buffer.slice(b.byteOffset,b.byteOffset+b.byteLength),g);assert.equal(decoded.length,g.count*11);assert(decoded.every(Number.isFinite));}
assert(bytes<20*1024*1024,'EC9 export byte budget');
const sword=manifest.authored['Rune sword'].default,raw=await readFile('dist/ec7/'+sword.file),buffer=raw.buffer.slice(raw.byteOffset,raw.byteOffset+raw.byteLength);
const normal=mod.authoredMesh(buffer,sword),dyed=mod.authoredMesh(buffer,{...sword,dye:'#823f43'});let dyedCount=0,unchangedCount=0;
for(let i=0;i<normal.length;i+=11){assert.deepEqual(normal.slice(i,i+6),dyed.slice(i,i+6));if(normal[i+6]!==dyed[i+6]||normal[i+7]!==dyed[i+7]||normal[i+8]!==dyed[i+8])dyedCount++;else unchangedCount++;}
assert(dyedCount>0&&unchangedCount>0,'Metal dye must preserve other surfaces');
assert.throws(()=>mod.authoredMesh(buffer.slice(0,20),sword));
const bounds=mod.meshBounds(normal,11),fit=mod.framing(bounds);assert(fit.radius>0&&fit.center.every(Number.isFinite));
for(let i=0;i<normal.length;i+=11)assert(Math.hypot(...[0,1,2].map(k=>normal[i+k]-fit.center[k]))<=fit.radius+1e-6);
assert.deepEqual(mod.framing([[-1,-2,-2],[1,2,2]]),{center:[0,0,0],radius:3});
assert.throws(()=>mod.meshBounds([NaN,0,0],3));
assert.equal(mod.inspectionPiece(manifest,projected,'weapon').file,sword.file);
assert.equal(mod.inspectionPiece(manifest,projected,'neck'),null);
assert.equal(mod.inspectionPiece(manifest,projected,'ring'),null);
const itemView=mod.view('fixture',projected,()=>'<svg/>',true,false,'weapon');assert(itemView.includes('Rune sword')&&itemView.includes('data-ec10-light')&&!itemView.includes('ec7-slots'));
const legacy=mod.selection({...manifest,authored:{}},projected);assert(legacy.approx.includes('Rune platebody'));
const pendant=mod.projection({neck:"Brickwright's mosaic pendant",body:'Rune platebody'},()=>({}));
assert.equal(mod.selection(manifest,pendant).pieces.find(p=>p.name===pendant.neck.name).file,manifest.authored[pendant.neck.name].plated.file);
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
 const strict=engine===chromium;const browser=await engine.launch({headless:true,...(strict?{args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']}: {})});try{
 const ctx=await browser.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true,serviceWorkers:'block'});await ctx.route('**/*',r=>new URL(r.request().url()).hostname==='127.0.0.1'?r.continue():r.abort());
 const page=await ctx.newPage(),requests=[];page.on('request',r=>requests.push(r.url()));
 await page.addInitScript(()=>{window.ec11Draws=0;window.ec11Contexts=0;const get=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(type,...args){const result=get.call(this,type,...args);if((type==='webgl'||type==='webgl2')&&result)window.ec11Contexts++;return result};for(const proto of [WebGLRenderingContext.prototype,globalThis.WebGL2RenderingContext?.prototype].filter(Boolean))for(const key of ['drawArrays','drawElements']){const fn=proto[key];proto[key]=function(...args){const result=fn.apply(this,args);if(this.canvas.closest?.('.ec7-stage'))window.ec11Draws++;return result}}});await page.goto('http://127.0.0.1:8765/',{waitUntil:'domcontentloaded'});await page.locator('.mc2-skill').last().waitFor();
 assert(!requests.some(r=>r.includes('/ec7/')||r.includes('mobile-character-ec7.js')));
 await page.evaluate(()=>{window.irlAccountId=()=> 'fixture';window.irlProgressReady=()=>true;window.irlHabitSyncMC3=()=> 'ready';S.name='fixture';S.equip={weapon:'Rune sword',body:'Rune platebody',head:'Iron full helm'};S.inventory={...S.inventory,'Rune sword':1,'Rune platebody':1,'Dragon sword':1,'Iron full helm':1,'Iron platebody':1};window.ec7Before=JSON.stringify(S)});
 await page.locator('#tabs [data-tab="More"]').click();await page.locator('[data-ec7-open]').click();
 const wardrobe=page.locator('[data-skin-wardrobe]');await wardrobe.locator('[data-skin-id="base-male"]').waitFor();assert.equal(await wardrobe.locator('[data-skin-id]').count(),1);assert.equal(await wardrobe.locator('[data-ec8-slot-button],.ec7-slots,.ec8-room').count(),0);assert.match(await wardrobe.locator('[data-current-name]').innerText(),/Base Male/);assert.match(await wardrobe.locator('[data-skin-boosts]').innerText(),/No bonus stats/);
 await page.waitForFunction(()=>/Drag to rotate|3D preview unavailable/.test(document.querySelector('[data-skin-wardrobe] [data-ec7-status]')?.textContent||''),null,{timeout:90000});
 if(tripo.base&&strict){await page.waitForFunction(()=>!!document.querySelector('[data-skin-wardrobe] .ec7-stage')?.dataset.tripoFrame);assert.equal(await wardrobe.locator('.ec7-stage').getAttribute('data-tripo-equipment'),'[]');}
 const preferenceBefore=await page.evaluate(()=>localStorage.getItem('irl:companion-skin:v1:fixture'));
 const ss7Key='irl:skin-collection:v1:fixture';assert.match(await wardrobe.locator('[data-ss7-count]').innerText(),/1 \/ 9 skins/);
 await wardrobe.locator('[data-ss7-favourite]').click();assert.equal(await wardrobe.locator('[data-ss7-favourite]').getAttribute('aria-pressed'),'true');
 await wardrobe.locator('[data-ss7-mode="favourites"]').click();assert.equal(await wardrobe.locator('[data-skin-id]').count(),1);
 assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 await wardrobe.locator('[data-ss7-favourite]').click();assert.equal(await wardrobe.locator('[data-skin-id]').count(),0);
 await wardrobe.locator('[data-ss7-mode="all"]').click();await wardrobe.locator('[data-ss7-tier="mythic"]').click();assert.equal(await wardrobe.locator('[data-skin-id]').count(),0);
 await wardrobe.locator('[data-ss7-inspect]').click();assert.equal(await wardrobe.locator('[data-skin-id]').count(),1);
 await wardrobe.locator('[data-filter="locked"]').click();assert(!(await wardrobe.innerText()).includes('In development'));
 const models=JSON.parse(await readFile('dist/ma/skin-previews.json','utf8')).models;
 assert.equal(models['cybernetic-samurai']?.sha256,'213f1596539587eb5e45e0eb6f083c67913cc6273579de9aa5a7728d06a3a381');
 assert.equal(models['cybernetic-samurai']?.triangles,109999);
 assert.equal(models['skyborn-vanguard']?.sha256,'d22aaf83520a02e64216b4ea9391d6302d1413b6bd43b4dab10b7b7fe5c0ca0a');assert.equal(models['skyborn-vanguard']?.triangles,20979);
 for(const [id,name] of [['ice-wolf','Ice Wolf'],['ice-warrior','Ice Warrior'],['cybernetic-samurai','Cybernetic Samurai']]){
  await wardrobe.locator('[data-skin-id="'+id+'"]').click();assert(await wardrobe.locator('[data-select]').isDisabled());assert.match(await wardrobe.locator('[data-current-name]').innerText(),new RegExp(name+' · Preview'));assert.equal(await wardrobe.locator('[data-model]').getAttribute('data-preview-skin'),id);assert.match(await wardrobe.locator('[data-skin-count]').innerText(),/Active: Base Male/);
  const statText=await wardrobe.locator('[data-skin-boosts]').innerText();if(id==='ice-warrior'){for(const value of ['+6%','+10%','+5%','+25%','Frostbound','Frostblade'])assert(statText.includes(value));}else if(id==='ice-wolf'){for(const value of ['+4%','+10%','+5%','+12%','+8%','Swiftstep','Agility XP','Hunter XP'])assert(statText.includes(value));}else for(const value of ['+5%','+4%','+8%','+12%','Duelist','Accuracy','Attack XP','Smithing XP','Cybernetic Katana'])assert(statText.includes(value));assert.equal(await wardrobe.locator('[data-model] img').count(),0);
  if(models[id]){
   await page.waitForFunction(()=>/Drag to rotate|3D preview unavailable/.test(document.querySelector('[data-skin-wardrobe] [data-ec7-status]')?.textContent||document.querySelector('[data-skin-wardrobe] [data-model]')?.textContent||''),null,{timeout:90000});
   if(strict){await page.waitForFunction(()=>!!document.querySelector('[data-skin-wardrobe] .ec7-stage')?.dataset.tripoFrame);await wardrobe.locator('[data-ec7-control="back"]').click();await page.waitForFunction(()=>document.querySelector('[data-skin-wardrobe] .ec7-stage')?.dataset.tripoView==='-1');await wardrobe.locator('[data-ec7-control="front"]').click();await page.waitForFunction(()=>document.querySelector('[data-skin-wardrobe] .ec7-stage')?.dataset.tripoView==='1');await wardrobe.locator('[data-ec7-control="in"]').click();assert(requests.some(r=>r.endsWith('/ma/'+models[id].file)));}
  }else assert.match(await wardrobe.locator('[data-model]').innerText(),/3D preview not published yet/);
 }
 await wardrobe.locator('[data-filter="owned"]').click();assert.equal(await wardrobe.locator('[data-skin-id]').count(),1);assert.match(await wardrobe.locator('[data-current-name]').innerText(),/Base Male · Active skin/);assert.equal(await wardrobe.locator('[data-model]').getAttribute('data-preview-skin'),'base-male');
 assert.equal(await page.evaluate(()=>localStorage.getItem('irl:companion-skin:v1:fixture')),preferenceBefore);
 assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 await page.evaluate(()=>window.dispatchEvent(new Event('irl-profile-change')));await wardrobe.waitFor({state:'detached'});
 // SS1: both More tiles are actual inline routes, never floating buttons/dialogs.
 assert.equal(await page.locator('.mc4-entries [data-skin-shop-open]').count(),1);
 assert.equal(await page.locator('.mc4-entries [data-combat-arena-open]').count(),1);
 assert.equal(await page.locator('#tabs button').count(),5);
 await page.locator('[data-skin-shop-open]').click();
 await page.locator('#panel [data-ss1-route="SkinShop"] [data-skin-wardrobe]').waitFor();
 assert.equal(new URL(page.url()).hash,'#skin-shop');
 assert.equal(await page.locator('dialog[data-skin-wardrobe]').count(),0);
 assert.equal(await wardrobe.locator('h2').innerText(),'Skin Shop');
 await wardrobe.locator('[data-skin-id="ice-wolf"] [data-skin-rarity="rare"]').waitFor();
 assert.match(await wardrobe.locator('[data-skin-id="ice-wolf"]').innerText(),/Rare/);
 const ss4Thumbs=JSON.parse(await readFile('dist/ma/skin-thumbnails.json','utf8')).thumbnails;
 for(const id of ['ice-wolf','cybernetic-samurai','sakura-revolver','skyborn-vanguard']){
  const img=wardrobe.locator('[data-skin-id="'+id+'"] img[data-skin-thumbnail]');await img.waitFor();assert.equal(await img.getAttribute('loading'),'lazy');assert.equal(await img.getAttribute('src'),'./ma/'+ss4Thumbs[id].file);
  await img.scrollIntoViewIfNeeded();await img.evaluate(el=>el.decode());assert.equal(await img.evaluate(el=>el.naturalWidth),384);
 }
 assert.equal(await wardrobe.locator('[data-list] canvas').count(),0);
 assert.equal(await wardrobe.locator('[data-model] canvas').count(),0);assert(await wardrobe.locator('[data-ss5-catalogue]').isVisible());
 // SS10: 320px layout and keyboard access with no additional WebGL context.
 await page.setViewportSize({width:320,height:640});
 const fits=async locator=>assert(await locator.evaluate(el=>el.scrollWidth<=el.clientWidth+2),'SS10 horizontal overflow');
 await fits(wardrobe);await fits(wardrobe.locator('[data-ss5-catalogue]'));
 await wardrobe.locator('[data-skin-search]').focus();await page.keyboard.type('wolf');assert.equal(await wardrobe.locator('[data-list] [data-skin-id]').count(),1);
 await wardrobe.locator('[data-skin-reset]').click();await wardrobe.locator('[data-skin-id="ice-wolf"]').focus();await page.keyboard.press('Enter');assert(await wardrobe.locator('[data-ss5-inspection]').isVisible());await fits(wardrobe);
 await wardrobe.locator('[data-ss5-toggle]').click();await fits(wardrobe.locator('[data-ss5-compare]'));await wardrobe.locator('[data-ss5-back]').click();assert.equal(await wardrobe.locator('[data-model] canvas').count(),0);
 await page.setViewportSize({width:390,height:844});
 await wardrobe.locator('[data-rarity-filter]').selectOption('epic');
 assert.equal(await wardrobe.locator('[data-skin-id="ice-wolf"]').count(),0);
 await wardrobe.locator('[data-skin-id="skyborn-vanguard"] [data-skin-rarity="epic"]').waitFor();
 await wardrobe.locator('[data-rarity-filter]').selectOption('all');
 await wardrobe.locator('[data-rarity-order]').selectOption('highest');
 assert.equal(await wardrobe.locator('[data-list] [data-skin-id]').first().locator('[data-skin-rarity]').getAttribute('data-skin-rarity'),'epic');
 await wardrobe.locator('[data-rarity-order]').selectOption('catalogue');
 await wardrobe.locator('[data-skin-id="ice-wolf"]').click();
 assert.equal(await wardrobe.locator('[data-current-rarity] [data-skin-rarity]').getAttribute('data-skin-rarity'),'rare');
 assert(await wardrobe.locator('[data-ss5-inspection]').isVisible());assert(!(await wardrobe.locator('[data-ss5-catalogue]').isVisible()));
 assert.equal(await wardrobe.locator('[data-model] canvas').count(),1);
 await wardrobe.locator('[data-ss5-toggle]').click();await wardrobe.locator('[data-ss5-compare]').waitFor();assert.match(await wardrobe.locator('[data-ss5-compare]').innerText(),/Base Male/);assert.match(await wardrobe.locator('[data-ss5-stat="Agility"]').innerText(),/\+12 pp/);
 assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 await wardrobe.locator('[data-ss5-back]').click();assert.equal(await wardrobe.locator('[data-model] canvas').count(),0);assert(await wardrobe.locator('[data-ss5-catalogue]').isVisible());
 await wardrobe.locator('[data-skin-search]').fill('samurai');assert.equal(await wardrobe.locator('[data-list] [data-skin-id]').count(),1);await wardrobe.locator('[data-skin-id="cybernetic-samurai"]').waitFor();
 await wardrobe.locator('[data-skin-reset]').click();await wardrobe.locator('[data-skin-skill]').selectOption('Agility');assert.equal(await wardrobe.locator('[data-list] [data-skin-id]').count(),2);
 await wardrobe.locator('[data-filter="earnable"]').click();assert.equal(await wardrobe.locator('[data-list] [data-skin-id]').count(),2);assert.equal(await wardrobe.locator('[data-skin-id="consummate-sage"]').getAttribute('data-acquisition'),'quest');assert.equal(await wardrobe.locator('[data-skin-id="ice-warrior"]').getAttribute('data-acquisition'),'boss');await wardrobe.locator('[data-skin-id="ice-warrior"]').click();assert(await wardrobe.locator('[data-select]').isDisabled());assert.match(await wardrobe.locator('[data-detail]').innerText(),/Vargath/);await wardrobe.locator('[data-ss5-back]').click();
 await wardrobe.locator('[data-filter="all"]').click();await wardrobe.locator('[data-skin-id="base-male"]').waitFor();await wardrobe.locator('[data-filter="shop"]').click();
 await wardrobe.locator('[data-skin-style]').selectOption('sword');assert.deepEqual((await wardrobe.locator('[data-list] [data-skin-id]').evaluateAll(nodes=>nodes.map(n=>n.getAttribute('data-skin-id')))).sort(),['crystalor','cybernetic-samurai','lebanese-warrior']);await wardrobe.locator('[data-skin-id="crystalor"]').click();assert.match(await wardrobe.locator('[data-detail]').innerText(),/2,400|2400/);assert.equal(await wardrobe.locator('[data-model] canvas').count(),1);await wardrobe.locator('[data-ss5-back]').click();await wardrobe.locator('[data-skin-reset]').click();
 await page.goBack();await page.locator('.mc4-entries [data-skin-shop-open]').waitFor();await wardrobe.waitFor({state:'detached'});
 await page.goForward();await wardrobe.waitFor();assert.equal(new URL(page.url()).hash,'#skin-shop');
 await wardrobe.locator('[data-close]').click();await page.locator('.mc4-entries [data-combat-arena-open]').waitFor();
 await page.locator('[data-combat-arena-open]').click();const ss1Arena=page.locator('#panel [data-ss1-route="CombatArena"] [data-regional-combat]');await ss1Arena.waitFor();
 assert.equal(new URL(page.url()).hash,'#combat-arena');assert.equal(await page.locator('dialog[data-regional-combat]').count(),0);
 await page.locator('#tabs [data-tab="Skills"]').click();await ss1Arena.waitFor({state:'detached'});
 // SS9 actual published skill/shop route and return, without committing state.
 await page.locator('[data-skill="Agility"]').click();await page.locator('[data-ss9-skill-shop="Agility"]').click();
 await wardrobe.locator('[data-skin-id="ice-wolf"]').waitFor();assert.equal(await wardrobe.locator('[data-skin-skill]').inputValue(),'Agility');assert.equal(await wardrobe.locator('[data-skin-id]').count(),2);
 await wardrobe.locator('[data-skin-id="ice-wolf"]').click();await wardrobe.locator('[data-ss9-skill="Agility"]').click();await wardrobe.waitFor({state:'detached'});await page.locator('[data-ss9-skill-shop="Agility"]').waitFor();
 await page.locator('#tabs [data-tab="More"]').click();await page.locator('[data-ec7-open]').click();await wardrobe.locator('[data-ss9-shop="base-male"]').click();await wardrobe.locator('[data-ss5-inspection]').waitFor();assert.match(await wardrobe.locator('[data-current-name]').innerText(),/Base Male/);await wardrobe.locator('[data-close]').click();await page.locator('[data-skin-shop-open]').waitFor();
 await page.locator('#tabs [data-tab="Skills"]').click();
 await page.locator('#tabs [data-tab="More"]').click();
 assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 // Shop exercise uses an isolated fixture transaction, never production cloud.
 if(models['ice-wolf']){
  await page.evaluate(()=>{S.coins=1300;window.irlCommitCompanionPurchase=async apply=>apply()?'confirmed':'duplicate';window.confirm=()=>true;});
  await page.locator('[data-skin-shop-open]').click();await wardrobe.locator('[data-skin-id="ice-wolf"]').waitFor();assert.equal(await wardrobe.locator('[data-skin-id="ice-warrior"]').count(),0);await wardrobe.locator('[data-skin-id="ice-wolf"]').click();
  assert.match(await wardrobe.locator('[data-skin-boosts]').innerText(),/Agility XP/);assert.match(await wardrobe.locator('[data-skin-boosts]').innerText(),/Hunter XP/);assert.match(await wardrobe.locator('[data-shop-balance]').innerText(),/1,300 gp/);assert.match(await wardrobe.locator('[data-select]').innerText(),/1,200 gp/);
  await page.evaluate(()=>{window.ss6Cues=[];window.irlReward60=e=>window.ss6Cues.push(e);});
  await wardrobe.locator('[data-select]').click();await wardrobe.locator('[data-ss6-mode="confirm"]').waitFor();assert.match(await wardrobe.locator('[data-ss6-dialog]').innerText(),/100 gp/);
  await wardrobe.locator('[data-ss6-cancel]').click();assert.equal(await page.evaluate(()=>S.coins),1300);assert.equal(await page.evaluate(()=>window.ss6Cues.length),0);
  await wardrobe.locator('[data-select]').click();await wardrobe.locator('[data-ss6-confirm]').evaluate(b=>{b.click();b.click()});
  await wardrobe.locator('[data-ss6-mode="acquired"]').waitFor();assert.equal(await page.evaluate(()=>window.ss6Cues.length),1);assert.equal(await page.evaluate(()=>S.companionSkinsV1.active??null),null);
  await wardrobe.locator('[data-shop-notice]').getByText('Ice Wolf purchased.').waitFor();
  assert.equal(await page.evaluate(()=>S.coins),100);assert.equal(await page.evaluate(()=>S.companionSkinsV1.purchases['ice-wolf'].paidGP),1200);
  assert.equal(await wardrobe.locator('[data-skin-id]').count(),2);await wardrobe.locator('[data-ss6-equip]').click();await wardrobe.locator('[data-shop-notice]').getByText('Ice Wolf equipped.').waitFor();assert.match(await wardrobe.locator('[data-current-name]').innerText(),/Ice Wolf · Active skin/);assert.equal(await page.evaluate(()=>S.companionSkinsV1.active),'ice-wolf');assert.equal(await page.evaluate(()=>window.irlSkinXp(S,'Agility',800).total),896);
  await wardrobe.locator('[data-ss5-back]').click();assert.match(await wardrobe.locator('[data-ss7-count]').innerText(),/2 \/ 9 skins/);assert.match(await wardrobe.locator('[data-ss7-active]').innerText(),/Ice Wolf/);
  await wardrobe.locator('[data-ss7-mode="recent"]').click();assert.equal(await wardrobe.locator('[data-skin-id]').count(),1);await wardrobe.locator('[data-skin-id="ice-wolf"]').click();
  await wardrobe.locator('[data-ss7-favourite]').click();await wardrobe.locator('[data-ss5-back]').click();await wardrobe.locator('[data-ss7-mode="favourites"]').click();assert.equal(await wardrobe.locator('[data-skin-id]').count(),1);
  await wardrobe.locator('[data-filter="shop"]').click();await wardrobe.locator('[data-skin-id="skyborn-vanguard"]').click();await wardrobe.locator('[data-ss5-toggle]').click();assert.match(await wardrobe.locator('[data-ss5-stat="Hunter"]').innerText(),/-8 pp/);await wardrobe.locator('[data-ss5-back]').click();await wardrobe.locator('[data-skin-id="ice-wolf"]').click();assert(!(await wardrobe.locator('[data-select]').innerText()).includes('Buy'));assert.equal(await page.evaluate(()=>S.coins),100);
  await wardrobe.locator('[data-close]').click();await wardrobe.waitFor({state:'detached'});
  await page.evaluate(p=>{S=JSON.parse(window.ec7Before);if(p===null)localStorage.removeItem('irl:companion-skin:v1:fixture');else localStorage.setItem('irl:companion-skin:v1:fixture',p);},preferenceBefore);
 }

 // SS7 account preferences are independent of cloud ownership and other accounts.
 await page.evaluate(()=>{window.irlAccountId=()=> 'other-fixture';window.dispatchEvent(new Event('irl-profile-change'))});
 await page.locator('[data-ec7-open]').click();await wardrobe.locator('[data-ss7-count]').waitFor();await wardrobe.locator('[data-ss7-mode="favourites"]').click();assert.equal(await wardrobe.locator('[data-skin-id]').count(),0);
 await wardrobe.locator('[data-close]').click();await page.evaluate(()=>{window.irlAccountId=()=> 'fixture';window.dispatchEvent(new Event('irl-profile-change'))});
 // Samurai shop fixture: insufficient funds, confirmed debit, use and duplicate prevention.
 await page.evaluate(()=>{S.coins=1499;window.irlCommitCompanionPurchase=async apply=>apply()?'confirmed':'duplicate';window.confirm=()=>true;});
 await page.locator('[data-skin-shop-open]').click();await wardrobe.locator('[data-skin-id="cybernetic-samurai"]').click();
 assert.match(await wardrobe.locator('[data-select]').innerText(),/Insufficient gold/);assert(await wardrobe.locator('[data-select]').isDisabled());
 await wardrobe.locator('[data-close]').click();await wardrobe.waitFor({state:'detached'});
 await page.evaluate(()=>{S.coins=2000;});
 await page.locator('[data-skin-shop-open]').click();await wardrobe.locator('[data-skin-id="cybernetic-samurai"]').click();
 assert.match(await wardrobe.locator('[data-select]').innerText(),/1,500 gp/);
 await wardrobe.locator('[data-select]').click();await wardrobe.locator('[data-ss6-confirm]').click();await wardrobe.locator('[data-ss6-mode="acquired"]').waitFor();await wardrobe.locator('[data-shop-notice]').getByText('Cybernetic Samurai purchased.').waitFor();
 assert.equal(await page.evaluate(()=>S.coins),500);assert.equal(await page.evaluate(()=>S.companionSkinsV1.purchases['cybernetic-samurai'].paidGP),1500);
 await wardrobe.locator('[data-ss6-continue]').click();assert(await wardrobe.locator('[data-ss5-catalogue]').isVisible());assert.equal(await page.evaluate(()=>S.companionSkinsV1.active??null),null);await wardrobe.locator('[data-skin-id="cybernetic-samurai"]').click();await wardrobe.locator('[data-select]').click();await wardrobe.locator('[data-shop-notice]').getByText('Cybernetic Samurai equipped.').waitFor();assert.match(await wardrobe.locator('[data-current-name]').innerText(),/Cybernetic Samurai · Active skin/);assert.equal(await page.evaluate(()=>S.companionSkinsV1.active),'cybernetic-samurai');
 await wardrobe.locator('[data-ss5-back]').click();await wardrobe.locator('[data-filter="shop"]').click();await wardrobe.locator('[data-skin-id="cybernetic-samurai"]').click();assert(!(await wardrobe.locator('[data-select]').innerText()).includes('Buy'));assert.equal(await page.evaluate(()=>S.coins),500);
 await wardrobe.locator('[data-close]').click();await wardrobe.waitFor({state:'detached'});
 await page.evaluate(p=>{S=JSON.parse(window.ec7Before);if(p===null)localStorage.removeItem('irl:companion-skin:v1:fixture');else localStorage.setItem('irl:companion-skin:v1:fixture',p);},preferenceBefore);

 // SS6: conflict and pending confirmation cannot celebrate or report a purchase.
 for(const status of ['pending','conflict','duplicate','unavailable']){
  await page.evaluate(status=>{S.coins=3000;window.ss6Cues=[];window.irlReward60=e=>window.ss6Cues.push(e);window.irlCommitCompanionPurchase=async()=>status},status);
  await wardrobe.waitFor({state:'detached'});await page.locator('[data-skin-shop-open]').click();await wardrobe.locator('[data-skin-id="ice-wolf"]').click();
  await wardrobe.locator('[data-select]').click();await wardrobe.locator('[data-ss6-confirm]').click();await wardrobe.locator('[data-ss6-dialog]').waitFor({state:'detached'});
  assert.equal(await wardrobe.locator('[data-ss6-mode="acquired"]').count(),0);assert.equal(await page.evaluate(()=>window.ss6Cues.length),0);assert.equal(await page.evaluate(()=>S.coins),3000);assert(await wardrobe.locator('[data-select]').isDisabled());
  await wardrobe.locator('[data-close]').click();
 }
 await page.evaluate(()=>{S=JSON.parse(window.ec7Before);window.irlCommitCompanionPurchase=async apply=>apply()?'confirmed':'duplicate'});
 // Keep the archived fitting-room regression through direct fixture invocation, not the companion menu.
 await page.evaluate(()=>openMobileCharacterEC7());await page.locator('.ec7-character').waitFor();for(const slot of ['head','body','weapon'])assert.match(await page.locator('[data-ec8-slot-button="'+slot+'"]').innerText(),/Empty/);
 await page.waitForFunction(()=>/Drag to rotate|3D preview unavailable/.test(document.querySelector('[data-ec7-status]')?.textContent||''),null,{timeout:90000});
 if(strict){await page.waitForFunction(()=>window.ec11Draws>0);assert(await page.locator('[data-ec7-controls]').isVisible(),'Chromium software WebGL must render');const count=await page.evaluate(()=>window.ec11Draws);await page.waitForTimeout(300);const later=await page.evaluate(()=>window.ec11Draws);assert.equal(later,count,'No idle draw loop');}
 assert.equal(await page.locator('.ec7-character input[type="file"]').count(),0,'Companion must never request a local character model');
 if(tripo.base&&strict){const stage=page.locator('.ec7-stage');await page.waitForFunction(()=>document.querySelector('.ec7-stage')?.dataset.tripoFrame);const f=JSON.parse(await stage.getAttribute('data-tripo-frame'));assert.equal(await stage.getAttribute('data-tripo-view'),'1');assert(f.every(Number.isFinite));assert(Math.abs(f[0]+f[1])<.15&&Math.abs(f[2]+f[3])<.15,'Character centered');assert(f[3]-f[2]>1.2&&f[3]-f[2]<1.8,'Character fills stage vertically');await page.locator('[data-ec7-control="back"]').click();await page.waitForFunction(()=>document.querySelector('.ec7-stage')?.dataset.tripoView==='-1');await page.locator('[data-ec7-control="front"]').click();await page.waitForFunction(()=>document.querySelector('.ec7-stage')?.dataset.tripoView==='1');}
 if(tripo.base){assert(requests.some(r=>r.endsWith('/ma/'+tripo.base.file)));if(strict)assert((await page.locator('[data-ec7-notes]').innerText()).includes('Tripo companion avatar'),'The canonical Tripo body must render, not silently use the legacy fallback');}else{assert(requests.some(r=>r.endsWith('/ec7/manifest.json')));if(await page.locator('[data-ec7-controls]').isVisible())assert(!requests.some(r=>r.includes('/ec7/authored-')));}if(tripo.base&&strict)assert.equal(await page.locator('.ec7-stage').getAttribute('data-tripo-equipment'),'[]');assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 if(await page.locator('[data-ec7-controls]').isVisible()){await page.locator('[data-ec7-control="back"]').click();await page.locator('[data-ec7-control="in"]').click();await page.locator('[data-ec10-light]').selectOption('forge');assert.equal(await page.locator('.ec7-stage').getAttribute('data-light'),'forge');}
 if(tripo.items['ev:item:Iron%20platebody']&&strict){
  const beforeDraws=await page.evaluate(()=>window.ec11Draws);
  await page.locator('[data-ec8-slot]').selectOption('body');
  await page.locator('[data-ec8-item]').selectOption('item:Iron platebody');
  await page.waitForFunction(()=>JSON.parse(document.querySelector('.ec7-stage')?.dataset.tripoEquipment||'[]').includes('Iron platebody'));
  await page.waitForFunction(n=>window.ec11Draws>n,beforeDraws);
  assert(requests.some(r=>r.endsWith('/ma/'+tripo.items['ev:item:Iron%20platebody'].file)));
  assert(!(await page.locator('[data-ec7-notes]').innerText()).includes('Missing 3D equipment: Iron platebody'));
  await page.locator('[data-ec8-reset]').click();
  await page.waitForFunction(()=>document.querySelector('.ec7-stage')?.dataset.tripoEquipment==='[]');
  assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 }
 await page.locator('[data-ec8-slot-button="weapon"]').click();await page.locator('[data-ec8-item]').selectOption('item:Dragon sword');assert((await page.locator('.ec7-slots').innerText()).includes('Dragon sword'));
 await page.locator('[data-ec10-inspect]').click();await page.locator('.ec10-isolated').waitFor();assert((await page.locator('.ec10-isolated h2').innerText()).includes('Dragon sword'));
 await page.locator('[data-ec10-inspect]').click();await page.locator('.ec7-slots').waitFor();
 await page.locator('[data-ec8-slot]').selectOption('head');await page.locator('[data-ec8-item]').selectOption('item:Iron full helm');assert((await page.locator('.ec7-slots').innerText()).includes('Dragon sword'));assert((await page.locator('.ec7-slots').innerText()).includes('Iron full helm'));
 if(tripo.items['ev:item:Iron%20full%20helm']&&strict){await page.waitForFunction(()=>JSON.parse(document.querySelector('.ec7-stage')?.dataset.tripoEquipment||'[]').includes('Iron full helm'));assert(requests.some(r=>r.endsWith('/ma/iron-full-helm.glb')));assert(!(await page.locator('[data-ec7-notes]').innerText()).includes('Iron full helm (rigid fit unavailable)'));await page.locator('[data-ec10-inspect]').click();await page.waitForFunction(()=>document.querySelector('[data-ec7-notes]')?.textContent.includes('Actual supplied Iron full helm'));await page.locator('[data-ec10-inspect]').click();await page.waitForFunction(()=>JSON.parse(document.querySelector('.ec7-stage')?.dataset.tripoEquipment||'[]').includes('Iron full helm'));}
 await page.locator('[data-ec8-compare]').click();for(const slot of ['head','body','weapon'])assert.match(await page.locator('[data-ec8-slot-button="'+slot+'"]').innerText(),/Empty/);
 if(tripo.items['ev:item:Iron%20full%20helm']&&strict)await page.waitForFunction(()=>!JSON.parse(document.querySelector('.ec7-stage')?.dataset.tripoEquipment||'[]').includes('Iron full helm')&&!!document.querySelector('.ec7-stage')?.dataset.tripoFrame);
 await page.locator('[data-ec8-compare]').click();assert((await page.locator('.ec7-slots').innerText()).includes('Dragon sword'));
 await page.locator('[data-ec8-showcase]').click();assert(await page.locator('.ec8-showcase').count());await page.locator('[data-ec8-showcase]').click();
 await page.locator('[data-ec8-reset]').click();for(const slot of ['head','body','weapon'])assert.match(await page.locator('[data-ec8-slot-button="'+slot+'"]').innerText(),/Empty/);
 assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 await page.evaluate(()=>window.dispatchEvent(new Event('irl-profile-change')));await page.locator('#modal').waitFor({state:'hidden'});assert.equal(await page.evaluate(()=>ec7Session===null),true);
 await page.evaluate(()=>itemDialog('Rune sword'));const bankRequestStart=requests.length,bankDrawStart=await page.evaluate(()=>window.ec11Draws);await page.locator('#ec10-bank-inspect').click();await page.locator('.ec10-isolated').waitFor();
 assert((await page.locator('.ec10-isolated h2').innerText()).includes('Rune sword'));
 await page.waitForFunction(()=>/Drag to rotate|3D preview unavailable/.test(document.querySelector('[data-ec7-status]')?.textContent||''));
 if(strict)await page.waitForFunction(n=>window.ec11Draws>n,bankDrawStart);
 assert(!requests.slice(bankRequestStart).some(r=>r.includes('/ec7/base-')));
 await page.locator('[data-ec7-close]').click();await page.locator('#ec10-bank-inspect').waitFor();
 assert.equal(await page.evaluate(()=>JSON.stringify(S)),await page.evaluate(()=>window.ec7Before));
 await ctx.close();console.log(engine.name(),'EC10 isolated inspection, lighting, lazy preview, read-only state and owner cleanup');
 }finally{await browser.close()}
}
