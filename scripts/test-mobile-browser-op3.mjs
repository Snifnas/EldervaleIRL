// OP3: synthetic EPUB only. No copyrighted text or production account writes.
import assert from 'node:assert/strict';
import {chromium,webkit} from 'playwright';
import {deflateRawSync} from 'node:zlib';
import {crc32} from '../shared/reading/oracle.mjs';
function zip(files){
 const locals=[],directory=[];let offset=0;
 for(const [name,text] of Object.entries(files)){
  const n=Buffer.from(name),raw=Buffer.from(text),method=name==='mimetype'?0:8,packed=method?deflateRawSync(raw):raw,c=crc32(raw),l=Buffer.alloc(30),d=Buffer.alloc(46);
  l.writeUInt32LE(0x04034b50);l.writeUInt16LE(20,4);l.writeUInt16LE(method,8);l.writeUInt32LE(c,14);l.writeUInt32LE(packed.length,18);l.writeUInt32LE(raw.length,22);l.writeUInt16LE(n.length,26);
  d.writeUInt32LE(0x02014b50);d.writeUInt16LE(20,4);d.writeUInt16LE(20,6);d.writeUInt16LE(method,10);d.writeUInt32LE(c,16);d.writeUInt32LE(packed.length,20);d.writeUInt32LE(raw.length,24);d.writeUInt16LE(n.length,28);d.writeUInt32LE(offset,42);
  locals.push(l,n,packed);directory.push(d,n);offset+=l.length+n.length+packed.length;
 }
 const cd=Buffer.concat(directory),end=Buffer.alloc(22),count=Object.keys(files).length;end.writeUInt32LE(0x06054b50);end.writeUInt16LE(count,8);end.writeUInt16LE(count,10);end.writeUInt32LE(cd.length,12);end.writeUInt32LE(offset,16);return Buffer.concat([...locals,cd,end]);
}
const xml=body=>'<html xmlns="http://www.w3.org/1999/xhtml"><body>'+body+'</body></html>';
const chapter=(first,last)=>xml(Array.from({length:last-first+1},(_,i)=>{const n=first+i;return '<p class="noindent1">'+n+':</p><p class="noindent"><em>Synthetic title '+n+'.</em> Synthetic passage &amp; text.'+(n<=112?'<sup><a id="a'+n+'" href="notes.html#n'+n+'">'+n+'</a></sup>':'')+'</p>'}).join(''));
const notes=xml(Array.from({length:112},(_,i)=>{const n=i+1;return '<p class="endnote" id="n'+n+'"><a href="chapter001-01.html#a'+n+'">'+n+'.</a> Synthetic note '+n+'.</p>'}).join(''));
const files={mimetype:'application/epub+zip','META-INF/container.xml':'<container><rootfiles><rootfile full-path="Book/package.opf"/></rootfiles></container>','Book/package.opf':'<package><metadata><identifier>URN:ISBN:978-0-14-196697-7</identifier></metadata><manifest>'+['chapter001-01','chapter001-02','notes'].map(x=>'<item id="'+x+'" href="xhtml/'+x+'.html" media-type="application/xhtml+xml"/>').join('')+'</manifest><spine><itemref idref="chapter001-01"/><itemref idref="chapter001-02"/><itemref idref="notes"/></spine></package>','Book/xhtml/chapter001-01.html':chapter(1,200),'Book/xhtml/chapter001-02.html':chapter(201,300),'Book/xhtml/notes.html':notes};
const good=zip(files),bad=zip({...files,'Book/xhtml/chapter001-02.html':chapter(201,299)});
for(const engine of [chromium,webkit]){
 const browser=await engine.launch({headless:true});
 try{
  const context=await browser.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true,serviceWorkers:'block'});
  await context.route('**/*',r=>new URL(r.request().url()).hostname==='127.0.0.1'?r.continue():r.abort());
  await context.addInitScript(()=>Object.defineProperty(navigator,'standalone',{configurable:true,value:true}));
  const page=await context.newPage();page.on('dialog',d=>d.accept());await page.goto('http://127.0.0.1:8765/',{waitUntil:'domcontentloaded'});
  await page.locator('.mc2-skill').last().waitFor();
  await page.evaluate(()=>{window.__op3Owner='fixture-op3';window.irlAccountId=()=>window.__op3Owner;window.irlProgressReady=()=>true;window.irlHabitSyncMC3=()=> 'ready';window.irlClaimHabitMC1=async apply=>apply()?'confirmed':'duplicate';save=()=>{};delete S.oracleReadingV1;delete S.questLifecycleV1;});
  const baseline=await page.evaluate(()=>JSON.stringify({xp:S.xp,coins:S.coins,inventory:S.inventory}));
  // OP11: public reference is available before acceptance, without private tools or account writes.
  await page.evaluate(()=>{switchGameTab('More')});
  await page.locator('[data-op11-library]').click();
  const pub=page.locator('#op3-reader');await pub.getByText('Public reference · read only',{exact:true}).waitFor();
  await pub.locator('[data-op9-id="oracle-001"] button').click();
  assert.equal(await pub.getByLabel('Private annotation').count(),0);
  assert(await pub.locator('#op3-file').isHidden());
  await pub.getByRole('button',{name:'Close reader',exact:true}).click();await pub.waitFor({state:'detached'});

  await page.evaluate(()=>{qo3Navigate('discover');qo5Open(window.irlOracleOP2.ID)});
  await page.locator('[data-op2-accept]').click();
  await page.waitForFunction(()=>op2View().status==='accepted');
  await page.evaluate(()=>qo5Open(window.irlOracleOP2.ID));
  await page.getByRole('button',{name:'Open Codex of Prudence',exact:true}).click();
  await page.locator('#op3-reader .op9-codex').getByRole('heading',{name:'Codex of Prudence',exact:true}).waitFor();
  await page.locator('#op3-reader').getByRole('button',{name:'Close reader',exact:true}).click();
  await page.locator('#op3-reader').waitFor({state:'detached'});
  await page.getByText('Chapter and act milestones',{exact:true}).click();
  await page.getByRole('button',{name:'Chapter 1 · 0/10',exact:true}).click();
  const dialog=page.locator('#op3-reader');await dialog.waitFor();
  await dialog.getByRole('heading',{name:'Chapter 01 progress',exact:true}).waitFor();
  assert.equal(await dialog.locator('.op7-review').getAttribute('data-op7-review'),'oracle-chapter-01');
  assert.match(await dialog.locator('.op7-status').textContent(),/0\/10 recorded aphorisms/);
  assert(await dialog.locator('.op7-links button').first().isDisabled());
  await dialog.getByRole('button',{name:'Return to reading',exact:true}).click();
  await dialog.getByText('No local book imported.',{exact:true}).waitFor();
  // Numbered index is available without the private EPUB.
  await dialog.getByRole('button',{name:'Codex of Prudence',exact:true}).click();
  const codex=dialog.locator('.op9-codex');
  await codex.getByRole('heading',{name:'Codex of Prudence',exact:true}).waitFor();
  assert.match(await codex.locator('.op9-count').textContent(),/300 aphorisms/);
  assert.equal(await codex.locator('[data-op9-id]').count(),12);
  await codex.getByLabel('Search the Codex').fill('002');
  assert.equal(await codex.locator('[data-op9-id]').count(),1);
  await codex.locator('[data-op9-id="oracle-002"] button').click();
  await codex.getByRole('heading',{name:'Aphorism 002',exact:true}).waitFor();
  assert(await codex.getByRole('button',{name:'Open aphorism in reader',exact:true}).isDisabled());
  await codex.getByRole('button',{name:'Bookmark',exact:true}).click();
  await codex.getByRole('button',{name:'Favourite',exact:true}).click();
  await codex.getByLabel('Private annotation').fill('Fixture thought <script>literal</script>');
  await codex.getByRole('button',{name:'Save annotation',exact:true}).click();
  await codex.getByRole('button',{name:'Back to Codex results',exact:true}).click();
  await codex.getByLabel('Search the Codex').fill('Fixture thought');
  assert.equal(await codex.locator('[data-op9-id]').count(),1);
  await codex.getByLabel('Collection').selectOption('favourites');
  assert.equal(await codex.locator('[data-op9-id]').count(),1);
  await codex.getByRole('button',{name:'Return to reading',exact:true}).click();
  const file=dialog.locator('#op3-file');
  // Private cloud transport fixture: original EPUB bytes, one account-scoped path, no network.
  await page.evaluate(()=>{
   const uuid='22222222-2222-2222-2222-222222222222';window.__oracleCloud={file:null,uploads:0,downloads:0};
   window.irlWritingStore=()=>window.__op3Owner==='fixture-op3'?{owner:uuid,client:{storage:{from(bucket){
    if(bucket!=='oracle-books')throw Error('wrong bucket');
    const check=path=>{if(path!==uuid+'/penguin-9780141966977.epub')throw Error('wrong account path')};
    return {async upload(path,file,opts){check(path);if(opts.contentType!=='application/epub+zip'||!opts.upsert)throw Error('wrong upload options');window.__oracleCloud.file=file;window.__oracleCloud.uploads++;return {data:{path},error:null}},async download(path){check(path);window.__oracleCloud.downloads++;return window.__oracleCloud.file?{data:window.__oracleCloud.file,error:null}:{data:null,error:{message:'not found'}}}};
   }}}}:null;
  });
  await file.setInputFiles({name:'fixture.epub',mimeType:'application/epub+zip',buffer:good});
  await dialog.getByRole('heading',{name:'Aphorism 001'}).waitFor();
  await dialog.locator('.op3-status').getByText('Original EPUB saved to your private cloud library.',{exact:true}).waitFor();
  assert.deepEqual(await page.evaluate(()=>({uploads:window.__oracleCloud.uploads,size:window.__oracleCloud.file.size})),{uploads:1,size:good.length});
  assert.equal(await dialog.locator('.op3-passage em').textContent(),'Synthetic title 1.');
  await dialog.getByRole('button',{name:'Editorial note 1',exact:true}).click();
  await dialog.getByText('Synthetic note 1.',{exact:false}).waitFor();
  await dialog.getByRole('button',{name:'Close note'}).click();
  await dialog.getByRole('button',{name:'Next ›'}).click();
  await dialog.getByRole('heading',{name:'Aphorism 002'}).waitFor();


  const tools=dialog.locator('.op9-reader-tools');
  assert.equal(await tools.getByLabel('Private annotation').inputValue(),'Fixture thought <script>literal</script>');
  assert.equal(await tools.locator('[data-op9-toggle="bookmark"]').getAttribute('aria-pressed'),'true');
  assert.equal(await dialog.locator('.op3-analysis,.op9-related,.op9-comment').count(),0);
  await dialog.getByRole('button',{name:'Codex of Prudence',exact:true}).click();
  await codex.getByLabel('Search the Codex').fill('');
  await codex.getByLabel('Collection').selectOption('bookmarks');
  assert.equal(await codex.locator('[data-op9-id]').count(),1);
  await codex.locator('[data-op9-id="oracle-002"] button').click();
  await codex.getByRole('button',{name:'Open aphorism in reader',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 002',exact:true}).waitFor();
  await dialog.getByLabel('Aphorism number').fill('10');await dialog.getByRole('button',{name:'Go',exact:true}).click();
  assert.equal(await dialog.locator('.op7-boundary button').count(),1);
  await dialog.getByRole('button',{name:'Review chapter 01',exact:true}).click();
  await dialog.getByRole('heading',{name:'Chapter 01 progress',exact:true}).waitFor();
  assert.equal(await dialog.locator('.op7-part').count(),0);
  await dialog.getByRole('button',{name:'Return to reading',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 010',exact:true}).waitFor();
  await dialog.getByLabel('Aphorism number').fill('50');await dialog.getByRole('button',{name:'Go',exact:true}).click();
  assert.equal(await dialog.locator('.op7-boundary button').count(),2);
  await dialog.getByRole('button',{name:'Review act 1',exact:true}).click();
  await dialog.getByRole('heading',{name:'Act 1 progress',exact:true}).waitFor();
  await dialog.locator('.op7-links button').first().click();
  await dialog.getByRole('heading',{name:'Aphorism 001',exact:true}).waitFor();
  await dialog.getByLabel('Aphorism number').fill('100');await dialog.getByRole('button',{name:'Go',exact:true}).click();

  await dialog.getByRole('button',{name:'Next ›'}).click();


  await dialog.getByLabel('Aphorism number').fill('200');await dialog.getByRole('button',{name:'Go',exact:true}).click();


  await dialog.getByRole('button',{name:'Next ›'}).click();


  await dialog.getByLabel('Aphorism number').fill('300');await dialog.getByRole('button',{name:'Go',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 300'}).waitFor();assert(await dialog.getByRole('button',{name:'Next ›'}).isDisabled());



  assert.equal(await dialog.locator('.op7-boundary button').count(),3);
  await dialog.getByRole('button',{name:'Review final',exact:true}).click();
  await dialog.getByRole('heading',{name:'Final progress',exact:true}).waitFor();
  assert.match(await dialog.locator('.op7-status').textContent(),/0\/300 recorded aphorisms/);
  assert.equal(await dialog.locator('.op7-links button').count(),2);
  await dialog.getByRole('button',{name:'Return to reading',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 300',exact:true}).waitFor();
  await dialog.getByText('Milestone library',{exact:true}).click();
  assert.equal(await dialog.getByLabel('Choose a milestone').locator('option').count(),37);
  await dialog.getByLabel('Choose a milestone').selectOption('oracle-act-4');
  await dialog.getByRole('button',{name:'Open milestone',exact:true}).click();
  await dialog.getByRole('heading',{name:'Act 4 progress',exact:true}).waitFor();
  await dialog.getByRole('button',{name:'Return to reading',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 300',exact:true}).waitFor();
  await dialog.getByText('Reading settings',{exact:true}).click();await dialog.getByLabel('Text size').selectOption('24');await dialog.getByLabel('Theme').selectOption('sepia');
  assert.equal(await dialog.getAttribute('data-theme'),'sepia');
  await dialog.getByRole('button',{name:'Codex of Prudence',exact:true}).click();
  await codex.getByLabel('Collection').selectOption('notes');
  assert.equal(await codex.locator('[data-op9-id]').count(),1);
  await codex.locator('[data-op9-id="oracle-002"] button').click();
  assert.equal(await codex.getByLabel('Private annotation').inputValue(),'Fixture thought <script>literal</script>');
  await codex.getByRole('button',{name:'Delete annotation',exact:true}).click();
  await codex.getByRole('button',{name:'Back to Codex results',exact:true}).click();
  assert.equal(await codex.locator('[data-op9-id]').count(),0);
  await codex.getByRole('button',{name:'Return to reading',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 300',exact:true}).waitFor();
  await dialog.getByRole('button',{name:'Close reader'}).click();await dialog.waitFor({state:'detached'});
  await page.getByRole('button',{name:'Open Oracle reader',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 300'}).waitFor();assert.equal(await dialog.getAttribute('data-theme'),'sepia');
  await dialog.getByText('Local book library',{exact:true}).click();
  await file.setInputFiles({name:'bad.epub',mimeType:'application/epub+zip',buffer:bad});
  await dialog.getByText('Import failed.',{exact:false}).waitFor();
  assert(await dialog.getByRole('heading',{name:'Aphorism 300'}).isVisible());
  assert.equal(await page.evaluate(async()=>{const M=await import('./shared/reading/oracle.mjs');return (await M.loadLocalEdition('fixture-op3')).entries.length}),300);
  assert.equal(await page.evaluate(async()=>{const M=await import('./shared/reading/oracle.mjs');return await M.loadLocalEdition('other-owner')}),null);
  assert.equal(await page.evaluate(()=>JSON.stringify({xp:S.xp,coins:S.coins,inventory:S.inventory})),baseline);
  assert.equal(await page.evaluate(()=>op2View().completed),0);
  assert.equal(await page.evaluate(()=>window.__oracleCloud.uploads),1,'invalid EPUB never replaces cloud original');
  // Simulate a second device with no IndexedDB edition. Reader must restore without file input.
  await dialog.getByRole('button',{name:'Close reader'}).click();await dialog.waitFor({state:'detached'});
  await page.evaluate(async()=>{const M=await import('./shared/reading/oracle.mjs');await M.deleteLocalEdition(window.__op3Owner)});
  await page.getByRole('button',{name:'Open Oracle reader',exact:true}).click();
  await dialog.locator('.op3-status').getByText('Private cloud copy restored. Available offline on this device.',{exact:true}).waitFor();
  assert.equal(await page.evaluate(()=>window.__oracleCloud.downloads),1);
  assert.equal(await dialog.locator('.op3-passage em').textContent(),'Synthetic title 300.');
  // OP8: browse/preview is not a claim; only the next explicit objective can be completed.
  await dialog.getByLabel('Aphorism number').fill('2');await dialog.getByRole('button',{name:'Go',exact:true}).click();
  assert.equal(await dialog.locator('[data-op8-claim]').count(),0);
  await dialog.getByRole('button',{name:'Quest objective',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 001',exact:true}).waitFor();
  await dialog.getByRole('button',{name:'Focus mode',exact:true}).click();assert(await dialog.locator('.op3-tools').isHidden());
  const geometry=()=>dialog.evaluate(d=>{const r=d.getBoundingClientRect(),a=d.querySelector('.op3-article').getBoundingClientRect();return {width:r.width,x:r.x,viewport:innerWidth,article:a.width,center:a.x+a.width/2}});
  const phone=await geometry();assert(Math.abs(phone.width-phone.viewport)<3);assert(Math.abs(phone.x)<3);
  await page.setViewportSize({width:1280,height:800});
  const desktop=await geometry();assert(Math.abs(desktop.width-desktop.viewport)<3,'desktop reader must cover viewport');assert(Math.abs(desktop.x)<3);assert(desktop.article<=742);assert(Math.abs(desktop.center-desktop.viewport/2)<20,'desktop reading column must be centered');
  await page.setViewportSize({width:390,height:844});const restored=await geometry();assert(Math.abs(restored.width-restored.viewport)<3);

  await dialog.getByRole('button',{name:'Show controls',exact:true}).click();assert(await dialog.locator('.op3-tools').isVisible());
  await page.evaluate(()=>{Object.defineProperty(navigator,'onLine',{configurable:true,value:false});window.dispatchEvent(new Event('offline'))});
  await dialog.getByText('Offline · reading only',{exact:true}).waitFor();assert(await dialog.locator('[data-op8-claim]').isDisabled());
  await page.evaluate(()=>{Object.defineProperty(navigator,'onLine',{configurable:true,value:true});window.dispatchEvent(new Event('online'))});
  await dialog.getByText('Cloud ready',{exact:true}).waitFor();assert(!(await dialog.locator('[data-op8-claim]').isDisabled()));
  await page.evaluate(()=>{S.xp.Magic=0;S.xp.Thieving=0;S.coins=0;delete S.companionSkinsV1;progressSummary=()=>{};});
  await dialog.getByRole('button',{name:'Confirm aphorism completed',exact:true}).click();
  await dialog.getByText('Completed · no repeat rewards.',{exact:true}).waitFor();
  await dialog.locator('.op11-notice').getByRole('heading',{name:'Aphorism 001 recorded',exact:true}).waitFor();
  await dialog.getByRole('button',{name:'Dismiss reward notice',exact:true}).click();assert(await dialog.locator('.op11-notice').isHidden());

  assert.deepEqual(await page.evaluate(()=>({n:op2View().completed,magic:S.xp.Magic,thieving:S.xp.Thieving,gp:S.coins,receipts:S.oracleRewardsV1.receipts.length})),{n:1,magic:5,thieving:2,gp:2,receipts:1});
  assert.equal(await page.evaluate(async()=> (await op8Complete(window.__op3Owner,'oracle-001')).status),'duplicate');
  assert.equal(await dialog.locator('[data-op8-claim]').count(),0);
  await dialog.getByRole('button',{name:'Codex of Prudence',exact:true}).click();
  await codex.getByLabel('Collection').selectOption('completed');
  assert.equal(await codex.locator('[data-op9-id]').count(),1);
  assert.equal(await codex.locator('[data-op9-id]').first().getAttribute('data-op9-id'),'oracle-001');
  await codex.getByRole('button',{name:'Return to reading',exact:true}).click();
  await dialog.getByRole('button',{name:'Quest objective',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 002',exact:true}).waitFor();
  await page.evaluate(()=>{window.irlClaimHabitMC1=async()=> 'conflict'});
  await dialog.getByRole('button',{name:'Confirm aphorism completed',exact:true}).click();
  await dialog.getByText('Another device saved first. Close the reader and review the cloud save.',{exact:true}).waitFor();
  assert(await dialog.locator('[data-op8-claim]').isDisabled());
  assert.equal(await page.evaluate(()=>op2View().completed),1);
  await dialog.getByRole('button',{name:'Close reader',exact:true}).click();
  await dialog.waitFor({state:'detached'});
  await page.evaluate(()=>{window.irlClaimHabitMC1=async apply=>apply()?'pending':'duplicate';qo5Open(window.irlOracleOP2.ID)});
  await page.getByRole('button',{name:'Open Oracle reader',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 002',exact:true}).waitFor();
  await dialog.getByRole('button',{name:'Confirm aphorism completed',exact:true}).click();
  await dialog.getByText('Save pending. Close the reader and sync before recording more reading.',{exact:true}).waitFor();
  await dialog.getByText('Locally recorded · cloud confirmation unavailable. No repeat claim.',{exact:true}).waitFor();
  assert.equal(await page.evaluate(()=>S.oracleRewardsV1.receipts.length),2);
  await dialog.getByRole('button',{name:'Quest objective',exact:true}).click();
  assert(await dialog.locator('[data-op8-claim]').isDisabled());
  await page.evaluate(()=>{window.irlOracleSyncOP11=async owner=>owner===window.__op3Owner?'confirmed':'unavailable';window.irlClaimHabitMC1=async apply=>apply()?'confirmed':'duplicate'});
  await dialog.getByRole('button',{name:'Refresh cloud save',exact:true}).click();
  await dialog.getByText('Cloud save refreshed. Your current objective is up to date.',{exact:true}).waitFor();
  assert(!(await dialog.locator('[data-op8-claim]').isDisabled()));
  await page.evaluate(()=>{window.__op3Owner='other-owner';window.dispatchEvent(new Event('irl-profile-change'))});
  await dialog.waitFor({state:'detached'});
  assert.equal(await page.evaluate(async()=>{const M=await import('./shared/reading/oracle-codex.mjs');return M.readCodex('other-owner').state.bookmarks.length}),0);
  // OP10: synthetic full completion, actual item inspector/equip and final trophy/wardrobe entitlement.
  const op10=await page.evaluate(async()=>{
   const M=await import('./shared/reading/oracle-progress.mjs'),owner='fixture-op10',at='2026-12-10T12:00:00.000Z';window.__op3Owner=owner;
   let draft={...S,name:owner,xp:{...S.xp,Magic:0,Thieving:0},coins:0,inventory:{'Bronze sword':1},collection:['Bronze sword'],equip:{weapon:'Bronze sword'}};delete draft.oracleReadingV1;delete draft.oracleRewardsV1;delete draft.questLifecycleV1;
   draft=M.accept(draft,owner,at,'available');
   for(let n=1;n<=299;n++){const q=M.prepareClaim(draft,owner,'oracle-'+String(n).padStart(3,'0'),at,'active');if(!q)throw Error('fixture claim');const d=structuredClone(q.next);d.xp.Magic+=q.plan.Magic;d.xp.Thieving+=q.plan.Thieving;d.coins+=q.plan.gp;if(!M.finishClaim(d,owner,q))throw Error('fixture receipt');draft=M.reconcileOracleGear(d,owner)??d}
   S=draft;
   return {before:M.view(S,owner).completed,skin:M.oracleEarned(S,owner,300)};
  });
  assert.deepEqual(op10,{before:299,skin:false});
  await page.evaluate(()=>{window.irlClaimHabitMC1=async apply=>apply()?'confirmed':'duplicate';qo5Open(window.irlOracleOP2.ID)});
  await page.getByRole('button',{name:'Open Oracle reader',exact:true}).click();
  await dialog.getByText('No local book imported.',{exact:true}).waitFor();await file.setInputFiles({name:'fixture.epub',mimeType:'application/epub+zip',buffer:good});
  await dialog.getByRole('heading',{name:'Aphorism 001',exact:true}).waitFor();
  await dialog.getByRole('button',{name:'Quest objective',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 300',exact:true}).waitFor();
  await dialog.getByRole('button',{name:'Confirm aphorism completed',exact:true}).click();
  await dialog.locator('.op11-notice').getByRole('heading',{name:'The Oracle of Prudence complete',exact:true}).waitFor();
  assert.match(await dialog.locator('.op11-notice').textContent(),/Consummate Sage/);
  assert.match(await dialog.locator('.op11-notice').textContent(),/cottage exhibit/);
  assert.deepEqual(await page.evaluate(()=>({n:op2View().completed,magic:S.xp.Magic,thieving:S.xp.Thieving,gp:S.coins,receipts:S.oracleRewardsV1.receipts.length})),{n:300,magic:2320,thieving:1050,gp:1110,receipts:300});
  assert.equal(await dialog.locator('[data-op8-claim]').count(),0);
  await dialog.getByRole('button',{name:'Close reader',exact:true}).click();await dialog.waitFor({state:'detached'});
  const finale=await page.evaluate(async()=>{
   const M=await import('./shared/reading/oracle-progress.mjs'),owner=window.__op3Owner;
   const W=await import('./shared/skins/wardrobe.mjs'),c=await fetch('./shared/skins/catalog-v1.json').then(r=>r.json()),models=await fetch('./ma/skin-previews.json').then(r=>r.json());
   return {items:M.ORACLE_GEAR.every(g=>item(g.n)?.oracleAt===g.oracleAt&&S.inventory[g.n]===1&&equipEligibility66(item(g.n)).ok),trophy:cottageExhibitsMR6().some(x=>x.id==='scholar:oracle'),skin:W.canDisplay(c,S,'consummate-sage',models),model:models.models['consummate-sage']?.triangles};
  });
  assert(finale.items&&finale.trophy&&finale.skin&&finale.model>10000);
  await page.evaluate(()=>itemDialog('Signet of Discernment'));
  await page.locator('#equip').click();assert.equal(await page.evaluate(()=>S.equip.ring),'Signet of Discernment');
  await page.evaluate(()=>itemDialog('Signet of Discernment'));
  assert(await page.locator('#sell').isDisabled());await page.locator('#unequip').click();assert.equal(await page.evaluate(()=>S.equip.ring),undefined);
  console.log('OP3 '+engine.name()+' synthetic EPUB import, notes, navigation, preferences, persistence, invalid replacement and owner isolation passed');
 }finally{await browser.close()}
}
