// Offline RS3.5 build: no runtime dependencies. Node 22+.
import {readFileSync,writeFileSync,mkdirSync} from "node:fs";
import {join} from "node:path";
import {createHash} from "node:crypto";
import {deflateSync,gzipSync,gunzipSync} from "node:zlib";
import {buildRS35} from "./rs35-core.mjs";
function pngEncode({width:w,height:h,rgb},deflate){const raw=new Uint8Array((w*3+1)*h);for(let y=0;y<h;y++)raw.set(rgb.subarray(y*w*3,(y+1)*w*3),y*(w*3+1)+1);const z=deflate(raw),crcT=Array.from({length:256},(_,i)=>{for(let k=0;k<8;k++)i=i&1?0xedb88320^(i>>>1):i>>>1;return i>>>0});function chunk(name,data){let u=new Uint8Array(data.length+12),d=new DataView(u.buffer);d.setUint32(0,data.length);for(let i=0;i<4;i++)u[4+i]=name.charCodeAt(i);u.set(data,8);let crc=0xffffffff;for(let i=4;i<8+data.length;i++)crc=crcT[(crc^u[i])&255]^(crc>>>8);d.setUint32(8+data.length,(crc^0xffffffff)>>>0);return u}let hdr=new Uint8Array(13),hd=new DataView(hdr.buffer);hd.setUint32(0,w);hd.setUint32(4,h);hdr[8]=8;hdr[9]=2;let parts=[new Uint8Array([137,80,78,71,13,10,26,10]),chunk("IHDR",hdr),chunk("IDAT",z),chunk("IEND",new Uint8Array())],o=new Uint8Array(parts.reduce((s,p)=>s+p.length,0)),at=0;for(let p of parts){o.set(p,at);at+=p.length}return o}
const [candidate,legacy,source,out,flag]=process.argv.slice(2);
if(flag&&flag!=="--baseline")throw Error("Unknown option: "+flag);
if(!out)throw Error("Usage: node native/tools/build-rs35.mjs RS21_GLB LEGACY_MASTER_GLB CHARACTERCREATOR_BASE_BODY_GLB OUT_DIR [--baseline]");
function pinned(p,h){const b=readFileSync(p);if(createHash("sha1").update("blob "+b.length+"\0").update(b).digest("hex")!==h)throw Error("Wrong source blob: "+p);return b;}
const r=buildRS35(pinned(candidate,"10051dba93622e27335f5e88142039b3887b9a5e"),pinned(legacy,"70246720824ea8738a66c461ed1febf5e1db464f"),pinned(source,"a5632913dddae4f7f50188e9f8eb273b78d7d1b0"),{baseline:flag==="--baseline"});
mkdirSync(out,{recursive:true});
for(const [name,b] of Object.entries({"candidate-rigged.glb":r.glb,"deformation-review.png":pngEncode(r.review,deflateSync),"all-clips-contact.png":pngEncode(r.contact,deflateSync),"rest-review.png":pngEncode(r.restReview,deflateSync),"anatomy-details.png":pngEncode(r.detailReview,deflateSync),"action-review.png":pngEncode(r.actionReview,deflateSync),"manifest.json":JSON.stringify(r.manifest,null,2)+"\n"}))writeFileSync(join(out,name),b);
