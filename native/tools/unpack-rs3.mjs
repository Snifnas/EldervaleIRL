// Reassemble the checked-in candidate package. No runtime installation.
import {readFileSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {gunzipSync} from "node:zlib";
import {createHash} from "node:crypto";
const [dir="art/rs3",out="candidate-rigged.glb"]=process.argv.slice(2);
const m=JSON.parse(readFileSync(join(dir,"manifest.json"),"utf8"));
const parts=m.packaging.parts.map(p=>{const b=readFileSync(join(dir,p.name));if(b.length!==p.bytes||createHash("sha1").update("blob "+b.length+"\0").update(b).digest("hex")!==p.blob)throw Error("Corrupt part "+p.name);return b});
const gz=Buffer.concat(parts),b=gunzipSync(gz);if(gz.length!==m.packaging.compressedBytes||b.length!==m.packaging.uncompressedBytes||b.readUInt32LE(0)!==0x46546c67||b.readUInt32LE(8)!==b.length)throw Error("Invalid GLB package");
writeFileSync(out,b);
