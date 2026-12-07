\set ON_ERROR_STOP on
-- Run ONLY against a disposable empty PostgreSQL instance.
create role anon nologin;
create role authenticated nologin;
create schema auth;
create function auth.uid() returns uuid language sql stable as $$
 select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid
$$;
grant usage on schema auth to authenticated,anon;
grant execute on function auth.uid() to authenticated,anon;
create table public.adventurers(user_id uuid primary key, season integer not null, state jsonb not null, updated_at timestamptz not null);
alter table public.adventurers enable row level security;
grant select,insert,update on public.adventurers to authenticated;
create policy own_read on public.adventurers for select to authenticated using (auth.uid()=user_id);
create policy own_insert on public.adventurers for insert to authenticated with check (auth.uid()=user_id);
create policy own_update on public.adventurers for update to authenticated using (auth.uid()=user_id) with check (auth.uid()=user_id);
insert into public.adventurers values
 ('00000000-0000-0000-0000-000000000001',15,'{"inventory":{"Iron sword":1},"xp":{"Attack":123},"coins":77,"unknown":{"keep":true}}','2026-01-01T00:00:00Z'),
 ('00000000-0000-0000-0000-000000000002',15,'{"coins":50}','2026-01-01T00:00:00Z');
\ir ../db/skin-v1-base-guard.sql
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
do $$
declare result record; again record; n integer;
begin
  if (select count(*) from public.adventurers)<>1 then raise exception 'RLS leak'; end if;
  select * into result from public.eldervale_skin_v1_initialize('2026-01-01T00:00:00Z');
  if not found or result.state->'skinsV1' is distinct from '{"version":1,"owned":["base-male"],"active":"base-male"}'::jsonb then raise exception 'migration missing'; end if;
  if result.state-'skinsV1' is distinct from '{"inventory":{"Iron sword":1},"xp":{"Attack":123},"coins":77,"unknown":{"keep":true}}'::jsonb then raise exception 'legacy data changed'; end if;
  select count(*) into n from public.eldervale_skin_v1_initialize('2026-01-01T00:00:00Z');
  if n<>0 then raise exception 'stale revision accepted'; end if;
  select * into again from public.eldervale_skin_v1_initialize(result.updated_at);
  if not found or again.updated_at<>result.updated_at or again.state is distinct from result.state then raise exception 'non-idempotent migration'; end if;
  begin
    update public.adventurers set state=state-'skinsV1';
    raise exception 'legacy deletion accepted';
  exception when check_violation then null; end;
  begin
    update public.adventurers set state=jsonb_set(state,'{skinsV1,owned}','["base-male","forged"]');
    raise exception 'forged grant accepted';
  exception when check_violation then null; end;
  begin
    update public.adventurers set state=jsonb_set(state,'{skinsV1,active}','"forged"');
    raise exception 'forged active accepted';
  exception when check_violation then null; end;
  update public.adventurers set state=jsonb_set(state,'{coins}','78');
  if (select state->>'coins' from public.adventurers)<>'78' then raise exception 'ordinary save blocked'; end if;
  update public.adventurers set state='{}' where user_id='00000000-0000-0000-0000-000000000002';
  get diagnostics n = row_count;
  if n<>0 then raise exception 'cross-owner update accepted'; end if;
end;
$$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
do $$
begin
  if (select state from public.adventurers) is distinct from '{"coins":50}'::jsonb then raise exception 'cross-owner mutation'; end if;
  begin
    update public.adventurers set state=jsonb_set(state,'{skinsV1}','{"version":1,"owned":["forged"],"active":"forged"}');
    raise exception 'forged initialization accepted';
  exception when check_violation then null; end;
end;
$$;
reset role;
set role anon;
do $$
begin
  begin
    perform public.eldervale_skin_v1_initialize('2026-01-01T00:00:00Z');
    raise exception 'anon RPC accepted';
  exception when insufficient_privilege then null; end;
end;
$$;
reset role;
select 'SK5_DATABASE_GUARD_OK';
