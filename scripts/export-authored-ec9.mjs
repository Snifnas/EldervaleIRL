// EC9 build-only Godot bridge. Pinned native generator, isolated project.
// No Godot executable or source files are sent to the browser.
import {readFile,writeFile,mkdir,mkdtemp,cp,rm,stat} from 'node:fs/promises';
import {resolve,join} from 'node:path';
import {tmpdir} from 'node:os';
import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import assert from 'node:assert/strict';
const run=promisify(execFile);
const version='4.5.1';
const executable='Godot_v'+version+'-stable_linux.x86_64';
const files=['ec3_accessories.gd','ec4_plate.gd','ec5_gear.gd','accessory_fit.gd','shaders/sublime_stone.gdshader'];
export async function publishAuthored(root,spec){
 const temp=await mkdtemp(join(tmpdir(),'eldervale-ec9-'));
 try{
  const project=join(temp,'project');await mkdir(join(project,'shaders'),{recursive:true});
  for(const name of files)await cp('native/'+name,join(project,name));
  await cp('native/tools/export_ec9.gd',join(project,'export.gd'));
  await writeFile(join(project,'project.godot'),'config_version=5\n[application]\nconfig/name="EC9 export"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n');
  const input=join(temp,'input.json');await writeFile(input,JSON.stringify(spec));
  let godot=process.env.GODOT_BIN;
  if(!godot){
   assert(process.platform==='linux'&&process.arch==='x64','Set GODOT_BIN to a Godot 4.5.1 executable on this platform');
   const archive=join(temp,'godot.zip');
   await run('curl',['--fail','--silent','--show-error','--location','--retry','3','--max-time','180','https://github.com/godotengine/godot/releases/download/'+version+'-stable/'+executable+'.zip','-o',archive],{timeout:200000});
   await run('unzip',['-q',archive,'-d',temp],{timeout:30000});godot=join(temp,executable);
  }
  const ver=await run(godot,['--version'],{timeout:15000});assert(ver.stdout.trim().startsWith(version+'.stable'),'EC9 requires pinned Godot '+version);
  const out=await run(godot,['--headless','--path',project,'--script','res://export.gd','--',input,resolve(root)],{timeout:120000,maxBuffer:2*1024*1024});
  assert(!/SCRIPT ERROR|Parse Error|Failed to load script|Assertion failed|ERROR:/.test(out.stdout+'\n'+out.stderr),out.stdout+'\n'+out.stderr);
  assert(out.stdout.includes('EC9_AUTHORED_OK 32'),out.stdout);
  const manifest=JSON.parse(await readFile(join(root,'authored.json'),'utf8'));
  const published=[];
  assert.equal(Object.keys(manifest).length,32);
  for(const [name,variants] of Object.entries(manifest)){
   assert(spec.items[name],'Unknown authored item '+name);
   for(const g of Object.values(variants)){
    assert(/^[a-z0-9-]+\.bin$/.test(g.file)&&g.format==='ec9-v1'&&Number.isInteger(g.count)&&g.count>=3&&g.count<=150000&&g.count%3===0);
    const bytes=await readFile(join(root,g.file));assert.equal(bytes.length,8+16*g.count);
    assert.equal(bytes.readUInt32LE(0),0x39434545);assert.equal(bytes.readUInt32LE(4),g.count);
    published.push('./ec7/'+g.file);
   }
  }
  assert.equal(published.length,36);assert.equal(new Set(published).size,published.length);
  await rm(join(root,'authored.json'));
  console.log('EC9 original native geometry:',Object.keys(manifest).length,'items,',published.length,'fit meshes');
  return {manifest,published};
 }finally{await rm(temp,{recursive:true,force:true})}
}
