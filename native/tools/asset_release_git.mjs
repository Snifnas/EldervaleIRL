// Trusted AI7 Git orchestration. Never execute release-branch code in the write job.
import {readFileSync,writeFileSync,mkdirSync,existsSync,lstatSync,readdirSync} from "node:fs";
import {join,dirname,resolve} from "node:path";
import {execFileSync} from "node:child_process";
import {pathToFileURL} from "node:url";
import {isDeepStrictEqual as same} from "node:util";
import {req,slug,revision,readContext,readRegular,readJSON,jsonBytes,verifyOverlay,releaseManifestPath} from "./asset_promote.mjs";
const repoName="Snifnas/EldervaleIRL",repoId=1475099325;
export const workflows={
 "skin-foundation.yml":["checks","database-guard"],
 "mobile-companion.yml":["companion"],
 "native-godot.yml":["build","save-transport","windows-vault","grimoire-recovery","windows-package"]
};
export function branchName(id,base){req(slug(id)&&revision(base),"Invalid release branch identity");return "asset-release/"+id+"/"+base}
export function parseBranch(branch){
 const m=/^asset-release\/([a-z0-9][a-z0-9-]{0,79})\/([0-9a-f]{40})$/.exec(branch??"");
 return m&&slug(m[1])?{id:m[1],base:m[2]}:null;
}
export function verifiedRun(r,branch,sha){
 return r?.head_branch===branch&&r.head_sha===sha&&r.event==="workflow_dispatch"&&r.status==="completed"&&r.conclusion==="success"&&r.repository?.id===repoId&&r.head_repository?.id===repoId&&Number.isSafeInteger(r.id)&&Number.isSafeInteger(r.run_attempt);
}
export function verifiedJobs(jobs,names){
 return Array.isArray(jobs)&&names.every(n=>jobs.filter(j=>j.name===n).length===1&&jobs.find(j=>j.name===n)?.status==="completed"&&jobs.find(j=>j.name===n)?.conclusion==="success");
}
const run=(cmd,args,opts={})=>execFileSync(cmd,args,{encoding:"utf8",stdio:["ignore","pipe","pipe"],timeout:180000,maxBuffer:160*1024*1024,...opts});
const git=(cwd,args,opts={})=>run("git",args,{cwd,...opts});
const head=cwd=>git(cwd,["rev-parse","HEAD"]).trim();
const gh=(args)=>JSON.parse(run("gh",["api","--hostname","github.com",...args]));
const split0=s=>s.split("\0").filter(Boolean);
const manifestPaths=ctx=>[ctx.p.mobile,...(ctx.approval.scope==="companion-native-candidate"?ctx.p.native:[]),ctx.p.shared,ctx.p.mirror,ctx.p.audit];
function regularTree(dir,prefix=""){
 const out=[];
 for(const n of readdirSync(dir)){
  const rel=prefix+n,p=join(dir,n),s=lstatSync(p);
  req(!s.isSymbolicLink(),"Symlink in release overlay");
  if(s.isDirectory())out.push(...regularTree(p,rel+"/"));
  else {req(s.isFile(),"Nonregular release output");out.push(rel)}
 }
 return out.sort();
}
const capFor=(ctx,p)=>p===ctx.p.mobile?20*1024*1024:p===ctx.p.native[0]?32*1024*1024:p===ctx.p.native[1]?24*1024*1024:p===ctx.p.native[2]?20*1024*1024:4*1024*1024;
function readOverlay(ctx,dir,base){
 const p=releaseManifestPath(ctx.source.assetId),expected=manifestPaths(ctx),manifest=readJSON(join(dir,p));
 req(same(regularTree(dir),[...expected,p].sort()),"Unexpected staged paths");
 const actual=new Map(expected.map(x=>[x,readRegular(join(dir,x),capFor(ctx,x))]));
 verifyOverlay(ctx,base,manifest,actual);
 return {manifest,actual};
}
function verifyCommit(cwd,id,base,sha){
 req(revision(sha)&&head(cwd)===base,"Current main is not release base");
 req(git(cwd,["rev-list","--parents","-n","1",sha]).trim()===sha+" "+base,"Release must be exactly one commit on current main");
 const ctx=readContext(cwd,id),p=releaseManifestPath(id),expected=manifestPaths(ctx);
 const diff=split0(git(cwd,["diff-tree","--no-commit-id","--name-only","-r","-z",base,sha])).sort();
 req(same(diff,[...expected,p].sort()),"Unexpected release commit changes");
 const file=f=>{
  const meta=git(cwd,["ls-tree",sha,"--",f]).trim();
  req(/^100644 blob [0-9a-f]{40}\t/.test(meta),"Nonregular release commit file");
  return git(cwd,["show",sha+":"+f],{encoding:null,maxBuffer:capFor(ctx,f)+1024});
 };
 const manifestBytes=file(p);req(manifestBytes.length<=4*1024*1024,"Oversized manifest");
 const manifest=JSON.parse(manifestBytes.toString("utf8"));
 req(manifestBytes.equals(jsonBytes(manifest)),"Noncanonical release manifest");
 const actual=new Map(expected.map(f=>[f,file(f)]));
 verifyOverlay(ctx,base,manifest,actual);
 return manifest;
}
function assertOrigin(cwd){
 req(git(cwd,["remote","get-url","origin"]).trim()==="https://github.com/"+repoName,"Unexpected repository remote");
 req(process.env.GITHUB_REPOSITORY===repoName&&process.env.GITHUB_REF==="refs/heads/main","Release writer must run on trusted main");
}
function dispatch(branch){
 for(const file of Object.keys(workflows))run("gh",["workflow","run",file,"--repo",repoName,"--ref",branch]);
}
export function createLocalCommit(cwd,id,base,dir){
 req(head(cwd)===base,"Stale preparation base");
 const ctx=readContext(cwd,id),{manifest,actual}=readOverlay(ctx,dir,base),p=releaseManifestPath(id);
 req(git(cwd,["status","--porcelain","--untracked-files=no"]).trim()==="","Dirty tracked checkout");
 for(const [f,b] of [...actual,[p,jsonBytes(manifest)]]){
  const dest=join(cwd,f);mkdirSync(dirname(dest),{recursive:true});writeFileSync(dest,b);
 }
 const files=[...actual.keys(),p];
 git(cwd,["add","--",...files]);
 req(same(split0(git(cwd,["diff","--cached","--name-only","-z"])).sort(),files.sort()),"Unexpected staged changes");
 // Build the commit without switching HEAD or changing the checked-out base.
 const tree=git(cwd,["write-tree"]).trim(),sha=git(cwd,["-c","user.name=github-actions[bot]","-c","user.email=41898282+github-actions[bot]@users.noreply.github.com","commit-tree",tree,"-p",base,"-m","AI7 reviewed skin release: "+id]).trim();
 git(cwd,["reset","--hard",base]); // Disposable runner only; remove only known newly added paths.
 verifyCommit(cwd,id,base,sha);
 return sha;
}
function prepare(cwd,id,base,dir){
 assertOrigin(cwd);const branch=branchName(id,base);
 req(git(cwd,["ls-remote","--heads","origin","refs/heads/"+branch]).trim()==="","Release branch already exists");
 const main=git(cwd,["ls-remote","--heads","origin","refs/heads/main"]).trim().split(/\s+/)[0];
 req(main===base,"Main advanced; prepare again");
 const sha=createLocalCommit(cwd,id,base,dir);
 // A create-only lease; never overwrite another branch or force main.
 git(cwd,["push","--force-with-lease=refs/heads/"+branch+":","origin",sha+":refs/heads/"+branch]);
 console.log("AI7 validation branch created",branch,sha);
 dispatch(branch);
}
function promote(cwd,branch,sha){
 assertOrigin(cwd);const spec=parseBranch(branch);req(spec&&revision(sha),"Invalid release event");
 const {id,base}=spec;
 if(head(cwd)!==base){console.log("AI7 stale base; reprepare from current main");return false}
 const remote=git(cwd,["ls-remote","--heads","origin","refs/heads/"+branch]).trim().split(/\s+/)[0];
 if(remote!==sha){console.log("AI7 stale validation branch");return false}
 git(cwd,["fetch","--no-tags","--depth=2","origin","refs/heads/"+branch]);
 req(git(cwd,["rev-parse","FETCH_HEAD"]).trim()===sha,"Branch changed during fetch");
 verifyCommit(cwd,id,base,sha);
 for(const [file,names] of Object.entries(workflows)){
  // API response, not user-supplied attestation. Latest dispatch for exact SHA/branch only.
  const data=gh(["-X","GET","repos/"+repoName+"/actions/workflows/"+file+"/runs","-f","branch="+branch,"-f","head_sha="+sha,"-f","event=workflow_dispatch","-f","per_page=10"]);
  const r=data.workflow_runs?.[0];
  if(!verifiedRun(r,branch,sha)){console.log("AI7 promotion blocked or awaiting",file);return false}
  const j=gh(["repos/"+repoName+"/actions/runs/"+r.id+"/attempts/"+r.run_attempt+"/jobs?per_page=100"]);
  if(j.total_count!==j.jobs?.length||!verifiedJobs(j.jobs,names)){console.log("AI7 required jobs incomplete",file);return false}
 }
 const main=git(cwd,["ls-remote","--heads","origin","refs/heads/main"]).trim().split(/\s+/)[0];
 if(main!==base){console.log("AI7 main advanced; reprepare");return false}
 // A normal fast-forward push is atomic and refuses a concurrent divergent main.
 git(cwd,["push","origin",sha+":refs/heads/main"]);
 console.log("AI7 promoted reviewed exact revision",sha);
 // Actions-token pushes do not launch push workflows. Dispatch final main checks.
 dispatch("main");
 return true;
}
if(process.argv[1]&&pathToFileURL(resolve(process.argv[1])).href===import.meta.url){
 try{
  const [mode,a,b,c]=process.argv.slice(2),cwd=process.cwd();
  if(mode==="prepare")prepare(cwd,a,b,c);
  else if(mode==="promote")promote(cwd,a,b);
  else throw Error("Unknown release command");
 }catch(e){console.error("AI7 release blocked:",String(e.message).split("\n")[0].slice(0,200));process.exitCode=1}
}
