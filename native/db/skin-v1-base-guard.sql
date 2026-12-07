-- SK5 candidate: BASE ONLY. Do not apply to production until disposable DB and release gates pass.
-- No data backfill, new table, widened policy, or SECURITY DEFINER.
begin;
create function public.eldervale_skin_v1_guard() returns trigger
language plpgsql security invoker set search_path = '' as $$
declare
  starter constant jsonb := '{"version":1,"owned":["base-male"],"active":"base-male"}'::jsonb;
begin
  if jsonb_typeof(new.state) is distinct from 'object' then
    raise exception 'Character state must be an object' using errcode='23514';
  end if;
  if tg_op = 'UPDATE' then
    if old.state ? 'skinsV1' then
      if not (new.state ? 'skinsV1') or new.state->'skinsV1' is distinct from old.state->'skinsV1' then
        raise exception 'Skin ownership and active ID are protected' using errcode='23514';
      end if;
      return new;
    end if;
  end if;
  if new.state ? 'skinsV1' and new.state->'skinsV1' is distinct from starter then
    raise exception 'Only the base skin may be initialized' using errcode='23514';
  end if;
  return new;
end;
$$;
revoke all on function public.eldervale_skin_v1_guard() from public, anon, authenticated;
create trigger eldervale_skin_v1_guard before insert or update of state on public.adventurers
for each row execute function public.eldervale_skin_v1_guard();

-- Explicit migration of own current season-15 row, with the original revision.
-- Invoker RLS remains active. Zero rows indicates stale revision or missing account.
create function public.eldervale_skin_v1_initialize(expected_revision timestamptz)
returns table(updated_at timestamptz, state jsonb)
language plpgsql security invoker set search_path = '' as $$
begin
  if auth.uid() is null or expected_revision is null then
    raise exception 'Authenticated revision required' using errcode='42501';
  end if;
  return query
    update public.adventurers a
    set state = jsonb_set(a.state,'{skinsV1}','{"version":1,"owned":["base-male"],"active":"base-male"}'::jsonb),
        updated_at = greatest(clock_timestamp(),a.updated_at + interval '1 millisecond')
    where a.user_id=auth.uid() and a.season=15 and a.updated_at=expected_revision
      and not (a.state ? 'skinsV1')
    returning a.updated_at,a.state;
  if not found then
    -- Idempotent success only if the supplied revision is still current.
    return query select a.updated_at,a.state from public.adventurers a
      where a.user_id=auth.uid() and a.season=15 and a.updated_at=expected_revision
        and a.state ? 'skinsV1';
  end if;
end;
$$;
revoke all on function public.eldervale_skin_v1_initialize(timestamptz) from public, anon, authenticated;
grant execute on function public.eldervale_skin_v1_initialize(timestamptz) to authenticated;
commit;
