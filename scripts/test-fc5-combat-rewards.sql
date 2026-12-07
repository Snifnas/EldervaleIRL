do $test$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); e jsonb; s jsonb; before_state jsonb; after_state jsonb; r jsonb; last_req uuid; last_rev integer; last_session uuid; last_action text; q text; quests jsonb:='{}'; n integer; oldrev timestamptz; newrev timestamptz;
begin
 begin
  select value into e from jsonb_array_elements(fc2_private.catalogue()) where value->>'id'='frostpine-boss';
  for q in select jsonb_array_elements_text(e->'quests') loop quests:=quests||jsonb_build_object(q,1);end loop;
  s:='{"discoveryEpoch":16,"rewardEpoch":18,"xp":{"Attack":1000000,"Strength":1000000,"Defence":1000000,"Hitpoints":1000000,"Agility":1000000,"Slayer":1000000},"coins":300,"inventory":{},"collection":[],"worldUnlocks":{"frostpine":true},"chronicle66":{"reviewed":{"frostpine":true}}}';
  s:=s||jsonb_build_object('quests',quests);
  insert into auth.users(id,aud,role,email) values(a,'authenticated','authenticated','fc5-test-'||a||'@example.invalid'),(b,'authenticated','authenticated','fc5-test-'||b||'@example.invalid');
  insert into public.adventurers(user_id,username,season,state) values(a,'fc5_'||substr(replace(a::text,'-',''),1,16),15,s),(b,'fc5_'||substr(replace(b::text,'-',''),1,16),15,s||'{"combatV56":{"claims":{"alderwick-0":true},"kills":{"alderwick-0":1}}}');
  select state,updated_at into before_state,oldrev from public.adventurers where user_id=a;
  perform set_config('request.jwt.claim.sub',a::text,true);
  r:=public.fc2_combat('start','alderwick-0',null,0,gen_random_uuid(),'base-male')->'encounter';
  for n in 1..30 loop
   exit when r->>'status'<>'active';
   last_req:=gen_random_uuid();last_rev:=(r->>'revision')::int;last_session:=(r->>'session')::uuid;last_action:=case when (r->>'stamina')::numeric>=3 then 'heavy' else 'light' end;
   r:=public.fc2_combat('act',null,last_session,last_rev,last_req,last_action)->'encounter';
  end loop;
  if r->>'status'<>'victory' or r#>>'{reward,first}'<>'true' or (r#>>'{reward,coins}')::int<>14 or r#>>'{reward,item}'<>'Wild boar trophy' then raise exception 'first victory reward: %',r;end if;
  select state,updated_at into after_state,newrev from public.adventurers where user_id=a;
  if (after_state->>'coins')::int<>(before_state->>'coins')::int+14 or after_state->'xp' is distinct from before_state->'xp' or after_state#>>'{inventory,Wild boar trophy}'<>'1' or after_state#>>'{combatV56,claims,alderwick-0}'<>'true' or after_state#>>'{combatV56,kills,alderwick-0}'<>'1' or not (after_state->'collection' ? 'Wild boar trophy') or newrev<=oldrev then raise exception 'canonical reward state incorrect';end if;
  if public.fc2_combat('act',null,last_session,last_rev,last_req,last_action)->'encounter' is distinct from r then raise exception 'victory replay mismatch';end if;
  if (select state from public.adventurers where user_id=a) is distinct from after_state then raise exception 'replay changed account';end if;
  r:=public.fc2_combat('start','alderwick-0',(r->>'session')::uuid,(r->>'revision')::int,gen_random_uuid(),'base-male')->'encounter';
  for n in 1..30 loop
   exit when r->>'status'<>'active';
   r:=public.fc2_combat('act',null,(r->>'session')::uuid,(r->>'revision')::int,gen_random_uuid(),case when (r->>'stamina')::numeric>=3 then 'heavy' else 'light' end)->'encounter';
  end loop;
  if r->>'status'<>'victory' or r#>>'{reward,first}'<>'false' or r#>>'{reward,coins}'<>'0' or (select state from public.adventurers where user_id=a) is distinct from after_state then raise exception 'rematch reward';end if;
  r:=public.fc2_combat('start','frostpine-boss',(r->>'session')::uuid,(r->>'revision')::int,gen_random_uuid(),'base-male')->'encounter';
  for n in 1..30 loop
   exit when r->>'status'<>'active';
   r:=public.fc2_combat('act',null,(r->>'session')::uuid,(r->>'revision')::int,gen_random_uuid(),case when (r->>'stamina')::numeric>=3 then 'heavy' else 'light' end)->'encounter';
  end loop;
  if r->>'status'<>'victory' or r#>>'{reward,skin}'<>'ice-warrior' or r#>>'{reward,coins}'<>'520' then raise exception 'boss reward: %',r;end if;
  select state into s from public.adventurers where user_id=a;
  if not fc2_private.owns_skin(s,'ice-warrior') or s#>>'{bossVictories,frostpine-boss}'<>'true' or s#>>array['inventory',e->>'reward']<>'1' or s->'xp' is distinct from before_state->'xp' or (select count(*) from fc2_private.first_wins where owner_id=a)<>2 then raise exception 'boss entitlement';end if;
  -- Stale CAS cannot overwrite rewarded save.
  update public.adventurers set state=before_state where user_id=a and updated_at=oldrev;
  if found then raise exception 'stale revision write';end if;
  perform set_config('request.jwt.claim.sub',b::text,true);
  select state into before_state from public.adventurers where user_id=b;
  r:=public.fc2_combat('start','alderwick-0',null,0,gen_random_uuid(),'base-male')->'encounter';
  for n in 1..30 loop
   exit when r->>'status'<>'active';
   r:=public.fc2_combat('act',null,(r->>'session')::uuid,(r->>'revision')::int,gen_random_uuid(),case when (r->>'stamina')::numeric>=3 then 'heavy' else 'light' end)->'encounter';
  end loop;
  if r->>'status'<>'victory' or r#>>'{reward,first}'<>'false' or (select state from public.adventurers where user_id=b) is distinct from before_state then raise exception 'legacy duplicate';end if;
  raise sqlstate 'FC501' using message='rollback fixture';
 exception when sqlstate 'FC501' then null;
 end;
 if exists(select 1 from auth.users where id in(a,b)) or exists(select 1 from fc2_private.first_wins where owner_id in(a,b)) or exists(select 1 from fc2_private.encounters where owner_id in(a,b)) then raise exception 'fixture leaked';end if;
end $test$;
select 'FC5 victory, rematch, canonical ledger, boss skin, stale CAS and legacy duplicate passed; rolled back' as result;