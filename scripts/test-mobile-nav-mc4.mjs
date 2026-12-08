import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';const w={};new Function('window',await readFile('mobile-nav-mc4.js','utf8'))(w);const M=w.irlNavMC4;
assert.deepEqual(M.primary,['Skills','Quests','Habits','Daily','More']);for(const tab of [...M.primary,'Bank','Log']){const nav=M.navigation(tab);assert.equal((nav.match(/data-tab=/g)||[]).length,5);assert.equal((nav.match(/aria-pressed="true"/g)||[]).length,1);assert.equal((nav.match(/<svg /g)||[]).length,5);if(['Bank','Log'].includes(tab))assert(nav.includes('data-tab="More" aria-label="More" aria-pressed="true"'))}
const menu=M.menu({name:'<script>',status:'Cloud saved',total:24});assert(!menu.includes('<script>'));assert.equal((menu.match(/data-mc4-action=/g)||[]).length,10);assert(menu.includes('data-mc4-action="Life"'));assert(menu.includes('data-mc4-action="Progression"'));assert(menu.includes('data-mc4-action="Atlas"'));assert(menu.includes('data-mc4-action="Cottage"'));assert(!menu.includes('data-mc4-action="Music"'));assert(!menu.includes('data-mc4-action="Gear"'));assert(M.account({name:'Guest',conflict:true}).includes('Review cloud save'));assert(M.account({}).includes('data-mc4-account="login"'));assert(M.account({name:'nuninhooo'}).includes('data-mc4-account="logout"'));
const html=await readFile('index.html','utf8'),cloud=await readFile('cloud-v15.js','utf8'),sw=await readFile('sw.js','utf8');for(const m of html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g))if(m[1].trim()&&!m[0].includes('type="importmap"'))new Function(m[1]);new Function(cloud);new Function(sw);assert(html.includes('More:renderMobileMoreMC4'));assert(sw.includes('./mobile-nav-mc4.css'));assert(sw.includes('./mobile-nav-mc4.js'));console.log('MC4 navigation state, secondary actions, account, cache and syntax passed.');

// SS1 is enabled exclusively by the production companion bootstrap.
const ss1Window={irlCompanionSS1:true};new Function('window',await readFile('mobile-nav-mc4.js','utf8'))(ss1Window);
const ss1=ss1Window.irlNavMC4,ss1Menu=ss1.menu({name:'Guest',total:1});
assert.deepEqual(ss1.primary,['Skills','Quests','Habits','Daily','More']);
assert(ss1.secondary.includes('SkinShop')&&ss1.secondary.includes('CombatArena'));
assert.equal((ss1Menu.match(/data-mc4-action=/g)||[]).length,12);
assert.equal((ss1Menu.match(/data-skin-shop-open/g)||[]).length,1);
assert.equal((ss1Menu.match(/data-combat-arena-open/g)||[]).length,1);
assert.notEqual(ss1.icon('SkinShop'),ss1.icon('CombatArena'));
assert(ss1.navigation('SkinShop').includes('data-tab="More" aria-label="More" aria-pressed="true"'));
assert(ss1.navigation('CombatArena').includes('data-tab="More" aria-label="More" aria-pressed="true"'));
console.log('SS1 companion More entries, icons and secondary navigation passed.');
