-- FC3: companion-only combat stat snapshot, backward-compatible RPC.
alter table fc2_private.encounters add column if not exists profile jsonb;
alter table fc2_private.encounters drop constraint if exists encounters_hp_check;
alter table fc2_private.encounters add constraint encounters_hp_check check(hp between 0 and 200);
alter table fc2_private.encounters drop constraint if exists encounters_stamina_check;
alter table fc2_private.encounters alter column stamina type numeric(5,2);
alter table fc2_private.encounters add constraint encounters_stamina_check check(stamina between 0 and 12);
create or replace function fc2_private.skins() returns jsonb language sql immutable set search_path='' as $fc$
select $json${"base-male":{"id":"base-male","name":"Base Male","style":"unarmed","weapon":null,"boosts":{},"perk":null,"unlock":{"type":"starter"}},"ice-wolf":{"id":"ice-wolf","name":"Ice Wolf","style":"unarmed","weapon":null,"boosts":{"damage":0.04,"defence":0.04},"perk":"swiftstep","unlock":{"type":"shop","priceGP":1200,"label":"Purchase in the Skin Shop for 1,200 gp"}},"ice-warrior":{"id":"ice-warrior","name":"Ice Warrior","style":"sword","weapon":"Frostblade","boosts":{"hp":0.06,"defence":0.1,"damage":0.05},"perk":"frostbound","unlock":{"type":"boss","id":"frostpine-boss","label":"Defeat Vargath, the Winter King in Frostpine"}},"cybernetic-samurai":{"id":"cybernetic-samurai","name":"Cybernetic Samurai","style":"sword","weapon":"Cybernetic Katana","boosts":{"damage":0.05,"precision":0.04},"perk":"duelist","unlock":{"type":"shop","priceGP":1500,"label":"Purchase in the Skin Shop for 1,500 gp"}},"lebanese-warrior":{"id":"lebanese-warrior","name":"Lebanese Warrior","style":"sword","weapon":"Cedar Scimitar","boosts":{"damage":0.04,"defence":0.06},"perk":null,"unlock":{"type":"shop","priceGP":1500,"label":"Purchase in the Skin Shop for 1,500 gp"}},"crystalor":{"id":"crystalor","name":"Crystalor","style":"sword","weapon":"Crystal Greatsword","boosts":{"defence":0.06,"hp":0.04},"perk":null,"unlock":{"type":"shop","priceGP":2400,"label":"Purchase in the Skin Shop for 2,400 gp"}}}$json$::jsonb
$fc$;
revoke all on function fc2_private.skins() from public, anon, authenticated;
create or replace function fc2_private.owns_skin(s jsonb,id text) returns boolean language plpgsql immutable set search_path='' as $fc$
declare r jsonb:=fc2_private.skins()->id; price text; entry jsonb;
begin
 if id='base-male' then return true;end if;
 if r is null then return false;end if;
 if r#>>'{unlock,type}'='boss' then return coalesce(s#>array['bossVictories',r#>>'{unlock,id}']='true'::jsonb,false);end if;
 if r#>>'{unlock,type}'='shop' then
  price:=r#>>'{unlock,priceGP}'; entry:=s#>array['companionSkinsV1','purchases',id,'paidGP'];
  return coalesce(s#>'{companionSkinsV1,version}'='1'::jsonb and jsonb_typeof(entry)='number' and entry=to_jsonb(price::integer),false);
 end if;
 return false;
end $fc$;
revoke all on function fc2_private.owns_skin(jsonb,text) from public, anon, authenticated;
create or replace function fc2_private.skill_level(s jsonb,k text) returns integer language plpgsql immutable set search_path='' as $fc$
declare x numeric:=0;n integer;raw jsonb:=s#>array['xp',k];
begin
 if jsonb_typeof(raw)='number' then x:=least(1000000000,greatest(0,(raw#>>'{}')::numeric));end if;
 for n in reverse 98..1 loop
  if x>=round(100*n+7*n*n+.025*n*n*n) then return n+1;end if;
 end loop;
 return 1;
end $fc$;
revoke all on function fc2_private.skill_level(jsonb,text) from public, anon, authenticated;
create or replace function fc2_private.combat_profile(s jsonb,id text) returns jsonb language plpgsql immutable set search_path='' as $fc$
declare r jsonb; b jsonb; a integer; st integer; hp integer; df integer; ag integer; sl integer; dmg numeric; dodge numeric; guard numeric; ward numeric; rip numeric; sta numeric;
begin
 if id is null then return null;end if;
 if not fc2_private.owns_skin(s,id) then raise exception 'skin locked or unsupported' using errcode='42501';end if;
 r:=fc2_private.skins()->id;b:=r->'boosts';
 a:=fc2_private.skill_level(s,'Attack'); st:=fc2_private.skill_level(s,'Strength'); hp:=fc2_private.skill_level(s,'Hitpoints');df:=fc2_private.skill_level(s,'Defence');ag:=fc2_private.skill_level(s,'Agility');sl:=fc2_private.skill_level(s,'Slayer');
 dmg:=(1+least(.15,coalesce((b->>'damage')::numeric,0)))*(1+least(.15,(sl-1)*.0015));
 dodge:=case when r->>'perk'='swiftstep' then .10 else 0 end; guard:=case when r->>'perk'='frostbound' then .10 else 0 end;
 ward:=case when r->>'perk'='frostbound' then .25 else 0 end; rip:=case when r->>'perk'='duelist' then .08 else 0 end;sta:=case when r->>'perk'='swiftstep' then .05 else 0 end;
 return jsonb_build_object('version',1,'skinId',id,'name',r->>'name','style',r->>'style','weapon',r->'weapon','perk',r->'perk',
 'maxHp',round((80+floor((hp-1)*.8))*(1+least(.10,coalesce((b->>'hp')::numeric,0))))::integer,
 'maxStamina',round((6+(ag-1)*.04)*(1+sta),2),'evadeCost',round(2*(1-dodge),2),'regen',round(1+sta,2),
 'light',round((9+(st-1)*.15)*dmg,2),'heavy',round((19+(st-1)*.30)*dmg,2),'riposte',round((24+(st-1)*.35)*dmg*(1+rip),2),
 'accuracy',least(.99,(.90+(a-1)*.0008)*(1+least(.12,coalesce((b->>'precision')::numeric,0)))),
 'mitigation',1-(1-least(.35,(df-1)*.004))*(1-least(.15,coalesce((b->>'defence')::numeric,0))),
 'guardBonus',guard,'ward',ward,'levels',jsonb_build_object('Attack',a,'Strength',st,'Defence',df,'Hitpoints',hp,'Agility',ag,'Slayer',sl));
end $fc$;
revoke all on function fc2_private.combat_profile(jsonb,text) from public, anon, authenticated;
create or replace function fc2_private.project(r fc2_private.encounters,e jsonb) returns jsonb language sql stable set search_path='' as $fc$
select case when r.session_id is null then null else jsonb_build_object(
 'session',r.session_id,'revision',r.revision,'id',r.creature_id,'turn',r.turn,'hp',r.hp,'enemyHp',r.enemy_hp,'maxHp',(e->>'hp')::int,'stamina',r.stamina,'opening',r.opening,'status',r.status,'expiresAt',r.expires_at,'notes',r.notes,'profile',r.profile,
 'intent',case when r.status='active' then (case when e->>'boss'='true' and r.enemy_hp*2 <= (e->>'hp')::int then e->'phase' else e->'pattern' end)->>((r.turn+r.seed)%5) else null end,
 'phase',case when e->>'boss'='true' and r.enemy_hp*2 <= (e->>'hp')::int then 2 else 1 end) end
$fc$;
create or replace function fc2_private.command(p_op text,p_creature text,p_session uuid,p_revision integer,p_request uuid,p_action text) returns jsonb
language plpgsql security definer set search_path='' as $fc$
declare u uuid:=auth.uid(); s jsonb; r fc2_private.encounters; e jsonb; rows jsonb; i text; cost numeric; hit integer:=0; hurt integer:=0; turn_notes jsonb:='[]'; profile_new jsonb; profiles jsonb; now_at timestamptz:=clock_timestamp();
begin
 if u is null then raise exception 'authentication required' using errcode='42501'; end if;
 if p_op is null or p_op not in ('list','start','act') then raise exception 'invalid operation'; end if;
 -- Single serialization point even when an owner has no encounter row yet.
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(u::text,20261207));
 select state into s from public.adventurers where user_id=u and season=15;
 if s is null then raise exception 'account unavailable'; end if;
 select * into r from fc2_private.encounters where owner_id=u for update;
 if r.status='active' and r.expires_at<=now_at then
  update fc2_private.encounters set status='retreated',revision=revision+1,notes=jsonb_build_array('Encounter expired.') where owner_id=u returning * into r;
 end if;
 select value into e from jsonb_array_elements(fc2_private.catalogue()) where value->>'id'=r.creature_id;
 if p_op='list' then
  select jsonb_agg((v-'pattern'-'phase'-'quests')||jsonb_build_object('allowed',fc2_private.gate(s,v),'loreDone',(select count(*) from jsonb_array_elements_text(v->'quests') q where coalesce(s#>>array['quests',q],'')~'^[1-9][0-9]{0,8}$'),'reviewed',coalesce(s#>array['chronicle66','reviewed',v->>'gate']='true'::jsonb,false),'won',coalesce(s#>array['bossVictories',v->>'id']='true'::jsonb,false) or coalesce(s#>array['combatV56','claims',v->>'id']='true'::jsonb,false))) into rows from jsonb_array_elements(fc2_private.catalogue()) v;
  select jsonb_agg(fc2_private.combat_profile(s,k)) into profiles from jsonb_object_keys(fc2_private.skins()) k where fc2_private.owns_skin(s,k);
  return jsonb_build_object('encounter',fc2_private.project(r,e),'opponents',rows,'profiles',profiles);
 end if;
 if p_request is null or p_revision is null then raise exception 'missing request or revision'; end if;
 if r.last_request=p_request then return jsonb_build_object('encounter',fc2_private.project(r,e),'replayed',true); end if;
 if p_revision<>coalesce(r.revision,0) or p_session is distinct from r.session_id then return jsonb_build_object('encounter',fc2_private.project(r,e),'conflict',true); end if;
 if p_op='start' then
  if r.status='active' then raise exception 'resume or retreat from the active encounter'; end if;
  select value into e from jsonb_array_elements(fc2_private.catalogue()) where value->>'id'=p_creature;
  if e is null or not fc2_private.gate(s,e) then raise exception 'encounter locked' using errcode='42501'; end if;
  profile_new:=fc2_private.combat_profile(s,p_action);
  insert into fc2_private.encounters(owner_id,session_id,revision,creature_id,seed,turn,hp,enemy_hp,stamina,opening,status,expires_at,last_request,last_action,notes,profile) values(u,gen_random_uuid(),coalesce(r.revision,0)+1,p_creature,floor(random()*5)::integer,0,coalesce((profile_new->>'maxHp')::integer,80),(e->>'hp')::int,coalesce((profile_new->>'maxStamina')::numeric,6),false,'active',now_at+interval '24 hours',p_request,'start',jsonb_build_array('The opponent enters the arena.'),profile_new)
  on conflict(owner_id) do update set session_id=excluded.session_id,revision=excluded.revision,creature_id=excluded.creature_id,seed=excluded.seed,turn=0,hp=excluded.hp,enemy_hp=excluded.enemy_hp,stamina=excluded.stamina,profile=excluded.profile,opening=false,status='active',expires_at=excluded.expires_at,last_request=excluded.last_request,last_action='start',notes=excluded.notes returning * into r;
 else
  if r.status is distinct from 'active' or e is null then raise exception 'no active encounter'; end if;
  if p_action is null or p_action not in ('light','heavy','guard','evade','riposte','rest','retreat') then raise exception 'invalid action'; end if;
  if p_action='retreat' then r.status:='retreated'; turn_notes:=jsonb_build_array('You leave the arena.');
  else
   if not fc2_private.gate(s,e) then raise exception 'encounter no longer eligible'; end if;
   i:=fc2_private.project(r,e)->>'intent'; cost:=case p_action when 'heavy' then 3 when 'evade' then coalesce((r.profile->>'evadeCost')::numeric,2) when 'riposte' then 2 else 0 end;
   if cost>r.stamina or (p_action='riposte' and not r.opening) then raise exception 'action unavailable'; end if;
   r.opening:=false; r.stamina:=r.stamina-cost; r.turn:=r.turn+1;
   hit:=case p_action when 'light' then round(coalesce((r.profile->>'light')::numeric,9)) when 'heavy' then round(coalesce((r.profile->>'heavy')::numeric,19)) when 'riposte' then round(coalesce((r.profile->>'riposte')::numeric,24)) else 0 end;
   if hit>0 and r.profile is not null and (('x'||substr(md5(r.session_id::text||':'||r.turn::text),1,6))::bit(24)::int)/16777216.0 > (r.profile->>'accuracy')::numeric then hit:=greatest(1,round(hit*.60));turn_notes:=turn_notes||jsonb_build_array('Glancing blow.');end if;
   if p_action='rest' then r.stamina:=r.stamina+3; end if;
   if i='guard' and hit>0 then if p_action in ('heavy','riposte') then r.opening:=true;turn_notes:=turn_notes||jsonb_build_array('Enemy guard broken.');else hit:=least(hit,greatest(1,round(hit/3.0))); end if; end if;
   if i='recover' and hit>0 then hit:=hit+4; end if;
   if hit>0 then turn_notes:=turn_notes||jsonb_build_array('You deal '||hit||' damage.'); end if;
   r.enemy_hp:=greatest(0,r.enemy_hp-hit);
   if r.enemy_hp=0 then r.status:='victory';turn_notes:=turn_notes||jsonb_build_array('Victory. No rewards in FC2.');
   else
    hurt:=case i when 'strike' then (e->>'power')::int when 'heavy' then (e->>'power')::int+7 when 'feint' then (e->>'power')::int-2 else 0 end;
    if p_action='evade' and i<>'feint' and hurt>0 then hurt:=0;r.opening:=true;turn_notes:=turn_notes||jsonb_build_array('Clean evade. Riposte ready.');
    elsif p_action='guard' and hurt>0 then hurt:=ceil(hurt*case when i='heavy' then .45 else .25 end);if i<>'heavy' then r.opening:=true;end if;
    elsif p_action='evade' and i='feint' then turn_notes:=turn_notes||jsonb_build_array('The feint catches your evade.');end if;
    if hurt>0 and r.profile is not null then
     hurt:=greatest(1,round(hurt*(1-(r.profile->>'mitigation')::numeric)*(case when p_action='guard' then 1-(r.profile->>'guardBonus')::numeric else 1 end)*(case when e->>'gate'='frostpine' and i='heavy' then 1-(r.profile->>'ward')::numeric else 1 end)));
    end if;
    r.hp:=greatest(0,r.hp-hurt);if hurt>0 then turn_notes:=turn_notes||jsonb_build_array('You take '||hurt||' damage.');end if;
    if r.hp=0 then r.status:='defeat';elsif r.turn>=30 then r.status:='draw';end if;
   end if;
   r.stamina:=least(coalesce((r.profile->>'maxStamina')::numeric,6),r.stamina+coalesce((r.profile->>'regen')::numeric,1));
  end if;
  update fc2_private.encounters set revision=r.revision+1,turn=r.turn,hp=r.hp,enemy_hp=r.enemy_hp,stamina=r.stamina,opening=r.opening,status=r.status,last_request=p_request,last_action=p_action,notes=turn_notes where owner_id=u returning * into r;
 end if;
 return jsonb_build_object('encounter',fc2_private.project(r,e));
end $fc$;
