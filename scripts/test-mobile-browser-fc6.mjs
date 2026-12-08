// Isolated browser smoke; never connects to a real account or database.
import assert from 'node:assert/strict';
import {createServer} from 'node:http';
import {readFile} from 'node:fs/promises';
import {chromium,webkit} from 'playwright';
const allowed=new Set(['/mobile-combat-fc2.mjs','/mobile-combat-fc1.mjs','/shared/skins/wardrobe.mjs','/shared/skins/rules.mjs']);
const server=createServer(async(req,res)=>{try{
 const path=new URL(req.url,'http://127.0.0.1').pathname;
 if(path==='/'){res.setHeader('content-type','text/html');res.end('<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1"><title>FC6 test</title><body>Fixture</body>');return}
 if(!allowed.has(path)){res.writeHead(404);res.end();return}
 res.setHeader('content-type','text/javascript');res.end(await readFile('.'+path));
}catch{res.writeHead(500);res.end()}});
await new Promise(r=>server.listen(0,'127.0.0.1',r));
try{
 for(const engine of [chromium,webkit]){
  const browser=await engine.launch({headless:true});try{
   const context=await browser.newContext({viewport:{width:320,height:640},hasTouch:true,isMobile:true});
   const page=await context.newPage();await page.goto('http://127.0.0.1:'+server.address().port);
   await page.evaluate(async()=>{
    const m=await import('/mobile-combat-fc2.mjs');
    let owner='fixture',state=null,won=false,calls=[],links=[];
    const p={skinId:'base-male',name:'Base Male',maxHp:80,maxStamina:6,light:9,heavy:19,riposte:24,accuracy:.9,mitigation:0,regen:1,evadeCost:2,levels:{Attack:1,Strength:1}};
    const w={...p,skinId:'ice-wolf',name:'Ice Wolf',maxStamina:6.3,evadeCost:1.8,regen:1.05};
    const list=()=>[{id:'alderwick-0',name:'Wild boar',region:'Alderwick',level:3,hp:32,allowed:true,won,firstGP:14,reward:'Wild boar trophy'},{id:'alderstone',name:'Alderstone Guardian',region:'Alderwick',level:8,hp:75,boss:true,allowed:false,won:false,loreDone:2,reviewed:false,firstGP:180,reward:'Alderstone aegis'}];
    const open=()=>m.openRegionalArena({navigate:(target,data)=>links.push({target,data}),live:()=>true,account:()=>owner,store:()=>owner?{owner,client:{}}:null,call:async args=>{
     calls.push(args);
     if(args.p_op==='list')return {opponents:list(),profiles:[p,w],encounter:state};
     if(args.p_op==='start'){state={session:'fixture',revision:1,id:args.p_creature,status:'active',hp:80,enemyHp:32,maxHp:32,stamina:w.maxStamina,turn:0,opening:false,intent:'heavy',phase:1,notes:[],profile:args.p_action==='ice-wolf'?w:p};return {encounter:state}}
     if(args.p_action==='evade'){state={...state,revision:2,turn:1,stamina:5.55,opening:true,intent:'recover',notes:['Clean evade. Riposte ready.']};return {encounter:state}}
     if(args.p_action==='riposte'){won=true;state={...state,revision:3,status:'victory',enemyHp:0,turn:2,reward:{first:true,coins:14,item:'Wild boar trophy',xp:0},notes:['Victory.']};return {encounter:state}}
     throw Error('unexpected action');
    }});
    window.fc6={open,calls,links,change:()=>{owner='other';window.dispatchEvent(new Event('irl-profile-change'))},guest:()=>{owner=null;open()}};
    open();
   });
   const arena=page.locator('dialog[data-regional-combat]');
   await arena.getByText('0/2 creatures defeated').waitFor();assert(await arena.evaluate(el=>el.scrollWidth<=el.clientWidth+2),'SS10 arena horizontal overflow');
   assert.equal(await arena.locator('[data-ss8-opponent]').count(),1);
   await arena.locator('[data-ss8-tab="bosses"]').click();assert(await arena.getByRole('button',{name:/Alderstone Guardian/}).isDisabled());assert.match(await arena.getByRole('button',{name:/Alderstone Guardian/}).innerText(),/2\/4/);
   await arena.locator('[data-ss8-tab="training"]').click();assert.equal(await arena.locator('[data-ss8-training]').count(),3);await arena.locator('[data-ss8-training="sentinel"]').click();await page.locator('dialog[data-combat-arena]').getByText(/Alderwick training sentinel/).waitFor();await page.locator('dialog[data-combat-arena] [data-close]').click();
   await arena.locator('[data-ss8-tab="regional"]').click();await arena.getByRole('searchbox',{name:'Search opponents'}).fill('missing');assert.equal(await arena.locator('[data-ss8-opponent]').count(),0);await arena.getByRole('searchbox',{name:'Search opponents'}).fill('');
   await arena.getByRole('combobox',{name:'Filter encounters'}).selectOption('locked');assert.equal(await arena.locator('[data-ss8-opponent]').count(),0);await arena.getByRole('combobox',{name:'Filter encounters'}).selectOption('all');
   await arena.getByRole('combobox',{name:'Combat skin'}).selectOption('ice-wolf');await arena.locator('[data-ss9-inspect="ice-wolf"]').click();assert.deepEqual(await page.evaluate(()=>window.fc6.links),[{target:'SkinShop',data:{skin:'ice-wolf'}}]);assert.equal(await page.evaluate(()=>window.fc6.calls.filter(x=>x.p_op!=='list').length),0);
   await arena.getByRole('button',{name:/Wild boar/}).click();
   await arena.getByText(/Heavy blow incoming/).waitFor();
   assert(await arena.getByRole('button',{name:/Riposte/}).isDisabled());
   await arena.getByRole('button',{name:/Evade/}).click();
   await arena.getByText('Clean evade. Riposte ready.').waitFor();
   await arena.getByRole('button',{name:'Close',exact:true}).click();
   await page.evaluate(()=>window.fc6.open());
   await arena.getByText(/Riposte available/).waitFor();
   await arena.getByRole('button',{name:/Riposte/}).click();
   await arena.getByText('+14 GP',{exact:true}).waitFor();
   await arena.getByRole('button',{name:'Choose another opponent'}).click();
   await arena.getByText('1/2 creatures defeated').waitFor();
   assert((await arena.getByRole('button',{name:/Wild boar/}).textContent()).includes('reward-free rematch'));
   await arena.locator('[data-ss8-tab="records"]').click();await arena.getByText('Latest encounter',{exact:true}).waitFor();assert.match(await arena.innerText(),/Wild boar/);
   assert.equal(await page.evaluate(()=>localStorage.getItem('irl:companion-skin:v1:fixture')),null);assert.equal(await page.evaluate(()=>localStorage.getItem('irl:arena-loadout:v1:fixture')),'ice-wolf');
   const actions=await page.evaluate(()=>window.fc6.calls.filter(x=>x.p_op!=='list'));
   assert.deepEqual(actions.map(x=>[x.p_op,x.p_revision,x.p_action]),[['start',0,'ice-wolf'],['act',1,'evade'],['act',2,'riposte']]);
   await page.evaluate(()=>window.fc6.change());assert.equal(await arena.count(),0);
   await page.evaluate(()=>window.fc6.guest());await arena.getByText('Sign in and sync to fight regional creatures.').waitFor();
   console.log(engine.name(),'FC6 mobile arena, lock, skin, action, resume, reward, profile-change and guest smoke passed');
   await context.close();
  }finally{await browser.close()}
 }
}finally{await new Promise(r=>server.close(r))}
