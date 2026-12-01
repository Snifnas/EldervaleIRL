import fs from 'node:fs/promises';
import {spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {renderAmbient} from './ambient-score-i2.mjs';
import {ambience,extraStep} from './ambient-synthesis.mjs';
import '../../music-catalog-v64.js';
import '../../music-score-v64.js';
const root=new URL('../assets/audio/',import.meta.url);
await fs.mkdir(root,{recursive:true});
const C=globalThis.irlMusicCatalog64,S=globalThis.irlMusicScore64;
function wav(samples,rate,channels=1){
 const b=Buffer.alloc(44+samples.length*2);
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(channels,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2*channels,28);b.writeUInt16LE(2*channels,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(b.length-44,40);
 for(let i=0;i<samples.length;i++)b.writeInt16LE(Math.round(Math.min(1,Math.max(-1,samples[i]))*32767),44+i*2);
 return b;
}
const tracks=[];
const hash=bytes=>createHash('sha256').update(bytes).digest('hex');
const read=async file=>{try{return await fs.readFile(file)}catch(e){if(e.code==='ENOENT')return null;throw e}};
const oldManifest=await read(new URL('manifest.json',root));
const previous=new Map((oldManifest?JSON.parse(oldManifest).tracks:[]).map(t=>[t.id,t]));
const rendererHash=hash(await fs.readFile(new URL('./ambient-score-i2.mjs',import.meta.url)));
const originalHash=hash(await fs.readFile(new URL('../../music-score-v64.js',import.meta.url)));
for(const t of C.tracks.filter(t=>t.license==='Original')){
 const id=t.id,peaceful=!['combat','boss'].includes(t.kind);
 const renderKey=hash(JSON.stringify([t,peaceful?rendererHash:originalHash,22050,peaceful?'stereo-96k-i2':'mono-64k-legacy']));
 const mp3=new URL(id+'.mp3',root),cached=await read(mp3),old=previous.get(id);
 let audioHash,meta;
 if(old?.renderKey===renderKey&&cached&&old.audioSha256===hash(cached)){
  audioHash=old.audioSha256;meta=old;
 }else{
  const s=peaceful?renderAmbient(t,22050):S.render(t,22050);
  const wavPath=new URL(id+'.wav',root),tempMp3=new URL(id+'.tmp.mp3',root);
  try{
   await fs.writeFile(wavPath,wav(s.samples,s.rate,s.channels||1));
   const r=spawnSync('ffmpeg',['-v','error','-y','-i',decodeURIComponent(wavPath.pathname),'-map_metadata','-1','-codec:a','libmp3lame','-b:a',peaceful?'96k':'64k',decodeURIComponent(tempMp3.pathname)],{stdio:'inherit'});
   if(r.status!==0)throw Error('MP3 encode failed '+id+': '+(r.error?.message||r.status));
   const bytes=await fs.readFile(tempMp3);if(bytes.length<10000)throw Error('Empty score '+id);
   audioHash=hash(bytes);
   await fs.rename(tempMp3,mp3);
   meta={duration:s.duration,family:s.family||'combat',form:s.form||'legacy',channels:s.channels||1};
  }finally{await fs.rm(wavPath,{force:true});await fs.rm(tempMp3,{force:true})}
  console.log('Rendered',id,Math.round(meta.duration)+'s',meta.family,meta.channels+'ch');
 }
 tracks.push({id,title:t.title,file:id+'.mp3',duration:meta.duration,credit:t.credit,license:t.license,tags:t.tags,kind:t.kind,gate:t.gate||null,unlock:t.unlock||null,family:meta.family,form:meta.form,channels:meta.channels,renderKey,audioSha256:audioHash,arrangement:peaceful?'i2':'legacy'});
}
for(const type of ['dirt','grass','wood'])for(let k=0;k<8;k++){
 let seed=1234567+k*31+(type==='grass'?4545:type==='wood'?9898:0),prev=0;
 const rate=22050,n=Math.round(rate*0.19),data=new Float32Array(n);
 for(let i=0;i<n;i++){
  seed=(Math.imul(seed,1664525)+1013904223)>>>0;
  const noise=seed/4294967296*2-1,t=i/rate;prev=prev*.74+noise*.26;
  const thump=Math.sin(2*Math.PI*(75*t+2*(1-Math.exp(-t*30))))*Math.exp(-t*34)*.24;
  const grit=(type==='grass'?noise*.42+prev*.58:noise*.17+prev*.83)*Math.exp(-t*(type==='grass'?21:35))*.32;
  const knock=type==='wood'?(.25*Math.sin(2*Math.PI*138*t)+.12*Math.sin(2*Math.PI*283*t))*Math.exp(-t*48):0;
  data[i]=(thump+grit+knock)*Math.min(1,t/.005)*Math.min(1,(n-i)/300);
 }
 await fs.writeFile(new URL(type+k+'.wav',root),wav(data,rate));
}
// Render the original game-authored Resonance cues, not stock beeps.
const w={};new Function('window',await fs.readFile(new URL('../../audio-engine-v60.js',import.meta.url),'utf8'))(w);
const R=w.irlResonance60,combat={},rewards={};
for(const kind of ['sword','bow','magic','stone','beast','metal','heavy','guard','dodge','damage','death','windup','heal','ambientBeast','coin']){
 combat[kind]=[];
 for(let i=0;i<3;i++){const clip=R.effect(kind,24000,i),name='combat-'+kind+'-'+i+'.wav';await fs.writeFile(new URL(name,root),wav(clip.samples,clip.rate));combat[kind].push(name)}
}
for(const kind of ['action','habit','daily','level','quest','unlock','rare','achievement','kill','species','boss','security','legend','major','habitMilestone','craft','bounty']){
 const clip=R.synth(kind,0,false,24000),name='reward-'+kind+'.wav';
 await fs.writeFile(new URL(name,root),wav(clip.samples,clip.rate));rewards[kind]=name;
}
const ambienceFiles={};
for(const kind of ['wind','rain','river','fountain','hearth','cave']){
 const clip=ambience(kind),name='ambience-'+kind+'.wav';
 await fs.writeFile(new URL(name,root),wav(clip.samples,clip.rate));ambienceFiles[kind]=name;
}
for(const kind of ['stone','snow','mud','gravel','water'])for(let i=0;i<8;i++){const clip=extraStep(kind,i);await fs.writeFile(new URL(kind+i+'.wav',root),wav(clip.samples,clip.rate))}
await fs.writeFile(new URL('manifest.json',root),JSON.stringify({scoreVersion:'i2',tracks,combat,rewards,ambience:ambienceFiles,foley:'I1: licensed recorded foley where available; original synthesized fallback footsteps and browser Resonance effects'},null,2));
console.log('Native soundtrack:',tracks.length,'original compositions (34 native ambient arrangements, 15 unchanged combat scores), 64 synthesized fallback footstep samples, six original non-wildlife ambience loops');
