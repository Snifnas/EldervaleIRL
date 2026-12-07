-- FC5: first-win canonical rewards, private immutable receipt, no combat XP.
alter table fc2_private.encounters add column if not exists reward jsonb;
create table if not exists fc2_private.first_wins(
 owner_id uuid not null references auth.users(id) on delete cascade,
 creature_id text not null, session_id uuid not null unique,
 receipt jsonb not null, created_at timestamptz not null default clock_timestamp(),
 primary key(owner_id,creature_id)
);
alter table fc2_private.first_wins enable row level security;
revoke all on fc2_private.first_wins from public, anon, authenticated;
create or replace function fc2_private.obj(v jsonb) returns jsonb language sql immutable set search_path='' as $fc$
 select case when jsonb_typeof(v)='object' then v else '{}'::jsonb end
$fc$;
create or replace function fc2_private.arr(v jsonb) returns jsonb language sql immutable set search_path='' as $fc$
 select case when jsonb_typeof(v)='array' then v else '[]'::jsonb end
$fc$;
create or replace function fc2_private.num(v jsonb) returns numeric language sql immutable set search_path='' as $fc$
 select case when jsonb_typeof(v)='number' then greatest(0,floor((v#>>'{}')::numeric)) else 0 end
$fc$;
create or replace function fc2_private.legacy_won(s jsonb,e jsonb) returns boolean language sql immutable set search_path='' as $fc$
 select coalesce(s#>array['combatV56','claims',e->>'id']='true'::jsonb,false)
 or fc2_private.num(s#>array['combatV56','kills',e->>'id'])>0
 or coalesce(s#>array['bossVictories',e->>'id']='true'::jsonb,false)
 or jsonb_typeof(s#>array['milestones','combat:'||(e->>'id')])='object' is true
 or ((e->>'id')='alderstone' and jsonb_typeof(s#>'{milestones,boss:alderstone}')='object' is true)
 or fc2_private.num(s#>array['inventory',e->>'reward'])>0
 or fc2_private.arr(s->'collection') ? (e->>'reward')
$fc$;
create or replace function fc2_private.reward_gp(e jsonb) returns integer language sql immutable set search_path='' as $fc$
 select case when e->>'id'='alderstone' then 180 when e->>'boss'='true' then 100+12*(e->>'level')::integer else 8+2*(e->>'level')::integer end
$fc$;
revoke all on function fc2_private.obj(jsonb),fc2_private.arr(jsonb),fc2_private.num(jsonb),fc2_private.legacy_won(jsonb,jsonb),fc2_private.reward_gp(jsonb) from public,anon,authenticated;
create or replace function fc2_private.claim_first_win(u uuid,r fc2_private.encounters,e jsonb) returns jsonb
language plpgsql security invoker set search_path='' as $fc$
declare s jsonb; c jsonb; i text:=e->>'id'; item text:=e->>'reward'; gp integer:=fc2_private.reward_gp(e); receipt jsonb; stamp timestamptz:=clock_timestamp(); inv jsonb; coll jsonb; ms jsonb; rec jsonb; old_claim boolean; unlock_skin text;
begin
 if auth.uid() is distinct from u or u is null or r.owner_id is distinct from u or r.status<>'victory' or r.enemy_hp<>0 or i is distinct from r.creature_id then raise exception 'invalid victory' using errcode='42501';end if;
 select state into s from public.adventurers where user_id=u and season=15 for update;
 if s is null or not fc2_private.gate(s,e) then raise exception 'victory no longer eligible';end if;
 old_claim:=fc2_private.legacy_won(s,e) or exists(select 1 from fc2_private.first_wins where owner_id=u and creature_id=i);
 if old_claim then
  receipt:=jsonb_build_object('first',false,'coins',0,'item',null,'skin',null,'xp',0,'reason','Previously defeated; rematch yields no rewards.');
  insert into fc2_private.first_wins(owner_id,creature_id,session_id,receipt) values(u,i,r.session_id,receipt) on conflict(owner_id,creature_id) do nothing;
  return receipt;
 end if;
 if fc2_private.num(s->'coins')>9007199254740991-gp then raise exception 'invalid gold balance';end if;
 unlock_skin:=case when i='frostpine-boss' then 'ice-warrior' else null end;
 receipt:=jsonb_build_object('first',true,'coins',gp,'item',item,'skin',unlock_skin,'xp',0,'session',r.session_id,'at',stamp);
 insert into fc2_private.first_wins(owner_id,creature_id,session_id,receipt) values(u,i,r.session_id,receipt);
 inv:=fc2_private.obj(s->'inventory');inv:=jsonb_set(inv,array[item],to_jsonb(fc2_private.num(inv->item)+1),true);
 coll:=fc2_private.arr(s->'collection');if not coll ? item then coll:=coll||jsonb_build_array(item);end if;
 c:=fc2_private.obj(s->'combatV56');
 c:=jsonb_set(c,'{kills}',fc2_private.obj(c->'kills')||jsonb_build_object(i,1),true);
 c:=jsonb_set(c,'{claims}',fc2_private.obj(c->'claims')||jsonb_build_object(i,true),true);
 c:=jsonb_set(c,'{seen}',fc2_private.obj(c->'seen')||jsonb_build_object(i,true),true);
 c:=jsonb_set(c,'{studied}',fc2_private.obj(c->'studied')||jsonb_build_object(i,true),true);
 c:=jsonb_set(c,'{lootFound}',fc2_private.obj(c->'lootFound')||jsonb_build_object(i,fc2_private.obj(c#>array['lootFound',i])||jsonb_build_object(item,1)),true);
 rec:=jsonb_build_object('id','fc5-'||r.session_id::text,'def',i,'name',e->>'name','gate',e->>'gate','mode','Companion','t',stamp,'duration',0,'damage',greatest(0,coalesce((r.profile->>'maxHp')::integer,80)-r.hp),'food',0,'coins',gp,'loot',jsonb_build_array(jsonb_build_array(item,1)),'first',true,'rare',false,'practice',false,'legend',null,'mastery',false);
 c:=jsonb_set(c,'{ledger}',jsonb_build_array(rec)||fc2_private.arr(c->'ledger'),true);
 s:=s||jsonb_build_object('coins',fc2_private.num(s->'coins')+gp,'inventory',inv,'collection',coll,'combatV56',c);
 if e->>'boss'='true' then s:=s||jsonb_build_object('bossVictories',fc2_private.obj(s->'bossVictories')||jsonb_build_object(i,true));end if;
 update public.adventurers set state=s,updated_at=greatest(clock_timestamp(),updated_at+interval '1 millisecond') where user_id=u;
 return receipt;
end $fc$;
revoke all on function fc2_private.claim_first_win(uuid,fc2_private.encounters,jsonb) from public,anon,authenticated;
create or replace function fc2_private.project(r fc2_private.encounters,e jsonb) returns jsonb language sql stable set search_path='' as $fc$
select case when r.session_id is null then null else jsonb_build_object(
 'session',r.session_id,'revision',r.revision,'id',r.creature_id,'turn',r.turn,'hp',r.hp,'enemyHp',r.enemy_hp,'maxHp',(e->>'hp')::int,'stamina',r.stamina,'opening',r.opening,'status',r.status,'expiresAt',r.expires_at,'notes',r.notes,'profile',r.profile,'reward',r.reward,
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
 select state into s from public.adventurers where user_id=u and season=15 for update;
 if s is null then raise exception 'account unavailable'; end if;
 select * into r from fc2_private.encounters where owner_id=u for update;
 if r.status='active' and r.expires_at<=now_at then
  update fc2_private.encounters set status='retreated',revision=revision+1,notes=jsonb_build_array('Encounter expired.') where owner_id=u returning * into r;
 end if;
 select value into e from jsonb_array_elements(fc2_private.catalogue()) where value->>'id'=r.creature_id;
 if p_op='list' then
  select jsonb_agg((v-'pattern'-'phase'-'quests')||jsonb_build_object('allowed',fc2_private.gate(s,v),'loreDone',(select count(*) from jsonb_array_elements_text(v->'quests') q where coalesce(s#>>array['quests',q],'')~'^[1-9][0-9]{0,8}$'),'reviewed',coalesce(s#>array['chronicle66','reviewed',v->>'gate']='true'::jsonb,false),'won',fc2_private.legacy_won(s,v) or exists(select 1 from fc2_private.first_wins w where w.owner_id=u and w.creature_id=v->>'id'),'firstGP',fc2_private.reward_gp(v))) into rows from jsonb_array_elements(fc2_private.catalogue()) v;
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
  on conflict(owner_id) do update set session_id=excluded.session_id,revision=excluded.revision,creature_id=excluded.creature_id,seed=excluded.seed,turn=0,hp=excluded.hp,enemy_hp=excluded.enemy_hp,stamina=excluded.stamina,profile=excluded.profile,reward=null,opening=false,status='active',expires_at=excluded.expires_at,last_request=excluded.last_request,last_action='start',notes=excluded.notes returning * into r;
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
   if r.enemy_hp=0 then r.status:='victory';turn_notes:=turn_notes||jsonb_build_array('Victory.');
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
  if r.status='victory' then
   r.reward:=fc2_private.claim_first_win(u,r,e);
   if r.reward->>'first'='true' then turn_notes:=turn_notes||jsonb_build_array('First victory: +'||(r.reward->>'coins')||' gp and '||(r.reward->>'item')||'.');else turn_notes:=turn_notes||jsonb_build_array('Rematch: no rewards.');end if;
  end if;
  update fc2_private.encounters set reward=r.reward,revision=r.revision+1,turn=r.turn,hp=r.hp,enemy_hp=r.enemy_hp,stamina=r.stamina,opening=r.opening,status=r.status,last_request=p_request,last_action=p_action,notes=turn_notes where owner_id=u returning * into r;
 end if;
 return jsonb_build_object('encounter',fc2_private.project(r,e));
end $fc$;
