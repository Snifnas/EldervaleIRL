do $test$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); req uuid:=gen_random_uuid(); first jsonb; next jsonb; s jsonb; e jsonb; before_state jsonb; after_state jsonb; rejected boolean;
begin
 begin
  insert into auth.users(id,aud,role,email) values(a,'authenticated','authenticated','fc2-test-'||a||'@example.invalid'),(b,'authenticated','authenticated','fc2-test-'||b||'@example.invalid');
  insert into public.adventurers(user_id,username,season,state) values(a,'fc2_'||substr(replace(a::text,'-',''),1,16),15,'{"discoveryEpoch":16,"rewardEpoch":18,"xp":{"Attack":17},"coins":300,"quests":{}}'),(b,'fc2_'||substr(replace(b::text,'-',''),1,16),15,'{"discoveryEpoch":16,"rewardEpoch":18,"quests":{}}');
  select state into before_state from public.adventurers where user_id=a;
  perform set_config('request.jwt.claim.sub',a::text,true);
  s:=public.fc2_combat('list');
  if jsonb_array_length(s->'opponents')<>52 or s->'encounter' is distinct from 'null'::jsonb then raise exception 'list mismatch';end if;
  select value into e from jsonb_array_elements(s->'opponents') where value->>'id'='alderstone';
  if e->>'allowed'<>'false' then raise exception 'boss gate mismatch';end if;
  rejected:=false;begin perform public.fc2_combat('start','alderstone',null,0,req,null);exception when insufficient_privilege then rejected:=true;end;if not rejected then raise exception 'locked boss accepted';end if;
  first:=public.fc2_combat('start','alderwick-0',null,0,req,null);s:=first->'encounter';
  if s->>'status'<>'active' or (s->>'revision')::int<>1 then raise exception 'start mismatch';end if;
  next:=public.fc2_combat('start','alderwick-0',null,0,req,null);
  if next->>'replayed'<>'true' or next->'encounter' is distinct from s then raise exception 'replay mismatch';end if;
  req:=gen_random_uuid();
  next:=public.fc2_combat('act',null,(s->>'session')::uuid,1,req,'guard');
  if (next#>>'{encounter,revision}')::int<>2 or (next#>>'{encounter,turn}')::int<>1 then raise exception 'action mismatch';end if;
  if public.fc2_combat('act',null,(s->>'session')::uuid,1,req,'guard')->>'replayed'<>'true' then raise exception 'action replay mismatch';end if;
  if public.fc2_combat('act',null,(s->>'session')::uuid,1,gen_random_uuid(),'heavy')->>'conflict'<>'true' then raise exception 'stale revision accepted';end if;
  perform set_config('request.jwt.claim.sub',b::text,true);
  if public.fc2_combat('act',null,(s->>'session')::uuid,2,gen_random_uuid(),'light')->>'conflict'<>'true' then raise exception 'foreign session accepted';end if;
  perform set_config('request.jwt.claim.sub',a::text,true);
  next:=public.fc2_combat('act',null,(s->>'session')::uuid,2,gen_random_uuid(),'retreat');
  if next#>>'{encounter,status}'<>'retreated' then raise exception 'retreat mismatch';end if;
  select state into after_state from public.adventurers where user_id=a;
  if after_state is distinct from before_state then raise exception 'account changed';end if;
  raise sqlstate 'FC201' using message='rollback fixture';
 exception when sqlstate 'FC201' then null;
 end;
 if exists(select 1 from auth.users where id in (a,b)) or exists(select 1 from fc2_private.encounters where owner_id in(a,b)) then raise exception 'fixture leaked';end if;
end $test$;
select 'FC2 transaction fixture passed and rolled back' as result;