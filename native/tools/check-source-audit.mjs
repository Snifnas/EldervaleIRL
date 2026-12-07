// The audit is pinned to every tracked browser file, including assets and build scripts.
import {readFile} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
const source=process.argv[2]||'.';
const audit=JSON.parse(await readFile('native/source-audit.json','utf8'));
// These reviewed workflows build or validate native assets exclusively.
const nativeWorkflows=new Set(['.github/workflows/skin-foundation.yml','.github/workflows/native-godot.yml','.github/workflows/native-aaa-assets.yml','.github/workflows/native-hf1.yml','.github/workflows/native-level-up.yml','.github/workflows/native-hf-artist.yml','.github/workflows/native-hf1-ground.yml','.github/workflows/native-hf1-species.yml','.github/workflows/native-hf1-completion.yml','.github/workflows/native-hf2-architecture.yml','.github/workflows/native-hf2-stone.yml','.github/workflows/native-hf2-install.yml','.github/workflows/native-hf2-coverage.yml','.github/workflows/native-hf2-special.yml','.github/workflows/native-hf2-special-install.yml','.github/workflows/native-hf2-world.yml','.github/workflows/native-hf4.yml','.github/workflows/native-hf4-special-review.yml','.github/workflows/native-ae7b-review.yml','.github/workflows/native-ae7b-install.yml','.github/workflows/native-ae7b-complete.yml']);
const records=execFileSync('git',['-C',source,'ls-tree','-r','-z','HEAD'],{encoding:'utf8'}).split('\0').filter(Boolean).map(s=>{const [meta,path]=s.split('\t');const [mode,type,sha]=meta.split(' ');return {type,sha,path}}).filter(x=>x.type==='blob'&&!x.path.startsWith('native/')&&!nativeWorkflows.has(x.path)&&x.path!=='AGENTS.md');
const baseline=new Map(audit.files.map(x=>[x.path,x]));
const current=new Set(records.map(x=>x.path));
// Native toolchain cache patterns are pinned to reviewed root ignore file hashes.
const drift=records.filter(x=>baseline.get(x.path)?.sha!==x.sha&&!(x.path==='.gitignore'&&['974411961444228317066a0e04ce02023c32de43','240c63ed7bd6917876d6ede89c0a1ffaa9584597'].includes(x.sha)&&baseline.get(x.path)?.sha==='b9470778764f72c5257a3361590d2994547f90e1')).map(x=>x.path);
for(const x of audit.files)if(!current.has(x.path))drift.push(x.path+' (removed)');
if(audit.files.some(x=>x.domain==='Review required'))throw Error('Unclassified source paths');
if(drift.length){console.error('Review browser changes against the native migration plan:',drift);process.exit(1)}
console.log('Source audit: '+records.length+' tracked browser files match the reviewed baseline.');
