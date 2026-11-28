-- One-time reward migration. Preserve quest history, items, gold and quest points.
-- Recompute unlocked region eligibility in the client, without losing collected rewards.
update public.adventurers a
set state = a.state || jsonb_build_object(
 'legacyXP',a.state->'xp',
 'xp',(select jsonb_object_agg(k,round(greatest(0,(v #>> '{}')::numeric)/15)) from jsonb_each(a.state->'xp') as e(k,v)),
 'log',coalesce((select jsonb_agg(e.v || jsonb_build_object('xp',round(greatest(0,coalesce((e.v->>'xp')::numeric,0))/15),'rewardEpoch',18) order by e.ord) from jsonb_array_elements(coalesce(a.state->'log','[]'::jsonb)) with ordinality as e(v,ord)),'[]'::jsonb),
 'worldUnlocks','{}'::jsonb,'rewardEpoch',18,'rewardRepairEpoch',0
), updated_at=clock_timestamp()
where a.state->>'rewardEpoch' is distinct from '18';
alter table public.adventurers add constraint reward_epoch_18 check (coalesce(state->>'rewardEpoch','')='18');