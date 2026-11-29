/* v61: model identity, calibrated presentation timeline and smooth movement. */
(function(w){'use strict';
const shapes={boar:['field-wild-boar'],scarecrow:['field-scarecrow','scarecrow','skeleton'],slime:['slime','blob'],golem:['golem','golem2','yeti'],imp:['demon'],rat:['rat','wolf'],wicker:['field-forest-treant','treant','scarecrow','skeleton'],rogue:['ranger','skeleton'],mimic:['field-mimic'],mage:['wizard','ghost'],wolf:['wolf'],spider:['spider'],ghost:['ghost','skeleton'],treant:['field-forest-treant','treant','plant','golem'],fish:['fish','shark'],pirate:['skeleton','ranger'],crab:['field-crab','crab','spider'],serpent:['serpent','centipede','dragon'],leech:['leech','centipede'],fungus:['mushroom','mushroom2'],elemental:['golem2','golem','blue-demon'],knight:['knight','warrior'],gargoyle:['field-gargoyle','gargoyle','dragon','demon'],archer:['ranger'],automaton:['automaton','golem2','golem'],stag:['deer'],fox:['fox'],dragon:['dragon','dragon2'],bloom:['plant','mushroom'],hornet:['wasp']};
const overrides={
 'alderwick-2':['field-bog-monster'],
 'market-1':['field-mimic'],
 'market-2':['field-merchant'],
 'eastmere-0':['field-deep-lurker','fish'],
 'barleyfield-0':['field-horned-demon','demon'],
 'brickwright-0':['field-lava-brute','demon'],
 'briarwood-2':['field-antler-wraith','ghost'],
 'brickwright-2':['field-stone-golem','golem2'],'alderstone':['field-stone-golem','golem2','golem','yeti'],'barleyfield-boss':['field-scarecrow','scarecrow','skeleton'],'market-boss':['field-mimic'],'briarwood-boss':['field-treant','treant','plant','golem2'],'eastmere-boss':['serpent','centipede','dragon'],'mossfen-boss':['mushroom2','mushroom'],'frostpine-boss':['knight','warrior'],'greywatch-boss':['knight','skeleton'],'brickwright-boss':['automaton','golem2'],'amber-boss':['deer'],'crown-boss':['dragon2','dragon'],'tide-boss':['skeleton','knight'],'verdant-boss':['plant','mushroom2'],'brickwright-1':['spider'],'amber-1':['field-antler-wraith','treant','plant','golem'],'crown-1':['golem2','golem']};
const exact={pig:false,yeti:false,blob:false};
function candidates(d){return overrides[d.id]||shapes[d.shape]||[]}
function choose(d,available){let a=candidates(d),id=a.find(n=>available.has(n));return id?{id,preferred:id===a[0]&&exact[id]!==false}:null}
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
function timing(type,action,cooldown=.92){let base=type==='bow'?{wind:.50,travel:.24,total:1.04}:type==='staff'?{wind:.55,travel:.28,total:1.18}:type==='axe'?{wind:.53,travel:0,total:1.38}:type==='dagger'?{wind:.24,travel:0,total:.62}:{wind:.34,travel:0,total:.92};let m=action==='heavy'?1.42:action==='special'?1.22:1,total=Math.max(cooldown*m,base.total*m),release=base.wind*m,contact=release+base.travel;return {type,action,release,contact,total};}
function advance(p,dt){if(!p||p.cancelled||p.done)return [];let old=p.elapsed||0;p.elapsed=old+Math.max(0,dt);let events=[];if(!p.released&&p.elapsed>=p.release){p.released=true;events.push('release')}if(!p.impacted&&p.elapsed>=p.contact){p.impacted=true;events.push('impact')}if(p.elapsed>=p.total){p.done=true;events.push('end')}return events}
function angle(a,b,dt){return a+Math.atan2(Math.sin(b-a),Math.cos(b-a))*(1-Math.exp(-Math.max(0,dt)*13))}
function clipRoles(clips){let choose=(...rs)=>{for(let r of rs){let c=clips.find(c=>r.test(c.name));if(c)return c}return null};return {idle:choose(/idle|stand|breath|hover/i)||clips[0],walk:choose(/walk|swim|crawl|fly|run|move|gallop/i),run:choose(/run|gallop|sprint/i),attack:choose(/attack|slash|punch|bite|snap|cast|strike|shoot|gore|lunge/i),hit:choose(/hit|hurt|damage|flinch|react/i),death:choose(/death|die|dead/i),guard:choose(/block|guard|defend/i)}}
function rendererPose(e){return e.dead?'death':e.state==='windup'?'attack':e.hit>0?'hit':e.state==='patrol'||e.state==='chase'||e.state==='recover'&&e.moving61?'walk':'idle'}
w.irlCreature61={shapes,overrides,candidates,choose,timing,advance,angle,clipRoles,rendererPose,clamp};
})(window);
