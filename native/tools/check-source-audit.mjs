// The audit is pinned to every tracked browser file, including assets and build scripts.
import {readFile} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
const source=process.argv[2]||'.';
const audit=JSON.parse(await readFile('native/source-audit.json','utf8'));
const records=execFileSync('git',['-C',source,'ls-tree','-r','-z','HEAD'],{encoding:'utf8'}).split('\0').filter(Boolean).map(s=>{const [meta,path]=s.split('\t');const [mode,type,sha]=meta.split(' ');return {type,sha,path}}).filter(x=>x.type==='blob');
const baseline=new Map(audit.files.map(x=>[x.path,x]));
const current=new Set(records.map(x=>x.path));
const drift=records.filter(x=>baseline.get(x.path)?.sha!==x.sha).map(x=>x.path);
for(const x of audit.files)if(!current.has(x.path))drift.push(x.path+' (removed)');
if(audit.files.some(x=>x.domain==='Review required'))throw Error('Unclassified source paths');
if(drift.length){console.error('Review browser changes against the native migration plan:',drift);process.exit(1)}
console.log('Source audit: '+records.length+' tracked browser files match the reviewed baseline.');
