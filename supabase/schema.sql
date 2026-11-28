-- Applied to EldervaleIRL project, season 15.
create table public.adventurers (user_id uuid primary key references auth.users(id) on delete cascade, username text not null unique check(username ~ '^[a-z0-9_]{3,24}$'), season integer not null default 15 check(season=15), state jsonb not null check(jsonb_typeof(state)='object' and octet_length(state::text)<524288), updated_at timestamptz not null default now());
alter table public.adventurers enable row level security;
revoke all on public.adventurers from anon;
grant select,insert,update on public.adventurers to authenticated;
create policy own_read on public.adventurers for select to authenticated using ((select auth.uid())=user_id);
create policy own_insert on public.adventurers for insert to authenticated with check ((select auth.uid())=user_id);
create policy own_update on public.adventurers for update to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy eldervale_world_read on realtime.messages for select to authenticated using ((select realtime.topic())='eldervale-world-15' and extension in ('broadcast','presence'));
create policy eldervale_world_write on realtime.messages for insert to authenticated with check ((select realtime.topic())='eldervale-world-15' and extension in ('broadcast','presence'));
