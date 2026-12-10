-- OP10 synthetic fixtures only. No account/encounter writes.
do $test$
declare s jsonb; l jsonb:='[]'; r jsonb:='[]'; grants jsonb; n integer; aid text; t text:='2026-12-10T12:00:00.000Z'; m integer; th integer; gp integer; p jsonb; base jsonb; gear jsonb; names text[]:=array['Signet of Discernment','Compass of Temperament','Mask of Discretion','Amulet of the Counsellor','Mantle of Sovereignty']; slots text[]:=array['ring','tool','head','neck','cape']; inv jsonb:='{}'; eq jsonb:='{}'; i integer;
begin
 base:=fc2_private.combat_profile('{}','base-male');
 for n in 1..300 loop
  aid:='oracle-'||lpad(n::text,3,'0');grants:=jsonb_build_array(aid);m:=5;th:=2;gp:=2;
  if n%10=0 then grants:=grants||jsonb_build_array('oracle-chapter-'||lpad((n/10)::text,2,'0'));m:=m+15;th:=th+8;gp:=gp+8;end if;
  if n%50=0 then grants:=grants||jsonb_build_array('oracle-act-'||(n/50)::text);m:=m+45;th:=th+25;gp:=gp+30;end if;
  if n=300 then grants:=grants||jsonb_build_array('oracle-finale');m:=m+100;th:=th+60;gp:=gp+90;end if;
  l:=l||jsonb_build_array(jsonb_build_object('id',aid,'at',t));r:=r||jsonb_build_array(jsonb_build_object('id',aid,'at',t,'grants',grants,'base',jsonb_build_object('Magic',m,'Thieving',th),'credited',jsonb_build_object('Magic',m,'Thieving',th),'gp',gp));
  if n%50=0 then
   s:=jsonb_build_object('name','fixture','oracleReadingV1',jsonb_build_object('schema',1,'owner','fixture','acceptedAt',t,'completed',l),'oracleRewardsV1',jsonb_build_object('schema',1,'owner','fixture','receipts',r),'inventory',inv,'equip',eq);
   if fc2_private.oracle_count(s)<>n then raise exception 'receipt count %',n;end if;
   if fc2_private.owns_skin(s,'consummate-sage') is distinct from (n=300) then raise exception 'skin gate %',n;end if;
   if n<300 then
    i:=n/50;inv:=inv||jsonb_build_object(names[i],1);eq:=eq||jsonb_build_object(slots[i],names[i]);
    s:=s||jsonb_build_object('inventory',inv,'equip',eq);
    if not fc2_private.oracle_equipped(s,n,slots[i],names[i],n) then raise exception 'equip gate %',n;end if;
   end if;
  end if;
 end loop;
 gear:=fc2_private.combat_profile(s,'base-male');
 if (gear->>'maxHp')::int<>83 or (gear->>'maxStamina')::numeric<>6.18 or (gear->>'light')::numeric<>9.32 or (gear->>'mitigation')::numeric<>.035 or (gear->>'accuracy')::numeric<>.9225 then raise exception 'gear effects %',gear;end if;
 p:=fc2_private.combat_profile(s,'consummate-sage');
 if (p->>'maxHp')::int<>87 or (p->>'light')::numeric<>9.95 or (p->>'mitigation')::numeric<>.095 or (p->>'accuracy')::numeric<>.9585 then raise exception 'sage profile %',p;end if;
 if fc2_private.combat_profile(s-'equip','base-male')<>base then raise exception 'unequipped gear affects profile';end if;
 if fc2_private.combat_profile(s-'oracleRewardsV1','base-male')<>base or fc2_private.owns_skin(s-'oracleRewardsV1','consummate-sage') then raise exception 'missing receipts';end if;
 if fc2_private.oracle_count(jsonb_set(s,'{oracleRewardsV1,receipts,49,gp}','0'))<>0 then raise exception 'tampered reward';end if;
 if fc2_private.oracle_count(jsonb_set(s,'{oracleReadingV1,owner}','"other"'))<>0 then raise exception 'owner mismatch';end if;
 if fc2_private.combat_profile(jsonb_set(s,'{inventory,Signet of Discernment}','"1"'),'base-male')->>'accuracy'<>'0.90' then
  if (fc2_private.combat_profile(jsonb_set(s,'{inventory,Signet of Discernment}','"1"'),'base-male')->>'accuracy')::numeric<>.90 then raise exception 'forged quantity';end if;
 end if;
end $test$;
select 'OP10 synthetic Arena profile, full receipt validation, equipment removal and Sage gate passed' as result;
