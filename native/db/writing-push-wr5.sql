-- WR5 schema. Credentials are generated in the database / Edge Function,
-- never written to Git. The scheduler is installed separately after deployment.
begin;
create table public.wr_push_config (
  id boolean primary key default true check(id),
  dispatch_secret text not null default (replace(gen_random_uuid()::text,'-','')||replace(gen_random_uuid()::text,'-','')),
  vapid_public text,
  vapid_private text,
  check((vapid_public is null)=(vapid_private is null))
);
insert into public.wr_push_config(id) values(true);
alter table public.wr_push_config enable row level security;
revoke all on public.wr_push_config from public,anon,authenticated;
grant select,update on public.wr_push_config to service_role;

create table public.wr_push_subscriptions (
  endpoint text primary key check(length(endpoint) between 20 and 2048),
  owner_id uuid not null references auth.users(id) on delete cascade,
  p256dh text not null check(p256dh ~ '^[A-Za-z0-9_-]{87}$'),
  auth text not null check(auth ~ '^[A-Za-z0-9_-]{22}$'),
  created_at timestamptz not null default now(),
  unique(owner_id,endpoint)
);
alter table public.wr_push_subscriptions enable row level security;
revoke all on public.wr_push_subscriptions from public,anon,authenticated;
grant select,insert,delete on public.wr_push_subscriptions to authenticated;
grant update(p256dh,auth) on public.wr_push_subscriptions to authenticated;
grant select,delete on public.wr_push_subscriptions to service_role;
create policy wr_push_read on public.wr_push_subscriptions for select to authenticated using((select auth.uid())=owner_id);
create policy wr_push_insert on public.wr_push_subscriptions for insert to authenticated with check((select auth.uid())=owner_id);
create policy wr_push_update on public.wr_push_subscriptions for update to authenticated using((select auth.uid())=owner_id) with check((select auth.uid())=owner_id);
create policy wr_push_delete on public.wr_push_subscriptions for delete to authenticated using((select auth.uid())=owner_id);

create table public.wr_push_deliveries (
  owner_id uuid not null,
  quest_key text not null,
  endpoint text not null,
  attempts integer not null default 0 check(attempts between 0 and 5),
  next_attempt_at timestamptz not null default now(),
  lease_until timestamptz,
  claim_id uuid,
  sent_at timestamptz,
  dead boolean not null default false,
  primary key(owner_id,quest_key,endpoint),
  foreign key(owner_id,quest_key) references public.writing_grimoire(owner_id,quest_key) on delete cascade,
  foreign key(owner_id,endpoint) references public.wr_push_subscriptions(owner_id,endpoint) on delete cascade
);
alter table public.wr_push_deliveries enable row level security;
revoke all on public.wr_push_deliveries from public,anon,authenticated;
grant select,insert,update on public.wr_push_deliveries to service_role;
grant select on public.writing_grimoire to service_role;
create index wr_push_pending on public.wr_push_deliveries(next_attempt_at)
where sent_at is null and not dead and attempts<5;
create function public.wr_claim_push(batch_size integer default 10)
returns table(owner_id uuid,quest_key text,endpoint text,p256dh text,auth text,claim_id uuid,attempts integer)
language plpgsql security invoker set search_path='' as $$
begin
  insert into public.wr_push_deliveries(owner_id,quest_key,endpoint)
  select g.owner_id,g.quest_key,s.endpoint
  from public.writing_grimoire g
  join public.wr_push_subscriptions s on s.owner_id=g.owner_id
  where g.notify_on_revisit and g.opened_at is null
    and g.revisit_at<=now() and g.revisit_at>now()-interval '7 days'
    and not exists(select 1 from public.wr_push_deliveries d where d.owner_id=g.owner_id and d.quest_key=g.quest_key and d.endpoint=s.endpoint)
  order by g.revisit_at
  limit 100
  on conflict do nothing;
  return query
  with candidate as (
    select d.owner_id,d.quest_key,d.endpoint
    from public.wr_push_deliveries d
    join public.writing_grimoire g on g.owner_id=d.owner_id and g.quest_key=d.quest_key
    where d.sent_at is null and not d.dead and d.attempts<5 and d.next_attempt_at<=now()
      and (d.lease_until is null or d.lease_until<=now())
      and g.notify_on_revisit and g.opened_at is null and g.revisit_at<=now()
      and g.revisit_at>now()-interval '7 days'
    order by d.next_attempt_at
    limit greatest(1,least(coalesce(batch_size,10),20))
    for update of d skip locked
  ), claimed as (
    update public.wr_push_deliveries d
    set attempts=d.attempts+1,lease_until=now()+interval '2 minutes',claim_id=gen_random_uuid()
    from candidate c where d.owner_id=c.owner_id and d.quest_key=c.quest_key and d.endpoint=c.endpoint
    returning d.owner_id,d.quest_key,d.endpoint,d.claim_id,d.attempts
  )
  select c.owner_id,c.quest_key,c.endpoint,s.p256dh,s.auth,c.claim_id,c.attempts
  from claimed c join public.wr_push_subscriptions s on s.owner_id=c.owner_id and s.endpoint=c.endpoint;
end;
$$;
revoke all on function public.wr_claim_push(integer) from public,anon,authenticated;
grant execute on function public.wr_claim_push(integer) to service_role;
commit;
