-- Disposable fixture only, after WR1 and WR4 migrations.
begin;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',true);
insert into public.writing_grimoire(owner_id,quest_key,body)
values ('11111111-1111-4111-8111-111111111111','the-unsent-letter','Synthetic private letter.');
do $test$
begin
  begin
    update public.writing_grimoire set revisit_at=now()-interval '1 day',revision=2;
    raise exception 'Past seal accepted';
  exception when check_violation then null; end;
  update public.writing_grimoire set revisit_at=now()+interval '1 day',notify_on_revisit=true,revision=2;
  if not exists(select 1 from public.writing_grimoire where revisit_at>now() and revision=2 and notify_on_revisit) then
    raise exception 'Seal not saved';
  end if;
  begin
    update public.writing_grimoire set body='overwrite',revision=3;
    raise exception 'Sealed body changed';
  exception when check_violation then null; end;
  update public.writing_grimoire set opened_at=now()+interval '100 years',revision=3;
  if not exists(select 1 from public.writing_grimoire where opened_at=now() and not notify_on_revisit and revision=3) then
    raise exception 'Open did not clear notification or use server time';
  end if;
  begin
    update public.writing_grimoire set opened_at=null,revision=4;
    raise exception 'Reseal accepted';
  exception when check_violation then null; end;
end;
$test$;
select set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',true);
do $test$
begin
  if exists(select 1 from public.writing_grimoire) then raise exception 'Cross-owner letter exposed'; end if;
end;
$test$;
reset role;
rollback;
