import fs from 'node:fs/promises';
const p='native/release_info.json',info=JSON.parse(await fs.readFile(p,'utf8'));
const sha=process.env.GITHUB_SHA,run=Number(process.env.GITHUB_RUN_ID);
if(!/^[a-f0-9]{40}$/.test(sha||'')||!Number.isSafeInteger(run)||run<=0)throw Error('Invalid build identity');
if(info.channel!=='native-preview'||!/^\d+\.\d+\.\d+$/.test(info.version))throw Error('Invalid release channel/version');
await fs.writeFile(p,JSON.stringify({...info,source:sha,run_id:run},null,2)+'\n');
