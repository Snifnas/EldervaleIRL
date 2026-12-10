// The web companion is the production web target. The optional legacy 3D
// pipeline remains scripts/build-world.mjs and is not required for mobile.
import {readFile,stat} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
await import('./sync-mobile-native-quests.mjs');
const tests=['test-oracle-op11.mjs','test-oracle-op10.mjs','test-oracle-op9.mjs','test-oracle-op8.mjs','test-oracle-op7.mjs','test-oracle-op4.mjs','test-oracle-op2.mjs','test-oracle-op1.mjs','test-portfolio-qo10.mjs','test-archive-chronicle-qo9.mjs','test-context-management-qo8.mjs','test-discovery-qo7.mjs','test-focused-execution-qo6.mjs','test-adventure-detail-qo5.mjs','test-active-journal-qo4.mjs','test-quest-navigation-qo3.mjs','test-quest-presentation-qo2.mjs','test-quest-lifecycle-qf1.mjs','test-quest-lifecycle-qf2.mjs','test-quest-management-qf3.mjs','test-quest-objectives-qf4.mjs','test-adventure-archive-qf5.mjs','test-specialist-routes-qf6.mjs','test-elective-progression-qf7.mjs','test-decision-chronicle-qf8.mjs','test-quest-recommendations-qf9.mjs','test-tripo-male-source.mjs','test-mobile-avatar-tripo.mjs','test-habits-mc1.mjs','test-mobile-skills-mc2.mjs','test-mobile-habits-mc3.mjs','test-mobile-nav-mc4.mjs','test-mobile-reward-mc5.mjs','test-mobile-progress-mc6.mjs','test-mobile-cottage-cc1.mjs','test-mobile-performance-mc7.mjs','test-mobile-validation-mc8.mjs','test-companion-release.mjs','test-mobile-quest-sync-mc9.mjs','test-mobile-games-vg9.mjs','test-adventure-board-fa10.mjs','test-mobile-writing-wr.mjs','test-mobile-photo-album-pa.mjs','test-mobile-wardrobe-sk4.mjs','test-skin-xp-sk7.mjs','test-mobile-combat-fc1.mjs','test-mobile-combat-fc2.mjs','test-mobile-combat-fc3.mjs','test-mobile-combat-fc5.mjs','test-mobile-combat-fc6.mjs'];
for(const name of tests)await import('./'+name);
await import('./publish-companion.mjs');
// SS10: parse the actual delivered modules, not stripped module bodies.
for(const path of ['mobile-wardrobe-sk4.mjs','mobile-combat-fc1.mjs','mobile-combat-fc2.mjs','shared/skins/wardrobe.mjs','shared/skins/rules.mjs','mobile-avatar-tripo.mjs','sw.js'])execFileSync(process.execPath,['--check','dist/'+path],{stdio:'inherit'});
console.log('SS10 published module and worker syntax passed');
await import('./test-mobile-skin-thumbnails-ss4.mjs');
await import('./test-skin-xp-ai6.mjs');
const sw=await readFile('dist/sw.js','utf8');
const precache=JSON.parse(sw.match(/const A=(\[[^;]+\]);/)[1]);
for(const path of precache)await stat('dist/'+path.slice(2));
for(let i=0;i<5;i++)await stat('dist/assets/portraits/keepers-'+i+'.webp');
console.log('Companion production output: '+precache.length+' verified precache assets, five portrait sheets, native equipment generated at build time; no native engine or legacy runtime published.');
