/* MC2: compact skill board. Original Eldervale artwork, no remote assets. */
(function(w){'use strict';
const motifs={
Attack:'<path d="M6 24 22 5 26 3 25 9 10 27Z" fill="#c6c5b7" stroke="#1c1c18"/><path d="m6 18 10 8-2 2-10-8z" fill="#a08246"/><path d="m8 25-5 5-2-2 5-6z" fill="#72522d"/>',
Strength:'<path d="m7 19 1-9 4-5 4 2 3-2 5 3 2 7-5 8-9 5-7-2z" fill="#aa8f61" stroke="#3b2b1d"/><path d="m8 14 14-4m-10 6 10-3m-9 6 9-4" stroke="#e0b683" stroke-width="2"/>',
Defence:'<path d="M4 5 26 5 27 16 15 29 4 17Z" fill="#a3a6a0" stroke="#1f2520"/><path d="M15 5v21L5 16V6z" fill="#757a73"/><path d="m15 8 6 6-6 7-6-7z" fill="#d2c49c"/>',
Hitpoints:'<path d="M15 29 3 16 3 8 8 4 15 9 22 4 28 8 28 16Z" fill="#b82b23" stroke="#502118"/><path d="m6 9 4-3 5 5" stroke="#f59d76" stroke-width="2" fill="none"/>',
Ranged:'<path d="M8 3 19 6 25 13 24 21 17 28 8 30 10 27 17 23 20 16 17 9Z" fill="#a88a4a" stroke="#3c2b17"/><path d="m8 3 0 27M3 19 26 10" stroke="#c9c6a9" stroke-width="2"/><path d="m21 8 6 2-3 6" fill="#b5b6a8"/>',
Prayer:'<path d="M15 1 19 10 28 8 23 16 29 22 19 23 15 30 11 22 2 22 8 16 3 8 11 10Z" fill="#e1d198" stroke="#9e8a4b"/><path d="m15 7 3 9-3 7-3-7z" fill="#fff5c8"/>',
Magic:'<path d="m7 29 4-20 3-6 5 3-1 6-7 18z" fill="#845b35" stroke="#332a1d"/><path d="m10 5 7-4 6 5-2 7-7 3-6-5z" fill="#6292bb" stroke="#243f69"/><path d="m14 4 5 2-2 6" fill="#b4d7e5"/>',
Cooking:'<path d="M4 13 27 13 24 25 7 25Z" fill="#8f9492" stroke="#34352e"/><path d="M2 12h27v4H2z" fill="#b9b8a6"/><path d="m11 10-2-5 4-4m7 9-1-4 3-3" stroke="#d2c9ac" fill="none" stroke-width="2"/>',
Woodcutting:'<path d="M8 29 19 5 22 6 12 30Z" fill="#987348" stroke="#3c2a17"/><path d="M16 5 25 2 29 9 24 17 15 12Z" fill="#a9aca5" stroke="#42453e"/><path d="m25 2 4 7-5 8 1-9z" fill="#d0d0bb"/>',
Fletching:'<path d="m3 28 22-24 2 2-22 24z" fill="#a7834d"/><path d="m21 2 8-1-1 8-4-3z" fill="#b4bab5" stroke="#555954"/><path d="m4 20 6-1-1 7-6 3z" fill="#698452"/>',
Fishing:'<path d="M2 16 9 8 19 8 26 14 30 8 30 23 25 18 19 24 9 23Z" fill="#819ea4" stroke="#3e5b61"/><path d="m9 8 10 0 7 6-12-2z" fill="#b3c2bd"/><rect x="7" y="13" width="3" height="3" fill="#272f2b"/>',
Firemaking:'<path d="M15 2 22 12 25 9 29 21 23 28 8 28 2 21 9 12 10 19Z" fill="#c94d1d" stroke="#743522"/><path d="m16 13 6 10-6 5-7-6z" fill="#f3b84b"/>',
Crafting:'<path d="m3 11 6-7 14 0 6 7-13 18Z" fill="#71a7bc" stroke="#284a57"/><path d="M3 11h26L16 29 10 11 16 4 23 11 16 29" fill="none" stroke="#c5e1d9"/>',
Smithing:'<path d="m2 5 18 1 8 5-9 5-1 7 6 3v3H5v-3l6-3-1-8-8-6z" fill="#838a87" stroke="#333b35"/><path d="M4 6h15l8 5-23-1z" fill="#b9bdb3"/>',
Mining:'<path d="M7 29 19 6 22 8 11 30Z" fill="#947149"/><path d="M2 8 10 3 18 3 27 9 30 17 20 8 13 7 2 12Z" fill="#a9aba1" stroke="#464b44"/>',
Herblore:'<path d="M15 29 13 17 5 17 1 8 11 9 15 15 17 4 28 2 26 12 18 17 23 15 29 19 19 24 15 21Z" fill="#5c8a38" stroke="#385826"/><path d="m15 28 1-12 9-11" stroke="#b3bc6f" fill="none"/>',
Agility:'<path d="m17 3 5 2 1 5-6 3-4-4zM14 12l8 3 6-4 2 4-9 6-5-3-4 5-7 6-3-3 8-9 1-5z" fill="#a3a9a0" stroke="#4c5148"/>',
Thieving:'<path d="M4 10 15 5 27 10 25 19 17 25 11 25 5 20Z" fill="#393c41" stroke="#1a1b1b"/><path d="m6 12 8 2-2 5-5-1zm12 2 8-2-2 6-5 1z" fill="#d9c8a0"/>',
Slayer:'<path d="M6 5 24 5 28 12 25 22 20 22 20 28 10 28 10 22 5 22 2 12Z" fill="#b5ae93" stroke="#4e4936"/><path d="m5 11 8 2-2 6-6-1zm14 2 7-2-1 7-6 1z" fill="#39372c"/><path d="m15 17-3 5h6zM12 24v4m4-4v4" stroke="#504b39" fill="#504b39"/>',
Farming:'<path d="M14 29V11M14 19 7 12M14 23 23 14" stroke="#8b6a3d" stroke-width="3"/><path d="M14 12 5 7 3 2 13 3 16 10 19 4 27 3 24 11 16 15M7 12l-6 2 5 7 8-2m9-5 7-1-2 8-10 4" fill="#6c9844" stroke="#3c5a2a"/>',
Runecraft:'<path d="m5 6 16-3 7 8-3 14-15 4-7-9z" fill="#96988a" stroke="#44473e"/><path d="M11 23V9h8l3 5-7 3 7 6m-11-6 5-2" stroke="#d6b363" stroke-width="2" fill="none"/>',
Hunter:'<path d="M4 26 10 7 15 3 20 7 27 26 15 29Z" fill="#94734b" stroke="#513e29"/><path d="m11 12 4-6 5 6-3 6-4 0z" fill="#c1a06d"/><path d="m6 23 9-4 10 4" stroke="#d8ba7c" fill="none"/>',
Construction:'<path d="m8 30 10-20 4 2-10 20z" fill="#986e40"/><path d="M4 6 17 2 24 5 29 11 24 17 20 12 8 13Z" fill="#a8aaa4" stroke="#464742"/>',
Sailing:'<path d="M15 2v20M14 4 3 19h11zm3 2 10 13H17z" fill="#d1c8a7" stroke="#6b654d"/><path d="M1 22h29l-7 7H7Z" fill="#906c3c" stroke="#4c3422"/><path d="m3 30 7-1 7 1 7-1 6 1" stroke="#6c9eac" fill="none"/>'
};
function icon(k){return '<svg class="mc2-icon" viewBox="0 0 32 32" width="32" height="32" aria-hidden="true" focusable="false">'+(motifs[k]||motifs.Crafting)+'</svg>'}
function progress(level,xp,thresholds){if(level>=99)return 100;let from=thresholds[level],to=thresholds[level+1];return Number.isFinite(xp)&&to>from?Math.max(0,Math.min(100,(xp-from)/(to-from)*100)):0}
function opportunities(skills,quests,dailies,habits,o){const counts=Object.fromEntries(skills.map(([k])=>[k,0]));const add=k=>{if(Object.hasOwn(counts,k))counts[k]++};
 for(const q of quests){let p=o.position(q),step=q[3]?.[p];if(!step||!o.eligible(q))continue;let relevant=new Set([step[1]]);if(p>0&&o.known(q))for(const old of q[3].slice(0,p))relevant.add(old[1]);for(const k of relevant)add(k)}
 for(const d of dailies)if(!o.dailyDone(d))add(d.k);
 for(const h of habits)if(!o.habitDone(h))add(h.skill);return counts}
function board(skills,o){const rows=skills.map(([k])=>{let l=o.level(k),p=progress(l,o.xp(k),o.thresholds),n=o.counts[k]||0;return '<button type="button" class="mc2-skill'+(l===99?' mc2-mastered':'')+'" data-skill="'+o.esc(k)+'" aria-label="'+o.esc(k+', level '+l+', '+n+' available objectives, '+Math.floor(p)+' percent to next level')+'"><span class="mc2-tile-top">'+icon(k)+'<b class="mc2-level">'+l+'</b></span><span class="mc2-name">'+o.esc(k)+'</span>'+(n?'<span class="mc2-available" aria-hidden="true">'+(n>9?'9+':n)+'</span>':'')+'<span class="mc2-track" aria-hidden="true"><span style="width:'+p.toFixed(2)+'%"></span></span></button>'}).join('');
 return '<section class="mc2-sheet" aria-label="All skills"><div class="mc2-heading"><div><h2>Skills</h2><span class="mc2-hint">Tap a skill for objectives</span></div><div class="mc2-total"><span>Total level</span><strong>'+o.fmt(o.total)+'</strong></div></div><div class="mc2-grid">'+rows+'</div><div class="mc2-shortcuts"><button type="button" id="mc2-lore">Chronicles</button><button type="button" id="mc2-combat">Combat records</button></div></section>'}
w.irlSkillsMC2={icon,progress,opportunities,board,skillNames:Object.keys(motifs)};
})(window);
