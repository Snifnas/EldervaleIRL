// Original Eldervale LV4 synthesis; regenerate with node native/tools/level-up-audio.mjs.
import fs from 'node:fs/promises';
function render(name){
 const rate=24000; const TAU=Math.PI*2;
 const configs={
 normal:{length:2.55,root:62,notes:[0,4,7,12],chord:[0,4,7,12],extra:0.0},
 milestone:{length:2.95,root:60,notes:[0,7,12,16],chord:[0,4,7,11,12],extra:0.14},
 major:{length:3.18,root:62,notes:[0,5,9,12],chord:[0,4,7,9,12],extra:0.22},
 elite:{length:3.38,root:65,notes:[0,3,7,14],chord:[0,4,7,12,16],extra:0.30},
 mastery:{length:4.15,root:60,notes:[0,7,12,19],chord:[0,4,7,12,16,19],extra:0.40}
 };
 const cfg=configs[name], duration=cfg?cfg.length:({launch:0.55,burst:0.82,glimmer:0.70}[name]);
 if(!duration)throw Error("Unknown level-up cue "+name);
 const n=Math.round(rate*duration), samples=new Float32Array(n);
 const hz=m=>440*Math.pow(2,(m-69)/12);
 const env=(t,a,d)=>t<0?0:Math.min(1,t/a)*Math.exp(-t/d);
 let seed=183721+name.length*771,low=0,last=0;
 const noise=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296*2-1};
 if(cfg){
  const starts=[0.06,0.25,0.46,0.85];
  const bells=cfg.notes.map((v,i)=>[hz(cfg.root+12+v),starts[i]]);
  const chord=cfg.chord.map((v,i)=>[hz(cfg.root-12+v),0.83+i*0.015]);
  for(let i=0;i<n;i++){
   const t=i/rate; let y=0;
   for(const [f,start] of bells){
    for(const [delay,gain] of [[0,1],[0.067,0.18],[0.142,0.095]]){
     const u=t-start-delay;
     if(u<0)continue;
     const a=env(u,0.012,0.48);
     y+=gain*a*(Math.sin(TAU*f*u)*0.102+Math.sin(TAU*f*2.013*u)*0.042*Math.exp(-u*2.6)+Math.sin(TAU*f*3.86*u)*0.014*Math.exp(-u*8));
    }
   }
   for(const [f,start] of chord){
    const u=t-start;if(u<0)continue;
    const a=env(u,0.115,0.95+cfg.extra);
    const vibrato=0.11*Math.sin(TAU*4.8*u);
    y+=a*(Math.sin(TAU*f*u+vibrato)*0.055+Math.sin(TAU*f*2*u+0.4*vibrato)*0.020+Math.sin(TAU*f*3.001*u)*0.008);
   }
   const b=t-0.85;
   if(b>=0)y+=env(b,0.022,0.28)*(Math.sin(TAU*hz(cfg.root-24)*b)*0.10+Math.sin(TAU*hz(cfg.root-12)*b)*0.025);
   if(cfg.extra>0){
    const u=t-1.42;if(u>=0)y+=env(u,0.025,0.68)*cfg.extra*(Math.sin(TAU*hz(cfg.root+19)*u)*0.14+Math.sin(TAU*hz(cfg.root+24)*u)*0.07);
   }
   const s=noise();low=low*0.96+s*0.04;
   const shimmer=Math.max(0,Math.sin(Math.PI*Math.min(1,t/0.85)))*0.015*(s-low);
   samples[i]=(y+shimmer)*Math.min(1,(duration-t)/0.28);
  }
 }else{
  for(let i=0;i<n;i++){
   const t=i/rate,white=noise();low=0.91*low+0.09*white;const hi=white-low;
   let y=0;
   if(name==="launch"){
    const e=Math.sin(Math.PI*t/duration)**1.4;
    y=e*(0.23*hi+0.14*low+0.035*Math.sin(TAU*(310*t+460*t*t)));
   }else if(name==="burst"){
    const e=env(t,0.008,0.115), crack=env(t,0.005,0.033);
    y=0.55*low*e+0.19*hi*crack+0.16*Math.sin(TAU*(70*t+2.3*(1-Math.exp(-t*18))))*e;
    if(i%457===0)last=white;
    y+=0.055*hi*Math.abs(last)*Math.exp(-t*5);
   }else{
    y=env(t,0.012,0.20)*(0.10*Math.sin(TAU*880*t)+0.04*Math.sin(TAU*1321*t)+0.025*hi);
   }
   samples[i]=y*Math.min(1,(duration-t)/0.08);
  }
 }
 let peak=0;for(const x of samples)peak=Math.max(peak,Math.abs(x));
 const target=cfg?0.68:name==="burst"?0.56:0.40;
 const gain=target/Math.max(peak,0.00001);
 for(let i=0;i<n;i++)samples[i]*=gain;
 return {samples,rate};
}
function wav({samples,rate}){
 const b=new Uint8Array(44+samples.length*2),d=new DataView(b.buffer);
 const ascii=(s,o)=>{for(let i=0;i<s.length;i++)b[o+i]=s.charCodeAt(i)};
 ascii("RIFF",0);d.setUint32(4,b.length-8,true);ascii("WAVEfmt ",8);d.setUint32(16,16,true);d.setUint16(20,1,true);d.setUint16(22,1,true);d.setUint32(24,rate,true);d.setUint32(28,rate*2,true);d.setUint16(32,2,true);d.setUint16(34,16,true);ascii("data",36);d.setUint32(40,b.length-44,true);
 for(let i=0;i<samples.length;i++)d.setInt16(44+2*i,Math.round(Math.max(-1,Math.min(1,samples[i]))*32767),true);
 return b;
}
const root=new URL('../assets/audio/level-up/',import.meta.url);
await fs.mkdir(root,{recursive:true});
for(const name of ["normal","milestone","major","elite","mastery","launch","burst","glimmer"]){await fs.writeFile(new URL(name+'.wav',root),wav(render(name)));}
