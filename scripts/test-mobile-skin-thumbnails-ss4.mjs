import assert from "node:assert/strict";
import {readFile} from "node:fs/promises";
import {createHash} from "node:crypto";
import {rasterizePortrait} from "./publish-skin-thumbnails.mjs";
import {skinThumbnail} from "../shared/skins/wardrobe.mjs";
const sha=b=>createHash("sha256").update(b).digest("hex");
// Actual raster depth, transparent border, geometry, material and texture checks.
const triangle=(z,factor)=>({positions:new Float32Array([-1,-1,z,1,-1,z,0,1,z]),indices:new Uint32Array([0,1,2]),factor,doubleSided:true});
const back=triangle(0,[0,0,1,1]),front=triangle(1,[1,0,0,1]);
const shot=rasterizePortrait([back,front],{size:64,yaw:12*Math.PI/180}),center=(32*64+32)*4;
assert.equal(shot.rgba[3],0);assert(shot.rgba[center]>150&&shot.rgba[center+2]<10&&shot.rgba[center+3]===255);assert(shot.visible>500);assert.equal(shot.triangles,2);
assert.throws(()=>rasterizePortrait([],{size:64}),/Empty/);
const root=new URL("../dist/ma/",import.meta.url),read=async n=>JSON.parse(await readFile(new URL(n,root),"utf8"));
const previews=await read("skin-previews.json"),manifest=await read("skin-thumbnails.json"),base=await read("catalog.json"),catalogue=JSON.parse(await readFile(new URL("../shared/skins/catalog-v1.json",import.meta.url),"utf8"));
const expected={...Object.fromEntries(Object.entries(previews.models).map(([id,r])=>[id,r.sha256]))};if(base.base)expected[catalogue.base]=base.base.sha256;
assert.deepEqual(Object.keys(manifest.thumbnails).sort(),Object.keys(expected).sort());
const sw=await readFile(new URL("../dist/sw.js",import.meta.url),"utf8"),precache=JSON.parse(sw.match(/const A=(\[[^;]+\]);/)[1]);
for(const [id,sourceSha256] of Object.entries(expected)){
 const r=skinThumbnail(manifest,id,previews,catalogue.base);assert(r);assert.equal(r.sourceSha256,sourceSha256);
 const bytes=await readFile(new URL(r.file,root));assert.equal(bytes.length,r.bytes);assert.equal(sha(bytes),r.sha256);assert(!precache.includes("./ma/"+r.file));assert(sw.includes("./ma/"+r.file));
 const {default:sharp}=await import("sharp"),{data,info}=await sharp(bytes).ensureAlpha().raw().toBuffer({resolveWithObject:true});
 assert.equal(info.width,384);assert.equal(info.height,384);let visible=0,transparent=0;for(let i=3;i<data.length;i+=4){if(data[i]>64)visible++;if(data[i]===0)transparent++}
 assert(visible>384*384*.01&&transparent>384*384*.08,id+" blank or cropped thumbnail");
 assert.equal(skinThumbnail({schema:1,thumbnails:{[id]:{...r,file:"../bad.webp"}}},id,previews,catalogue.base),null);
 if(id!==catalogue.base)assert.equal(skinThumbnail({schema:1,thumbnails:{[id]:{...r,sourceSha256:"f".repeat(64)}}},id,previews,catalogue.base),null);
}
assert.equal(new Set(Object.values(manifest.thumbnails).map(r=>r.sha256)).size,Object.keys(expected).length,"Distinct model-derived artwork");
console.log("SS4 raster depth, verified source provenance, WebP transparency, image budget and lazy cache contract passed");
