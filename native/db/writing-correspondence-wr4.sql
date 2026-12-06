-- Additive, compatible with the original Grimoire clients for unsealed entries.
-- Apply before deploying the integrated candidate, after disposable tests.
begin;
alter table public.writing_grimoire
  add column revisit_at timestamptz,
  add column opened_at timestamptz,
  add column notify_on_revisit boolean not null default false,
  add constraint grimoire_correspondence_state check (
    (revisit_at is null and opened_at is null and not notify_on_revisit) or
    (quest_key='the-unsent-letter' and revisit_at is not null and length(btrim(body))>0)
  );
grant update (revisit_at,opened_at,notify_on_revisit) on public.writing_grimoire to authenticated;
create index grimoire_due_letter on public.writing_grimoire (revisit_at)
where notify_on_revisit and opened_at is null;
create or replace function public.grimoire_revision_guard() returns trigger
language plpgsql security invoker set search_path = '' as $$
begin
  if new.revision <> old.revision + 1 then
    raise exception 'Grimoire revision mismatch' using errcode = '40001';
  end if;
  if old.revisit_at is not null then
    if new.body is distinct from old.body or new.revisit_at is distinct from old.revisit_at then
      raise exception 'Sealed correspondence is read only' using errcode = '23514';
    end if;
    if old.opened_at is not null and new.opened_at is distinct from old.opened_at then
      raise exception 'An opened letter cannot be resealed' using errcode = '23514';
    end if;
    if old.opened_at is null and new.opened_at is not null then
      new.opened_at := pg_catalog.now();
      new.notify_on_revisit := false;
    end if;
    if new.opened_at is not null and new.notify_on_revisit then
      raise exception 'An opened letter cannot be scheduled' using errcode = '23514';
    end if;
  elsif new.revisit_at is not null then
    if new.revisit_at <= pg_catalog.now() or new.opened_at is not null
       or new.body is distinct from old.body or new.quest_key <> 'the-unsent-letter'
       or pg_catalog.btrim(new.body) = '' then
      raise exception 'Save the letter first and select a future date' using errcode = '23514';
    end if;
  end if;
  new.updated_at := pg_catalog.now();
  return new;
end;
$$;
commit;
