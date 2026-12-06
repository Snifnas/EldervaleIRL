/* MC6: compact, read-only view builders. Existing game commands remain authoritative. */
(function(w){'use strict';
const escape=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const pct=(n,total)=>total>0?Math.max(0,Math.min(100,n/total*100)):0;
function meter(n,total){return '<div class="mc6-meter" aria-hidden="true"><i style="width:'+pct(n,total)+'%"></i></div>'}
function icon(k){return w.irlSkillsMC2?.icon(k)||''}
function questCard(q,e=escape){
 const steps=q.total===null?q.p+' recorded steps':q.p+'/'+q.total+' steps';
 const status=q.done?'Completed':q.locked?'Locked':q.tracked?'Tracked objective':q.p?'In progress':q.nativeOnly&&!q.known?'Not accepted':'Available';
 const body=!q.done&&!q.locked&&q.step?'<p>'+e(q.step)+'</p><small>'+e(q.skill)+' · '+q.minutes+' min estimated'+(q.logged?' · '+q.logged+' min logged':'')+'</small>':q.done?'<small>'+e(q.completed||'Completed')+'</small>':q.locked?'<small>'+e(q.requirements||'Requirements not met')+'</small>':'';
 const actions=q.nativeOnly?'<p class="mc6-hint">'+e(q.description)+'</p>'+(q.caseText?'<details><summary>Case details</summary><p>'+e(q.caseText)+'</p></details>':'')+(q.canLog?'<form class="mc9-reading-log" data-mc9-complete="'+e(q.name)+'" data-mc9-step="'+q.p+'"><label>Actual reading minutes<input name="minutes" type="number" inputmode="numeric" min="1" max="720" step="1" required placeholder="'+q.minutes+' estimated"></label><small>+'+q.stepXp+' '+e(q.skill)+' XP · fixed chapter reward</small><button type="submit" class="mc6-primary">I\'ve finished this chapter</button></form>':'')+(q.canTrack?'<div class="mc6-actions"><button type="button" data-mc9-track="'+e(q.name)+'" data-mc9-mode="'+(q.tracked?'off':'on')+'" aria-pressed="'+!!q.tracked+'">'+(q.tracked?'Untrack':'Track')+'</button></div>':''):'<div class="mc6-actions"><button type="button" data-mc6-open="'+e(q.name)+'">Details</button>'+(!q.done&&!q.locked&&q.canTrack?'<button type="button" data-mc6-track="'+e(q.name)+'" aria-pressed="'+!!q.tracked+'">'+(q.tracked?'Untrack':'Track')+'</button>':'')+(!q.done&&!q.locked&&q.step?'<button type="button" class="mc6-primary" data-mc6-log="'+e(q.name)+'">Log step</button>':'')+'</div>';
 return '<article class="mc6-quest'+(q.done?' done':'')+(q.tracked?' tracked':'')+'" data-quest-name="'+e(q.name)+'"><div class="mc6-quest-head">'+icon(q.skill)+'<div><b>'+e(q.name)+'</b>'+(q.book?'<small>'+e(q.book)+'</small>':'')+'<small>'+e(status)+' · '+e(steps)+'</small></div>'+(q.tracked?'<span class="mc6-mark" aria-hidden="true">◆</span>':'')+'</div>'+(q.total===null?'':meter(q.p,q.total))+body+actions+(!q.locked&&(q.known!==false||q.done)?(w.irlWritingWR?.button(q.name,q.step)||'')+(w.irlPhotoAlbum?.button(q.name)||''):'')+'</article>';
}
function group(quests){let map=new Map();for(const q of quests){let key=q.line||'';if(!map.has(key))map.set(key,[]);map.get(key).push(q)}return [...map].map(([name,items])=>({name,items:items.slice().sort((a,b)=>Number(b.tracked)-Number(a.tracked)||Number(a.done)-Number(b.done)||Number(b.p>0)-Number(a.p>0))})).sort((a,b)=>Number(b.items.some(q=>q.tracked))-Number(a.items.some(q=>q.tracked))||Number(a.items.every(q=>q.done))-Number(b.items.every(q=>q.done)))}
function journal(o){const e=o.esc||escape,known=o.quests,shown=known.filter(q=>o.filter==='All'||o.filter==='Tracked'&&q.tracked||o.filter==='Available'&&!q.done&&!q.locked||o.filter==='In progress'&&q.p>0&&!q.done||o.filter==='Completed'&&q.done||o.filter==='Main lore'&&q.lore&&!q.secret||o.filter==='Side quests'&&!q.lore||o.filter==='Secrets'&&q.secret),t=o.target;
return '<section class="mc6-journal"><div class="mc6-title"><h2>Quest journal</h2><span>'+known.filter(q=>q.done).length+'/'+known.length+' quests complete</span></div><div class="mc6-actions"><button type="button" data-writing-archive>Writing archive</button><button type="button" data-photo-archive>Photography album</button></div>'+(t?'<section class="mc6-tracked"><small>'+(t.follow?'NEXT CHAPTER':'TRACKED QUEST')+'</small><h3>'+icon(t.skill)+e(t.name)+'</h3>'+(t.follow?'<p>Discover the next available assignment.</p>':'<p>'+e(t.step)+'</p><small>'+e(t.skill)+' · '+t.minutes+' min'+(t.logged?' · '+t.logged+' min logged':'')+'</small>'+meter(t.p,t.total))+'<div class="mc6-actions"><button class="mc6-primary" type="button" data-mc6-resume="'+e(t.name)+'">'+(t.follow?'Discover quest':'Log step')+'</button><button type="button" data-mc6-clear>Untrack</button></div></section>':'<p class="mc6-hint">Track a quest to keep its next objective here.</p>')+'<div class="mc6-filter"><label for="qfilter">Show</label><select id="qfilter">'+['All','Main lore','Side quests','Secrets','Tracked','Available','In progress','Completed','Videogames'].map(x=>'<option'+(x===o.filter?' selected':'')+'>'+x+'</option>').join('')+'</select><button type="button" data-mc6-discover>Discover quests</button></div>'+group(shown).map(g=>{const info=o.lines.find(l=>l.name===g.name),active=g.items.filter(q=>!q.done),done=g.items.filter(q=>q.done),key=g.name||'__standalone__',open=o.open.has(key)||(!o.closed.has(key)&&active.length>0),completedOpen=o.completed.has(key)||o.filter==='Completed';return '<details class="mc6-chain" data-mc6-chain="'+e(key)+'"'+(open||o.filter==='Completed'?' open':'')+'><summary><span><b>'+e(g.name||'Independent quests')+'</b><small>'+(info?info.done+'/'+info.total+' chapters complete':g.items.filter(q=>q.done).length+'/'+g.items.length+' quests complete')+'</small></span><i aria-hidden="true">›</i></summary>'+(info?meter(info.done,info.total):'')+'<div class="mc6-chain-body">'+active.map(q=>questCard(q,e)).join('')+(done.length?'<details class="mc6-completed" data-mc6-completed="'+e(key)+'"'+(completedOpen?' open':'')+'><summary>Completed · '+done.length+'</summary>'+done.map(q=>questCard(q,e)).join('')+'</details>':'')+'</div></details>'}).join('')+(!shown.length?'<p class="mc6-hint">No discovered quests in this view. Browse skills to find available assignments.</p>':'')+'</section>'}
function daily(tasks,o){let e=o.esc||escape,done=tasks.filter(q=>o.done(q)),pending=tasks.filter(q=>!o.done(q));const card=(q,yes)=>'<article class="mc6-daily'+(yes?' done':'')+'"><div class="mc6-quest-head">'+icon(q.k)+'<div><b>'+e(q.title||q.name)+'</b><small>'+e(q.k)+' · '+q.min+' min · +15% XP'+(q.rare?' · Rare commission':'')+'</small></div>'+(yes?'<span aria-label="Completed">✓</span>':'')+'</div>'+(!yes&&q.title?'<p>'+e(q.name)+'</p>':'')+(!yes&&q.alternative?'<small>'+e(q.alternative)+'</small>':'')+(!yes?'<button type="button" class="mc6-primary" data-daily="'+q.id+'">Open challenge</button>':'')+'</article>';
return '<section class="mc6-daily-board">'+meter(done.length,tasks.length)+(pending.length?pending.map(q=>card(q,false)).join(''):'<p class="mc6-hint">All daily commissions completed.</p>')+(done.length?'<details id="mc6-daily-done"'+(o.completedOpen?' open':'')+'><summary>Completed today · '+done.length+'</summary>'+done.map(q=>card(q,true)).join('')+'</details>':'')+'<details class="mc6-preferences" id="mc6-daily-prefs"'+(o.prefsOpen?' open':'')+'><summary>Tomorrow’s preferences</summary><p class="tiny">Changes take effect on tomorrow’s board.</p><label><input id="daily66-indoor" type="checkbox" '+(o.prefs.indoor?'checked':'')+'> Indoor-friendly only</label><label><input id="daily66-low" type="checkbox" '+(o.prefs.lowDemand?'checked':'')+'> Avoid physical activities</label></details></section>'}
function bank(items,o){let e=o.esc||escape,query=o.query.trim().toLowerCase(),a=items.filter(i=>i.qty>0&&i.name.toLowerCase().includes(query)&&(o.rarity==='All'||String(i.rarity)===o.rarity));a.sort((x,y)=>o.sort==='Name'?x.name.localeCompare(y.name):y.rarity-x.rarity||x.name.localeCompare(y.name));return '<div class="mc6-bank"><div class="mc6-bank-tools"><input id="invSearch" type="search" aria-label="Search bank" placeholder="Search bank…" value="'+e(o.query)+'"><select id="mc6-bank-rarity" aria-label="Filter rarity"><option value="All">All rarities</option>'+o.rarities.map((r,j)=>'<option value="'+j+'"'+(String(j)===o.rarity?' selected':'')+'>'+e(r)+'</option>').join('')+'</select><select id="mc6-bank-sort" aria-label="Sort bank">'+['Rarity','Name'].map(n=>'<option'+(o.sort===n?' selected':'')+'>'+n+'</option>').join('')+'</select></div><div class="mc6-bank-count">'+a.length+' stacks · '+e(o.gold)+' gp</div><div class="mc6-bank-grid">'+a.slice(0,o.limit).map(i=>'<button type="button" class="mc6-bank-item" data-item="'+e(i.name)+'" aria-label="'+e(i.name+', '+o.rarities[i.rarity]+', quantity '+i.qty)+'" style="--mc6-rarity:'+e(o.colors[i.rarity]||'#b9aa87')+'">'+i.icon()+'<span>'+e(i.name)+'</span><small>'+e(o.rarities[i.rarity])+'</small><b class="mc6-qty">'+e(i.qty)+'</b></button>').join('')+'</div>'+(!a.length?'<p class="mc6-hint">No matching items.</p>':'')+(a.length>o.limit?'<button type="button" id="mc6-bank-more">Show more ('+o.limit+'/'+a.length+')</button>':'')+'</div>'}
function history(entries,o){let e=o.esc||escape,out=[],prev=null;for(const x of entries.slice(0,o.limit)){let date=o.date(x.t);if(date!==prev){out.push('<div class="history-date">'+e(date)+'</div>');prev=date}let action=x.kind==='action',untimed=['sublime-glimpse','diagnostic-ritual'].includes(x.habit),label=action?(x.habit==='diagnostic-ritual'?'Clinical review':untimed?'Moment':x.habit?'Habit':x.partial?'Partial session':'Action'):x.kind==='quest'?'Quest complete':x.kind==='habitMilestone'?'Habit milestone':'Milestone',meta=action?[x.skill,untimed?'':Math.max(0,Number(x.minutes)||0)+' min',x.drop||'',x.supply?.name?'Gathered '+x.supply.count+' × '+x.supply.name:''].filter(Boolean).join(' · '):x.detail||'';out.push('<article class="mc6-history-entry">'+(action?icon(x.skill):w.irlNavMC4?.icon(x.kind==='quest'?'Quests':'Log')||'')+'<div><small>'+e(label)+' · '+e(o.time(x.t))+'</small><b>'+e(x.name)+'</b><span>'+e(meta)+'</span>'+(x.kind==='quest'&&x.record?.recovered?'<small>Recovered from final objective log</small>':'')+(x.kind==='quest'&&Number.isFinite(x.record?.qp)?'<small>+'+e(x.record.qp)+' QP · +'+e(x.record.gp)+' gp</small>':'')+(x.kind==='quest'?o.manuscript(x.name):'')+'</div>'+(action&&x.xp?'<strong>+'+e(o.fmt(x.xp))+' XP</strong>':'')+'</article>')}return out.join('')||'<p class="mc6-hint">No matching records yet.</p>'}
// MR1: a read-only daily overview. No additional reward or persistence path.
function today(o){
  const e=escape;
  if(!o.ready)return '<section class="mr1-today" aria-label="Today’s adventure"><h2>Today’s adventure</h2><p class="mc6-hint" role="status">Waiting for your shared character…</p></section>';
  const habits=Array.isArray(o.habits)?o.habits:[], daily=Array.isArray(o.daily)?o.daily:[], quests=Array.isArray(o.quests)?o.quests:[];
  const pending=quests.filter(q=>q&&!q.done&&!q.locked&&q.step).sort((a,b)=>Number(!!b.tracked)-Number(!!a.tracked)||Number(b.p>0)-Number(a.p>0));
  const card=(title,body,action,label)=>'<article class="mr1-card"><h3>'+e(title)+'</h3>'+body+'<button type="button" class="btn" data-mr1="'+action+'">'+e(label)+'</button></article>';
  const summary=(rows,empty)=>rows.length?'<ul>'+rows.map(r=>'<li>'+e(r.name)+(r.done?' <span class="green">✓</span>':'')+'</li>').join('')+'</ul>':'<p class="mc6-hint">'+e(empty)+'</p>';
  const completeCount=rows=>rows.filter(r=>r.done).length;
  return '<section class="mr1-today" aria-label="Today’s adventure"><div class="mr1-heading"><h2>Today’s adventure</h2><span>'+e(o.date)+'</span></div>'+
    card('Habits · '+completeCount(habits)+' / '+habits.length,summary(habits,'No assigned habits.'),'Habits','Open habits')+
    card('Daily challenges · '+completeCount(daily)+' / '+daily.length,summary(daily,'No challenges available.'),'Daily','Open challenges')+
    card('Next objective',pending.length?'<p><b>'+e(pending[0].name)+'</b></p><p>'+e(pending[0].step)+'</p><small>'+e(pending[0].skill||'')+(pending[0].minutes>0?' · '+e(pending[0].minutes)+' min':'')+'</small>':'<p class="mc6-hint">No active known objective. Explore your quest journal to begin.</p>','Quests','Open quest journal')+
    (o.recent?'<article class="mr1-card"><h3>Latest achievement</h3><p>'+e(o.recent.name)+'</p><small>'+e(o.recent.date||'')+'</small><button type="button" class="btn" data-mr1="Log">Open adventure log</button></article>':'')+
    '</section>';
}
// MR2: pure paginated keeper directory, no world traversal or reward calls.
function keepers(rows,query='',status='all',page=0){
 const needle=String(query||'').trim().toLowerCase(),size=8;
 const matched=rows.filter(q=>(status==='all'||(status==='new'?!q.known:status==='known'&&q.known))&&(!needle||[q.name,q.keeper,q.role,q.place,q.line,q.skill].some(s=>String(s||'').toLowerCase().includes(needle)))).sort((a,b)=>Number(!!b.tracked)-Number(!!a.tracked)||Number(!!b.known)-Number(!!a.known)||String(a.name).localeCompare(String(b.name)));
 const pages=Math.max(1,Math.ceil(matched.length/size));page=Math.max(0,Math.min(pages-1,Math.floor(Number(page)||0)));
 const e=escape,html=matched.slice(page*size,(page+1)*size).map(q=>'<article class="mr2-keeper"><div><small>'+e(q.keeper)+' · '+e(q.role)+'</small><h3>'+e(q.name)+'</h3><small>'+e(q.place)+(q.line?' · '+e(q.line):'')+'</small><p>'+e(q.skill)+' · '+e(q.minutes)+' min remaining · '+(q.tracked?'Tracked':q.known?'Accepted':'New')+'</p></div><button type="button" class="btn" data-mr2-quest="'+e(q.name)+'">'+(q.known?'Speak to keeper':'Meet keeper')+'</button></article>').join('')||'<p class="mc6-hint">No matching available quests.</p>';
 return {count:matched.length,pages,page,html};
}
// MR3: private read-only life timeline; no local persistence or reward writes.
const chronicleKinds=['All','Quests','Books','Habits','Reflections','Photos','Writing','Milestones','Activities'];
const chronicleDate=t=>typeof t==='string'&&Number.isFinite(Date.parse(t))?Date.parse(t):null;
function chronicleRows(history,receipts,books){
 const rows=new Map(),bookByQuest=new Map(books.map(b=>[b.quest,b]));
 const seenHabit=new Map();
 function add(r){if(!r.id||!r.name)return;const old=rows.get(r.id);if(!old||chronicleDate(r.t)!==null&&chronicleDate(old.t)===null)rows.set(r.id,r)}
 for(const r of receipts){add({...r,kind:r.note?'Reflections':'Habits'});if(r.habit&&chronicleDate(r.t)!==null){const k=r.habit+'|'+chronicleDate(r.t);seenHabit.set(k,(seenHabit.get(k)||0)+1)}}
 for(let i=0;i<history.length;i++){
  const h=history[i];if(!h||typeof h.name!=='string'||!h.name)continue;
  if(h.kind==='action'&&h.habit){const k=h.habit+'|'+chronicleDate(h.t),n=seenHabit.get(k)||0;if(n){seenHabit.set(k,n-1);continue}}
  const b=h.kind==='quest'?bookByQuest.get(h.name):null,kind=b?'Books':h.kind==='quest'?'Quests':h.kind==='action'?(h.habit?'Habits':'Activities'):'Milestones';
  const id=h.kind==='quest'?'quest:'+h.name:'history:'+i;
  add({id,kind,name:b?b.name:h.name,t:b?.t||h.t,detail:b?'Completed reading · '+h.name:h.kind==='action'?[h.skill,Number(h.minutes)>0?Number(h.minutes)+' min':'',Number(h.xp)>0?'+'+Number(h.xp)+' XP':'',h.partial?'Partial session':''].filter(Boolean).join(' · '):h.detail||'',quest:h.kind==='quest'?h.name:''});
 }
 for(const b of books)add({id:'quest:'+b.quest,kind:'Books',name:b.name,t:b.t,detail:'Completed reading · '+b.quest,quest:b.quest});
 return [...rows.values()];
}
async function chronicleArchive(store,type,offset,titles){
 if(!store?.owner||!store.client||!['Photos','Writing'].includes(type))throw Error('Archive unavailable');
 const photo=type==='Photos',table=photo?'photo_album':'writing_grimoire',columns=photo?'owner_id,id,quest_key,title,photographed_on,created_at':'owner_id,quest_key,updated_at',time=photo?'created_at':'updated_at';
 const start=Math.max(0,Math.floor(Number(offset)||0));
 const result=await store.client.from(table).select(columns).eq('owner_id',store.owner).order(time,{ascending:false}).order(photo?'id':'quest_key').range(start,start+19);
 if(result.error||!Array.isArray(result.data)||result.data.some(r=>!r||r.owner_id!==store.owner))throw Error('Archive unavailable');
 const rows=[];
 for(const r of result.data){
  const title=titles.get(r.quest_key);if(!title)continue;
  if(photo&&!/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/.test(r.id))continue;
  rows.push({id:(photo?'photo:':'writing:')+(photo?r.id:r.quest_key),kind:type,name:photo?(r.title||title):title,t:r[time],detail:photo?(r.photographed_on?'Taken '+r.photographed_on+' · ':'')+'Saved to '+title:'Last saved in the Grimoire',quest:title,photo:photo?r.id:''});
 }
 return {rows,offset:start+result.data.length,more:result.data.length===20};
}
function chroniclePage(rows,o={}){
 const filter=chronicleKinds.includes(o.kind)?o.kind:'All',needle=String(o.query||'').trim().toLowerCase(),month=String(o.month||''),size=12;
 const day=r=>typeof o.day==='function'?o.day(r.t):String(r.t||'').slice(0,10);
 const all=[...new Map(rows.filter(r=>r?.id&&r.name).map(r=>[r.id,r])).values()];
 const matches=all.filter(r=>(filter==='All'||r.kind===filter||filter==='Habits'&&r.kind==='Reflections')&&(!month||day(r).slice(0,7)===month)&&(!needle||[r.name,r.detail,r.kind,r.quest].some(v=>String(v||'').toLowerCase().includes(needle)))).sort((a,b)=>(chronicleDate(b.t)??-Infinity)-(chronicleDate(a.t)??-Infinity)||String(a.id).localeCompare(String(b.id)));
 const pages=Math.max(1,Math.ceil(matches.length/size)),page=Math.max(0,Math.min(pages-1,Math.floor(Number(o.page)||0)));
 let last=null,html='';
 for(const r of matches.slice(page*size,(page+1)*size)){
  const key=day(r)||'unknown';
  if(key!==last){last=key;html+='<h3 class="mr3-date">'+escape(chronicleDate(r.t)===null?'Date not retained':o.date?o.date(r.t):key)+'</h3>'}
  const actions=r.kind==='Photos'?'<button type="button" class="btn" data-mr3-preview="'+escape(r.photo)+'">Show thumbnail</button><button type="button" class="btn" data-mr3-open="'+escape(r.id)+'">Open album</button>':r.kind==='Writing'?'<button type="button" class="btn" data-mr3-open="'+escape(r.id)+'">Read writing</button>':r.quest&&o.evidence?o.evidence(r.quest):'';
  html+='<article class="mr3-entry"><small>'+escape(r.kind)+'</small><h4>'+escape(r.name)+'</h4><p>'+escape(r.detail||'')+'</p>'+(r.note?'<details><summary>Read private reflection</summary><p>'+escape(r.note)+'</p></details>':'')+(actions?'<div class="mr3-actions">'+actions+'</div>':'')+'</article>';
 }
 return {html:html||'<p class="mc6-hint">No matching recorded memories.</p>',count:matches.length,page,pages};
}
// MR4: projection of the canonical skill thresholds and retained award records.
const masteryLevels=[10,25,50,75,99],masteryRanks=['Novice','Initiate','Apprentice','Adept','Expert','Master'];
const positive=n=>Number.isFinite(Number(n))?Math.max(0,Number(n)):0;
function mastery(skill,level,xp,thresholds){
 const l=Math.max(1,Math.min(99,Math.floor(positive(level)||1))),x=positive(xp),next=masteryLevels.find(n=>n>l),from=masteryLevels.filter(n=>n<=l).at(-1)||1;
 return {skill,level:l,xp:x,rank:masteryRanks[masteryLevels.filter(n=>n<=l).length],nextLevel:l===99?null:l+1,nextLevelXP:l===99?0:Math.max(0,positive(thresholds[l+1])-x),nextMilestone:next||null,milestoneXP:next?Math.max(0,positive(thresholds[next])-x):0,progress:next?pct(x-positive(thresholds[from]),positive(thresholds[next])-positive(thresholds[from])):100};
}
function recordedXP(log,skill,days,now,dayOf){
 days=Number(days)===30?30:7;const dayKey=dayOf(now),start=new Date(dayKey+'T12:00:00Z');start.setUTCDate(start.getUTCDate()-days+1);
 const buckets=Array.from({length:days},(_,i)=>{const d=new Date(start);d.setUTCDate(d.getUTCDate()+i);return {day:d.toISOString().slice(0,10),xp:0}});
 const byDay=new Map(buckets.map(b=>[b.day,b])),recent=[];
 for(const r of log||[]){
  if(!r||r.k!==skill||!Number.isFinite(Number(r.xp))||Number(r.xp)<=0||typeof r.t!=='string'||!Number.isFinite(Date.parse(r.t))||Date.parse(r.t)>now.getTime())continue;
  const key=dayOf(new Date(r.t)),bucket=byDay.get(key);if(!bucket)continue;
  bucket.xp+=Number(r.xp);recent.push({name:r.name||'Recorded activity',t:r.t,xp:Number(r.xp)});
 }
 recent.sort((a,b)=>Date.parse(b.t)-Date.parse(a.t));
 return {buckets,total:buckets.reduce((n,b)=>n+b.xp,0),count:recent.length,recent:recent.slice(0,8)};
}
function masteryDetail(m,opts={}){
 const e=escape,fmt=opts.fmt||String,next=m.nextMilestone;
 const milestones=masteryLevels.map(n=>'<span class="'+(m.level>=n?'earned':n===next?'next':'')+'">'+n+'</span>').join('');
 return '<section class="mr4-mastery"><div class="row"><b>'+e(m.rank)+' · '+e(m.skill)+'</b><small>'+e(m.level===99?'Mastered':'Level '+m.level)+'</small></div><div class="mr4-milestones" aria-label="Mastery milestones">'+milestones+'</div>'+meter(m.progress,100)+'<p class="tiny">'+(next?e(fmt(m.milestoneXP))+' XP to level '+next+' milestone':'All mastery milestones reached')+'</p>'+(opts.cape?'<p class="tiny">'+e(opts.cape)+'</p>':'')+(opts.hideButton?'':'<button type="button" class="btn" data-mr4-detail="'+e(m.skill)+'">Mastery &amp; XP history</button>')+'</section>';
}
function masteryOverview(models,o={}){
 const e=escape,fmt=o.fmt||String,all=models.slice().sort((a,b)=>b.level-a.level||b.xp-a.xp||a.skill.localeCompare(b.skill));
 const max=all.filter(m=>m.level===99).length,levels=all.reduce((n,m)=>n+m.level,0),xp=all.reduce((n,m)=>n+m.xp,0);
 return '<div class="mr4-summary"><div><small>Total level</small><b>'+e(fmt(levels))+' / '+(99*all.length)+'</b></div><div><small>Total XP</small><b>'+e(fmt(xp))+'</b></div><div><small>Mastered skills</small><b>'+max+' / '+all.length+'</b></div></div><div class="mr4-skill-list">'+all.map(m=>'<button type="button" class="mr4-skill" data-mr4-detail="'+e(m.skill)+'">'+icon(m.skill)+'<span><b>'+e(m.skill)+'</b><small>'+e(m.rank)+' · '+e(fmt(m.xp))+' XP</small>'+meter(m.progress,100)+'</span><strong>'+m.level+'</strong></button>').join('')+'</div>';
}
function masteryHistory(m,recorded,days,o={}){
 const e=escape,fmt=o.fmt||String,peak=Math.max(1,...recorded.buckets.map(b=>b.xp));
 const bars=recorded.buckets.map(b=>'<span class="mr4-bar" title="'+e(b.day+' · '+fmt(b.xp)+' recorded XP')+'"><i style="height:'+Math.max(0,Math.min(100,b.xp/peak*100))+'%"></i></span>').join('');
 return '<div class="mr4-summary"><div><small>Current XP</small><b>'+e(fmt(m.xp))+'</b></div><div><small>Next level</small><b>'+(m.nextLevel?e(fmt(m.nextLevelXP))+' XP':'Maxed')+'</b></div><div><small>Recorded XP · '+days+'d</small><b>'+e(fmt(recorded.total))+'</b></div></div><div class="mr4-chart" role="img" aria-label="'+e(recorded.total+' recorded XP across '+days+' days')+'">'+bars+'</div><div class="row tiny"><span>'+e(recorded.buckets[0]?.day||'')+'</span><span>'+e(recorded.buckets.at(-1)?.day||'')+'</span></div><p class="tiny">Retained activity awards only. Quest completion bonuses, recovered receipts and older discarded logs may be absent. Zero means no retained award, not necessarily no activity.</p><h3>Recent recorded awards</h3>'+ (recorded.recent.map(r=>'<article class="mr4-award"><div><b>'+e(r.name)+'</b><small>'+e(o.time?o.time(r.t):r.t)+'</small></div><strong>+'+e(fmt(r.xp))+' XP</strong></article>').join('')||'<p class="mc6-hint">No retained awards for this period.</p>');
}
function progressionGoals(diaries,regions,titles,o={}){
 const e=escape,fmt=o.fmt||String;
 return '<h3>Achievement titles</h3>'+(titles.length?titles.map(t=>'<article class="mr4-award"><div><b>'+e(t.name)+'</b><small>'+e(t.detail||'Earned')+'</small></div><span class="green">Earned</span></article>').join(''):'<p class="mc6-hint">No recorded titles yet.</p>')+'<h3>Achievement diary · '+diaries.filter(d=>d.earned).length+' / '+diaries.length+'</h3>'+diaries.slice().sort((a,b)=>Number(a.earned)-Number(b.earned)).map(d=>'<article class="mr4-goal"><b>'+e(d.name)+'</b><p>'+e(d.detail)+'</p>'+meter(d.earned?d.target:d.value,d.target)+'<small>'+(d.earned?'Earned':e(fmt(Math.min(d.value,d.target)))+' / '+e(fmt(d.target)))+'</small></article>').join('')+'<h3>Region rewards</h3>'+regions.map(r=>'<article class="mr4-goal"><div class="row"><b>'+e(r.name)+'</b><small>'+ (r.open?'Unlocked':'Locked')+'</small></div><p>'+e(r.requirements)+'</p>'+(r.reward?'<small>'+e(r.open?'Unlock reward: ':'Reward on unlock: ')+e(r.reward)+'</small>':'')+'</article>').join('');
}
w.irlProgressMC6={questCard,pct,group,journal,daily,bank,history,today,keepers,chronicleKinds,chronicleRows,chronicleArchive,chroniclePage,mastery,recordedXP,masteryDetail,masteryOverview,masteryHistory,progressionGoals};
})(window);
