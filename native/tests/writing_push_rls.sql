-- Disposable fixture only, no real endpoints or network calls.
begin;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',true);
insert into public.wr_push_subscriptions(owner_id,endpoint,p256dh,auth) values
 ('11111111-1111-4111-8111-111111111111','https://web.push.apple.com/synthetic',repeat('a',87),repeat('b',22));
do $test$
begin
 if (select count(*) from public.wr_push_subscriptions)<>1 then raise exception 'Owner subscription missing'; end if;
 begin
  perform count(*) from public.wr_push_config;
  raise exception 'Config exposed';
 exception when insufficient_privilege then null; end;
 begin
  perform * from public.wr_claim_push(1);
  raise exception 'Claim exposed';
 exception when insufficient_privilege then null; end;
end;
$test$;
select set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',true);
do $test$
begin
 if exists(select 1 from public.wr_push_subscriptions) then raise exception 'Cross-owner endpoint exposed'; end if;
end;
$test$;
reset role;
-- Make a due synthetic letter directly as database owner; the user-facing
-- update trigger forbids selecting a past date, which WR4 tests separately.
insert into public.writing_grimoire(owner_id,quest_key,body,revisit_at,notify_on_revisit)
values ('11111111-1111-4111-8111-111111111111','the-unsent-letter','Synthetic',now()-interval '1 minute',true);
set local role service_role;
do $test$
declare n integer;
begin
 select count(*) into n from public.wr_claim_push(10);
 if n<>1 then raise exception 'Due delivery not claimed'; end if;
 select count(*) into n from public.wr_claim_push(10);
 if n<>0 then raise exception 'Leased delivery double-claimed'; end if;
end;
$test$;
reset role;
rollback;
