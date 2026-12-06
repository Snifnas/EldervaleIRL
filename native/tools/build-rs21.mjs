// Offline authoring only. Install pako@2.1.0 and jpeg-js@0.4.4 in a scratch directory.
import {readFileSync,writeFileSync,mkdirSync} from "node:fs";
import {resolve,join} from "node:path";
import {createHash} from "node:crypto";
import {createRequire} from "node:module";
import {parseGLB,build,writeGLB,render,reviewOriginal,comparison,thumbnail} from "./rs21-core.mjs";
const [oldPath,sourceDir,outDir]=process.argv.slice(2);
if(!outDir)throw Error("Usage: node build-rs21.mjs RS2_GLB CHARACTERCREATOR_OUTPUT_DIR OUTPUT_DIR");
const require=createRequire(resolve(process.env.RS21_DEPS||process.cwd(),"package.json"));
const {inflate,deflate}=require("pako"),jpeg=require("jpeg-js");
function pinned(path,sha){const b=readFileSync(path),h=createHash("sha1").update("blob "+b.length+"\0").update(b).digest("hex");if(h!==sha)throw Error("Unexpected source blob: "+path+" "+h);return parseGLB(b);}
const old=pinned(oldPath,"fb6de218b56c9464a298a1351acac7b29ac5f6f3"),
base=pinned(join(sourceDir,"base_body.glb"),"a5632913dddae4f7f50188e9f8eb273b78d7d1b0"),
hair=pinned(join(sourceDir,"hair_short02.glb"),"55243e1eb018ca44bd890f9acacb8c874eeb96f8"),
boot=pinned(join(sourceDir,"clothing_boots.glb"),"7fea477d6496c9ccbfc4694a06ecebe9ed80abec");
const m=build(old,base,hair,boot,{inflate,deflate,jpeg:jpeg.decode,jpegEncode:jpeg.encode}),g=writeGLB(m),a=reviewOriginal(old);
const full=render(m,deflate),head=render(m,deflate,true);
mkdirSync(outDir,{recursive:true});
for(const [name,data] of Object.entries({"candidate.glb":g.glb,"review.png":full,"head-review.png":head,"comparison.png":comparison(render(a,deflate),full,inflate,deflate),"head-comparison.png":comparison(render(a,deflate,true),head,inflate,deflate),"thumbnail.png":thumbnail(full,inflate,deflate)}))writeFileSync(join(outDir,name),data);
console.log(JSON.stringify({triangles:m.faces.length,vertices:g.vertices,meshes:g.json.meshes.length,textureCount:g.json.images.length,bytes:g.glb.length},null,2));
