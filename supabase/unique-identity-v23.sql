create or replace function public.eldervale_canonical_name() returns trigger language plpgsql security invoker set search_path = '' as $$
begin
  if TG_OP = 'UPDATE' then
    if new.username is distinct from old.username then
      raise exception 'Registered username cannot be changed' using errcode = '23514';
    end if;
  end if;
  new.state := jsonb_set(new.state, '{name}', to_jsonb(new.username), true);
  return new;
end;
$$;
revoke execute on function public.eldervale_canonical_name() from public, anon, authenticated;
create trigger eldervale_canonical_name before insert or update on public.adventurers for each row execute function public.eldervale_canonical_name();
update public.adventurers set state=jsonb_set(state,'{name}',to_jsonb(username),true) where state->>'name' is distinct from username;