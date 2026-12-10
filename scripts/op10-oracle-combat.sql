-- OP10 additive private Arena functions; no user rows, active encounters, RPC signatures or privileges changed.
-- OP10: validate canonical reading and reward receipts, not user-supplied milestones or native skin flags.
create or replace function fc2_private.oracle_count(s jsonb) returns integer language plpgsql immutable set search_path='' as $op$
declare l jsonb:=s->'oracleReadingV1'; r jsonb:=s->'oracleRewardsV1'; n integer; i integer; a jsonb; e jsonb; aid text; t text; prev text; grants jsonb; magic integer; thieving integer; gp integer;
begin
 if jsonb_typeof(l) is distinct from 'object' or jsonb_typeof(r) is distinct from 'object' then return 0;end if;
 if l->'schema' is distinct from '1'::jsonb or r->'schema' is distinct from '1'::jsonb or jsonb_typeof(s->'name') is distinct from 'string' or nullif(s->>'name','') is null or l->>'owner' is distinct from s->>'name' or r->>'owner' is distinct from s->>'name' then return 0;end if;
 if jsonb_typeof(l->'completed') is distinct from 'array' or jsonb_typeof(r->'receipts') is distinct from 'array' then return 0;end if;
 n:=jsonb_array_length(l->'completed');if n>300 or n<>jsonb_array_length(r->'receipts') then return 0;end if;
 prev:=l->>'acceptedAt';if prev is null or prev!~'^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{3}Z$' then return 0;end if;
 for i in 1..n loop
  a:=l->'completed'->(i-1);e:=r->'receipts'->(i-1);aid:='oracle-'||lpad(i::text,3,'0');t:=a->>'at';
  if a->>'id' is distinct from aid or e->>'id' is distinct from aid or e->>'at' is distinct from t or t is null or t<prev or t!~'^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{3}Z$' then return 0;end if;prev:=t;
  grants:=jsonb_build_array(aid);magic:=5;thieving:=2;gp:=2;
  if i%10=0 then grants:=grants||jsonb_build_array('oracle-chapter-'||lpad((i/10)::text,2,'0'));magic:=magic+15;thieving:=thieving+8;gp:=gp+8;end if;
  if i%50=0 then grants:=grants||jsonb_build_array('oracle-act-'||(i/50)::text);magic:=magic+45;thieving:=thieving+25;gp:=gp+30;end if;
  if i=300 then grants:=grants||jsonb_build_array('oracle-finale');magic:=magic+100;thieving:=thieving+60;gp:=gp+90;end if;
  if e->'grants' is distinct from grants or e->'base' is distinct from jsonb_build_object('Magic',magic,'Thieving',thieving) or e->'gp' is distinct from to_jsonb(gp) then return 0;end if;
  if jsonb_typeof(e#>'{credited,Magic}') is distinct from 'number' or jsonb_typeof(e#>'{credited,Thieving}') is distinct from 'number' then return 0;end if;
  if (e#>>'{credited,Magic}')::numeric not between 0 and magic+magic/2 or (e#>>'{credited,Thieving}')::numeric not between 0 and thieving+thieving/2 or trunc((e#>>'{credited,Magic}')::numeric)<>(e#>>'{credited,Magic}')::numeric or trunc((e#>>'{credited,Thieving}')::numeric)<>(e#>>'{credited,Thieving}')::numeric then return 0;end if;
 end loop;
 return n;
end $op$;
revoke all on function fc2_private.oracle_count(jsonb) from public,anon,authenticated;
-- Gear requires a validated act, exact equipped slot and positive integer inventory.
create or replace function fc2_private.oracle_equipped(s jsonb,n integer,slot text,item text,required integer) returns boolean language sql immutable set search_path='' as $op$
 select case when n<required or s#>>array['equip',slot] is distinct from item or jsonb_typeof(s#>array['inventory',item]) is distinct from 'number' then false else (s#>>array['inventory',item])::numeric=1 end
$op$;
revoke all on function fc2_private.oracle_equipped(jsonb,integer,text,text,integer) from public,anon,authenticated;
create or replace function fc2_private.skins() returns jsonb language sql immutable set search_path='' as $fc$
select $json${"base-male":{"id":"base-male","name":"Base Male","style":"unarmed","weapon":null,"boosts":{},"perk":null,"unlock":{"type":"starter"}},"ice-wolf":{"id":"ice-wolf","name":"Ice Wolf","style":"unarmed","weapon":null,"boosts":{"damage":0.04,"defence":0.04},"perk":"swiftstep","unlock":{"type":"shop","priceGP":1200,"label":"Purchase in the Skin Shop for 1,200 gp"}},"ice-warrior":{"id":"ice-warrior","name":"Ice Warrior","style":"sword","weapon":"Frostblade","boosts":{"hp":0.06,"defence":0.1,"damage":0.05},"perk":"frostbound","unlock":{"type":"boss","id":"frostpine-boss","label":"Defeat Vargath, the Winter King in Frostpine"}},"cybernetic-samurai":{"id":"cybernetic-samurai","name":"Cybernetic Samurai","style":"sword","weapon":"Cybernetic Katana","boosts":{"damage":0.05,"precision":0.04},"perk":"duelist","unlock":{"type":"shop","priceGP":1500,"label":"Purchase in the Skin Shop for 1,500 gp"}},"lebanese-warrior":{"id":"lebanese-warrior","name":"Lebanese Warrior","style":"sword","weapon":"Cedar Scimitar","boosts":{"damage":0.04,"defence":0.06},"perk":null,"unlock":{"type":"shop","priceGP":1500,"label":"Purchase in the Skin Shop for 1,500 gp"}},"crystalor":{"id":"crystalor","name":"Crystalor","style":"sword","weapon":"Crystal Greatsword","boosts":{"defence":0.06,"hp":0.04},"perk":null,"unlock":{"type":"shop","priceGP":2400,"label":"Purchase in the Skin Shop for 2,400 gp"}},"consummate-sage":{"id":"consummate-sage","name":"Consummate Sage","style":"unarmed","weapon":null,"boosts":{"hp":0.05,"defence":0.06,"damage":0.07,"precision":0.04},"perk":null,"unlock":{"type":"quest","id":"oracle-finale","label":"Complete all 300 aphorisms of The Oracle of Prudence"}}}$json$::jsonb
$fc$;
revoke all on function fc2_private.skins() from public, anon, authenticated;
create or replace function fc2_private.owns_skin(s jsonb,id text) returns boolean language plpgsql immutable set search_path='' as $fc$
declare r jsonb:=fc2_private.skins()->id; price text; entry jsonb;
begin
 if id='base-male' then return true;end if;
 if r is null then return false;end if;
 if id='consummate-sage' then return fc2_private.oracle_count(s)=300;end if;
 if r#>>'{unlock,type}'='boss' then return coalesce(s#>array['bossVictories',r#>>'{unlock,id}']='true'::jsonb,false);end if;
 if r#>>'{unlock,type}'='shop' then
  price:=r#>>'{unlock,priceGP}'; entry:=s#>array['companionSkinsV1','purchases',id,'paidGP'];
  return coalesce(s#>'{companionSkinsV1,version}'='1'::jsonb and jsonb_typeof(entry)='number' and entry=to_jsonb(price::integer),false);
 end if;
 return false;
end $fc$;
revoke all on function fc2_private.owns_skin(jsonb,text) from public, anon, authenticated;
create or replace function fc2_private.skill_level(s jsonb,k text) returns integer language plpgsql immutable set search_path='' as $fc$
declare x numeric:=0;n integer;raw jsonb:=s#>array['xp',k];
begin
 if jsonb_typeof(raw)='number' then x:=least(1000000000,greatest(0,(raw#>>'{}')::numeric));end if;
 for n in reverse 98..1 loop
  if x>=round(100*n+7*n*n+.025*n*n*n) then return n+1;end if;
 end loop;
 return 1;
end $fc$;
revoke all on function fc2_private.skill_level(jsonb,text) from public, anon, authenticated;
create or replace function fc2_private.combat_profile(s jsonb,id text) returns jsonb language plpgsql immutable set search_path='' as $fc$
declare r jsonb; b jsonb; a integer; st integer; hp integer; df integer; ag integer; sl integer; dmg numeric; dodge numeric; guard numeric; ward numeric; rip numeric; sta numeric; n integer; gear_stamina numeric:=0;
begin
 if id is null then return null;end if;
 if not fc2_private.owns_skin(s,id) then raise exception 'skin locked or unsupported' using errcode='42501';end if;
 r:=fc2_private.skins()->id;b:=r->'boosts';n:=fc2_private.oracle_count(s);
 if fc2_private.oracle_equipped(s,n,'ring','Signet of Discernment',50) then b:=b||jsonb_build_object('precision',coalesce((b->>'precision')::numeric,0)+.025);end if;
 if fc2_private.oracle_equipped(s,n,'tool','Compass of Temperament',100) then gear_stamina:=.03;end if;
 if fc2_private.oracle_equipped(s,n,'head','Mask of Discretion',150) then b:=b||jsonb_build_object('defence',coalesce((b->>'defence')::numeric,0)+.035);end if;
 if fc2_private.oracle_equipped(s,n,'neck','Amulet of the Counsellor',200) then b:=b||jsonb_build_object('damage',coalesce((b->>'damage')::numeric,0)+.035);end if;
 if fc2_private.oracle_equipped(s,n,'cape','Mantle of Sovereignty',250) then b:=b||jsonb_build_object('hp',coalesce((b->>'hp')::numeric,0)+.04);end if;
 a:=fc2_private.skill_level(s,'Attack'); st:=fc2_private.skill_level(s,'Strength'); hp:=fc2_private.skill_level(s,'Hitpoints');df:=fc2_private.skill_level(s,'Defence');ag:=fc2_private.skill_level(s,'Agility');sl:=fc2_private.skill_level(s,'Slayer');
 dmg:=(1+least(.15,coalesce((b->>'damage')::numeric,0)))*(1+least(.15,(sl-1)*.0015));
 dodge:=case when r->>'perk'='swiftstep' then .10 else 0 end; guard:=case when r->>'perk'='frostbound' then .10 else 0 end;
 ward:=case when r->>'perk'='frostbound' then .25 else 0 end; rip:=case when r->>'perk'='duelist' then .08 else 0 end;sta:=case when r->>'perk'='swiftstep' then .05 else 0 end;
 return jsonb_build_object('version',1,'skinId',id,'name',r->>'name','style',r->>'style','weapon',r->'weapon','perk',r->'perk',
 'maxHp',round((80+floor((hp-1)*.8))*(1+least(.10,coalesce((b->>'hp')::numeric,0))))::integer,
 'maxStamina',round((6+(ag-1)*.04)*(1+least(.15,sta+gear_stamina)),2),'evadeCost',round(2*(1-dodge),2),'regen',round(1+sta,2),
 'light',round((9+(st-1)*.15)*dmg,2),'heavy',round((19+(st-1)*.30)*dmg,2),'riposte',round((24+(st-1)*.35)*dmg*(1+rip),2),
 'accuracy',least(.99,(.90+(a-1)*.0008)*(1+least(.12,coalesce((b->>'precision')::numeric,0)))),
 'mitigation',1-(1-least(.35,(df-1)*.004))*(1-least(.15,coalesce((b->>'defence')::numeric,0))),
 'guardBonus',guard,'ward',ward,'levels',jsonb_build_object('Attack',a,'Strength',st,'Defence',df,'Hitpoints',hp,'Agility',ag,'Slayer',sl));
end $fc$;
revoke all on function fc2_private.combat_profile(jsonb,text) from public, anon, authenticated;
