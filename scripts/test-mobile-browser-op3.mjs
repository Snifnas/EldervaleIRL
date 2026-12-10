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
  await page.evaluate(()=>{qo3Navigate('discover');qo5Open(window.irlOracleOP2.ID)});
  await page.locator('[data-op2-accept]').click();
  await page.waitForFunction(()=>op2View().status==='accepted');
  await page.evaluate(()=>qo5Open(window.irlOracleOP2.ID));
  await page.getByRole('button',{name:'Open Oracle reader',exact:true}).click();
  const dialog=page.locator('#op3-reader');await dialog.waitFor();
  await dialog.getByText('No local book imported.',{exact:true}).waitFor();
  const file=dialog.locator('#op3-file');
  await file.setInputFiles({name:'fixture.epub',mimeType:'application/epub+zip',buffer:good});
  await dialog.getByRole('heading',{name:'Aphorism 001'}).waitFor();
  assert.equal(await dialog.locator('.op3-passage em').textContent(),'Synthetic title 1.');
  await dialog.getByRole('button',{name:'Editorial note 1',exact:true}).click();
  await dialog.getByText('Synthetic note 1.',{exact:false}).waitFor();
  await dialog.getByRole('button',{name:'Close note'}).click();
  await dialog.getByRole('button',{name:'Next ›'}).click();
  await dialog.getByRole('heading',{name:'Aphorism 002'}).waitFor();
  assert.equal(await dialog.locator('.op3-analysis').getAttribute('data-aphorism'),'oracle-002');
  assert.equal(await dialog.locator('.op3-analysis h3').textContent(),'Temperament and ability');
  await dialog.getByLabel('Aphorism number').fill('100');await dialog.getByRole('button',{name:'Go',exact:true}).click();
  assert.equal(await dialog.locator('.op3-analysis').getAttribute('data-aphorism'),'oracle-100');
  await dialog.getByRole('button',{name:'Next ›'}).click();
  assert.equal(await dialog.locator('.op3-analysis').getAttribute('data-aphorism'),'oracle-101');
  assert.equal(await dialog.locator('.op3-analysis h3').textContent(),'Plurality without relativism');
  await dialog.getByLabel('Aphorism number').fill('200');await dialog.getByRole('button',{name:'Go',exact:true}).click();
  assert.equal(await dialog.locator('.op3-analysis').getAttribute('data-aphorism'),'oracle-200');
  assert.equal(await dialog.locator('.op3-analysis h3').textContent(),'Desire as an open horizon');
  await dialog.getByRole('button',{name:'Next ›'}).click();
  assert.equal(await dialog.locator('.op3-analysis').getAttribute('data-aphorism'),'oracle-201');
  assert.equal(await dialog.locator('.op3-analysis h3').textContent(),'Knowing that you might be the fool');
  await dialog.getByLabel('Aphorism number').fill('300');await dialog.getByRole('button',{name:'Go',exact:true}).click();
  await dialog.getByRole('heading',{name:'Aphorism 300'}).waitFor();assert(await dialog.getByRole('button',{name:'Next ›'}).isDisabled());
  assert.equal(await dialog.locator('.op3-analysis').getAttribute('data-aphorism'),'oracle-300');
  assert.equal(await dialog.locator('.op3-analysis h3').textContent(),'Virtue as the final measure');
  assert.equal(await dialog.locator('.op3-analysis section').count(),4);
  await dialog.getByText('Reading settings',{exact:true}).click();await dialog.getByLabel('Text size').selectOption('24');await dialog.getByLabel('Theme').selectOption('sepia');
  assert.equal(await dialog.getAttribute('data-theme'),'sepia');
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
  await page.evaluate(()=>{window.__op3Owner='other-owner';window.dispatchEvent(new Event('irl-profile-change'))});
  await dialog.waitFor({state:'detached'});
  console.log('OP3 '+engine.name()+' synthetic EPUB import, notes, navigation, preferences, persistence, invalid replacement and owner isolation passed');
 }finally{await browser.close()}
}
