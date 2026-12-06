-- Run ONLY against the disposable CI database seeded by seed-save-fixture.mjs.
begin;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',true);
insert into public.writing_grimoire(owner_id,quest_key,body)
values ('11111111-1111-4111-8111-111111111111','the-hundred-word-tale','Synthetic fixture, not a real manuscript.');
do $test$
declare n integer;
begin
  if (select count(*) from public.writing_grimoire) <> 1 then raise exception 'Owner read failed'; end if;
  update public.writing_grimoire set body='Revised synthetic text',revision=2
    where owner_id='11111111-1111-4111-8111-111111111111' and quest_key='the-hundred-word-tale' and revision=1;
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'CAS update failed'; end if;
  update public.writing_grimoire set body='Stale',revision=2 where revision=1;
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'Stale revision overwritten'; end if;
  begin
    update public.writing_grimoire set body='Skipped',revision=4 where revision=2;
    raise exception 'Skipped revision accepted';
  exception when serialization_failure then null;
  end;
  begin
    insert into public.writing_grimoire(owner_id,quest_key,body)
      values ('22222222-2222-4222-8222-222222222222','the-hundred-word-tale','Cross-owner write');
    raise exception 'Cross-owner insert accepted';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.writing_grimoire(owner_id,quest_key,body)
      values ('11111111-1111-4111-8111-111111111111','too-big',repeat('á',32769));
    raise exception 'Oversize body accepted';
  exception when check_violation then null;
  end;
end;
$test$;
select set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',true);
do $test$
declare n integer;
begin
  if exists(select 1 from public.writing_grimoire) then raise exception 'Cross-owner read'; end if;
  update public.writing_grimoire set body='Cross-owner update',revision=3 where revision=2;
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'Cross-owner update accepted'; end if;
end;
$test$;
reset role;
set local role anon;
do $test$
begin
  begin
    perform count(*) from public.writing_grimoire;
    raise exception 'Anonymous read accepted';
  exception when insufficient_privilege then null;
  end;
end;
$test$;
reset role;
rollback;
