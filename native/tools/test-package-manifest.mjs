import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import {spawnSync} from 'node:child_process';
import crypto from 'node:crypto';
const tool=path.resolve('native/tools/package-manifest.mjs');
const temp=await fs.mkdtemp(path.join(os.tmpdir(),'eldervale-manifest-'));
const sha='a'.repeat(40),run=1234;
const info={source:sha,run_id:run,channel:'native-preview',version:'1.0.0',architecture:'windows-x86_64',progression:'read-only'};
const required=['Eldervale.exe','Eldervale.pck','README.md','PBR-ASSET-CREDITS.json','SOURCE_COMMIT.txt','release_info.json','Install-Preview.ps1','alegreyasans-OFL.txt','alegreyasc-OFL.txt','FONT-CREDITS.md'];
const invoke=()=>spawnSync(process.execPath,[tool,'dist'],{cwd:temp,env:{...process.env,GITHUB_SHA:sha,GITHUB_RUN_ID:String(run)},encoding:'utf8'});
try{
  await fs.mkdir(path.join(temp,'native'));
  await fs.mkdir(path.join(temp,'dist'));
  await fs.writeFile(path.join(temp,'native/release_info.json'),JSON.stringify(info));
  for(const name of required)await fs.writeFile(path.join(temp,'dist',name),'fixture '+name);
  let result=invoke();
  if(result.status!==0)throw Error(result.stderr);
  const manifest=JSON.parse(await fs.readFile(path.join(temp,'dist/PACKAGE.json'),'utf8'));
  if(manifest.files.length!==required.length)throw Error('Missing licence or package entry');
  for(const entry of manifest.files){
    const data=await fs.readFile(path.join(temp,'dist',entry.name));
    if(entry.sha256!==crypto.createHash('sha256').update(data).digest('hex')||entry.bytes!==data.length)throw Error('Incorrect digest');
  }
  await fs.unlink(path.join(temp,'dist/PACKAGE.json'));
  await fs.unlink(path.join(temp,'dist/SHA256SUMS.txt'));
  await fs.unlink(path.join(temp,'dist/FONT-CREDITS.md'));
  if(invoke().status===0)throw Error('Missing licence accepted');
  await fs.writeFile(path.join(temp,'dist/FONT-CREDITS.md'),'fixture');
  await fs.mkdir(path.join(temp,'dist/unexpected'));
  if(invoke().status===0)throw Error('Unexpected directory accepted');
  console.log('R1_PACKAGE_MANIFEST_OK');
}finally{await fs.rm(temp,{recursive:true,force:true})}
