// Original deterministic ambient synthesis. No external samples or licences.
// Periodic noise buffers and time-aligned event envelopes avoid loop seams.
const RATE=24000,TAU=Math.PI*2;
function rng(seed){return ()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296*2-1}}
function envelope(t,length){return Math.max(0,Math.sin(Math.PI*Math.min(1,Math.max(0,t/length))))**2}
function noiseLoop(n,seed,alpha){const rand=rng(seed),raw=new Float32Array(n);for(let i=0;i<n;i++)raw[i]=rand();let low=0;const out=new Float32Array(n);for(let j=0;j<2;j++)for(let i=0;i<n;i++){low+=alpha*(raw[i]-low);if(j)out[i]=low}return out}
function normalise(data,peak){let max=0;for(let s of data)max=Math.max(max,Math.abs(s));if(max>0)for(let i=0;i<data.length;i++)data[i]*=peak/max;return data}
export function ambience(kind){
 if(!['wind','rain','river','fountain','hearth','cave'].includes(kind))throw Error('Unsupported environmental loop: '+kind);
 const seconds=12,n=RATE*seconds,out=new Float32Array(n),lo=noiseLoop(n,7123+kind.length*97,.012),mid=noiseLoop(n,9881+kind.length*53,.14),hi=noiseLoop(n,6193+kind.length*13,.72);
 const rand=rng(8817+kind.length),events=[];
 if(kind==='fountain')for(let j=0;j<84;j++)events.push({t:(j*seconds/84+seconds+rand()*.058)%seconds,d:.025+(rand()+1)*.026,f:410+(rand()+1)*640,amp:.40+(rand()+1)*.30});
 if(kind==='hearth'||kind==='cave')for(let j=0;j<26;j++)events.push({t:(j*0.47+seconds+rand()*.15)%seconds,d:.025+(rand()+1)*.055,f:140+(rand()+1)*260});
 for(let i=0;i<n;i++){
  const t=i/RATE,phase=TAU*t/seconds;
  if(kind==='wind')out[i]=(lo[i]*.80+mid[i]*.10)*(0.65+.22*Math.sin(phase*3)+.10*Math.sin(phase*7));
  if(kind==='rain')out[i]=(mid[i]*.35+hi[i]*.30)*(0.9+.08*Math.sin(phase*4));
  if(kind==='river')out[i]=(lo[i]*.6+mid[i]*.31+hi[i]*.11)*(0.8+.13*Math.sin(phase*5)+.07*Math.cos(phase*9));
  if(kind==='fountain')out[i]=(hi[i]-mid[i])*.005+mid[i]*.012+lo[i]*.006;
  if(kind==='hearth')out[i]=lo[i]*.23+mid[i]*.07;
  if(kind==='cave')out[i]=lo[i]*.23+Math.sin(phase*24)*.013;
  for(const e of events){const age=(t-e.t+seconds)%seconds;if(age>=e.d)continue;const env=envelope(age,e.d);out[i]+=env*(kind==='fountain'?(e.amp*((mid[i]-lo[i])*.14+(hi[i]-mid[i])*.045+Math.sin(TAU*(e.f*age-900*age*age))*.032)):(hi[i]*.26+Math.sin(TAU*e.f*age)*.13))}
 }
 // Close the periodic seam by crossfading the final 10 ms into the
 // starting sample, preserving a continuous loop without a silent gap.
 const seam=240,first=out[0];for(let i=0;i<seam;i++){const w=(i+1)/seam;out[n-seam+i]=out[n-seam+i]*(1-w)+first*w}
 return {samples:normalise(out,kind==='fountain'?.21:.42),rate:RATE};
}
export function extraStep(kind,variant){
 const n=Math.round(RATE*.22),data=new Float32Array(n),rand=rng(27121+kind.length*99+variant*73);let lp=0;
 for(let i=0;i<n;i++){const t=i/RATE,r=rand();lp+=.14*(r-lp);let s=0;
 if(kind==='stone')s=(.30*Math.sin(TAU*131*t)+.18*Math.sin(TAU*329*t))*Math.exp(-t*48)+(r-lp)*.19*Math.exp(-t*27);
 else if(kind==='snow')s=(r-lp)*.22*Math.exp(-t*17)*(0.5+.5*Math.sin(TAU*32*t))+.22*lp*Math.exp(-t*18);
 else if(kind==='gravel')s=(r-lp)*.32*Math.exp(-t*22)*(0.35+.65*Math.sin(TAU*(19+variant)*t)**2)+lp*.22*Math.exp(-t*29);
 else if(kind==='water')s=(r-lp)*.23*Math.exp(-t*15)*(0.5+.5*Math.sin(TAU*17*t)**2)+lp*.40*Math.exp(-t*18);
 else s=lp*.6*Math.exp(-t*17)+.18*Math.sin(TAU*(90*t-120*t*t))*Math.exp(-t*18)+r*.08*Math.exp(-t*33);
 data[i]=s*Math.min(1,t/.004)*Math.min(1,(n-i)/300)}
 return {samples:normalise(data,.50),rate:RATE};
}
