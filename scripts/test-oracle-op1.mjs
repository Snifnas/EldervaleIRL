import assert from 'node:assert/strict';
import {catalogue,milestones,aphorismId,crc32,openZip,validateMapping} from '../shared/reading/oracle.mjs';
import {deflateRawSync} from 'node:zlib';
assert.equal(catalogue.length,300);
assert.equal(new Set(catalogue.map(x=>x.id)).size,300);
assert.deepEqual(catalogue[49],{id:'oracle-050',number:50,chapter:5,act:1});
assert.deepEqual(catalogue[299],{id:'oracle-300',number:300,chapter:30,act:6});
assert.equal(milestones.length,37);
assert.deepEqual(milestones.at(-1),{id:'oracle-finale',first:1,last:300});
for(const n of [0,301,1.5,'1',NaN])assert.throws(()=>aphorismId(n));
assert.equal(crc32(Buffer.from('123456789')),0xcbf43926);
function zip(name,body,method=0){
 const n=Buffer.from(name),raw=Buffer.from(body),packed=method?deflateRawSync(raw):raw,c=crc32(raw);
 const l=Buffer.alloc(30),d=Buffer.alloc(46),e=Buffer.alloc(22);
 l.writeUInt32LE(0x04034b50);l.writeUInt16LE(20,4);l.writeUInt16LE(method,8);l.writeUInt32LE(c,14);l.writeUInt32LE(packed.length,18);l.writeUInt32LE(raw.length,22);l.writeUInt16LE(n.length,26);
 d.writeUInt32LE(0x02014b50);d.writeUInt16LE(20,4);d.writeUInt16LE(20,6);d.writeUInt16LE(method,10);d.writeUInt32LE(c,16);d.writeUInt32LE(packed.length,20);d.writeUInt32LE(raw.length,24);d.writeUInt16LE(n.length,28);
 e.writeUInt32LE(0x06054b50);e.writeUInt16LE(1,8);e.writeUInt16LE(1,10);e.writeUInt32LE(d.length+n.length,12);e.writeUInt32LE(l.length+n.length+packed.length,16);
 return Buffer.concat([l,n,packed,d,n,e]);
}
const data=zip('example.xml','synthetic text');
assert.equal(await openZip(data).text('example.xml'),'synthetic text');
await assert.rejects(openZip(data).read('missing'));
assert.throws(()=>openZip(zip('../example.xml','x')));
assert.throws(()=>openZip(data.subarray(0,-1)));
const bad=Buffer.from(data);bad[30+'example.xml'.length]^=1;
await assert.rejects(openZip(bad).read('example.xml'),/checksum/);
if(typeof DecompressionStream==='function'){
 let supported=true;try{new DecompressionStream('deflate-raw')}catch{supported=false}
 if(supported)assert.equal(await openZip(zip('a.xml','synthetic text '.repeat(30),8)).text('a.xml'),'synthetic text '.repeat(30));
}
const rows=catalogue.map(x=>({id:x.id,number:x.number,tokens:[{kind:'text',text:'Synthetic fixture only.'}]}));
const notes=Array.from({length:112},(_,i)=>({id:'n'+(i+1),number:i+1,aphorismId:rows[i].id}));
for(let i=0;i<112;i++)rows[i].tokens.push({kind:'note',id:notes[i].id,label:String(i+1)});
assert.equal(validateMapping(rows,notes),true);
assert.throws(()=>validateMapping(rows.slice(1),notes));
const swapped=structuredClone(rows);[swapped[0],swapped[1]]=[swapped[1],swapped[0]];assert.throws(()=>validateMapping(swapped,notes));
const wrong=structuredClone(notes);wrong[0].aphorismId='oracle-002';assert.throws(()=>validateMapping(rows,wrong));
const duplicate=structuredClone(rows);duplicate[0].tokens.push(duplicate[0].tokens[1]);assert.throws(()=>validateMapping(duplicate,notes));
console.log('OP1 catalogue, ZIP safety and note mapping tests passed');
