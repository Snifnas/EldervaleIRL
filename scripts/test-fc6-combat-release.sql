do $fc6$
declare u uuid:=gen_random_uuid(); s jsonb; e jsonb; rows jsonb; qs jsonb:='{}'; regions jsonb:='{}'; reviewed jsonb:='{}'; name text; r jsonb; rev integer; sess uuid; n integer; won integer:=0; budget integer:=0; before_xp jsonb; after_state jsonb; locked boolean:=false; denied boolean:=false; c integer; action text; profile jsonb; receipt jsonb;
begin
 begin
  rows:=fc2_private.catalogue();
  for e in select value from jsonb_array_elements(rows) loop
   regions:=regions||jsonb_build_object(e->>'gate',true);reviewed:=reviewed||jsonb_build_object(e->>'gate',true);
   for name in select jsonb_array_elements_text(e->'quests') loop qs:=qs||jsonb_build_object(name,1);end loop;
  end loop;
  before_xp:='{"Attack":1000000,"Strength":1000000,"Defence":1000000,"Hitpoints":1000000,"Agility":1000000,"Slayer":1000000}';
  s:=jsonb_build_object('discoveryEpoch',16,'rewardEpoch',18,'xp',before_xp,'coins',300,'inventory','{}'::jsonb,'collection','[]'::jsonb,'worldUnlocks',regions,'chronicle66',jsonb_build_object('reviewed',reviewed),'quests',qs);
  insert into auth.users(id,aud,role,email) values(u,'authenticated','authenticated','fc6-test-'||u||'@example.invalid');
  insert into public.adventurers(user_id,username,season,state) values(u,'fc6_'||substr(replace(u::text,'-',''),1,16),15,s);
  perform set_config('request.jwt.claim.sub',u::text,true);
  -- Run RPCs as the actual authenticated database role, not the fixture administrator.
  execute 'set local role authenticated';
  begin perform public.fc2_combat('start','crown-boss',null,0,gen_random_uuid(),'base-male');exception when insufficient_privilege then locked:=true;end;
  if not locked then raise exception 'Crown gate bypass';end if;
  begin perform 1 from fc2_private.first_wins limit 1;exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'direct receipt access';end if;
  r:=public.fc2_combat('list')->'encounter';
  for e in select value from jsonb_array_elements(rows) order by (value->>'act')::integer,(value->>'boss')::boolean,value->>'id' loop
   rev:=coalesce((r->>'revision')::integer,0);sess:=(r->>'session')::uuid;
   r:=public.fc2_combat('start',e->>'id',sess,rev,gen_random_uuid(),'base-male')->'encounter';
   if r->>'status'<>'active' or r->>'id'<>e->>'id' then raise exception 'start mismatch %',e->>'id';end if;
   for n in 1..30 loop
    exit when r->>'status'<>'active';
    action:=case when (r->>'stamina')::numeric>=2 and r->>'opening'='true' then 'riposte' when r->>'intent'='heavy' and (r->>'stamina')::numeric>=2 then 'evade' when r->>'intent'='feint' then 'guard' when (r->>'stamina')::numeric>=3 then 'heavy' else 'light' end;
    r:=public.fc2_combat('act',null,(r->>'session')::uuid,(r->>'revision')::integer,gen_random_uuid(),action)->'encounter';
    profile:=r->'profile';
    if (r->>'hp')::integer<0 or (r->>'hp')::integer>(profile->>'maxHp')::integer or (r->>'stamina')::numeric<0 or (r->>'stamina')::numeric>(profile->>'maxStamina')::numeric or (r->>'enemyHp')::integer<0 or (r->>'turn')::integer>30 then raise exception 'state bounds';end if;
   end loop;
   if r->>'status'<>'victory' or r#>>'{reward,first}'<>'true' or r#>>'{reward,item}'<>e->>'reward' then raise exception 'catalogue victory mismatch % %',e->>'id',r;end if;
   won:=won+1;budget:=budget+(r#>>'{reward,coins}')::integer;
  end loop;
  if won<>52 or budget<>8186 then raise exception 'budget mismatch % %',won,budget;end if;
  -- A maximum-level character can survive 30 defensive rounds against a boar.
  r:=public.fc2_combat('start','alderwick-0',(r->>'session')::uuid,(r->>'revision')::integer,gen_random_uuid(),'base-male')->'encounter';
  for n in 1..30 loop r:=public.fc2_combat('act',null,(r->>'session')::uuid,(r->>'revision')::integer,gen_random_uuid(),'guard')->'encounter';end loop;
  if r->>'status'<>'draw' or r->'reward' is distinct from 'null'::jsonb then raise exception 'draw reward';end if;
  r:=public.fc2_combat('start','crown-boss',(r->>'session')::uuid,(r->>'revision')::integer,gen_random_uuid(),'base-male')->'encounter';
  execute 'reset role';
  update fc2_private.encounters set hp=1 where owner_id=u;
  execute 'set local role authenticated';
  for n in 1..5 loop
   exit when r->>'status'<>'active';
   r:=public.fc2_combat('act',null,(r->>'session')::uuid,(r->>'revision')::integer,gen_random_uuid(),'rest')->'encounter';
  end loop;
  if r->>'status'<>'defeat' or r->'reward' is distinct from 'null'::jsonb then raise exception 'defeat reward';end if;
  r:=public.fc2_combat('start','alderwick-0',(r->>'session')::uuid,(r->>'revision')::integer,gen_random_uuid(),'base-male')->'encounter';
  if r->>'hp'<>r#>>'{profile,maxHp}' or r->>'stamina'<>r#>>'{profile,maxStamina}' then
   if (r->>'hp')::numeric<>(r#>>'{profile,maxHp}')::numeric or (r->>'stamina')::numeric<>(r#>>'{profile,maxStamina}')::numeric then raise exception 'recovery';end if;
  end if;
  execute 'reset role';
  update fc2_private.encounters set expires_at=clock_timestamp()-interval '1 second' where owner_id=u;
  execute 'set local role authenticated';
  r:=public.fc2_combat('list')->'encounter';
  if r->>'status'<>'retreated' or r->'reward' is distinct from 'null'::jsonb then raise exception 'expiry';end if;
  execute 'reset role';
  select state into after_state from public.adventurers where user_id=u;
  if after_state->'xp' is distinct from before_xp or (after_state->>'coins')::integer<>8486 or jsonb_array_length(after_state#>'{combatV56,ledger}')<>52 or (select count(*) from fc2_private.first_wins where owner_id=u)<>52 then raise exception 'final account state';end if;
  raise sqlstate 'FC601' using message='rollback fixture';
 exception when sqlstate 'FC601' then null;
 end;
 if exists(select 1 from auth.users where id=u) or exists(select 1 from fc2_private.encounters where owner_id=u) or exists(select 1 from fc2_private.first_wins where owner_id=u) then raise exception 'fixture leaked';end if;
end $fc6$;
select 'FC6 all 52 canonical victories, 8186 GP budget, Crown gate, authenticated role, draw, defeat, expiry and recovery passed; fixture rolled back' as result;