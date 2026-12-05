#!/usr/bin/env node
import { readFile,writeFile,mkdir } from 'node:fs/promises';
import { resolve,dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { validate } from './ae13-validator.mjs';
const tools=dirname(fileURLToPath(import.meta.url));
const root=resolve(tools,'..');
const files=['ae_sectors','ae_roads','ae_districts','ae_buildings','ae_residents','ae_discoveries','ae7b_precincts'];
const load=async path=>JSON.parse(await readFile(path,'utf8'));
const baseline=await load(resolve(tools,'ae13-baseline.json'));
const read=async folder=>Object.fromEntries(await Promise.all(files.map(async name=>[name,await load(resolve(folder,name+'.json'))])));
const write=async(path,value)=>writeFile(path,JSON.stringify(value,null,2)+'\n',{flag:'wx'});
const command=process.argv[2]||'validate';
const data=await read(resolve(root,'data'));
function report(result){
 console.log(JSON.stringify(result,null,2));
 if(result.errors.length) process.exitCode=1;
}
if(command==='validate'){
 const folder=process.argv[3];
 report(validate(folder?await read(resolve(folder)):data,baseline));
}else if(command==='inventory'){
 const result=validate(data,baseline);
 const occupied=new Set([...data.ae_buildings.buildings.map(b=>b.plot),...data.ae7b_precincts.sites.map(p=>p.id)]);
 report({...result,vacancies:data.ae_districts.districts.flatMap(d=>d.plots.filter(p=>!occupied.has(p.id)).map(p=>({...p,district:d.id})))});
}else if(command==='draft'){
 const id=process.argv[3], output=process.argv[4];
 if(!id||!/^draft_[a-z][a-z0-9_]{2,45}$/.test(id)||!output)throw Error('Usage: draft draft_example /path/to/new-directory');
 const folder=resolve(output);
 // Reject output inside the actual native project. Drafts never become shipped content.
 if(folder===root||folder.startsWith(root+'/')||folder.startsWith(root+'\\'))throw Error('Draft directory must be outside native/');
 const result=validate(data,baseline);
 if(result.errors.length){report(result);process.exit(1)}
 await mkdir(folder,{recursive:false});
 data.ae_roads.liveRelease.enabled=false;
 data.ae_roads.liveRelease.reason='Inactive authoring draft; no release authorization.';
 for(const name of files)await write(resolve(folder,name+'.json'),data[name]);
 await write(resolve(folder,'DRAFT.json'),{
  schema:1,id,status:'draft-only',runtimeEnabled:false,
  note:'Copy of current manifests. Edit existing catalogue records or append reviewed content. Validate this directory; never copy directly into production. Runtime survey and explicit release review required.',
  templates:{
   sector:{id:'replace_me',revision:1,layer:'surface',state:'reserved',renderBounds:null,terrain:null},
   portal:{id:'replace_me',point:null,layer:'annex'},
   road:{id:'replace_me',a:'existing_node',b:'new_node',kind:'road',halfWidth:0.9,points:[]},
   district:{id:'replace_me',name:'',style:'',bounds:null,roads:[],plots:[]},
   plot:{id:'district_id_01',center:null,size:[4,4],use:''},
   building:{id:'ae7:district_id_01',plot:'district_id_01',name:'',type:'home',variant:0,large:false,brick:false,furnishings:['table','chair']},
   resident:{id:'ae9:replace_me',plot:'district_id_01',name:'',role:'',intro:'',color:'#756b91'},
   discovery:{id:'ae10:replace_me',thread:'shelter',name:'',anchor:null,radius:5,hint:'',detail:'',props:[['FrontierHearth',0.9],['Crate',0.58]]},
   regionPlan:{id:'replace_me',sector:'replace_me',status:'reserved',storyPrerequisites:[],boss:null,questlines:[],approvedAssetSources:[],geometryReview:null,progressionReview:null}
  }
 });
 console.log('Created inactive draft at '+folder);
}else if(command==='test'){
 const original=validate(data,baseline);if(original.errors.length)throw Error(JSON.stringify(original.errors));
 const bad=[
  ['duplicate resident',d=>d.ae_residents.residents.push(d.ae_residents.residents[0])],
  ['dangling home',d=>d.ae_residents.residents[0].plot='nonexistent'],
  ['broken discovery',d=>d.ae_discoveries.sites[0].anchor=[0,0]],
  ['legacy rewrite',d=>d.ae_sectors.legacyRules.pop()],
  ['disconnected road',d=>d.ae_roads.links.splice(1,1)],
  ['plot outside bounds',d=>d.ae_districts.districts[0].plots[0].center=[0,0]],
  ['unapproved model',d=>d.ae_discoveries.sites[0].props[0][0]='Unknown'],
  ['dangling hint',d=>d.ae_discoveries.hints['ae9:unknown']='ae10:survey_refuge']
 ];
 for(const [name,mutate] of bad){
  const copy=structuredClone(data);mutate(copy);
  if(!validate(copy,baseline).errors.length)throw Error('Accepted '+name);
 }
 console.log('AE13_AUTHORING_STATIC_OK '+bad.length+' negative fixtures');
}else throw Error('Commands: validate [manifest-directory], inventory, draft draft_name /new/directory, test');
