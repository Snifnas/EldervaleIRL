// The web companion is the production web target. The optional legacy 3D
// pipeline remains scripts/build-world.mjs and is not required for mobile.
import {readFile,stat} from 'node:fs/promises';
await import('./sync-mobile-native-quests.mjs');
const tests=['test-tripo-male-source.mjs','test-mobile-avatar-tripo.mjs','test-habits-mc1.mjs','test-mobile-skills-mc2.mjs','test-mobile-habits-mc3.mjs','test-mobile-nav-mc4.mjs','test-mobile-reward-mc5.mjs','test-mobile-progress-mc6.mjs','test-mobile-cottage-cc1.mjs','test-mobile-performance-mc7.mjs','test-mobile-validation-mc8.mjs','test-companion-release.mjs','test-mobile-quest-sync-mc9.mjs','test-mobile-games-vg9.mjs','test-adventure-board-fa10.mjs','test-mobile-writing-wr.mjs','test-mobile-photo-album-pa.mjs','test-mobile-wardrobe-sk4.mjs','test-skin-xp-sk7.mjs','test-mobile-combat-fc1.mjs','test-mobile-combat-fc2.mjs','test-mobile-combat-fc3.mjs','test-mobile-combat-fc5.mjs','test-mobile-combat-fc6.mjs'];
for(const name of tests)await import('./'+name);
await import('./publish-companion.mjs');
await import('./test-mobile-skin-thumbnails-ss4.mjs');
await import('./test-skin-xp-ai6.mjs');
const sw=await readFile('dist/sw.js','utf8');
const precache=JSON.parse(sw.match(/const A=(\[[^;]+\]);/)[1]);
for(const path of precache)await stat('dist/'+path.slice(2));
for(let i=0;i<5;i++)await stat('dist/assets/portraits/keepers-'+i+'.webp');
console.log('Companion production output: '+precache.length+' verified precache assets, five portrait sheets, native equipment generated at build time; no native engine or legacy runtime published.');
