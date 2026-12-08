import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';
const html=await readFile('index.html','utf8'),sw=await readFile('sw.js','utf8'),vercel=JSON.parse(await readFile('vercel.json','utf8')),nav=await readFile('mobile-nav-mc4.js','utf8');
assert.equal(vercel.buildCommand,'node scripts/build-companion.mjs');assert.equal(vercel.outputDirectory,'dist');assert(vercel.headers.some(r=>r.source==='/sw.js'&&r.headers.some(h=>h.key==='Cache-Control'&&h.value.includes('no-cache'))));
const detect=html.match(/<script>([\s\S]*?)<\/script>/)[1];
function mode({search='',standalone=false,coarse=false,ua='Desktop'}={}){let window={matchMedia:q=>({matches:q.includes('coarse')?coarse:false})};new Function('window','navigator','location','URLSearchParams',detect)(window,{standalone,userAgent:ua},{search},URLSearchParams);return window}
assert.equal(mode().irlMobileSkills,false);assert.equal(mode({search:'?companion=1'}).irlMobileSkills,true);assert.equal(mode({ua:'iPhone',coarse:true}).irlMobileSkills,true);assert.equal(mode({standalone:true,coarse:true}).irlMobileSkills,true);assert.equal(mode().irlCompanionRelease,'MC9.1');assert(nav.includes('irlCompanionRelease'));assert.match(sw,/const C='eldervale-irl-v\d+-[^']+';/);assert(html.includes("updateViaCache:'none'"));console.log('Companion release mode, build contract, revision marker and update policy passed.');

// The main Character view must not derive its baseline from saved equipment or cosmetics.
const character=html.slice(html.indexOf('async function openMobileCharacterEC7()'),html.indexOf('function renderMobileMoreMC4()'));
assert(character.includes('const isReady=ready(),gear={};'));assert(character.includes('v.fittingRoom(root,gear,')&&character.includes('const equipped={...S.equip}'));assert(!character.includes('v.projection('));

const publisher=await readFile('scripts/publish-companion.mjs','utf8');
assert(publisher.includes("m.openWardrobe(ready?")&&!publisher.includes("data-sk4-open"));
assert(publisher.includes("companion-only-mc10-tripo3-iron-helm-sk4i"));

assert(publisher.includes("r.status==='candidate'&&r.previewListed===true"));

assert(publisher.includes("publishSkinPreviews(output,skinCatalogue)"));

assert(publisher.includes("irlCommitCompanionPurchase")&&publisher.includes("ss1RenderRoute")&&publisher.includes("ss1Dispose")&&publisher.includes("history.pushState"));

// Reviewed asset branches are validation-only, never auto-deployed to live-backed hosting previews.
assert.equal(vercel.git?.deploymentEnabled?.['asset-release/**'],false);
