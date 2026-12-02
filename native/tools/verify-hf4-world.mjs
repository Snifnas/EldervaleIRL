import fs from 'node:fs/promises';
const d=JSON.parse(await fs.readFile('native/assets/world/world.json','utf8'));
if(d.hf4Version!==4||!Array.isArray(d.hf4Inventory)||!d.hf4Inventory.length)throw Error('Missing HF4 exact ownership inventory');
const totals={},kinds={},ids=new Set();
for(const chunk of d.chunks){
 let last=0;
 for(const [id,start,count] of chunk.hf4Owners||[]){
  if(chunk.kind!=='objects'||!Number.isInteger(start)||!Number.isInteger(count)||start<last||count<=0||start+count>chunk.triangles)throw Error('Invalid HF4 range '+id);
  if((chunk.aaa2Owners||[]).some(([,s,n])=>start<s+n&&s<start+count))throw Error('HF4 range overlaps architecture '+id);
  totals[id]=(totals[id]||0)+count;last=start+count;
 }
}
for(const row of d.hf4Inventory){
 if(ids.has(row.id))throw Error('Duplicate HF4 owner '+row.id);ids.add(row.id);
 kinds[row.kind]=(kinds[row.kind]||0)+1;
 if(row.owned&&(!totals[row.id]||totals[row.id]!==d.hf4Counts[row.id]||!row.anchor?.every(Number.isFinite)||!row.size?.every(x=>Number.isFinite(x)&&x>0)))throw Error('Invalid HF4 ownership '+row.id);
}
if(Object.keys(totals).length!==Object.keys(d.hf4Counts).length||Object.keys(totals).some(id=>!ids.has(id)))throw Error('Orphan HF4 geometry');
for(const kind of ['bench','barrel','fence','stall','well','lantern','merchant','curiosity','bridge','food','crate','basket','bridge_deck','bridge_rail','stall_shell','fountain_shell','curiosity_model'])if(!kinds[kind])throw Error('Missing inventoried family '+kind);
if(kinds.bridge_deck!==16||d.hf4Inventory.filter(r=>r.kind==='bridge_deck'&&r.owned).length!==16)throw Error('Incomplete exact bridge deck');
if(kinds.bridge_rail!==66||d.hf4Inventory.filter(r=>r.kind==='bridge_rail'&&r.owned).length!==66)throw Error('Incomplete rail ownership');
console.log('HF4_EXACT_OWNERSHIP_OK',JSON.stringify({kinds,owned:Object.keys(totals).length,inventory:d.hf4Inventory.length}));
