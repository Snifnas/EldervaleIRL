// Build the companion catalogue from the actual native quest definitions.
import {readFile,writeFile} from 'node:fs/promises';
const rows=(s,n)=>JSON.parse(s.match(new RegExp('const '+n+'=\\[([\\s\\S]*?)\\n\\]'))[0].slice(('const '+n+'=').length));
const value=(s,n)=>JSON.parse(s.match(new RegExp('const '+n+'=("[^"\\n]*")'))[1]);
export function catalogue(scholar,sublime,archive){
 const result=[], owner=value(scholar,'OWNER'), name=value(scholar,'NAME'), line=value(scholar,'LINE'), beyond=value(sublime,'NAME');
 if(owner!==value(sublime,'OWNER'))throw Error('Native quest owner mismatch');
 const add=(name,line,steps,pre=[],practice=false,description='')=>result.push({name,line,owner,steps,pre,practice,description});
 const main=scholar.match(/_quest\(c,NAME,"Master",.*?,(\[\["Read the core[\s\S]*?\]\]),\[\],3,/);
 if(!main)throw Error('Native Shea main quest format changed');
 add(name,line,JSON.parse(main[1]));
 let previous=name;
 for(const [title,description,skill,minutes] of rows(scholar,'CASES')){
  add(title,line,[['Work through the fictional encounter, write your reasoning and identify uncertainties.',skill,minutes]],[previous],false,description);previous=title;
 }
 const chapters=rows(sublime,'ROWS');
 add(beyond,value(sublime,'LINE'),chapters.map(row=>[row[0]+' · '+row[1]+' (PDF pp. '+row[2]+'–'+row[3]+'). '+row[7],row[4],row[5]]));
 const completion=sublime.match(/c\["quests"\]\[NAME\]=[^\n]*?"qp":(\d+),"gp":(\d+),"reward":BOOK/);
 if(!completion)throw Error('Native reading completion format changed');
 const bonus=JSON.parse(sublime.match(/const BONUS=(\{[^\n]+\})/)[1]);
 result.at(-1).reading={xp:chapters.map(row=>row[6]),qp:Number(completion[1]),gp:Number(completion[2]),bonus,book:value(sublime,'BOOK'),items:['PENDANT','MANTLE','SPHERE'].map(k=>value(sublime,k)),milestone:value(sublime,'RECEIPT'),achievement:value(sublime,'ACHIEVEMENT'),title:value(sublime,'TITLE')};
 if(result.at(-1).reading.xp.some(x=>!Number.isInteger(x)||x<=0))throw Error('Invalid fixed chapter XP');
 for(const row of rows(sublime,'PRACTICES'))add(row[0],value(sublime,'EPILOGUE'),[[row[4],row[1],row[2]]],[beyond],true);
 if(archive){
  if(owner!==value(archive,'OWNER'))throw Error('Archive owner mismatch');
  let previous=null;
  for(const [i,row] of rows(archive,'ROWS').entries()){
   const [name,minutes,xp,gp,qp,reward,slot,design,rarity,color,dialogue,task]=row;
   const source=i<3?value(archive,'VIDEO'):i===3?value(archive,'RED_BOOK'):i===4?value(archive,'BAIR'):'';
   const objective=task+(source?' Source: '+source:'')+' Keep notes privately; do not submit confidential information.';
   add(name,value(archive,'LINE'),[[objective,'Magic',minutes]],previous?[previous]:[],false,dialogue+' '+objective);
   result.at(-1).archive={index:i,source,task,dialogue,xp,gp,qp,reward,slot,design,rarity,color};
   if(!Number.isInteger(xp)||xp<=0||!Number.isInteger(gp)||gp<0||!Number.isInteger(qp)||qp<0)throw Error('Invalid archive budget');
   previous=name;
  }
 }
 if(new Set(result.map(q=>q.name)).size!==result.length||result.some(q=>!q.steps.length||q.steps.some(s=>typeof s[0]!=='string'||typeof s[1]!=='string'||!Number.isInteger(s[2])||s[2]<1)))throw Error('Invalid native quest catalogue');
 return result;
}
export function archiveBranches(archive){
 const rs=rows(archive,'BRANCH_ROWS'),jung=rows(archive,'ROWS'),owner=value(archive,'OWNER');
 return rs.map((r,i)=>{
  const [branch,title,name,minutes,xp,gp,reward,source,sourceLabel,task]=r;
  const pre=i===rs.length-1?[jung[6][0],...rs.filter((_,j)=>j%2===1).map(x=>x[2])]:i%2===0?[jung[0][0]]:[rs[i-1][2]];
  const objective=task+(source?' Source: '+source:'')+' Keep notes privately; do not submit confidential information.';
  return {name,line:'The Veiled Archive · '+title,owner,steps:[[objective,'Magic',minutes]],pre,practice:false,description:objective,archive:{branch,index:7+i,source,sourceLabel,task,dialogue:'The Archivist: Examine the records and preserve your uncertainty.',xp,gp,qp:0,reward,slot:'material',design:'book',rarity:i===rs.length-1?2:1,color:'#a39470'}};
 });
}
const source=await Promise.all(['native/scholar_catalog.gd','native/sublime_catalog.gd','native/veiled_archive_catalog.gd'].map(p=>readFile(p,'utf8')));
const data=catalogue(...source);
const path='mobile-quest-sync-mc9.js';
const moduleText=await readFile(path,'utf8');
const marker=/\/\* NATIVE_CATALOG_START \*\/[\s\S]*?\/\* NATIVE_CATALOG_END \*\//;
if(!marker.test(moduleText))throw Error('Missing native quest catalogue marker');
await writeFile(path,moduleText.replace(marker,()=> '/* NATIVE_CATALOG_START */\nconst catalog='+JSON.stringify(data)+';\n/* NATIVE_CATALOG_END */'));
console.log('Native quest catalogue: '+data.length+' scholarly assignments synced.');

// Independent branch catalogue stays separate from the bounded MC9 core.
const branchPath='mobile-archive-va7.js';
const branchText=await readFile(branchPath,'utf8');
const branchMarker=/\/\* VA7_CATALOG_START \*\/[\s\S]*?\/\* VA7_CATALOG_END \*\//;
if(!branchMarker.test(branchText))throw Error('Missing VA7 catalogue marker');
await writeFile(branchPath,branchText.replace(branchMarker,()=> '/* VA7_CATALOG_START */\nconst branches='+JSON.stringify(archiveBranches(source[2]))+';\n/* VA7_CATALOG_END */'));
