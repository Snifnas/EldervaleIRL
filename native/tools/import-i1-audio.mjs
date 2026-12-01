import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
import {spawnSync} from 'node:child_process';
const root=fileURLToPath(new URL('../assets/audio/',import.meta.url));
const temp=await fs.mkdtemp(path.join(os.tmpdir(),'eldervale-i1-'));
const sources=[
 ['Fringilla_coelebs_short.ogg','fb6be6a89ab5e6448eba25a2abaf7f17f189ea53','birds','Mysid','Public domain',[[0,5.4]]],
 ['Fringilla_coelebs_singing_in_Norfolk,_England.ogg','1af4f5d5f4b0ba2fbd906dab7f69f59d0d500285','birds','Adam Clark','CC0-1.0',[[0,7],[15,7],[31,7]]],
 ['Bird_singing.ogg','d8edf48264c638b521f005e120b9040e48ccbd44','birds','jc','Public domain',[[4,7],[21,7]]],
 ['Otus_sunia.ogg','1474b3fd26a2f6481a80233fa4bce0dcced4e787','owl','Raghu','Public domain',[[0,4.8],[5,4.8]]],
 ['Grasshoppers.ogg','52ddf37061d40ca04be9ccaab1274e16f6644da2','insects','Mysid','Public domain',[[0,7],[8,7]]]
];
const foley={
 concrete:['163cc56468f1734fe694351e7ff984699afa8b86','4c62bac1fbdd2a18594139a34939eab2e1c82ba7','99aec9818d9da261ba1350a9b50144f7189a20e5','bfb613ab88407279aabcab0a963c7aaa755c508b','fe8d18d13d00a85ef7750caef662f83fa4a551e3'],
 grass:['5b5ec879a5ca457d18ad01a81af805409e35207f','56c3a844ccaa5df7dd137141b3eee15ae66fee91','aa0b4148594497b2f83e6cf89cebf0efc2c55444','fe9e119a60d8889328d997205ff1c2478503925d','0dcff840b0dcb07e27586672a0bcdebe0e8f0a38'],
 snow:['be47875cbf254a8d0328a2279d873c72091dd5b1','7c162103b38c6936d352b058be9e4fb89f408951','e42fb286027588ba5fb672f6dc123da30e898d67','70447bf95264b07d6b54a28f61672038ef5dcd8e','1360e5ab8c7bb6bc0f142a3fdba29ddfa901f494'],
 wood:['1a519c74dc71da391a93e033aa63eb641da80dd9','069a2b1a32a44d354e9df5bdd2053d2b3710db18','bd8d388a3b9697028f091cd1f464ed9079759280','7883eaac70699114396db6394acb8c965c36d746','79c32dbb7ce3b44c840e9cb28173a9931088a186']
};
const sha=(algo,bytes)=>createHash(algo).update(bytes).digest('hex');
const gitSha=bytes=>sha('sha1',Buffer.concat([Buffer.from('blob '+bytes.length+'\0'),bytes]));
async function download(url){
 const r=spawnSync('curl',['--fail','--silent','--show-error','--location','--retry','3','--retry-delay','2','--max-time','45','--user-agent','EldervaleIRL asset importer (https://github.com/Snifnas/EldervaleIRL)',url],{maxBuffer:12*1024*1024});
 if(r.status!==0)throw Error('Download failed: '+url+' '+String(r.stderr));
 return r.stdout;
}
async function exists(file){try{return await fs.readFile(file)}catch(e){if(e.code==='ENOENT')return null;throw e}}
const credits=[],counter={birds:0,owl:0,insects:0};
const previous=await exists(path.join(root,'wildlife','credits.json'));
const previousFiles=new Map(previous?JSON.parse(previous).clips.map(x=>[x.file,x]):[]);
await fs.mkdir(path.join(root,'wildlife'),{recursive:true});
await fs.mkdir(path.join(root,'foley'),{recursive:true});
try{
 for(const [name,hash,kind,author,license,segments] of sources){
  const md5=sha('md5',Buffer.from(name));
  const url='https://upload.wikimedia.org/wikipedia/commons/'+md5[0]+'/'+md5.slice(0,2)+'/'+encodeURIComponent(name);
  let input;
  for(const [start,length] of segments){
   const file='wildlife/'+kind+'-'+counter[kind]+++'.ogg',dest=path.join(root,file);
   let bytes=await exists(dest);
   const old=previousFiles.get(file);
   if(!bytes||!old||old.sourceSha1!==hash||old.start!==start||old.length!==length||old.sha256!==sha('sha256',bytes)){
    if(!input){
     const raw=await download(url);if(sha('sha1',raw)!==hash)throw Error('Source checksum mismatch: '+name);
     input=path.join(temp,name);await fs.writeFile(input,raw);
    }
    const filter='highpass=f=180,lowpass=f=5500,alimiter=limit=0.5:level=false,afade=t=in:st=0:d=0.18,afade=t=out:st='+(length-0.25)+':d=0.25';
    const result=spawnSync('ffmpeg',['-v','error','-y','-ss',String(start),'-i',input,'-t',String(length),'-ac','1','-ar','24000','-af',filter,'-map_metadata','-1','-c:a','libvorbis','-q:a','3',dest],{stdio:'inherit'});
    if(result.status!==0)throw Error('Wildlife encode failed: '+name);
    bytes=await fs.readFile(dest);
   }
   if(bytes.subarray(0,4).toString()!=='OggS'||bytes.length<2000)throw Error('Invalid recording: '+file);
   credits.push({file,source:'https://commons.wikimedia.org/wiki/File:'+encodeURIComponent(name),author,license,sourceSha1:hash,start,length,sha256:sha('sha256',bytes),changes:'Trimmed, mono, filtered, faded'});
  }
 }
 for(const [surface,hashes] of Object.entries(foley)){
  for(let i=0;i<hashes.length;i++){
   const name='footstep_'+surface+'_'+String(i).padStart(3,'0')+'.ogg';
   const file='foley/'+(surface==='concrete'?'stone':surface)+'-'+i+'.ogg',dest=path.join(root,file);
   const url='https://raw.githubusercontent.com/benjosua/nimbic/8354f494e17f3ad1e7333f99d725a2980f15126c/static/audio/'+name;
   let bytes=await exists(dest);if(!bytes||gitSha(bytes)!==hashes[i])bytes=await download(url);
   if(gitSha(bytes)!==hashes[i]||bytes.subarray(0,4).toString()!=='OggS')throw Error('Foley checksum mismatch: '+name);
   await fs.writeFile(dest,bytes);
   credits.push({file,source:'https://kenney.nl/assets/impact-sounds',mirror:url,author:'Kenney',license:'CC0-1.0',sourceGitBlob:hashes[i],sha256:sha('sha256',bytes),changes:'Unmodified'});
  }
 }
 await fs.writeFile(path.join(root,'wildlife','credits.json'),JSON.stringify({version:1,clips:credits},null,2)+'\n');
 console.log('I1_AUDIO_ASSETS_OK',credits.length,'verified recorded clips');
}finally{await fs.rm(temp,{recursive:true,force:true})}
