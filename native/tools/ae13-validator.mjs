// Pure data validator; no filesystem, network or backend mutation.
export function validate(d,base) {
  const errors=[],fail=(p,m)=>errors.push(p+": "+m);
  const object=x=>x!==null&&typeof x==="object"&&!Array.isArray(x);
  const arr=(x,p,max)=>{if(!Array.isArray(x)||!x.length||x.length>max){fail(p,"expected 1.."+max+" records");return []}return x};
  const num=x=>typeof x==="number"&&Number.isFinite(x);
  const point=x=>Array.isArray(x)&&x.length===2&&x.every(num);
  const rect=x=>Array.isArray(x)&&x.length===4&&x.every(num)&&x[0]<x[2]&&x[1]<x[3];
  const within=(p,b,m=0)=>point(p)&&rect(b)&&p[0]>=b[0]+m&&p[0]<=b[2]-m&&p[1]>=b[1]+m&&p[1]<=b[3]-m;
  const name=(x,max=100)=>typeof x==="string"&&x.trim().length>0&&x.length<=max;
  const id=x=>typeof x==="string"&&/^[a-z][a-z0-9_]*(?::[a-z][a-z0-9_]*)?$/.test(x)&&x.length<=80;
  const same=(a,b)=>JSON.stringify(a)===JSON.stringify(b);
  const map=(rows,p)=>{const m=new Map();for(const [i,row] of rows.entries()){if(!object(row)||!id(row.id)||m.has(row.id))fail(p+"["+i+"]","invalid or duplicate id");else m.set(row.id,row)}return m};
  for(const file of ["ae_sectors","ae_roads","ae_districts","ae_buildings","ae_residents","ae_discoveries","ae7b_precincts"]){if(!object(d[file])||d[file].schema!==1)fail(file,"missing schema 1")}
  if(errors.length)return {errors};
  const west=[-191.625,-98,-98,98],legacy=[-98,-98,98,98];
  const sectors=map(arr(d.ae_sectors.sectors,"sectors",12),"sectors");
  for(const [k,s] of sectors){if(!rect(s.renderBounds)||!["active","reserved"].includes(s.state)||s.layer!=="surface")fail("sectors."+k,"invalid bounds/layer/state");if(k!=="legacy_surface"&&s.state!=="reserved")fail("sectors."+k,"new sector must remain reserved");if(k!=="legacy_surface"&&rect(s.renderBounds)&&s.renderBounds[0]<98&&s.renderBounds[2]>-98&&s.renderBounds[1]<98&&s.renderBounds[3]>-98)fail("sectors."+k,"overlaps legacy surface")}
  if(!same(sectors.get("legacy_surface"),base.legacySector)||!same(d.ae_sectors.legacyRules,base.legacyRules))fail("sectors","legacy coordinate/rule contract modified");
  if(!same(sectors.get("western_annex")?.terrain?.bounds,west))fail("western_annex","terrain implementation has fixed bounds");
  const nodes=map(arr(d.ae_roads.nodes,"roads.nodes",128),"roads.nodes");
  const links=map(arr(d.ae_roads.links,"roads.links",192),"roads.links");
  const adj=new Map([...nodes.keys()].map(k=>[k,[]]));
  for(const [k,n] of nodes)if(!["legacy","annex"].includes(n.layer)||!within(n.point,n.layer==="legacy"?legacy:west))fail("roads.nodes."+k,"point outside its supported layer");
  for(const [k,l] of links){const a=nodes.get(l.a),b=nodes.get(l.b),p=l.points;if(!a||!b||a===b||!["deck","road"].includes(l.kind)||!num(l.halfWidth)||l.halfWidth<=0||l.halfWidth>3||!Array.isArray(p)||p.length<2||p.length>64||!p.every(point)){fail("roads.links."+k,"invalid endpoints, geometry or width");continue}if(!same(p[0],a.point)||!same(p.at(-1),b.point))fail("roads.links."+k,"endpoint mismatch");if(l.kind==="road"&&(a.layer!=="annex"||b.layer!=="annex"||!p.every(q=>within(q,west))))fail("roads.links."+k,"road outside annex");if(l.kind==="deck"&&!["rookgate_walk","creek_walk"].includes(k))fail("roads.links."+k,"new deck requires layer engine review");adj.get(l.a).push(l.b);adj.get(l.b).push(l.a)}
  const seen=new Set(),queue=["rookgate"];while(queue.length){const k=queue.pop();if(seen.has(k)||!adj.has(k))continue;seen.add(k);queue.push(...adj.get(k))}if(seen.size!==nodes.size)fail("roads","disconnected road graph");
  const policy=d.ae_roads.liveRelease;if(!object(policy)||policy.revision!==1||typeof policy.enabled!=="boolean")fail("roads.liveRelease","invalid versioned release policy");
  const districts=map(arr(d.ae_districts.districts,"districts",12),"districts");const plots=new Map();const districtRects=[];
  for(const [k,x] of districts){const b=x.bounds;if(!rect(b)||!within([b[0],b[1]],west)||!within([b[2],b[3]],west)||!name(x.name)||!name(x.style))fail("districts."+k,"invalid district bounds or metadata");else{for(const [j,c] of districtRects)if(b[0]<c[2]&&b[2]>c[0]&&b[1]<c[3]&&b[3]>c[1])fail("districts."+k,"overlaps "+j);districtRects.push([k,b])}const rr=arr(x.roads,"districts."+k+".roads",32);for(const road of rr)if(links.get(road)?.kind!=="road")fail("districts."+k,"unknown road "+road);for(const [j,p] of map(arr(x.plots,"districts."+k+".plots",40),"districts."+k+".plots")){if(plots.has(j)||!j.startsWith(k+"_")||!point(p.size)||p.size.some(v=>v<1||v>20)||!within(p.center,b)||!name(p.use)){fail("plots."+j,"duplicate, invalid size, use or centre");continue}plots.set(j,{...p,district:k})}}
  if(plots.size>40)fail("plots","runtime plot cap 40 exceeded");
  const buildings=map(arr(d.ae_buildings.buildings,"buildings",40),"buildings");const built=new Set();
  const furniture=new Set(["shelf","shelf_b","table","table_b","chair","chair_b","bench","cask","stool","chest","cabinet","bed","round_table"]);
  for(const [k,b] of buildings){if(k!=="ae7:"+b.plot||!plots.has(b.plot)||built.has(b.plot)||!name(b.name)||!name(b.type)||!Number.isInteger(b.variant)||b.variant<0||b.variant>2||typeof b.large!=="boolean"||typeof b.brick!=="boolean"||!Array.isArray(b.furnishings)||b.furnishings.length>12||!b.furnishings.every(x=>furniture.has(x))||(b.architecture!==undefined&&b.architecture!=="masonry_hall"))fail("buildings."+k,"invalid plot, approved architecture or furnishings");built.add(b.plot)}
  const precincts=map(arr(d.ae7b_precincts.sites,"precincts",2),"precincts");for(const [k,p] of precincts){if(!plots.has(k)||p.room!=="ae7:"+k||plots.get(k)?.district!==p.district||!["tavern","forge"].includes(p.model)||p.scale!==1||!within(p.center,districts.get(p.district)?.bounds)||!point(p.facing)||links.get(p.road)?.kind!=="road")fail("precincts."+k,"invalid approved original model or plot/road binding");built.add(k)}
  for(const x of arr(d.ae7b_precincts.relocations,"precincts.relocations",40)){if(!object(x)||!plots.has(x.id)||!same(x.from,plots.get(x.id)?.center)||!within(x.to,districts.get(plots.get(x.id)?.district)?.bounds))fail("precincts.relocations","invalid relocation "+x?.id)}
  const residents=map(arr(d.ae_residents.residents,"residents",48),"residents");const homes=new Set();for(const [k,p] of residents){if(!k.startsWith("ae9:")||!built.has(p.plot)||homes.has(p.plot)||!name(p.name,80)||!name(p.role)||!name(p.intro,800)||!/^#[0-9a-fA-F]{6}$/.test(p.color))fail("residents."+k,"invalid or duplicate building assignment or appearance");homes.add(p.plot)}
  const discoveries=map(arr(d.ae_discoveries.sites,"discoveries",32),"discoveries");for(const [k,s] of discoveries){if(!k.startsWith("ae10:")||!name(s.name)||!name(s.hint,400)||!name(s.detail,1600)||!["shelter","boundaries","stewards","alignment"].includes(s.thread)||!num(s.radius)||s.radius<2||s.radius>12||!within(s.anchor,west,s.radius)||!Array.isArray(s.props)||s.props.length!==2||!s.props.every(p=>Array.isArray(p)&&p.length===2&&["FrontierHearth","FrontierWall","FrontierGate","Crate","Barrel","Bench_1"].includes(p[0])&&num(p[1])&&p[1]>=.25&&p[1]<=3))fail("discoveries."+k,"invalid anchor, text, thread or approved prop")}
  if(!object(d.ae_discoveries.hints))fail("discoveries.hints","must be object");else for(const [k,v] of Object.entries(d.ae_discoveries.hints))if(!residents.has(k)||!discoveries.has(v))fail("discoveries.hints."+k,"dangling resident/discovery relationship");
  const ids={districts:[...districts.keys()],plots:[...plots.keys()],buildings:[...buildings.keys()],residents:[...residents.keys()],discoveries:[...discoveries.keys()],roads:[...links.keys()],portals:[...nodes.keys()],precincts:[...precincts.values()].map(x=>x.room)};
  for(const [k,list] of Object.entries(base.ids))for(const id of list)if(!ids[k].includes(id))fail(k,"stable id removed: "+id);
  return {errors,counts:Object.fromEntries(Object.entries(ids).map(([k,v])=>[k,v.length])),vacantPlots:plots.size-built.size,releaseRequested:policy?.enabled===true};
}
