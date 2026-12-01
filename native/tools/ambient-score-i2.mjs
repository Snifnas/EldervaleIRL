// I2 original native soundtrack. All synthesis and arrangements authored for Eldervale.
// Each recipe has its own harmonic voicings, structural form, duration and texture.
const RECIPES={
 home:['warm','arc',348,'0,7,14,16|0,5,12,21|2,9,16,19|0,7,12,14',.26,.08],
 morning:['air','tide',294,'0,7,12,19|5,12,16,21|2,9,14,21|7,14,19,24',.55,.18],
 asleep:['deep','drone',430,'0,7,12|0,5,14|0,7,15|0,7,12',.12,0],
 willow:['bowed','mosaic',386,'0,7,15,19|3,10,14,22|5,12,19,24|0,7,14,15|2,9,17,21',.34,.12],
 things:['tape','arc',402,'0,3,7,14|8,12,15,19|3,7,10,17|10,14,17,24|0,7,12,15',.18,.06],
 victories:['organ','bloom',278,'0,4,9,14|5,9,12,19|0,7,16,21|2,7,14,19',.48,.21],
 'amber-fields':['warm','tide',365,'0,4,7,14|2,7,11,16|5,12,16,19|9,12,16,23|7,14,21,24',.38,.11],
 'forgotten-road':['grain','mosaic',424,'0,7,10,17|3,10,15,19|0,5,12,14|8,15,19,22|5,12,15,22',.60,.14],
 lanterns:['water','drift',453,'0,3,10,14|5,8,15,19|3,7,14,17|0,7,15,22',.32,.05],
 hills:['choir','bloom',332,'0,7,12,16|4,11,16,23|5,9,16,21|2,9,14,19|0,7,14,19',.42,.12],
 observatory:['glass','suspended',470,'0,7,14,23|2,9,16,25|5,12,19,26|0,6,14,21',.40,.17],
 'no-hurry':['mist','drone',485,'0,7,14|0,5,16|0,7,16',.09,0],
 beneath:['deep','suspended',405,'0,7,13|0,6,15|1,8,14|0,7,17',.25,0],
 hearth:['organ','arc',292,'0,4,7,12|5,9,14,17|2,7,12,16|0,5,9,19',.22,.13],
 unwritten:['air','mosaic',322,'0,7,14,21|5,12,16,24|2,9,17,21|9,16,19,24|0,4,14,19',.62,.16],
 stars:['glass','bloom',456,'0,7,14,21|3,10,17,24|8,15,22,27|5,12,19,26|0,7,16,23',.30,.20],
 memories:['tape','drift',478,'0,3,7,10|3,7,12,14|8,12,15,19|5,8,12,17|0,7,10,19',.14,.04],
 'day-spent':['warm','arc',306,'0,4,7,11|5,9,12,16|4,7,11,14|2,5,9,12|0,7,12,16',.20,.05],
 hollow:['bowed','suspended',447,'0,7,15|1,8,13,20|0,5,12,17|6,13,17,22|0,7,14',.35,.03],
 river:['water','tide',382,'0,5,12,19|2,9,14,17|7,12,16,21|5,12,17,21|0,7,14,16',.64,.15],
 'little-things':['muted','mosaic',271,'0,4,7,14|4,9,11,16|5,12,16,19|2,9,12,17',.46,.30],
 giant:['deep','drone',506,'0,7,12,19|0,3,10,15|0,5,12,20|0,7,14,19',.13,0],
 tomorrow:['air','bloom',312,'0,7,12,16|2,9,14,21|5,12,19,23|7,14,19,24|0,7,16,21',.70,.20],
 homeward:['tape','arc',364,'0,4,7,14|9,12,16,19|5,9,12,16|2,7,14,19|0,7,12,16',.23,.04],
 'secret-dawn':['choir','bloom',335,'0,7,14,19|5,12,19,24|9,16,21,26|0,7,16,24',.36,.10],
 'secret-rain':['water','suspended',419,'0,3,10,17|2,9,15,22|5,12,15,24|0,7,14,22',.50,.09],
 'secret-midnight':['glass','drone',493,'0,7,14|0,10,21|0,5,18|0,7,24',.19,.06],
 'secret-hollow':['grain','drift',397,'0,7,13,20|3,10,16,23|1,8,15,20|0,5,14,19',.44,.02],
 'secret-hearth':['muted','arc',282,'0,4,9,12|5,9,14,19|2,7,11,16|0,7,12,19',.29,.19],
 'secret-road':['bowed','tide',354,'0,7,14,16|4,11,16,19|2,9,16,21|5,12,19,24',.48,.08],
 'story-oath':['organ','suspended',374,'0,7,12,15|5,12,19,22|3,10,14,19|0,7,12,19',.27,.03],
 'story-frontier':['grain','bloom',363,'0,7,14,19|2,9,16,23|9,16,21,24|5,12,16,24|0,7,14,21',.66,.14],
 'story-legend':['choir','arc',416,'0,3,7,14|8,15,19,24|5,12,17,20|3,10,15,22|0,7,14,15',.21,.05],
 'story-ending':['warm','bloom',521,'0,7,12,16|5,12,16,21|9,16,19,24|2,9,14,19|7,14,21,24|0,7,14,16',.30,.08]
};
// Spectra, detune cents, noise, modulation, stereo width. No piano or rhythmic percussion.
const VOICES={
 warm:[[1,.22,.07,.035],7,.012,.08,.72],
 air:[[1,.08,.20,.045,.02],11,.10,.10,.92],
 deep:[[1,.36,.10,.025],3,.015,.04,.48],
 bowed:[[1,.44,.17,.07,.026],5,.028,.16,.68],
 tape:[[1,.30,.05,.014],8,.055,.11,.62],
 organ:[[1,.14,.33,.06,.10],2,.006,.035,.56],
 grain:[[1,.09,.18,.07,.05],15,.16,.24,.98],
 water:[[1,.18,.09,.12,.02],9,.08,.18,.90],
 choir:[[1,.12,.32,.13,.025],9,.035,.12,.84],
 glass:[[1,.025,.13,.025,.045,.013],4,.008,.075,.94],
 mist:[[1,.06,.018],12,.06,.035,1],
 muted:[[1,.31,.06,.025],4,.022,.09,.50]
};
const FORMS={
 arc:[.14,.18,.22,.20,.16,.10],
 tide:[.11,.16,.12,.20,.15,.14,.12],
 drone:[.26,.27,.25,.22],
 mosaic:[.09,.13,.08,.17,.12,.15,.12,.14],
 bloom:[.12,.15,.20,.25,.17,.11],
 drift:[.20,.16,.24,.18,.22],
 suspended:[.24,.14,.20,.16,.26]
};
const TAU=Math.PI*2,SIZE=4096,MASK=SIZE-1;
const sine=Float32Array.from({length:SIZE},(_,i)=>Math.sin(TAU*i/SIZE));
const tables=Object.fromEntries(Object.entries(VOICES).map(([k,v])=>[k,Float32Array.from({length:SIZE},(_,i)=>{
 const norm=v[0].reduce((a,b)=>a+b,0);return v[0].reduce((sum,h,j)=>sum+h*sine[(i*(j+1))&MASK],0)/norm;
})]));
const hz=n=>440*2**((n-69)/12);
const clamp=(v,l,h)=>Math.max(l,Math.min(h,v));
const smooth=x=>{x=clamp(x,0,1);return x*x*(3-2*x)};
const seedFor=s=>[...s].reduce((a,c)=>Math.imul(a,31)+c.charCodeAt(0),64)>>>0;
function random(seed){return ()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296)}
function sample(table,p){const i=p|0,f=p-i;return table[i&MASK]+(table[(i+1)&MASK]-table[i&MASK])*f}
export const arrangementIds=Object.keys(RECIPES);
export function arrangement(track){
 const row=RECIPES[track.id];if(!row)throw Error('Missing I2 arrangement '+track.id);
 const [family,form,duration,notation,motion,accent]=row;
 return {family,form,duration,voicings:notation.split('|').map(s=>s.split(',').map(Number)),motion,accent};
}
export function composeAmbient(track){
 const a=arrangement(track),rng=random(seedFor(track.id+'-i2')),events=[],root=43+track.key;
 const add=(start,span,pitch,gain,voice,pan,attack,release)=>{
  start=Math.max(0,start);span=Math.min(span,a.duration-start);
  if(span<.3)return;
  events.push({start,span,pitch,gain,voice,pan,attack:Math.min(attack,span*.48),release:Math.min(release,span*.48),seed:Math.floor(rng()*4294967296)});
 };
 // Unequal, beat-free sections. Overlapping sustained voices enter independently.
 let cursor=0;
 const weights=FORMS[a.form];
 // Pedal-drone and suspended forms hold a single continuous foundation.
 if(a.form==="drone"||a.form==="suspended")add(0,a.duration-2,root-12,.075,"deep",0,24,28);
 for(let section=0;section<weights.length;section++){
  const length=weights[section]*(a.duration-10),phase=(section+.5)/weights.length;
  const chord=a.voicings[section%a.voicings.length];
  const shape={
   arc:.54+.46*Math.sin(Math.PI*phase),
   tide:[.70,.96,.58,1,.65,.90,.48][section],
   drone:.74+.16*Math.sin(Math.PI*phase),
   mosaic:[.76,.49,1,.60,.90,.52,.86,.54][section],
   bloom:[.46,.63,.82,1,.78,.55][section],
   drift:[.77,.52,.89,.54,.75][section],
   suspended:[.60,.84,.72,.90,.61][section]
  };
  const arc=shape[a.form];
  const sparse=a.form==='drone'||a.form==='suspended';
  if(!sparse)add(cursor,length+9,root+chord[0]-12,.10*arc,'deep',0,10,15);
  for(let j=0;j<chord.length;j++){
   const stagger=j*(sparse?3.7:a.form==="mosaic"?2.8:1.9)+rng()*2;
   let pitch=root+chord[j]+(j===0?0:12);
   while(pitch>83)pitch-=12;
   const pan=(j%2===0?-1:1)*(.18+j*.10)*VOICES[a.family][4];
   // The quietest mosaic sections use partial voicings and leave air between phrases.
   if(a.form==='mosaic'&&section%3===1&&j>=2)continue;
   const overlap=a.form==='drift'&&section%2===1?2:10;
   const opening=a.family==='bowed'?12:a.family==='mist'?15:6;
   const ending=a.family==='glass'?18:a.family==='tape'?13:9;
   add(cursor+stagger,length+overlap-stagger,pitch,(j===0?.12:.082)*arc,a.family,pan,opening+rng()*8,ending+rng()*8);
   if(!sparse&&section>0&&section<weights.length-1&&j===1){
    const secondary=a.family==='glass'?'mist':a.family==='deep'?'bowed':'air';
    add(cursor+length*.40,length*.70,Math.min(83,root+chord[j]+12),.046*arc,secondary,-pan,9,12);
   }
  }
  if(['drift','mosaic','tide'].includes(a.form)){
   const voice=a.family==='water'?'mist':a.family;
   add(cursor+length*.22,length*.48,root+chord[chord.length-1],.045*arc,voice,.52,8,10);
  }
  if(a.accent>0&&section>0&&section<weights.length-1&&rng()<a.accent*2.7){
   // Distant swelling overtone, not a repeating melody.
   const voice=a.family==='muted'?'muted':a.family==='glass'?'glass':'air';
   const note=root+chord[(section+1)%chord.length]+12;
   add(cursor+length*(.45+rng()*.24),Math.min(14,length*.40),Math.min(86,note),.036*arc,voice,(rng()-.5)*1.2,3.8,7);
  }
  cursor+=length;
 }
 return {...a,events};
}
export function renderAmbient(track,rate=22050,limit=Infinity){
 if(!Number.isFinite(rate)||rate<4000||rate>48000)throw Error('Invalid render rate');
 const score=composeAmbient(track),duration=Math.min(score.duration,limit);
 if(!Number.isFinite(duration)||duration<=0)throw Error('Invalid duration');
 const n=Math.ceil(duration*rate),left=new Float32Array(n),right=new Float32Array(n);
 for(const e of score.events){
  const at=Math.round(e.start*rate),count=Math.min(n-at,Math.ceil(e.span*rate));
  if(count<=0)continue;
  const rng=random(e.seed),v=VOICES[e.voice],table=tables[e.voice];
  const step=hz(e.pitch)*SIZE/rate,detune=2**(v[1]/1200),motion=score.motion;
  // Partial ratios and movement differ by synthesis family, not only EQ.
  const ratios={glass:[2.011,2.73],choir:[1.003,2.001],air:[1.004,2.0],organ:[2,1.5],grain:[1.497,1.008],water:[1.002,1.503],deep:[.5,1.002],muted:[2.002,1.005]};
  const ratio=ratios[e.voice]||[detune,1/detune];
  const qStep=step*ratio[0],rStep=step*ratio[1];
  let p=rng()*SIZE,q=rng()*SIZE,r=rng()*SIZE,noise=0,mod=rng()*SIZE,texture=rng()*SIZE;
  const ms=SIZE*(.035+motion*.11)/rate,ts=SIZE*(.073+motion*.19)/rate;
  const isGrain=e.voice==='grain',isTape=e.voice==='tape',isBowed=e.voice==='bowed',isGlass=e.voice==='glass',isWater=e.voice==='water',isMuted=e.voice==='muted';
  const mainWeight=isGlass?.81:isMuted?.82:.68,partialWeight=isGlass?.12:isMuted?.12:.22;
  const attack=Math.max(1,e.attack*rate),release=Math.max(1,e.release*rate),span=e.span*rate;
  for(let j=0;j<count;j++){
   const wob=sine[(mod|0)&MASK];
   const slow=sine[(texture|0)&MASK];
   const grainWindow=isGrain?.50+.50*smooth(.5+.5*slow):1;
   const swell=isBowed?.74+.26*smooth(.5+.5*wob):isWater?.84+.16*slow:1;
   const tail=isMuted?1-.40*smooth(j/span):1;
   const env=smooth(j/attack)*smooth((span-j)/release)*e.gain*(.90+.10*wob)*grainWindow*swell*tail;
   noise+=(isTape?.008:isWater?.018:.035)*((rng()*2-1)-noise);
   const main=sample(table,p)*mainWeight+sample(table,q)*partialWeight+noise*v[2];
   const side=sample(table,r)*.20*v[4]*(isGlass?.50+.50*smooth(.5+.5*slow):1);
   const pan=clamp(e.pan+wob*motion*.20,-.9,.9);
   left[at+j]+=env*(main*(1-pan*.45)+side);
   right[at+j]+=env*(main*(1+pan*.45)-side);
   const flutter=1+wob*v[3]*motion*.013+(isTape?slow*.0016:0);
   p+=step*flutter;q+=qStep;r+=rStep;mod+=ms;texture+=ts;
   if(p>=SIZE)p%=SIZE;if(q>=SIZE)q%=SIZE;if(r>=SIZE)r%=SIZE;if(mod>=SIZE)mod-=SIZE;if(texture>=SIZE)texture-=SIZE;
  }
 }
 // Damped stereo cross-fed reflections, stable sub-unity feedback.
 const d1=Math.round(rate*.173),d2=Math.round(rate*.311),d3=Math.round(rate*.527),d4=Math.round(rate*.883);
 let dampL=0,dampR=0,peak=0,energy=0;
 const fadeIn=Math.min(6,duration*.18)*rate,fadeOut=Math.min(12,duration*.25)*rate;
 for(let i=0;i<n;i++){
  const l=left[i],r=right[i];
  const echoL=(i>=d1?right[i-d1]*.13:0)+(i>=d3?left[i-d3]*.16:0)+(i>=d4?right[i-d4]*.10:0);
  const echoR=(i>=d2?left[i-d2]*.15:0)+(i>=d3?right[i-d3]*.14:0)+(i>=d4?left[i-d4]*.10:0);
  dampL+=.23*(echoL-dampL);dampR+=.23*(echoR-dampR);
  const fade=smooth(i/fadeIn)*smooth((n-1-i)/fadeOut);
  const a=left[i]=(l+dampL)*fade,b=right[i]=(r+dampR)*fade;
  peak=Math.max(peak,Math.abs(a),Math.abs(b));energy+=a*a+b*b;
 }
 const rms=Math.sqrt(energy/(2*n));
 const gain=Math.min(4,.080/(rms||1),.55/(peak||1));
 const samples=new Float32Array(n*2);
 for(let i=0;i<n;i++){samples[2*i]=left[i]*gain;samples[2*i+1]=right[i]*gain}
 return {samples,rate,duration,channels:2,family:score.family,form:score.form};
}
