do $test$
declare a uuid:=gen_random_uuid(); s jsonb; base jsonb; wolf jsonb; sam jsonb; ice jsonb; lw jsonb; r jsonb; snap jsonb; before_state jsonb; rejected boolean:=false;
begin
 base:=fc2_private.combat_profile('{}','base-male');
 s:='{"companionSkinsV1":{"version":1,"purchases":{"ice-wolf":{"paidGP":1200},"cybernetic-samurai":{"paidGP":1500}}},"bossVictories":{"frostpine-boss":true}}';
 wolf:=fc2_private.combat_profile(s,'ice-wolf');sam:=fc2_private.combat_profile(s,'cybernetic-samurai');ice:=fc2_private.combat_profile(s,'ice-warrior');
 if (wolf->>'maxStamina')::numeric<>6.3 or (wolf->>'evadeCost')::numeric<>1.8 or (wolf->>'regen')::numeric<>1.05 or (wolf->>'mitigation')::numeric<>.04 then raise exception 'wolf';end if;
 if (sam->>'accuracy')::numeric<>.936 or (sam->>'riposte')::numeric<>27.22 then raise exception 'samurai';end if;
 if (ice->>'maxHp')::int<>85 or (ice->>'guardBonus')::numeric<>.10 or (ice->>'ward')::numeric<>.25 then raise exception 'warrior';end if;
 if fc2_private.owns_skin('{}','ice-wolf') or fc2_private.owns_skin('{"companionSkinsV1":{"version":1,"purchases":{"ice-wolf":{"paidGP":1}}}}','ice-wolf') or fc2_private.owns_skin('{"companionSkinsV1":{"version":1,"purchases":{"ice-wolf":{"paidGP":"1200"}}}}','ice-wolf') or fc2_private.owns_skin('{"skinsV1":{"version":1,"owned":["ice-warrior"]}}','ice-warrior') then raise exception 'forged ownership';end if;
 if fc2_private.owns_skin('{}','lebanese-warrior') or fc2_private.owns_skin('{"companionSkinsV1":{"version":1,"purchases":{"lebanese-warrior":{"paidGP":1}}}}','lebanese-warrior') then raise exception 'Lebanese ownership';end if;
 lw:=fc2_private.combat_profile('{"companionSkinsV1":{"version":1,"purchases":{"lebanese-warrior":{"paidGP":1500}}}}','lebanese-warrior');
 if lw->>'weapon'<>'Cedar Scimitar' or lw->>'style'<>'sword' or (lw->>'light')::numeric<>9.36 or (lw->>'mitigation')::numeric<>.06 then raise exception 'Lebanese profile';end if;
 if fc2_private.skill_level('{"xp":{"Attack":106}}','Attack')<>1 or fc2_private.skill_level('{"xp":{"Attack":107}}','Attack')<>2 or fc2_private.skill_level('{"xp":{"Attack":1000000000}}','Attack')<>99 then raise exception 'level curve';end if;
 begin
  insert into auth.users(id,aud,role,email) values(a,'authenticated','authenticated','fc3-test-'||a||'@example.invalid');
  insert into public.adventurers(user_id,username,season,state) values(a,'fc3_'||substr(replace(a::text,'-',''),1,16),15,s||'{"discoveryEpoch":16,"rewardEpoch":18,"xp":{"Attack":107,"Strength":2000,"Defence":2000,"Hitpoints":2000,"Agility":2000},"coins":300,"quests":{}}');
  select state into before_state from public.adventurers where user_id=a;
  perform set_config('request.jwt.claim.sub',a::text,true);
  r:=public.fc2_combat('list');
  if jsonb_array_length(r->'profiles')<>4 then raise exception 'profile list';end if;
  begin perform public.fc2_combat('start','alderwick-0',null,0,gen_random_uuid(),'__proto__');exception when insufficient_privilege then rejected:=true;end;if not rejected then raise exception 'invalid skin accepted';end if;
  r:=public.fc2_combat('start','alderwick-0',null,0,gen_random_uuid(),'ice-wolf')->'encounter';
  snap:=r->'profile';if snap->>'skinId'<>'ice-wolf' or (r->>'hp')::int<>(snap->>'maxHp')::int or (r->>'stamina')::numeric<>(snap->>'maxStamina')::numeric then raise exception 'snapshot start';end if;
  r:=public.fc2_combat('act',null,(r->>'session')::uuid,(r->>'revision')::int,gen_random_uuid(),'evade')->'encounter';
  if r->'profile' is distinct from snap or (r->>'stamina')::numeric<>(snap->>'maxStamina')::numeric-.75 then raise exception 'evade or snapshot';end if;
  r:=public.fc2_combat('act',null,(r->>'session')::uuid,(r->>'revision')::int,gen_random_uuid(),'heavy')->'encounter';
  if r->'profile' is distinct from snap or (r->>'turn')::int<>2 or (r->>'enemyHp')::int>=32 then raise exception 'scaled attack';end if;
  if (select state from public.adventurers where user_id=a) is distinct from before_state then raise exception 'account mutation';end if;
  -- simulate unrelated account progress while active; frozen battle stats must not change.
  update public.adventurers set state=jsonb_set(state,'{xp,Strength}','1000000') where user_id=a;
  r:=public.fc2_combat('list')->'encounter';if r->'profile' is distinct from snap then raise exception 'profile changed';end if;
  r:=public.fc2_combat('act',null,(r->>'session')::uuid,(r->>'revision')::int,gen_random_uuid(),'retreat')->'encounter';
  if r->>'status'<>'retreated' then raise exception 'retreat';end if;
  raise sqlstate 'FC301' using message='rollback fixture';
 exception when sqlstate 'FC301' then null;
 end;
 if exists(select 1 from auth.users where id=a) or exists(select 1 from fc2_private.encounters where owner_id=a) then raise exception 'fixture leaked';end if;
end $test$;
select 'FC3 skin profile and transaction fixture passed and rolled back' as result;