// OP1: immutable book catalogue and private local EPUB import. No quest mutations.
export const BOOK_ID='oracle-of-prudence', EDITION='penguin-9780141966977', CATALOGUE_VERSION=1;
export function aphorismId(n){
 if(!Number.isInteger(n)||n<1||n>300)throw new RangeError('Invalid aphorism number');
 return 'oracle-'+String(n).padStart(3,'0');
}
export const catalogue=Object.freeze(Array.from({length:300},(_,i)=>Object.freeze({id:aphorismId(i+1),number:i+1,chapter:Math.floor(i/10)+1,act:Math.floor(i/50)+1})));
export const milestones=Object.freeze([...Array.from({length:30},(_,i)=>Object.freeze({id:'oracle-chapter-'+String(i+1).padStart(2,'0'),first:i*10+1,last:(i+1)*10})),...Array.from({length:6},(_,i)=>Object.freeze({id:'oracle-act-'+(i+1),first:i*50+1,last:(i+1)*50})),Object.freeze({id:'oracle-finale',first:1,last:300})]);
const check=(v,m)=>{if(!v)throw new Error('Oracle import: '+m)};
const MAX=24*1024*1024, ENTRY=4*1024*1024, decoder=new TextDecoder('utf-8',{fatal:true});
const safe=p=>typeof p==='string'&&p.length>0&&p.length<512&&!p.startsWith('/')&&!/[:?#%\\\u0000]/.test(p)&&p.split('/').every(s=>s&&s!=='.'&&s!=='..');
const resolve=(base,part)=>{check(typeof part==='string'&&safe(part),'unsafe relative path');const p=base.slice(0,base.lastIndexOf('/')+1)+part;check(safe(p),'unsafe path');return p};
export function crc32(bytes){let c=0xffffffff;for(const b of bytes){c^=b;for(let i=0;i<8;i++)c=(c>>>1)^((c&1)?0xedb88320:0)}return(c^0xffffffff)>>>0}
export function openZip(input){
 const b=input instanceof Uint8Array?input:new Uint8Array(input);check(b.length>=22&&b.length<=MAX,'archive size');
 const d=new DataView(b.buffer,b.byteOffset,b.byteLength),u16=i=>d.getUint16(i,true),u32=i=>d.getUint32(i,true);
 let end=-1;for(let i=b.length-22;i>=Math.max(0,b.length-65557);i--)if(u32(i)===0x06054b50&&i+22+u16(i+20)===b.length){end=i;break}
 check(end>=0,'missing directory');const count=u16(end+10),start=u32(end+16);
 check(!u16(end+4)&&!u16(end+6)&&u16(end+8)===count&&count>0&&count<=512&&start+u32(end+12)===end,'unsupported directory');
 let p=start,total=0;const entries=new Map();
 for(let i=0;i<count;i++){
  check(p+46<=end&&u32(p)===0x02014b50,'directory record');
  const flags=u16(p+8),method=u16(p+10),crc=u32(p+16),packed=u32(p+20),length=u32(p+24),nl=u16(p+28),xl=u16(p+30),cl=u16(p+32),off=u32(p+42);
  check(p+46+nl+xl+cl<=end&&!u16(p+34)&&!(flags&0x2041)&&[0,8].includes(method)&&packed<=ENTRY&&length<=ENTRY,'unsupported entry');
  const name=decoder.decode(b.subarray(p+46,p+46+nl));check(safe(name)&&!entries.has(name),'unsafe or duplicate entry');
  total+=length;check(total<=MAX,'archive expansion limit');
  check(off+30<=start&&u32(off)===0x04034b50&&u16(off+6)===flags&&u16(off+8)===method,'local header');
  const ln=u16(off+26),data=off+30+ln+u16(off+28);check(data+packed<=start&&decoder.decode(b.subarray(off+30,off+30+ln))===name,'entry bounds');
  entries.set(name,{data,packed,length,method,crc});p+=46+nl+xl+cl;
 }
 check(p===end,'directory length');
 return {async read(name){
  const e=entries.get(name);check(e,'missing entry');let bytes=b.slice(e.data,e.data+e.packed);
  if(e.method===8){
   check(typeof DecompressionStream==='function','browser lacks EPUB decompression support');
   const r=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('deflate-raw')).getReader();let n=0;const parts=[];
   try{while(true){const {done,value}=await r.read();if(done)break;n+=value.length;check(n<=e.length&&n<=ENTRY,'entry expansion limit');parts.push(value)}}finally{await r.cancel().catch(()=>{});r.releaseLock()}
   bytes=new Uint8Array(n);let i=0;for(const part of parts){bytes.set(part,i);i+=part.length}
  }
  check(bytes.length===e.length&&crc32(bytes)===e.crc,'checksum mismatch');return bytes;
 },async text(name){return decoder.decode(await this.read(name))}};
}
const elems=(node,name)=>Array.from(node.getElementsByTagNameNS('*',name)),a=(n,k)=>n.getAttribute(k),norm=s=>s.replace(/\s+/g,' ').trim();
function xml(s,parser){check(!/<!DOCTYPE|<!ENTITY/i.test(s),'XML declarations not allowed');const doc=parser.parseFromString(s,'application/xml');check(doc.documentElement&&!elems(doc,'parsererror').length,'invalid XML');return doc}
// Only inert text/emphasis/note tokens. Rendering must use textContent, never innerHTML.
function tokens(node,anchors,skip=null){
 const out=[];function walk(n,em=false){
  if(n===skip)return;
  if(n.nodeType===3){const text=n.nodeValue.replace(/\s+/g,' ');if(text)out.push({kind:em?'emphasis':'text',text});return}
  if(n.nodeType!==1)return;
  if(n.localName==='a'){const note=anchors.get(a(n,'id'));check(note,'unknown inline link');out.push({kind:'note',id:note.id,label:String(note.number)});return}
  check(['p','em','sup'].includes(n.localName),'unexpected markup');for(const c of n.childNodes)walk(c,em||n.localName==='em');
 }walk(node);return out;
}
export function validateMapping(rows,notes){
 check(Array.isArray(rows)&&rows.length===300&&Array.isArray(notes)&&notes.length===112,'incorrect edition counts');
 const seen=new Set(),byId=new Map(notes.map(n=>[n.id,n]));check(byId.size===112,'duplicate notes');
 for(let i=0;i<300;i++){
  const row=rows[i];check(row.number===i+1&&row.id===aphorismId(i+1)&&Array.isArray(row.tokens)&&row.tokens.some(t=>t.kind!=='note'&&t.text.trim()),'missing or misordered aphorism');
  for(const t of row.tokens.filter(t=>t.kind==='note')){const n=byId.get(t.id);check(n&&n.aphorismId===row.id&&!seen.has(n.id)&&n.number===seen.size+1&&t.label===String(n.number),'unmatched note');seen.add(n.id)}
 }check(seen.size===112,'unreferenced notes');return true;
}
export async function importOracleEpub(input,{parser=new DOMParser()}={}){
 if(typeof Blob!=='undefined'&&input instanceof Blob){check(input.size<=MAX,'file too large');input=await input.arrayBuffer()}
 const zip=openZip(input);check((await zip.text('mimetype')).trim()==='application/epub+zip','not EPUB');
 const roots=elems(xml(await zip.text('META-INF/container.xml'),parser),'rootfile');check(roots.length===1,'package layout');
 const pkg=a(roots[0],'full-path');check(safe(pkg),'package path');
 const opf=xml(await zip.text(pkg),parser);check(elems(opf,'identifier').some(n=>n.textContent.replace(/-/g,'').trim()==='URN:ISBN:9780141966977'),'unsupported edition ISBN');
 const items=elems(opf,'item'),item=id=>{const list=items.filter(n=>a(n,'id')===id);check(list.length===1&&a(list[0],'media-type')==='application/xhtml+xml','manifest entry');return resolve(pkg,a(list[0],'href'))};
 const paths=['chapter001-01','chapter001-02'].map(item),np=item('notes'),spine=elems(opf,'itemref').map(n=>a(n,'idref'));
 check(spine.indexOf('chapter001-01')>=0&&spine.indexOf('chapter001-02')>spine.indexOf('chapter001-01')&&spine.indexOf('notes')>spine.indexOf('chapter001-02'),'spine order');
 const ps=elems(xml(await zip.text(np),parser),'p');check(ps.length===112,'note count');const notes=[],noteMap=new Map();
 for(const p of ps){
  const id=a(p,'id'),links=elems(p,'a');check(a(p,'class')==='endnote'&&id&&!noteMap.has(id)&&links.length===1,'invalid note');
  const l=links[0],parts=a(l,'href').split('#'),number=Number(norm(l.textContent).replace(/\.$/,''));
  check(parts.length===2&&parts[1]&&number===notes.length+1,'note backlink');
  const note={id,number,backPath:resolve(np,parts[0]),backAnchor:parts[1],aphorismId:null,tokens:tokens(p,new Map(),l)};notes.push(note);noteMap.set(id,note);
 }
 const rows=[];
 for(const path of paths){
  const ps=elems(xml(await zip.text(path),parser),'p');check(ps.length===(path===paths[0]?400:200),'chapter length');
  for(let i=0;i<ps.length;i+=2){
   const marker=ps[i],p=ps[i+1],number=rows.length+1,id=aphorismId(number),anchors=new Map();
   check(['noindent1','noindenta'].includes(a(marker,'class'))&&norm(marker.textContent)===number+':'&&a(p,'class')==='noindent','numbered passage');
   for(const l of elems(p,'a')){
    const parts=a(l,'href').split('#'),anchor=a(l,'id'),note=noteMap.get(parts[1]);
    check(parts.length===2&&resolve(path,parts[0])===np&&anchor&&note&&!note.aphorismId&&note.backPath===path&&note.backAnchor===anchor&&norm(l.textContent)===String(note.number),'note association');
    note.aphorismId=id;anchors.set(anchor,note);
   }
   rows.push({id,number,tokens:tokens(p,anchors)});
  }
 }
 validateMapping(rows,notes);return {schema:1,bookId:BOOK_ID,edition:EDITION,entries:rows,notes:notes.map(({backPath,backAnchor,...n})=>n)};
}
const ownerKey=owner=>{check(typeof owner==='string'&&owner.trim()===owner&&owner.length>0&&owner.length<=256,'invalid local owner');return owner+':'+EDITION};
function database(){return new Promise((resolve,reject)=>{const r=indexedDB.open('eldervale-local-reading-v1',1);r.onupgradeneeded=()=>r.result.createObjectStore('editions');r.onsuccess=()=>resolve(r.result);r.onerror=()=>reject(r.error);r.onblocked=()=>reject(new Error('Local library blocked'))})}
async function local(owner,mode,op){const key=ownerKey(owner),db=await database();try{return await new Promise((resolve,reject)=>{const tx=db.transaction('editions',mode),r=op(tx.objectStore('editions'),key);tx.oncomplete=()=>resolve(r.result??null);tx.onabort=tx.onerror=()=>reject(tx.error??r.error??new Error('Local transaction failed'))})}finally{db.close()}}
export async function saveLocalEdition(owner,input,options){ownerKey(owner);const edition=await importOracleEpub(input,options);await local(owner,'readwrite',(s,k)=>s.put(edition,k));return {edition:EDITION,entries:300,notes:112}}
export function loadLocalEdition(owner){return local(owner,'readonly',(s,k)=>s.get(k))}
export function deleteLocalEdition(owner){return local(owner,'readwrite',(s,k)=>s.delete(k))}
