import fs from 'node:fs/promises';
import path from 'node:path';
import crypto from 'node:crypto';
const dir=process.argv[2],sha=process.env.GITHUB_SHA,run=Number(process.env.GITHUB_RUN_ID);
if(!dir||! /^[0-9a-f]{40}$/.test(sha||'')||!Number.isSafeInteger(run)||run<=0)throw Error('Missing build identity');
const info=JSON.parse(await fs.readFile('native/release_info.json','utf8'));
if(info.source!==sha||info.run_id!==run||info.channel!=='native-preview')throw Error('Packaged identity mismatch');
const required=['Eldervale.exe','Eldervale.pck','README.md','PBR-ASSET-CREDITS.json','SOURCE_COMMIT.txt','release_info.json','Install-Preview.ps1','alegreyasans-OFL.txt','alegreyasc-OFL.txt','FONT-CREDITS.md'];
const names=(await fs.readdir(dir)).sort();
for(const name of required)if(!names.includes(name))throw Error('Missing '+name);
for(const name of names)if(!required.includes(name)&&! /^Eldervale[._-]console\.exe$/i.test(name))throw Error('Unexpected package entry '+name);
const files=[];
for(const name of names){const p=path.join(dir,name),stat=await fs.lstat(p);if(!stat.isFile()||stat.size<=0)throw Error('Invalid '+name);const digest=crypto.createHash('sha256');const {createReadStream}=await import('node:fs');for await(const chunk of createReadStream(p))digest.update(chunk);files.push({name,bytes:stat.size,sha256:digest.digest('hex')})}
await fs.writeFile(path.join(dir,'PACKAGE.json'),JSON.stringify({...info,files},null,2)+'\n');
const manifest=await fs.readFile(path.join(dir,'PACKAGE.json'));
await fs.writeFile(path.join(dir,'SHA256SUMS.txt'),files.map(f=>f.sha256+'  '+f.name).concat(crypto.createHash('sha256').update(manifest).digest('hex')+'  PACKAGE.json').join('\n')+'\n');
console.log('N7 package manifest:',info.version,sha,files.length,'files');
