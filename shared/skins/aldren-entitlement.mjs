// Quest-earned skin eligibility. Pure, fail-closed; no account writes.
export function aldrenKnightEarned(s){
 const obj=x=>!!x&&typeof x==='object'&&!Array.isArray(x);
 const own=(x,k)=>obj(x)&&Object.hasOwn(x,k)?x[k]:undefined;
 const requirements=[["The Knight's Sword",3],["A Shield for Another",2],["The Knight Without a Tournament",2],["The Shield of Common Sense",2]];
 const ledger=s?.questObjectivesV1;
 if(ledger!==undefined&&(!obj(ledger)||ledger.schema!==1||!Number.isSafeInteger(ledger.revision)||ledger.revision<0||!obj(ledger.quests)))return false;
 return requirements.every(([name,total])=>{
  const receipt=own(s?.questCompletions,name);
  if(own(s?.quests,name)!==total||!obj(receipt)||typeof receipt.t!=='string'||!Number.isFinite(Date.parse(receipt.t)))return false;
  const row=own(ledger?.quests,'quest:'+encodeURIComponent(name));
  if(row===undefined)return true;
  return obj(row)&&row.total===total&&obj(row.steps)&&Object.entries(row.steps).every(([i,r])=>/^(0|[1-9][0-9]*)$/.test(i)&&Number(i)<total&&obj(r)&&r.status==='completed'&&typeof r.at==='string'&&Number.isFinite(Date.parse(r.at)));
 });
}
