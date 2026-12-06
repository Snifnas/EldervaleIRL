-- WR1 rollout candidate. Apply only after disposable-account tests.
-- Existing PDF bucket is deliberately untouched.
begin;
create table public.writing_grimoire (
  owner_id uuid not null references auth.users(id) on delete cascade,
  quest_key text not null check (char_length(quest_key) between 1 and 120),
  body text not null default '' check (octet_length(body) <= 65536),
  revision integer not null default 1 check (revision > 0),
  updated_at timestamptz not null default now(),
  primary key (owner_id, quest_key)
);
alter table public.writing_grimoire enable row level security;
revoke all on public.writing_grimoire from public, anon, authenticated;
grant select on public.writing_grimoire to authenticated;
grant insert (owner_id,quest_key,body) on public.writing_grimoire to authenticated;
grant update (body,revision) on public.writing_grimoire to authenticated;
create policy grimoire_read on public.writing_grimoire for select to authenticated
  using ((select auth.uid()) = owner_id);
create policy grimoire_insert on public.writing_grimoire for insert to authenticated
  with check ((select auth.uid()) = owner_id);
create policy grimoire_update on public.writing_grimoire for update to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);
create function public.grimoire_revision_guard() returns trigger
language plpgsql security invoker set search_path = '' as $$
begin
  if new.revision <> old.revision + 1 then
    raise exception 'Grimoire revision mismatch' using errcode = '40001';
  end if;
  new.updated_at := pg_catalog.now();
  return new;
end;
$$;
revoke all on function public.grimoire_revision_guard() from public, anon, authenticated;
create trigger grimoire_revision_guard before update on public.writing_grimoire
for each row execute function public.grimoire_revision_guard();
commit;
