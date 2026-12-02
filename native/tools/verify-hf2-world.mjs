import fs from 'node:fs/promises';
const root='native/assets/world';
const d=JSON.parse(await fs.readFile(root+'/world.json','utf8'));
if(d.exportVersion!==7||d.rooms.length<56)throw Error('Incorrect export version or incomplete room inventory');
const totals={};
for(const c of d.chunks){
 let last=0;
 for(const [id,start,count] of c.aaa2Owners||[]){
  if(c.kind!=='objects'||start<last||count<=0||start+count>c.triangles||!Number.isInteger(start)||!Number.isInteger(count))throw Error('Invalid exact ownership span '+id);
  last=start+count;totals[id]=(totals[id]||0)+count;
 }
}
const missing=d.rooms.filter(r=>!d.hf2Inventory?.[r.id]?.owned||totals[r.id]!==d.aaa2Owners[r.id]||totals[r.id]<12).map(r=>r.id);
console.log('HF2_EXACT_OWNERSHIP',d.rooms.length-missing.length,d.rooms.length,'missing',missing);
if(missing.length)throw Error('Incomplete exact exterior ownership');
for(const room of d.rooms)for(const plan of room.plans||[]){if(!plan.file)throw Error('Room file missing');await fs.access(root+'/'+plan.file);}
console.log('HF2_WORLD_METADATA_OK');
