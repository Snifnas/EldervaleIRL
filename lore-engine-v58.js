/* Pure deterministic narrative rules; no DOM, no save mutation. */
(function(root){'use strict';
function makeLore(C){
 const byGate=Object.fromEntries(C.regions.map(r=>[r.g,r])),quests=[],clues=[];
 const Q=n=>["quest",n],B=g=>["boss",g],T=id=>["town",id],R=g=>["region",g];
 function add(id,gate,title,kind,source,body,req,links=[]){clues.push({id,gate,title,kind,source,body,req,links});}
 for(const r of C.regions){
  add("intro:"+r.g,r.g,r.n+" · field notes","Record","Regional chronicler",r.intro,[R(r.g)]);
  let prev=null;
  for(const [i,t] of r.q.entries()){
   const [name,skill,minutes,task,artifact,record,speaker,testimony]=t,id=r.g+":"+(i+1),q={id,g:r.g,name,skill,minutes,task,artifact,record,speaker,testimony,pre:prev?[prev]:[],f:r.f,secret:false};
   quests.push(q);add(id+":record",r.g,artifact,"Evidence","Recovered object",record,[Q(name)],["intro:"+r.g,...(i?[r.g+":"+i+":record"]:[])]);
   add(id+":letter",r.g,"Letter from "+speaker+" · "+name,"Testimony",speaker,testimony,[Q(name)],[id+":record"]);prev=name;
  }
  add("boss:"+r.g,r.g,r.n+" · recovered echo","Memory","Guardian memory",r.echo,[B(r.g)],["intro:"+r.g,r.g+":4:record"]);
  add("seal:"+r.g,r.g,r.n+" · restored seal","Artefact","Regional seal",r.after,[B(r.g),Q(r.q[3][0])],["boss:"+r.g,r.g+":4:record"]);
 }
 for(const [i,t] of C.secrets.entries()){
  const [name,g,skill,minutes,task,artifact,record,speaker,testimony,pre,town,minRep]=t,id="secret:"+(i+1),r=byGate[g],q={id,g,name,skill,minutes,task,artifact,record,speaker,testimony,pre,town,minRep:minRep||0,f:r.f,secret:true};
  quests.push(q);add(id+":record",g,artifact,"Evidence","Recovered object",record,[Q(name)],pre.map(n=>quests.find(q=>q.name===n)?.id+":record").filter(n=>!n.startsWith("undefined")));
  add(id+":letter",g,"Letter from "+speaker+" · "+name,"Testimony",speaker,testimony,[Q(name)],[id+":record"]);
 }
 for(const [id,title,kind,key,g,source,body] of C.existing)add("old:"+id,g,title,kind==="town"&&!id.startsWith("traveller-")?"Inscription":"Testimony",source,body,[id.startsWith("traveller-")?["traveller",Number(id.slice(10))]:[kind,key]],["intro:"+g]);
 if(root.irlChronicle66){const cross={alderwick:[],barleyfield:['alderwick:4:record'],market:['barleyfield:2:record','alderwick:2:record'],briarwood:['alderwick:3:record'],eastmere:['briarwood:2:record','alderwick:2:record'],mossfen:['market:1:record'],frostpine:['mossfen:4:record'],greywatch:['eastmere:3:record'],brickwright:['alderwick:3:record','frostpine:2:record'],amber:['frostpine:4:record'],tide:['eastmere:4:record','greywatch:4:record'],verdant:['barleyfield:4:record','brickwright:4:record'],crown:['greywatch:4:record','tide:3:record','brickwright:4:record','frostpine:3:record']};for(let r of C.regions){let x=root.irlChronicle66.chapters[r.g];if(x)add('conclusion66:'+r.g,r.g,x.title,'Record',x.keeper,x.contradiction+' '+x.revelation,r.q.map(q=>Q(q[0])),[r.g+':4:record',...(cross[r.g]||[])])}}
 const questByName=Object.fromEntries(quests.map(q=>[q.name,q])),byId=Object.fromEntries(clues.map(c=>[c.id,c]));
 const resolved=(g,ctx)=>byGate[g].q.every(q=>ctx.done(q[0]))&&ctx.boss(g);
 function chapter(ctx){for(let i=0;i<5;i++)if(!C.regions.filter(r=>r.a===i).every(r=>resolved(r.g,ctx)))return i;return 5;}
 function visibleGate(g,ctx,act=null){return ctx.region(g)&&(g!=="crown"||(act??chapter(ctx))>=4);}
 function evidence(ctx){let act=chapter(ctx);return clues.filter(c=>visibleGate(c.gate,ctx,act)&&c.req.every(([k,v])=>k==="quest"?ctx.done(v):k==="boss"?ctx.boss(v):k==="town"?ctx.town(v):k==="traveller"?(ctx.town("lore-traveller-"+v)||act>v):ctx.region(v)));}
 function unlocked(q,ctx){return visibleGate(q.g,ctx)&&q.pre.every(n=>ctx.done(n))&&(!q.town||ctx.town(q.town))&&(!q.minRep||score(ctx,q.f)>=q.minRep);}
 function score(ctx,f){return quests.filter(q=>q.f===f&&ctx.done(q.name)).length;}
 function bossState(g,ctx){return visibleGate(g,ctx)&&ctx.boss(g);}
 function validate(){let errors=[],names=new Set(quests.map(q=>q.name)),ids=new Set(clues.map(c=>c.id));if(names.size!==quests.length)errors.push("duplicate quest");if(ids.size!==clues.length)errors.push("duplicate clue");for(const q of quests){for(const p of q.pre)if(!names.has(p))errors.push("unknown predecessor "+p);if(!byGate[q.g]||!Number.isFinite(q.minutes)||q.minutes<1)errors.push("invalid quest "+q.name);}
  const visit=(n,stack=new Set())=>{if(stack.has(n)){errors.push("cycle "+n);return;}let q=questByName[n];if(q)for(const p of q.pre)visit(p,new Set([...stack,n]));};for(const q of quests)visit(q.name);
  for(const c of clues)for(const link of c.links)if(!ids.has(link))errors.push("missing clue link "+link);return errors;
 }
 function register({quests:Q,sites,items,frontier}){
  let roots={};for(const r of C.regions){let root=sites.find(s=>s.hub===r.hub);
   if(!root){const fr=frontier.find(x=>x.id===r.g);if(!fr)throw Error("Missing lore hub: "+r.g);root={hub:r.hub,name:r.n+" Chronicle Post",x:fr.x,z:fr.z,area:r.n,gate:r.g,personal:false,chain:true,type:fr.type,keeper:[fr.npc,fr.role,r.intro,r.color,fr.head,fr.body]};}
   roots[r.g]=root;
  }
  const starterHubs=["original-0","deadletters","original-2","detective"];
  for(const q of quests){if(Q.some(a=>a[0]===q.name))throw Error("Lore title collision: "+q.name);let r=byGate[q.g],root=roots[q.g];
   if(q.g==="alderwick"&&!q.secret){let h=starterHubs[Number(q.id.split(":")[1])-1];root=sites.find(s=>s.hub===h)||root;}
   let n="Chronicle · "+q.artifact,rank=q.minutes>=40?"Intermediate":"Novice";
   Q.push([q.name,rank,q.secret?"A hidden connection in the Unwritten Age. "+q.task:r.intro+" "+q.task,[[q.task,q.skill,q.minutes]],q.pre.slice(),1,0,n]);
   items.push({n,s:"material",l:1,r:q.secret?3:1,c:r.color,v:0,b:0,gate:root.gate,rewardOnly:true,quest:q.name,design:q.secret?"talisman":"scroll"});
   let index=sites.indexOf(root);let site={...root,q:q.name,chain:true,personal:false,line:q.minRep?"Unwritten Age · "+C.factions[q.f][1]:q.secret?"Unwritten Age · Hidden histories":"Unwritten Age · "+r.n,lore:true,storyGate:q.g};
   if(index>=0){site.originalKeeper=index;}sites.push(site);
   // All frontier quests share the same first site and keeper.
   if(index<0)roots[q.g]=site;
  }
  for(const [i,f] of C.factions.entries()){let n=f[1]+" mantle";items.push({n,s:"cape",l:1,r:2,c:f[3],v:0,b:0,gate:"alderwick",rewardOnly:true,design:"cape",loreFaction:i});}
 }
 return {C,byGate,quests,clues,questByName,byId,evidence,unlocked,chapter,score,resolved,visibleGate,bossState,validate,register};
}
root.irlLoreEngine=makeLore(root.irlLoreCatalog);
})(typeof window!=='undefined'?window:globalThis);
