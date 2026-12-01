import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {arrangement} from './ambient-score-i2.mjs';
import '../../music-catalog-v64.js';
const root=new URL('../assets/audio/',import.meta.url),m=JSON.parse(await fs.readFile(new URL('manifest.json',root),'utf8'));
const original=globalThis.irlMusicCatalog64.tracks.filter(t=>t.license==='Original');
assert.equal(m.scoreVersion,'i2');assert.equal(m.tracks.length,original.length);
const seen=new Set(),files=new Set();
for(const t of original){
 const item=m.tracks.find(x=>x.id===t.id);
 assert(item,t.id+' missing track');
 for(const k of ['id','title','kind','license','credit','tags'])assert.deepEqual(item[k],t[k],t.id+' '+k);
 assert.equal(item.gate,t.gate||null);assert.equal(item.unlock,t.unlock||null);
 assert.equal(item.file,t.id+'.mp3');
 const calm=!['boss','combat'].includes(t.kind);
 assert.equal(item.arrangement,calm?'i2':'legacy');assert.equal(item.channels,calm?2:1);
 if(calm){const a=arrangement(t);assert.equal(item.duration,a.duration);assert.equal(item.family,a.family);assert.equal(item.form,a.form)}
 const url=new URL(item.file,root),bytes=await fs.readFile(url);
 const hash=createHash('sha256').update(bytes).digest('hex');
 assert.equal(hash,item.audioSha256,t.id+' checksum');assert(!seen.has(hash),t.id+' duplicate audio');seen.add(hash);files.add(item.file);
 const r=spawnSync('ffprobe',['-v','error','-select_streams','a:0','-show_entries','stream=codec_name,channels,sample_rate,duration','-of','json',fileURLToPath(url)],{encoding:'utf8'});
 assert.equal(r.status,0,r.stderr);
 const audio=JSON.parse(r.stdout).streams[0];
 assert.equal(audio.codec_name,'mp3');assert.equal(audio.channels,item.channels);assert.equal(Number(audio.sample_rate),22050);assert(Math.abs(Number(audio.duration)-item.duration)<1,t.id+' encoded duration');
}
assert.equal(files.size,49);
console.log('I2_ENCODED_ASSETS_OK: 49 distinct MP3s, catalogue/unlock parity, checksums, codec, channels and duration');
