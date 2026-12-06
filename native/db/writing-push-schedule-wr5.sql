-- Deploy the authenticated writing-push Edge Function and verify secrets,
-- real push and SQL fixture before installing this scheduler on hosted Supabase.
-- The cron query only makes a network request if an eligible delivery is due.
create extension if not exists pg_cron;
create extension if not exists pg_net with schema extensions;
select cron.schedule('eldervale-writing-push','* * * * *',$job$
select net.http_post(
  url:='https://tdnyfdtmmlrcbdtbtcez.supabase.co/functions/v1/writing-push',
  headers:=jsonb_build_object('Content-Type','application/json','X-WR-Dispatch-Key',c.dispatch_secret),
  body:='{}'::jsonb,
  timeout_milliseconds:=25000
)
from public.wr_push_config c
where c.id and c.vapid_public is not null and exists(
  select 1 from public.writing_grimoire g
  join public.wr_push_subscriptions s on s.owner_id=g.owner_id
  left join public.wr_push_deliveries d on d.owner_id=g.owner_id and d.quest_key=g.quest_key and d.endpoint=s.endpoint
  where g.notify_on_revisit and g.opened_at is null and g.revisit_at<=now() and g.revisit_at>now()-interval '7 days'
    and (d.endpoint is null or (d.sent_at is null and not d.dead and d.attempts<5 and d.next_attempt_at<=now() and (d.lease_until is null or d.lease_until<=now())))
);
$job$);
-- Rollback scheduler only: select cron.unschedule('eldervale-writing-push');
