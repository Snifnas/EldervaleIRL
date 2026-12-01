// Refine the original licensed head topology without replacing its rig.
// Preserve boundary vertices, material seams, UVs and the four strongest skin weights.
const unit=v=>{const n=Math.hypot(...v);return n>1e-8?v.map(x=>x/n):[0,1,0]};
const avg=(a,b)=>a.map((v,i)=>(v+b[i])/2);
const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);
const edge=(a,b)=>a<b?a+':'+b:b+':'+a;
export function refineHead(attributes,indices){
 const keys=Object.keys(attributes);
 if(!attributes.POSITION||!attributes.NORMAL||!attributes.JOINTS_0||!attributes.WEIGHTS_0||attributes.JOINTS_1||attributes.WEIGHTS_1)throw Error('Unsupported head skin contract');
 if(indices.length%3||indices.some(i=>!Number.isInteger(i)||i<0||i>=attributes.POSITION.length))throw Error('Invalid head indices');
 const count=attributes.POSITION.length;
 if(keys.some(k=>attributes[k].length!==count||attributes[k].some(v=>v.some(x=>!Number.isFinite(x)))))throw Error('Invalid head attributes');
 const used=[...new Set(indices)].sort((a,b)=>a-b), remap=new Map(used.map((v,i)=>[v,i]));
 const out=Object.fromEntries(keys.map(k=>[k,used.map(i=>attributes[k][i].slice())]));
 const ix=indices.map(i=>remap.get(i)),counts=new Map(),edges=new Map();
 for(let i=0;i<ix.length;i+=3)for(const [a,b] of [[ix[i],ix[i+1]],[ix[i+1],ix[i+2]],[ix[i+2],ix[i]]]){let k=edge(a,b);counts.set(k,(counts.get(k)||0)+1)}
 function midpoint(a,b){
  const k=edge(a,b);if(edges.has(k))return edges.get(k);
  const index=out.POSITION.length;
  const n=unit(avg(out.NORMAL[a],out.NORMAL[b]));
  const pa=out.POSITION[a],pb=out.POSITION[b],m=avg(pa,pb);
  // A small curvature correction only on manifold interior edges. Keep crop/UV
  // boundaries unchanged so adjacent primitives cannot open visible cracks.
  if(counts.get(k)===2){
   const va=m.map((v,i)=>v-pa[i]),vb=m.map((v,i)=>v-pb[i]);
   const da=dot(va,out.NORMAL[a]),db=dot(vb,out.NORMAL[b]);
   const correction=-(da+db)*0.25;
   const d=Math.max(-0.0015,Math.min(0.0015,correction));
   for(let i=0;i<3;i++)m[i]+=n[i]*d;
  }
  const weights=new Map();
  for(const v of [a,b])out.JOINTS_0[v].forEach((joint,i)=>weights.set(joint,(weights.get(joint)||0)+out.WEIGHTS_0[v][i]*0.5));
  const top=[...weights].sort((a,b)=>b[1]-a[1]||a[0]-b[0]).slice(0,4);
  while(top.length<4)top.push([0,0]);
  const sum=top.reduce((s,e)=>s+e[1],0);
  if(sum<=1e-8)throw Error('Unweighted head vertex');
  for(const name of keys){
   let value=avg(out[name][a],out[name][b]);
   if(name==='POSITION')value=m;
   if(name==='NORMAL')value=n;
   if(name==='JOINTS_0')value=top.map(e=>e[0]);
   if(name==='WEIGHTS_0')value=top.map(e=>e[1]/sum);
   if(name==='TANGENT')value=[...unit(value.slice(0,3)),out[name][a][3]<0?-1:1];
   out[name].push(value);
  }
  edges.set(k,index);return index;
 }
 const result=[];
 for(let i=0;i<ix.length;i+=3){
  const [a,b,c]=ix.slice(i,i+3),ab=midpoint(a,b),bc=midpoint(b,c),ca=midpoint(c,a);
  result.push(a,ab,ca,ab,b,bc,ca,bc,c,ab,bc,ca);
 }
 return {attributes:out,indices:result,before:indices.length/3,after:result.length/3};
}
