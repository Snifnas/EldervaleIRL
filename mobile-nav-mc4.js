/* MC4: original vector emblems; no remote assets. */
(function(w){'use strict';
const shapes={
Skills:'<path d="M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z" fill="#b9a577"/><path d="M4 4h5M15 4h5M4 15h5M15 15h5" stroke="#f1dfab"/>',
Quests:'<path d="M6 3h14v14l-4 4H4V7z" fill="#b9a577"/><path d="M6 3h14v14h-4v4M8 8h8M8 12h8M8 16h4" fill="none" stroke="#f1dfab"/><circle cx="17" cy="17" r="3" fill="#ad6b58"/>',
Habits:'<path d="M5 8a8 8 0 0 1 13-3l2 3M19 16a8 8 0 0 1-13 3l-2-3M20 3v6h-6M4 21v-6h6" fill="none" stroke="#d7bb79" stroke-width="2"/><path d="m8 12 3 3 5-6" fill="none" stroke="#a9c5a0" stroke-width="2"/>',
Daily:'<circle cx="12" cy="12" r="5" fill="#d7bb79"/><path d="M12 1v4M12 19v4M1 12h4M19 12h4M4 4l3 3M17 17l3 3M4 20l3-3M17 7l3-3" stroke="#e9d39b" stroke-width="1.7"/>',
More:'<path d="M12 2 22 12 12 22 2 12Z" fill="#776344" stroke="#d7bb79"/><circle cx="7" cy="12" r="1.5" fill="#f3e5b7"/><circle cx="12" cy="12" r="1.5" fill="#f3e5b7"/><circle cx="17" cy="12" r="1.5" fill="#f3e5b7"/>',
Bank:'<path d="M3 9h18v12H3zM3 9l2-5h14l2 5" fill="#9b794b" stroke="#dec28a"/><path d="M3 13h18M10 10h4v6h-4z" stroke="#e4cf97" fill="#d7bb79"/>',
Log:'<path d="M12 5Q6 1 2 4v15q5-2 10 2 5-4 10-2V4Q18 1 12 5z" fill="#b9a577" stroke="#e7d09a"/><path d="M12 5v16M5 8l4 1M5 12l4 1M15 9l4-1M15 13l4-1" stroke="#64573e"/>',
Progression:'<path d="M3 19h18M5 17v-5h4v5m2 0V8h4v9m2 0V3h4v14" fill="#b9a577" stroke="#e1c995" stroke-width="1.2"/>',
Life:'<path d="M4 3h16v18H4z" fill="#806b46" stroke="#e1c995"/><path d="M7 6h10v7H7z" fill="#81978a" stroke="#d7bb79"/><path d="m7 13 3-4 3 3 2-2 2 3M7 16h10M7 18h7" fill="none" stroke="#ead49c"/>',
Chronicles:'<path d="M4 3h15v18H4z" fill="#645c49" stroke="#d7bb79"/><path d="m12 5 1.8 5.2 5.2 1.8-5.2 1.8L12 19l-1.8-5.2L5 12l5.2-1.8z" fill="#ead49c"/>',
Combat:'<path d="m3 2 6 3 13 14-3 3L5 9zM21 2l-6 3L2 19l3 3L19 9z" fill="#aabdb9" stroke="#394a43"/><path d="m2 15 7 7M15 2l7 7" stroke="#d5aa6d" stroke-width="2"/>',
Settings:'<path d="M9 2h6l1 4 4 1 2 5-3 3v5l-5 2-3-3-5 1-3-4 2-4-1-5 5-2z" fill="#8b9b88" stroke="#c7cdb5"/><circle cx="12" cy="12" r="4" fill="#263e35" stroke="#d7bb79"/>',
Account:'<circle cx="12" cy="7" r="4" fill="#b9a577"/><path d="M4 21v-3q0-5 8-5t8 5v3z" fill="#9b8760" stroke="#d7bb79"/>',
Back:'<path d="M20 12H5m7-7-7 7 7 7" fill="none" stroke="#e6cc92" stroke-width="2" stroke-linecap="round"/>'
};
const primary=['Skills','Quests','Habits','Daily','More'],secondary=['Bank','Log','More'];
const entries=[['Bank','Bank','Equipment and treasures'],['Log','Adventure log','Recorded activities and milestones'],['Life','Life chronicle','Books, memories and creative work'],['Progression','Progression','Mastery, XP history and achievements'],['Chronicles','Chronicles','Campaign, evidence and letters'],['Combat','Combat records','Bestiary and victories'],['Settings','Settings','Sound, motion and celebrations'],['Account','Account','Sign in and manage cloud saves']];
const escape=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function icon(n){return '<svg class="mc4-icon" width="24" height="24" viewBox="0 0 24 24" aria-hidden="true" focusable="false">'+(shapes[n]||shapes.More)+'</svg>'}
function navigation(tab){return primary.map(n=>{let active=n===tab||n==='More'&&secondary.includes(tab);return '<button type="button" data-tab="'+n+'" aria-label="'+n+'" aria-pressed="'+active+'" class="'+(active?'active':'')+'">'+icon(n)+'<small>'+n+'</small>'+(n==='Daily'?'<i class="daily-dot" aria-hidden="true"></i>':n==='Habits'?'<i class="habit-dot" aria-hidden="true"></i>':'')+'</button>'}).join('')}
function menu(o){let e=o.esc||escape;return '<section class="mc4-menu" aria-label="More"><div class="mc4-title"><h2>More</h2><small>Adventurer tools</small></div><div class="mc4-profile"><div>'+icon('Account')+'<span><b>'+e(o.name||'Guest')+'</b><small>'+e(o.status||'Local save')+'</small></span></div><span class="mc4-profile-level">Total level <b>'+e(o.total)+'</b></span></div><div class="mc4-entries">'+entries.map(([key,title,desc])=>'<button type="button" data-mc4-action="'+key+'">'+icon(key)+'<span><b>'+title+'</b><small>'+desc+'</small></span><i aria-hidden="true">›</i></button>').join('')+'</div><p class="mc4-footer">Eldervale IRL · Companion '+e(w.irlCompanionRelease||'MC8.1')+'</p></section>'}
function account(o){let e=o.esc||escape;return '<section class="mc4-dialog"><h2>Account</h2><div class="mc4-profile"><div>'+icon('Account')+'<span><b>'+e(o.name||(o.reconnect?'Account unavailable':'Guest'))+'</b><small>'+e(o.status||'Connecting…')+'</small></span></div></div><p class="sub">'+(o.name?'Your username and character are shared with the native game.':'Sign in to sync your character with the native game.')+'</p><div class="mc4-account-actions">'+(o.reconnect?'<button type="button" data-mc4-account="reconnect">Reconnect</button>':'')+(o.conflict?'<button type="button" data-mc4-account="review">Review cloud save</button>':'')+(o.name?'<button type="button" data-mc4-account="logout">Log out</button>':'<button type="button" data-mc4-account="login">Log in</button><button type="button" data-mc4-account="register">Register</button>')+'<button type="button" data-mc4-account="close">Close</button></div></section>'}
w.irlNavMC4={primary,secondary,entries,icon,navigation,menu,account};
})(window);
