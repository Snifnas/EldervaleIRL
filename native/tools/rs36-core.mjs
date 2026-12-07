// RS3 isolated candidate builder. Source weights: CC0 CharacterCreator. Legacy bones and tracks are copied byte-for-byte; no runtime loader changes.
function buildRS36(candidateBytes,legacyBytes,sourceBytes,{baseline=false}={}){
 const assert=(x,m)=>{if(!x)throw Error(m)}, clone=x=>JSON.parse(JSON.stringify(x)), add=(a,b)=>a.map((v,k)=>v+b[k]),sub=(a,b)=>a.map((v,k)=>v-b[k]),mul=(a,n)=>a.map(v=>v*n),dot=(a,b)=>a.reduce((s,v,k)=>s+v*b[k],0),cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],mag=a=>Math.hypot(...a),unit=a=>mul(a,1/Math.max(1e-12,mag(a))),dist=(a,b)=>dot(sub(a,b),sub(a,b)),round=x=>Math.round(x*1e6)/1e6,align=n=>(n+3)&~3;
 function parse(b){let v=new DataView(b.buffer,b.byteOffset,b.byteLength),n=v.getUint32(12,true),s="";assert(v.getUint32(0,true)===0x46546c67&&v.getUint32(8,true)===b.length,"GLB header");for(let i=20;i<20+n;i+=16000)s+=String.fromCharCode(...b.subarray(i,Math.min(i+16000,20+n)));return {j:JSON.parse(s),b:b.subarray(28+n),d:new DataView(b.buffer,b.byteOffset+28+n,b.length-28-n)}}
 const c=parse(candidateBytes),d=parse(legacyBytes),s=parse(sourceBytes),dims={SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT4:16},types={5126:["getFloat32",4],5125:["getUint32",4],5123:["getUint16",2],5122:["getInt16",2],5121:["getUint8",1],5120:["getInt8",1]};
 function read(g,i){let a=g.j.accessors[i],v=g.j.bufferViews[a.bufferView],n=dims[a.type],[fn,z]=types[a.componentType],o=(v.byteOffset||0)+(a.byteOffset||0);assert(!a.sparse,"sparse accessor");return Array.from({length:a.count},(_,k)=>Array.from({length:n},(_,t)=>{let x=g.d[fn](o+k*(v.byteStride||n*z)+t*z,true);return a.normalized?Math.max(-1,x/({5125:4294967295,5123:65535,5121:255,5122:32767,5120:127}[a.componentType])):x}))}
 const cs=c.j.meshes.find(m=>m.name==="rs21_body").primitives[0],ss=s.j.meshes[0].primitives[0],cp=read(c,cs.attributes.POSITION),cu=read(c,cs.attributes.TEXCOORD_0),sp=read(s,ss.attributes.POSITION),su=read(s,ss.attributes.TEXCOORD_0),sj=read(s,ss.attributes.JOINTS_0),sw=read(s,ss.attributes.WEIGHTS_0),srcSkin=s.j.skins[0],dstSkin=d.j.skins[0],sn=srcSkin.joints.map(i=>s.j.nodes[i].name),dn=dstSkin.joints.map(i=>d.j.nodes[i].name),si=new Map(sn.map((n,i)=>[n.toLowerCase(),i])),di=new Map(dn.map((n,i)=>[n.toLowerCase(),i])),mapping=sn.map(n=>di.get(n.toLowerCase()));
 assert(mapping.every(Number.isInteger)&&new Set(mapping).size===53&&dn.length===65,"joint contract");
 const sib=read(s,srcSkin.inverseBindMatrices),dib=read(d,dstSkin.inverseBindMatrices),pivot=m=>[0,1,2].map(k=>-(m[k*4]*m[12]+m[k*4+1]*m[13]+m[k*4+2]*m[14])),sourceP=sib.map(pivot),destP=dib.map(pivot),uvKey=u=>u.map(x=>Math.round(x*1e5)).join(":"),posKey=u=>u.map(x=>Math.round(x*1e6)).join(":"),uvMap=new Map();
 for(let i=0;i<su.length;i++){let k=uvKey(su[i]);if(!uvMap.has(k))uvMap.set(k,[]);uvMap.get(k).push(i)}
 function normWeights(w){let a=[...w.entries()].filter(x=>x[1]>1e-7).sort((a,b)=>b[1]-a[1]||a[0]-b[0]).slice(0,4),t=a.reduce((s,v)=>s+v[1],0);assert(t>0,"empty skin weights");while(a.length<4)a.push([0,0]);return a.map(([i,w])=>[i,w/t])}
 function addWeights(m,w,f=1){for(let [i,v] of w)if(v>0)m.set(i,(m.get(i)||0)+v*f)}
 function sourceWeights(i){let w=new Map();for(let j=0;j<4;j++)if(sw[i][j]>0)w.set(sj[i][j],(w.get(sj[i][j])||0)+sw[i][j]);return normWeights(w)}
 function kd(rows,depth=0){if(!rows.length)return null;let axis=depth%3;rows.sort((a,b)=>a.p[axis]-b.p[axis]);let k=rows.length>>1;return {r:rows[k],axis,l:kd(rows.slice(0,k),depth+1),h:kd(rows.slice(k+1),depth+1)}}
 function nearest(t,p,k=5){let best=[];function visit(n){if(!n)return;let delta=p[n.axis]-n.r.p[n.axis],ds=dist(p,n.r.p);if(best.length<k||ds<best[best.length-1].ds){best.push({r:n.r,ds});best.sort((a,b)=>a.ds-b.ds);if(best.length>k)best.pop()}visit(delta<0?n.l:n.h);if(best.length<k||delta*delta<=best[best.length-1].ds)visit(delta<0?n.h:n.l)}visit(t);return best}
 function nearWeights(t,p,k=6){let m=new Map();for(let n of nearest(t,p,k))addWeights(m,n.r.w,1/(1e-6+n.ds));return normWeights(m)}
 const pairs=[],bw=cp.map((p,i)=>{let ids=uvMap.get(uvKey(cu[i]));if(!ids)return null;let approx=[p[0]/1.09,p[1]/1.073,(p[2]+.025)/1.07],id=ids.reduce((a,b)=>dist(sp[a],approx)<=dist(sp[b],approx)?a:b);pairs.push({a:sp[id],b:p,i});return sourceWeights(id)});
 assert(pairs.length>12000,"UV weight correspondence");const matchTree=kd(pairs.map(o=>({p:o.b,w:bw[o.i]})));
 for(let i=0;i<cp.length;i++)if(!bw[i])bw[i]=nearWeights(matchTree,cp[i]);
 function weldGraph(pos,ix){let map=new Map(),vertices=[],ids=[],groups=[],adj=[];for(let i=0;i<pos.length;i++){let k=posKey(pos[i]),v=map.get(k);if(v===undefined){v=vertices.length;map.set(k,v);vertices.push(pos[i]);groups.push([]);adj.push(new Set())}ids.push(v);groups[v].push(i)}let edges=[];for(let i=0;i<ix.length;i+=3){let a=ids[ix[i]],b=ids[ix[i+1]],c=ids[ix[i+2]];for(let [u,v] of [[a,b],[b,c],[c,a]])if(u!==v&&!adj[u].has(v)){adj[u].add(v);adj[v].add(u);let l=Math.sqrt(dist(vertices[u],vertices[v]));if(l>1e-6)edges.push([u,v,l])}}return {vertices,ids,groups,adj,edges}}
 const bodyGraph=weldGraph(cp,read(c,cs.indices).flat());
 function smoothWeights(w,graph,passes=2){let q=graph.groups.map(ids=>{let m=new Map();for(let i of ids)addWeights(m,w[i]);return normWeights(m)});for(let t=0;t<passes;t++){q=q.map((v,i)=>{let m=new Map();addWeights(m,v,.78);let a=graph.adj[i];for(let j of a)addWeights(m,q[j],.22/Math.max(1,a.size));return normWeights(m)})}return graph.ids.map(i=>q[i])}
 const bodyW=smoothWeights(bw,bodyGraph,5),bt=kd(cp.map((p,i)=>({p,w:bodyW[i]}))),st=kd(pairs.map(o=>({p:o.a,delta:sub(o.b,o.a),w:bodyW[o.i]})));
 const fitted=sourceP.map((p,i)=>{let total=0,q=[0,0,0];for(let n of nearest(st,p,32)){let w=(.25+.75*(n.r.w.find(x=>x[0]===i)?.[1]||0))/(.00002+n.ds);total+=w;q=add(q,mul(n.r.delta,w))}return add(p,mul(q,1/total))});
 for(let [n,i] of si)if(n.endsWith("_l")){let r=si.get(n.slice(0,-2)+"_r");if(r!==undefined){let p=fitted[i],q=fitted[r],a=[(p[0]-q[0])/2,(p[1]+q[1])/2,(p[2]+q[2])/2];fitted[i]=a;fitted[r]=[-a[0],a[1],a[2]]}}
 function basis(a,h){let x=unit(a),y=unit(sub(h,mul(x,dot(h,x))));if(mag(y)<.1)y=unit(cross([0,0,1],x));if(mag(y)<.1)y=unit(cross([0,1,0],x));return [x,y,unit(cross(x,y))]}
 function handFrame(side,p,m){let get=n=>p[m.get(n+"_"+side)];return basis(sub(get("middle_01"),get("hand")),sub(get("index_01"),get("pinky_01")))}
 const hf={};for(let side of ["l","r"])hf[side]=[handFrame(side,fitted,si),handFrame(side,destP,di)];
 function child(n){let central={root:"pelvis",pelvis:"spine_01",spine_01:"spine_02",spine_02:"spine_03",spine_03:"neck_01",neck_01:"head"};if(central[n])return central[n];let side=n.slice(-1),stem=n.slice(0,-2),next={clavicle:"upperarm",upperarm:"lowerarm",lowerarm:"hand",hand:"middle_01",thigh:"calf",calf:"foot",foot:"ball",ball:"ball_leaf"}[stem];if(next)return next+"_"+side;let m=stem.match(/^(index|middle|pinky|ring|thumb)_(0[123])$/);return m?m[1]+"_"+(m[2]==="03"?"04_leaf":"0"+(+m[2]+1))+"_"+side:null}
 const transforms=sn.map((name,i)=>{let n=name.toLowerCase(),side=n.slice(-1),a=fitted[i],b=destP[mapping[i]],c=child(n),u=si.get(c),v=di.get(c),x=[0,1,0],y=x;if(n==="head"||n==="root")return {a,b,A:[[1,0,0],[0,1,0],[0,0,1]],B:[[1,0,0],[0,1,0],[0,0,1]],scale:1};
 if(u!==undefined&&v!==undefined){x=sub(fitted[u],a);y=sub(destP[v],b)}else if(v!==undefined){let p=si.get(n.replace(/_03_/,"_02_"));if(n.startsWith("ball_"))p=si.get("foot_"+side);if(p!==undefined){x=mul(sub(a,fitted[p]),.82);y=sub(destP[v],b)}}
 if(mag(x)<.005||mag(y)<.005){x=[0,1,0];y=x}let isHand=/^(hand|index|middle|ring|pinky|thumb)_/.test(n),A=basis(x,isHand?hf[side][0][1]:[0,0,1]),B=basis(y,isHand?hf[side][1][1]:[0,0,1]);if(n.startsWith("hand_"))[A,B]=hf[side];let scale=Math.max(.70,Math.min(1.40,mag(y)/mag(x)));
 if(["pelvis","spine_01","spine_02","spine_03","neck_01"].includes(n)){A=[[0,1,0],[1,0,0],[0,0,-1]];B=A;scale=Math.max(.70,Math.min(1.40,Math.abs(y[1]/Math.max(.001,x[1]))))}return {a,b,A,B,scale}});
 function warp(p,w){let out=[0,0,0];for(let [i,v] of w){if(v<=0)continue;let f=transforms[i],q=sub(p,f.a),z=f.A.map(x=>dot(q,x));z[0]*=f.scale;out=add(out,mul(add(f.b,add(add(mul(f.B[0],z[0]),mul(f.B[1],z[1])),mul(f.B[2],z[2]))),v))}return out}
 // Regularise only the rest-pose shape, not the legacy rig. Work on welded
 // vertices, then restore each UV seam; constrain excessive local strain.
 function regularize(graph,initial,passes){let target=graph.groups.map(ids=>mul(ids.reduce((s,i)=>add(s,initial[i]),[0,0,0]),1/ids.length)),q=target.map(p=>p.slice());for(let t=0;t<passes;t++){for(let [u,v,l] of graph.edges){let delta=sub(q[v],q[u]),n=mag(delta);if(n<1e-9)continue;let bound=Math.max(.82*l,Math.min(1.28*l,n)),change=mul(delta,(n-bound)/n*.42);q[u]=add(q[u],change);q[v]=sub(q[v],change)}for(let i=0;i<q.length;i++)q[i]=add(mul(q[i],.985),mul(target[i],.015))}return graph.ids.map(i=>q[i])}
 const rigid=i=>[[i,1],[0,0],[0,0],[0,0]],pel=si.get("pelvis"),sp1=si.get("spine_01"),head=si.get("head");
 const clamp=(v)=>Math.max(0,Math.min(1,v)),smooth=v=>{v=clamp(v);return v*v*(3-2*v)};
 function garmentWeights(n,p){
  if(/hair|eyes|brows/.test(n))return rigid(head);
  if(/belt|buckle/.test(n))return [[pel,.75],[sp1,.25],[0,0],[0,0]];
  const side=p[0]>=0?"l":"r",other=side==="l"?"r":"l";
  if(/tunic_skirt/.test(n)){let f=smooth((.990-p[1])/.075),lat=smooth(Math.abs(p[0])/.105),blend=baseline?.82*smooth((.97-p[1])/.20)*lat:.88*f,w=new Map([[pel,1-blend],[si.get("thigh_"+side),blend]]);return normWeights(w)}
  const w=new Map(),lower=/trousers|boots/.test(n),upper=/linen_tunic|stitching|placket|lacing/.test(n);
  for(let q of nearest(bt,p,20)){for(let [i,v] of q.r.w){let bone=sn[i].toLowerCase();if(lower&&!/pelvis|spine_01|thigh_|calf_|foot_|ball_/.test(bone))continue;if(lower&&bone.endsWith("_"+other)&&Math.abs(p[0])>.035)continue;if(upper&&/thigh_|calf_|foot_|ball_|hand_|thumb_|index_|middle_|ring_|pinky_/.test(bone))continue;if(upper&&bone.endsWith("_"+other)&&Math.abs(p[0])>.045)continue;if(v>0)w.set(i,(w.get(i)||0)+v/(.000035+q.ds))}}
  return w.size?normWeights(w):nearWeights(bt,p);
 }
 // First construct body correspondence. Garment rest poses are then driven
 // by the same regularised body displacement field plus local detail offsets.
 const bodyInitial=cp.map((p,i)=>warp(p,bodyW[i])),bodyFinal=regularize(bodyGraph,bodyInitial,48),bodyCorrection=kd(cp.map((p,i)=>({p,delta:sub(bodyFinal[i],bodyInitial[i])})));
 const bodyFit=kd(cp.map((p,i)=>({p,final:bodyFinal[i]})));
 const localFit={shoulderVertices:0,shoulderMaxShift:0,bootSoles:[],meshBounds:{},chestByMesh:{},chestField:{maxDisplacementM:.023,sourceYRange:[1.17,1.44],sourceHalfWidthM:.19}};
 // Shared source-space displacement across body and garment. A central
 // sternum plane is retained; bilateral pectoral peaks receive more reduction.
 // Smooth falloffs keep neckline, armpit, back, waist and arm geometry unchanged.
 function chestFit(name,source,target){
   if(!/^(rs21_body|rs21_linen_tunic|rs21_tunic_stitching|rs21_tunic_placket|rs21_tunic_lacing)$/.test(name))return target;
   const [x,y,z]=source,ax=Math.abs(x);
   const vertical=smooth((y-1.17)/.10)*(1-smooth((y-1.34)/.10));
   const width=1-smooth((ax-.135)/.055);
   const front=smooth((z-.025)/.055);
   const pec=smooth((ax-.015)/.055)*(1-smooth((ax-.105)/.07));
   const amount=(.010+.013*pec)*vertical*width*front;
   if(amount<1e-8)return target;
   let r=localFit.chestByMesh[name]??={vertices:0,maxShiftM:0,sumShiftM:0};
   r.vertices++;r.maxShiftM=Math.max(r.maxShiftM,amount);r.sumShiftM+=amount;
   return [target[0],target[1],target[2]-amount];
 }

 // RS3.6: anatomical field in the preserved donor skeleton's rest coordinates.
 // Clavicular transition, deltoid cap and insertion are continuous with the upper arm.
 localFit.anatomicalShoulder={byMesh:{},maxShiftM:0};
 localFit.torsoRefinement={byMesh:{},maxShiftM:0};
 localFit.thoraxContour={byMesh:{},maxShiftM:0};
 localFit.footAlignment={vertices:0,maxLiftM:0};
 const torsoNames=/^(rs21_body|rs21_linen_tunic|rs21_tunic_stitching|rs21_tunic_placket|rs21_tunic_lacing)$/;
 function recordFit(record,name,amount){if(amount<1e-8)return;let r=record.byMesh[name]??={vertices:0,maxShiftM:0};r.vertices++;r.maxShiftM=Math.max(r.maxShiftM,amount);record.maxShiftM=Math.max(record.maxShiftM,amount)}
 function anatomyFit(name,source,target){
   let q=target.slice(),ax=Math.abs(source[0]);
   if(torsoNames.test(name)){
     // Flatten the upper ribcage as a continuous plane, not paired breast bulges.
     let front=smooth((q[2]-.07)/.065),vertical=smooth((source[1]-1.12)/.12)*(1-smooth((source[1]-1.39)/.105));
     let medial=1-smooth((ax-.135)/.075),amount=.018*front*vertical*medial;
     q[2]-=amount;recordFit(localFit.torsoRefinement,name,amount);
     // Deltoid envelope around the actual upper-arm axis: broad near the
     // humeral head, tapered towards the insertion. Blend into the clavicle
     // and leave the axillary fold, neck and distal arm outside the field.
     let side=source[0]>=0?"l":"r",a=destP[di.get("upperarm_"+side)],b=destP[di.get("lowerarm_"+side)],axis=unit(sub(b,a));
     let axial=dot(sub(q,a),axis),center=add(a,mul(axis,axial)),rad=sub(q,center),r=mag(rad);
     let cap=(.073-.030*smooth((axial-.025)/.17))+(name==="rs21_body"?0:.009);
     let blend=smooth((Math.abs(q[0])-.165)/.070)*smooth((source[1]-1.24)/.11)*(1-smooth((axial-.15)/.09));
     let shift=Math.min(.09,Math.max(0,r-cap))*blend;
     if(r>1e-8&&shift>0){q=sub(q,mul(rad,shift/r));recordFit(localFit.anatomicalShoulder,name,shift)}
     // Reconstruct a continuous anterior ribcage surface, not two separate
     // pectoral mounds. Use donor-space coordinates to remove local valleys
     // and bulges together. Retain the collar, lateral axillary fold and waist.
     let u=Math.abs(q[0]),v=q[1],z=q[2];
     let chestVertical=smooth((v-1.16)/.14)*(1-smooth((v-1.43)/.06));
     let chestWidth=1-smooth((u-.135)/.075),chestFront=smooth((z-.045)/.060);
     let clearance=name==="rs21_body"?0:name==="rs21_linen_tunic"?.013:.016;
     let surface=.141+.005*smooth((v-1.23)/.17)-.033*Math.pow(u/.20,2)+clearance;
     let delta=(surface-z)*chestVertical*chestWidth*chestFront*.94;
     q[2]+=delta;recordFit(localFit.thoraxContour,name,Math.abs(delta));
   }
   if(name==="rs21_body"&&q[1]<.10){
     // Rest sole alignment without moving ankle/ball joints or the root.
     // Monotone height map: the low toes must sit inside the new sole.
     let lift=.041*(1-smooth((q[1]-.006)/.094));q[1]+=lift;
     if(lift>1e-8){localFit.footAlignment.vertices++;localFit.footAlignment.maxLiftM=Math.max(localFit.footAlignment.maxLiftM,lift)}
   }
   return q;
 }
 // RS3.6 local wrist/palm/digit sculpt; preserve joint pivots and finger lengths.
 localFit.rs36={shoulderTopology:[],wrist:{vertices:0,maxShiftM:0},sleeve:{vertices:0,maxShiftM:0},waist:{vertices:0,maxShiftM:0}};
 function handFit(p,w){
   let best=w.find(([i,v])=>v>.40&&/^(hand|thumb|index|middle|ring|pinky)_/.test(sn[i].toLowerCase()));
   if(!best)return p;
   let [i,v]=best,n=sn[i].toLowerCase(),side=n.slice(-1),a=destP[mapping[i]],k=di.get(child(n));
   if(k===undefined)return p;
   let b=destP[k],axis=unit(sub(b,a)),length=mag(sub(b,a)),t=dot(sub(p,a),axis),rad=sub(sub(p,a),mul(axis,t)),r=mag(rad);
   if(r<1e-8||length<.003)return p;
   let along=smooth((t+.012)/.015)*(1-smooth((t-length)/.015));
   let isPalm=n.startsWith("hand_"),isThumb=n.startsWith("thumb_");
   let target=isPalm?.034:(isThumb?.0115:.0095)*(1-.18*smooth(t/length));
   // Only reduce excess; tiny phalanges retain the donor contour.
   let amount=Math.min(isPalm?.006:.0035,Math.max(0,r-target))*.65*along*v;
   if(amount>1e-7){localFit.rs36.wrist.vertices++;localFit.rs36.wrist.maxShiftM=Math.max(localFit.rs36.wrist.maxShiftM,amount)}
   return sub(p,mul(rad,amount/r));
 }
 const anatomicalBody=baseline?bodyFinal:bodyFinal.map((v,i)=>handFit(anatomyFit("rs21_body",cp[i],chestFit("rs21_body",cp[i],v)),bodyW[i]));
 const anatomicalSourceTree=kd(cp.map((p,i)=>({p,final:anatomicalBody[i]})));
 const anatomicalTargetTree=kd(anatomicalBody.map((p,i)=>({p,w:bodyW[i]})));
 function fitShoulderShell(source,target){
   // Fit the linen sleeve and its seam to the SAME shaped underlying body.
   // Preserve the seam offset, taper fitting into the untouched torso/arm.
   let ax=Math.abs(source[0]),f=smooth((ax-.145)/.085)*smooth((source[1]-1.27)/.10)*(1-smooth((ax-.32)/.10));
   if(f<1e-7)return target;
   let near=nearest(anatomicalSourceTree,source,5),center=[0,0,0],total=0;
   for(let h of near){let w=1/(.000008+h.ds);center=add(center,mul(h.r.final,w));total+=w}
   center=mul(center,1/total);
   let delta=sub(target,center),d=mag(delta),amount=f*Math.min(.035,Math.max(0,d-.015)*.80);
   if(amount>0){localFit.shoulderVertices++;localFit.shoulderMaxShift=Math.max(localFit.shoulderMaxShift,amount);return sub(target,mul(unit(delta),amount))}
   return target;
 }
 let fittedTrouserPositions=[];
 // A new boot is built from horizontal cross-sections of each ACTUAL fitted
 // foot and trouser cuff. Separate foot envelopes, flat sole, shaped toe box,
 // instep, heel, ankle shaft and an open cuff. No source boot vertices reused.
 function authoredBoot(){
   const pos=[],uv=[],ix=[],ringN=32,heights=[0,.011,.025,.044,.063,.083,.106,.133,.163,.194,.224,.245],power=.76,exponent=2/power;
   const reports=[];
   for(let side of [-1,1]){
     const foot=anatomicalBody.filter(v=>v[0]*side>0&&v[1]<.245),pants=fittedTrouserPositions.filter(v=>v[0]*side>0&&v[1]<.26),cloud=[...foot,...pants];
     assert(foot.length>100,"insufficient fitted foot samples");
     const rings=heights.map((y,i)=>{
       let lo=heights[Math.max(0,i-1)]-.003,hi=heights[Math.min(heights.length-1,i+1)]+.006;
       let pts=cloud.filter(v=>v[1]>=lo&&v[1]<=hi);
       if(pts.length<5)pts=cloud.slice().sort((a,b)=>Math.abs(a[1]-y)-Math.abs(b[1]-y)).slice(0,24);
       let mn=[0,2].map(k=>Math.min(...pts.map(v=>v[k]))),mx=[0,2].map(k=>Math.max(...pts.map(v=>v[k])));
       let cx=(mn[0]+mx[0])/2,cz=(mn[1]+mx[1])/2,clear=i<2?.008:.006,rx=(mx[0]-mn[0])/2+clear,rz=(mx[1]-mn[1])/2+clear;
       let fit=Math.max(1,...pts.map(v=>Math.pow(Math.pow(Math.abs((v[0]-cx)/rx),exponent)+Math.pow(Math.abs((v[2]-cz)/rz),exponent),1/exponent)));
       return {y,cx,cz,rx:rx*fit,rz:rz*fit};
     });
     // The outsole has one continuous footprint and a visible 11 mm edge.
     rings[0]={...rings[1],y:0,rx:rings[1].rx+.002,rz:rings[1].rz+.002};
     function section(y){let k=0;while(k<rings.length-2&&y>rings[k+1].y)k++;let a=rings[k],b=rings[k+1],t=clamp((y-a.y)/(b.y-a.y));return Object.fromEntries(["cx","cz","rx","rz"].map(n=>[n,a[n]+(b[n]-a[n])*t]))}
     function radius(v){let r=section(v[1]);return Math.pow(Math.pow(Math.abs((v[0]-r.cx)/r.rx),exponent)+Math.pow(Math.abs((v[2]-r.cz)/r.rz),exponent),1/exponent)}
     // Quantify enclosure of all underlying sampled skin and covered cuff vertices.
     // A small common enlargement accounts for the polygonal approximation.
     let covered=cloud.filter(v=>v[1]>=0&&v[1]<=.245),factor=Math.max(1,...covered.map(radius))*1.032;
     for(let r of rings){let welt=.0025*Math.exp(-Math.pow((r.y-.011)/.004,2)),cuff=.002*Math.exp(-Math.pow((r.y-.224)/.006,2)),vamp=.0015*Math.exp(-Math.pow((r.y-.083)/.010,2));r.rx=r.rx*factor+welt+cuff+vamp;r.rz=r.rz*factor+welt+cuff+vamp}
     let base=pos.length;
     const signedPow=(x)=>Math.sign(x)*Math.pow(Math.abs(x),power);
     for(let i=0;i<rings.length;i++)for(let k=0;k<=ringN;k++){
       let r=rings[i],theta=2*Math.PI*k/ringN;
       pos.push([r.cx+r.rx*signedPow(Math.cos(theta)),r.y,r.cz+r.rz*signedPow(Math.sin(theta))]);
       uv.push([k/ringN,r.y/.245]);
     }
     for(let i=0;i<rings.length-1;i++)for(let k=0;k<ringN;k++){let a=base+i*(ringN+1)+k,b=a+ringN+1;ix.push(a,b,b+1,a,b+1,a+1)}
     let center=pos.length;pos.push([rings[0].cx,0,rings[0].cz]);uv.push([.5,0]);
     for(let k=0;k<ringN;k++)ix.push(center,base+k,base+k+1);
     let upper=base+(rings.length-1)*(ringN+1),lip=pos.length,top=rings[rings.length-1];
     for(let k=0;k<=ringN;k++){let t=2*Math.PI*k/ringN;pos.push([top.cx+(top.rx-.0025)*signedPow(Math.cos(t)),top.y-.003,top.cz+(top.rz-.0025)*signedPow(Math.sin(t))]);uv.push([k/ringN,1])}
     for(let k=0;k<ringN;k++)ix.push(upper+k,lip+k,lip+k+1,upper+k,lip+k+1,upper+k+1);
     reports.push({side:side>0?"L":"R",skinSamples:foot.length,cuffSamples:pants.length,coveredSamples:covered.length,outsideAnalyticEnvelope:covered.filter(v=>radius(v)>1+1e-7).length,maxNormalizedRadius:round(Math.max(...covered.map(radius))),minSkinY:round(Math.min(...foot.map(v=>v[1]))),soleY:0,enlargement:round(factor),rings:rings.map(r=>Object.fromEntries(Object.entries(r).map(([k,v])=>[k,round(v)])))});
   }
   localFit.bootConstruction={method:"fitted leather envelope with raised outsole welt, vamp ridge and rolled cuff; source leather material retained",vertices:pos.length,triangles:ix.length/3,ringVertices:ringN,reports,limitation:"analytic rest envelope, not exact mesh containment or animated collision proof"};
   return {pos,uv,ix};
 }
 function correction(p){let t=0,a=[0,0,0];for(let n of nearest(bodyCorrection,p,5)){let w=1/(.00001+n.ds);t+=w;a=add(a,mul(n.r.delta,w))}return mul(a,1/t)}
 const j=clone(c.j),chunks=[c.b];let offset=align(c.b.length);if(offset>c.b.length)chunks.push(new Uint8Array(offset-c.b.length));
 function append(bytes,view={}){let i=j.bufferViews.push({...view,buffer:0,byteOffset:offset,byteLength:bytes.length})-1;chunks.push(bytes);let pad=align(bytes.length)-bytes.length;if(pad)chunks.push(new Uint8Array(pad));offset+=bytes.length+pad;return i}
 function attribute(rows,type,ct){let n=dims[type],z=types[ct][1],bytes=new Uint8Array(rows.length*n*z),v=new DataView(bytes.buffer),fn=ct===5126?"setFloat32":"setUint16",mn=Array(n).fill(Infinity),mx=Array(n).fill(-Infinity);for(let i=0;i<rows.length;i++)for(let k=0;k<n;k++){let x=rows[i][k];assert(Number.isFinite(x),"nonfinite attribute");v[fn]((i*n+k)*z,x,true);mn[k]=Math.min(mn[k],x);mx[k]=Math.max(mx[k],x)}let a={bufferView:append(bytes,{target:34962}),componentType:ct,count:rows.length,type};if(type==="VEC3"&&ct===5126){a.min=mn;a.max=mx}return j.accessors.push(a)-1}
 const viewMap=new Map(),accessMap=new Map();function copyAcc(ai){if(accessMap.has(ai))return accessMap.get(ai);let a=clone(d.j.accessors[ai]),vi=a.bufferView;if(!viewMap.has(vi)){let v=clone(d.j.bufferViews[vi]);viewMap.set(vi,append(d.b.subarray(v.byteOffset||0,(v.byteOffset||0)+v.byteLength),v))}a.bufferView=viewMap.get(vi);let k=j.accessors.push(a)-1;accessMap.set(ai,k);return k}
 j.skins=[{...clone(dstSkin),inverseBindMatrices:copyAcc(dstSkin.inverseBindMatrices)}];j.nodes=clone(d.j.nodes.slice(0,65));j.nodes.push({name:"Armature",children:[64]});j.scenes=[{name:"RS3 candidate review only",nodes:[65]}];j.scene=0;j.animations=d.j.animations.map(a=>({...clone(a),samplers:a.samplers.map(t=>({...clone(t),input:copyAcc(t.input),output:copyAcc(t.output)}))}));
 const P=[],N=[],J=[],W=[],T=[],edges=[],meshes=[],used=new Set(); let trouserFit=null; const topology=[];let maxWeightError=0,mn=[Infinity,Infinity,Infinity],mx=[-Infinity,-Infinity,-Infinity];
 function normals(p,ix){let n=p.map(()=>[0,0,0]);for(let i=0;i<ix.length;i+=3){let a=ix[i],b=ix[i+1],c=ix[i+2],x=cross(sub(p[b],p[a]),sub(p[c],p[a]));n[a]=add(n[a],x);n[b]=add(n[b],x);n[c]=add(n[c],x)}return n.map(unit)}

 // Clip triangles against a continuous half-space and interpolate existing UVs.
 // Front and rear slits are open boundaries; no triangles join opposing legs.
 function clipGeometry(pos,uv,ix,planes){
   const pp=[],uu=[],ii=[],map=new Map();
   function vertex(v){let key=[...v.p,...v.u].map(x=>Math.round(x*1e7)).join(":");if(map.has(key))return map.get(key);let i=pp.length;pp.push(v.p);uu.push(v.u);map.set(key,i);return i;}
   for(let i=0;i<ix.length;i+=3)for(let plane of planes){
     let poly=ix.slice(i,i+3).map(k=>({p:pos[k],u:uv[k]})),out=[];
     for(let k=0;k<poly.length;k++){let a=poly[k],b=poly[(k+1)%poly.length],fa=plane(a.p),fb=plane(b.p);if(fa>=0)out.push(a);if((fa>=0)!==(fb>=0)){let t=fa/(fa-fb);out.push({p:add(a.p,mul(sub(b.p,a.p),t)),u:add(a.u,mul(sub(b.u,a.u),t))})}}
     for(let k=1;k+1<out.length;k++){let a=out[0],b=out[k],c=out[k+1];if(mag(cross(sub(b.p,a.p),sub(c.p,a.p)))<1e-10)continue;let ids=[vertex(a),vertex(b),vertex(c)];if(new Set(ids).size===3)ii.push(...ids);}
   }
   assert(ii.length&&pp.length<65536,"clipped geometry invalid");return {pos:pp,uv:uu,ix:ii};
 }
 function indexAttribute(ix){let b=new Uint8Array(ix.length*2),v=new DataView(b.buffer);for(let i=0;i<ix.length;i++)v.setUint16(2*i,ix[i],true);return j.accessors.push({bufferView:append(b,{target:34963}),componentType:5123,count:ix.length,type:"SCALAR",min:[Math.min(...ix)],max:[Math.max(...ix)]})-1}
 // The rest-space offset is a fitting heuristic, not a collision guarantee.
 // Preserve authored trim alignment by using the same continuous displacement.
 function fitPanel(p){
   if(!trouserFit)return p;
   let q=p.slice();for(let pass=0;pass<2;pass++){let near=nearest(trouserFit,q,6),sum=0,n=[0,0,0],center=[0,0,0];for(let z of near){let w=1/(.00003+z.ds);sum+=w;center=add(center,mul(z.r.p,w));n=add(n,mul(z.r.n,w))}center=mul(center,1/sum);n=unit(n);let signed=dot(sub(q,center),n),amount=Math.max(0,Math.min(.045,.027-signed));if(mag(n)>.8)q=add(q,mul(n,amount));}return q;
 }

 for(let mi=0;mi<j.meshes.length;mi++){let mesh=j.meshes[mi],name=mesh.name,vcount=0,tcount=0;j.nodes[65].children.push(j.nodes.push({name:name.replace("rs21_",baseline?"rs31_":"rs36_"),mesh:mi,skin:0})-1);for(let pi=0;pi<mesh.primitives.length;pi++){let pr=mesh.primitives[pi],orig=c.j.meshes[mi].primitives[pi],pos=read(c,orig.attributes.POSITION),ix=read(c,orig.indices).flat();
 let isPanel=name==="rs21_tunic_skirt",isTorso=name==="rs21_linen_tunic",customBoot=null,clippedUV=null;
 if(!baseline&&name==="rs21_boots"){customBoot=authoredBoot();pos=customBoot.pos;ix=customBoot.ix;pr.attributes.TEXCOORD_0=attribute(customBoot.uv,"VEC2",5126);pr.indices=indexAttribute(ix);}
 if(!baseline&&(isPanel||isTorso)){
   const gap=p=>Math.max(.004,.004+(.99-p[1])*.24);
   const planes=isPanel?[p=>p[0]-gap(p),p=>-p[0]-gap(p)]:[p=>p[1]-.976];
   let before={vertices:pos.length,triangles:ix.length/3},cl=clipGeometry(pos,read(c,orig.attributes.TEXCOORD_0),ix,planes);
   pos=cl.pos;ix=cl.ix;clippedUV=cl.uv;
   // Compress the articulated waist panels and their original trim as one continuous source-space field.
   if(isPanel)pos=pos.map(p=>[p[0],.99+(p[1]-.99)*.40,p[2]]);
pr.attributes.TEXCOORD_0=attribute(cl.uv,"VEC2",5126);pr.indices=indexAttribute(ix);
   topology.push({name,primitive:pi,before,after:{vertices:pos.length,triangles:ix.length/3},crossSlitTriangles:isPanel?ix.reduce((n,k,i)=>i%3===0?n+Number(Math.min(...ix.slice(i,i+3).map(k=>pos[k][0]))<0&&Math.max(...ix.slice(i,i+3).map(k=>pos[k][0]))>0):n,0):null});
 }
 let g=weldGraph(pos,ix),w=customBoot?smoothWeights(pos.map(p=>nearWeights(anatomicalTargetTree,p,10)),g,3):name==="rs21_body"?bodyW:smoothWeights(pos.map(p=>garmentWeights(name,p)),g,/hair|eyes|brows|belt|buckle/.test(name)?0:!baseline&&isPanel?2:7),p=customBoot?pos:name==="rs21_body"?anatomicalBody:regularize(g,pos.map((x,i)=>add(warp(x,w[i]),/hair|eyes|brows/.test(name)?[0,0,0]:correction(x))),/hair|eyes|brows/.test(name)?0:!baseline&&isPanel?12:32);
 if(!baseline&&isPanel)p=p.map((q,i)=>{
   let fitted=fitPanel(q),s=pos[i],f=smooth((.99-s[1])/.065),sign=s[0]>=0?1:-1;
   let result=[fitted[0]+sign*.006*f,fitted[1],fitted[2]+Math.sign(fitted[2])*.008*f];
   let delta=mag(sub(result,q));if(delta>1e-7){localFit.rs36.waist.vertices++;localFit.rs36.waist.maxShiftM=Math.max(localFit.rs36.waist.maxShiftM,delta)}
   return result;
 });
 if(!baseline&&isPanel&&trouserFit)w=w.map((old,i)=>{let near=nearest(trouserFit,p[i],6),m=new Map(),sum=near.reduce((a,x)=>a+1/(.00003+x.ds),0),f=.90*smooth((.995-pos[i][1])/.045);addWeights(m,old,1-f);for(let z of near)addWeights(m,z.r.w,f/(sum*(.00003+z.ds)));return normWeights(m)});
 // Body is already shaped before garment fitting; custom boots are in final rest coordinates.
 // Apply one consistent deformation field to body, tunic and trim, then
 // recompute normals below. Skin weights, UVs and attachments are untouched.
 if(!baseline&&name!=="rs21_body"&&!customBoot)p=p.map((v,i)=>anatomyFit(name,pos[i],chestFit(name,pos[i],v)));
 if(!baseline&&/rs21_linen_tunic|rs21_tunic_stitching/.test(name))p=p.map((v,i)=>{
   let q=fitShoulderShell(pos[i],v),side=pos[i][0]>=0?"l":"r",a=destP[di.get("upperarm_"+side)],b=destP[di.get("lowerarm_"+side)],axis=unit(sub(b,a)),t=dot(sub(q,a),axis),rad=sub(sub(q,a),mul(axis,t)),r=mag(rad);
   if(r<.012)return q;
   let window=smooth((t+.025)/.045)*(1-smooth((t-.105)/.07))*smooth((Math.abs(pos[i][0])-.15)/.08);
   let angle=Math.atan2(rad[2],rad[1]),fold=.0025*(.5+.5*Math.cos(t*112+angle*2))*window;
   let seam=(name==="rs21_tunic_stitching"?.0018:0)*window,amount=fold+seam;
   if(amount>1e-7){localFit.rs36.sleeve.vertices++;localFit.rs36.sleeve.maxShiftM=Math.max(localFit.rs36.sleeve.maxShiftM,amount)}
   return add(q,mul(rad,amount/r));
 });
 // Selective conforming edge reconstruction at deltoid and axilla.
 // All incident faces share edge splits; UV seam copies preserve their own UVs.
 if(!baseline&&(name==="rs21_body"||name==="rs21_linen_tunic")){
   let u=read(c,orig.attributes.TEXCOORD_0);
   if(isTorso)u=clippedUV;
   let oldCount=p.length,oldTriangles=ix.length/3,marked=new Set(),edge=(a,b)=>[posKey(pos[a]),posKey(pos[b])].sort().join("|");
   function region(v){let ax=Math.abs(v[0]);return smooth((ax-.135)/.08)*(1-smooth((ax-.34)/.09))*smooth((v[1]-1.13)/.13)*(1-smooth((v[1]-1.51)/.07))}
   for(let z=0;z<ix.length;z+=3){let tri=ix.slice(z,z+3);for(let k=0;k<3;k++){let a=tri[k],b=tri[(k+1)%3];if(region(mul(add(pos[a],pos[b]),.5))>.40&&mag(sub(p[a],p[b]))>.012)marked.add(edge(a,b))}}
   let pp=p.slice(),ss=pos.slice(),ww=w.slice(),uu=u.slice(),ii=[],mid=new Map();
   function vertex(ids){let k=pp.length,m=new Map();for(let i of ids)addWeights(m,w[i],1/ids.length);pp.push(mul(ids.reduce((v,i)=>add(v,p[i]),[0,0,0]),1/ids.length));ss.push(mul(ids.reduce((v,i)=>add(v,pos[i]),[0,0,0]),1/ids.length));uu.push(mul(ids.reduce((v,i)=>add(v,u[i]),[0,0]),1/ids.length));ww.push(normWeights(m));return k}
   for(let z=0;z<ix.length;z+=3){let tri=ix.slice(z,z+3),poly=[];for(let k=0;k<3;k++){let a=tri[k],b=tri[(k+1)%3];poly.push(a);if(marked.has(edge(a,b))){let key=[a,b].sort((a,b)=>a-b).join(":");if(!mid.has(key))mid.set(key,vertex([a,b]));poly.push(mid.get(key))}}if(poly.length===3){ii.push(...tri);continue}let center=vertex(tri);for(let k=0;k<poly.length;k++)ii.push(center,poly[k],poly[(k+1)%poly.length])}
   p=pp;pos=ss;w=ww;ix=ii;g=weldGraph(pos,ix);
   // Smooth the welded reconstructed surface, tapering to the original boundary.
   let q=g.groups.map(ids=>mul(ids.reduce((a,i)=>add(a,p[i]),[0,0,0]),1/ids.length));
   for(let pass=0;pass<2;pass++)q=q.map((v,i)=>{let f=region(g.vertices[i])*.28,a=[...g.adj[i]];if(!a.length||f<.04)return v;let m=mul(a.reduce((sum,k)=>add(sum,q[k]),[0,0,0]),1/a.length);let delta=sub(m,v),l=mag(delta);return add(v,mul(delta,Math.min(f,.003/Math.max(l,1e-8))))});
   p=p.map((v,i)=>region(pos[i])>.08?q[g.ids[i]]:v);let smoothed=smoothWeights(w,g,1);w=w.map((v,i)=>region(pos[i])>.25?smoothed[i]:v);
   assert(p.length<65536,"RS36 index budget");pr.attributes.TEXCOORD_0=attribute(uu,"VEC2",5126);pr.indices=indexAttribute(ix);
   localFit.rs36.shoulderTopology.push({mesh:name,primitive:pi,oldCount,oldTriangles,newCount:p.length,newTriangles:ix.length/3,splitEdges:marked.size});
 }
 if(name==="rs21_trousers")fittedTrouserPositions.push(...p);
 let bounds=[0,1,2].map(k=>[round(Math.min(...p.map(v=>v[k]))),round(Math.max(...p.map(v=>v[k])))]);
 (localFit.meshBounds[name]??=[]).push(bounds);
 let n=normals(p,ix),jj=w.map(r=>r.map(x=>mapping[x[0]])),ww=w.map(r=>r.map(x=>x[1])),start=P.length;
 if(name==="rs21_trousers")trouserFit=kd(p.map((q,i)=>({p:q,n:n[i],w:w[i]})));
 for(let i=0;i<p.length;i++){maxWeightError=Math.max(maxWeightError,Math.abs(ww[i].reduce((a,b)=>a+b,0)-1));for(let k=0;k<4;k++)if(ww[i][k]>1e-7)used.add(jj[i][k]);for(let k=0;k<3;k++){mn[k]=Math.min(mn[k],p[i][k]);mx[k]=Math.max(mx[k],p[i][k])}}
 pr.attributes.POSITION=attribute(p,"VEC3",5126);pr.attributes.NORMAL=attribute(n,"VEC3",5126);pr.attributes.JOINTS_0=attribute(jj,"VEC4",5123);pr.attributes.WEIGHTS_0=attribute(ww,"VEC4",5126);P.push(...p);N.push(...n);J.push(...jj);W.push(...ww);for(let i=0;i<ix.length;i+=3)T.push([start+ix[i],start+ix[i+1],start+ix[i+2],mi,pr.material]);for(let [a,b,l] of g.edges){let u=g.groups[a][0],v=g.groups[b][0],len=Math.sqrt(dist(p[u],p[v]));if(l>.004&&len>.004)edges.push([start+u,start+v,len,l,mi])}vcount+=p.length;tcount+=ix.length/3}meshes.push({name,vertices:vcount,triangles:tcount})}
 if(baseline)assert(P.length===23294&&T.length===40726,"baseline geometry counts");else assert(topology.length===3&&topology.filter(x=>x.crossSlitTriangles!==null).every(x=>x.crossSlitTriangles===0),"split topology contract");
 // Exact donor track evaluation (glTF LINEAR translation, spherical quaternion interpolation).
 const parent=Array(65).fill(-1);for(let i=0;i<65;i++)for(let k of d.j.nodes[i].children||[])parent[k]=i;
 const matmul=(a,b)=>Array.from({length:16},(_,i)=>{let r=i%4,c=i>>2;return a[r]*b[c*4]+a[r+4]*b[c*4+1]+a[r+8]*b[c*4+2]+a[r+12]*b[c*4+3]});
 function trs(t=[0,0,0],q=[0,0,0,1],s=[1,1,1]){let [x,y,z,w]=unit(q),xx=x*x,yy=y*y,zz=z*z,xy=x*y,xz=x*z,yz=y*z,wx=w*x,wy=w*y,wz=w*z;return [(1-2*(yy+zz))*s[0],2*(xy+wz)*s[0],2*(xz-wy)*s[0],0,2*(xy-wz)*s[1],(1-2*(xx+zz))*s[1],2*(yz+wx)*s[1],0,2*(xz+wy)*s[2],2*(yz-wx)*s[2],(1-2*(xx+yy))*s[2],0,...t,1]}
 const rest=d.j.nodes.slice(0,65).map(n=>({translation:n.translation||[0,0,0],rotation:n.rotation||[0,0,0,1],scale:n.scale||[1,1,1]}));
 function globals(loc){let r=Array(65);function solve(i){if(r[i])return r[i];let l=loc[i],m=trs(l.translation,l.rotation,l.scale);return r[i]=parent[i]<0?m:matmul(solve(parent[i]),m)}for(let i=0;i<65;i++)solve(i);return r}
 const skinMat=g=>dstSkin.joints.map((id,i)=>matmul(g[id],dib[i]));let bindError=Math.max(...skinMat(globals(rest)).map(m=>Math.max(...m.map((v,k)=>Math.abs(v-(k%5===0?1:0))))));assert(bindError<.0002,"rest matrices");
 const cache=new Map(),get=i=>{if(!cache.has(i))cache.set(i,read(d,i));return cache.get(i)},anim=d.j.animations.map(a=>{let channels=a.channels.map(ch=>{let sm=a.samplers[ch.sampler],ts=get(sm.input).flat(),vs=get(sm.output);assert(sm.interpolation==="LINEAR"&&ts.length===vs.length&&ts.every((t,i)=>Number.isFinite(t)&&(i===0||t>ts[i-1]))&&vs.every(v=>v.every(Number.isFinite))&&ch.target.node<65&&["translation","rotation"].includes(ch.target.path),"clip "+a.name);return {node:ch.target.node,path:ch.target.path,ts,vs}});assert(channels.length===65,"clip track count");return {name:a.name,channels,duration:Math.max(...channels.map(x=>x.ts[x.ts.length-1]))}});
 function slerp(a,b,t){let c=dot(a,b);if(c<0){b=mul(b,-1);c=-c}if(c>.9995)return unit(add(mul(a,1-t),mul(b,t)));let theta=Math.acos(Math.max(-1,Math.min(1,c))),s=Math.sin(theta);return unit(add(mul(a,Math.sin((1-t)*theta)/s),mul(b,Math.sin(t*theta)/s)))}
 function sample(c,t){let a=0,b=c.ts.length-1;if(t<=c.ts[a])return c.vs[a];if(t>=c.ts[b])return c.vs[b];while(b-a>1){let m=(a+b)>>1;if(c.ts[m]<=t)a=m;else b=m}let f=(t-c.ts[a])/(c.ts[b]-c.ts[a]);return c.path==="rotation"?slerp(c.vs[a],c.vs[b],f):add(mul(c.vs[a],1-f),mul(c.vs[b],f))}
 function pose(a,t){let l=rest.map(x=>({...x}));if(a)for(let c of a.channels)l[c.node][c.path]=sample(c,t*a.duration);let g=globals(l);return {g,m:skinMat(g)}}
 function deform(m,norm=false){let inP=norm?N:P,o=new Float32Array(inP.length*3);for(let i=0;i<inP.length;i++){let [x,y,z]=inP[i],a=0,b=0,c=0;for(let k=0;k<4;k++){let w=W[i][k];if(w<=0)continue;let q=m[J[i][k]];a+=w*(q[0]*x+q[4]*y+q[8]*z+(norm?0:q[12]));b+=w*(q[1]*x+q[5]*y+q[9]*z+(norm?0:q[13]));c+=w*(q[2]*x+q[6]*y+q[10]*z+(norm?0:q[14]))}if(norm){let n=Math.hypot(a,b,c)||1;a/=n;b/=n;c/=n}o[i*3]=a;o[i*3+1]=b;o[i*3+2]=c}return o}
 function score(p){let lo=0,hi=0,max=0,min=Infinity,surfaces={};for(let [a,b,l,,m] of edges){let q=Math.hypot(p[a*3]-p[b*3],p[a*3+1]-p[b*3+1],p[a*3+2]-p[b*3+2])/l;max=Math.max(max,q);min=Math.min(min,q);if(q>2||q<.5){if(q>2)hi++;else lo++;surfaces[meshes[m].name]=(surfaces[meshes[m].name]||0)+1}}return {maxStretch:round(max),minStretch:round(min),longEdges:hi,shortEdges:lo,surfaces}}
 let restMax=0,restLong=0,restShort=0;for(let [,,l,old] of edges){let q=l/old;restMax=Math.max(restMax,q);if(q>2)restLong++;if(q<.5)restShort++}

 // Sample actual posed triangle/triangle intersections. Broad-phase grid and
 // segment-triangle narrow phase; coplanar overlap and complete containment
 // without surface crossing are deliberately NOT counted.
 const panelTriangles=T.filter(t=>meshes[t[3]].name==="rs21_tunic_skirt");
 const collisionTargets=T.filter(t=>["rs21_trousers","rs21_body","rs21_linen_tunic"].includes(meshes[t[3]].name));
 function bounds(tri,p){let mn=[Infinity,Infinity,Infinity],mx=[-Infinity,-Infinity,-Infinity];for(let i of tri.slice(0,3))for(let k=0;k<3;k++){let x=p[3*i+k];mn[k]=Math.min(mn[k],x);mx[k]=Math.max(mx[k],x);}return {mn,mx}}
 function overlap(a,b){return a.mn.every((x,k)=>x<=b.mx[k]+1e-7&&a.mx[k]+1e-7>=b.mn[k]);}
 function points(t,p){return t.slice(0,3).map(i=>[p[3*i],p[3*i+1],p[3*i+2]])}
 function segmentTriangle(a,b,t){let d=sub(b,a),e=sub(t[1],t[0]),f=sub(t[2],t[0]),h=cross(d,f),det=dot(e,h);if(Math.abs(det)<1e-11)return false;let inv=1/det,s=sub(a,t[0]),u=inv*dot(s,h);if(u<1e-6||u>1-1e-6)return false;let q=cross(s,e),v=inv*dot(d,q);if(v<1e-6||u+v>1-1e-6)return false;let r=inv*dot(f,q);return r>1e-6&&r<1-1e-6}
 function intersects(a,b){for(let i=0;i<3;i++)if(segmentTriangle(a[i],a[(i+1)%3],b)||segmentTriangle(b[i],b[(i+1)%3],a))return true;return false}
 function collision(p,probes=panelTriangles,targets=collisionTargets,names=["rs21_trousers","rs21_body","rs21_linen_tunic"]){
  let panelBounds=probes.map(t=>bounds(t,p)),all={mn:[Infinity,Infinity,Infinity],mx:[-Infinity,-Infinity,-Infinity]};for(let b of panelBounds)for(let k=0;k<3;k++){all.mn[k]=Math.min(all.mn[k],b.mn[k]);all.mx[k]=Math.max(all.mx[k],b.mx[k]);}
  const grid=new Map(),cell=.05;
  function cells(b,fn){let a=b.mn.map(x=>Math.floor(x/cell)),z=b.mx.map(x=>Math.floor(x/cell));for(let x=a[0];x<=z[0];x++)for(let y=a[1];y<=z[1];y++)for(let w=a[2];w<=z[2];w++)fn(x+":"+y+":"+w)}
  for(let i=0;i<targets.length;i++){let t=targets[i],b=bounds(t,p);if(!overlap(b,all))continue;let entry={id:i,t,b,points:points(t,p)};cells(b,k=>{if(!grid.has(k))grid.set(k,[]);grid.get(k).push(entry)})}
  let pairs=Object.fromEntries(names.map(n=>[n,0])),hits=Object.fromEntries(names.map(n=>[n,0])),affected=0;
  for(let i=0;i<probes.length;i++){let b=panelBounds[i],a=points(probes[i],p),seen=new Set(),hit=new Set();cells(b,k=>{for(let q of grid.get(k)||[]){if(seen.has(q.id))continue;seen.add(q.id);if(overlap(b,q.b)&&intersects(a,q.points)){let n=meshes[q.t[3]].name;pairs[n]++;hit.add(n)}}});if(hit.size)affected++;for(let n of hit)hits[n]++;}
  return {pairs,hits,affected,ratio:round(affected/probes.length)};
 }
 const collisionAudit={method:"strict noncoplanar triangle surface crossings, broad-phase 5cm grid; excludes tangent/coplanar contact, containment and penetration depth; panel/torso contacts may include intended belt seam",panelTriangles:panelTriangles.length,rest:null,clips:[]};

 const bootProbes=T.filter(t=>meshes[t[3]].name==="rs21_boots"),bootTargets=T.filter(t=>meshes[t[3]].name==="rs21_body"&&t.slice(0,3).some(i=>P[i][1]<.28));
 const chestProbes=T.filter(t=>meshes[t[3]].name==="rs21_linen_tunic"&&t.slice(0,3).every(i=>P[i][1]>1.24&&P[i][1]<1.46&&Math.abs(P[i][0])<.17&&P[i][2]>.06));
 const chestTargets=T.filter(t=>meshes[t[3]].name==="rs21_body"&&t.slice(0,3).some(i=>P[i][1]>1.20&&P[i][1]<1.50&&Math.abs(P[i][0])<.21&&P[i][2]>.03));
 const chestAudit={method:"strict noncoplanar crossings in central anterior thorax; rest and clip midpoints; no full garment collision or penetration-depth guarantee",garmentTriangles:chestProbes.length,skinTriangles:chestTargets.length,rest:null,clips:[]};
 const bootAudit={method:"strict noncoplanar surface crossings with lower body skin; one midpoint per clip and rest; no penetration depth or containment test",bootTriangles:bootProbes.length,skinTriangles:bootTargets.length,rest:null,clips:[]};
 const phases=[0,.125,.25,.375,.5,.625,.75,.875,1],clips=[],poses={};for(let a of anim){let r={name:a.name,duration:round(a.duration),channels:a.channels.length,frames:9,finite:true,socketsFinite:true,badFrames:0,maxStretch:0,minStretch:Infinity,longEdges:0,shortEdges:0,surfaces:{}};for(let t of phases){let q=pose(a,t),p=deform(q.m);assert(p.every(Number.isFinite)&&q.g.every(m=>m.every(Number.isFinite)),"nonfinite pose "+a.name);let s=score(p);let cs=collision(p);r.collision??={frames:0,maxAffected:0,maxRatio:0,sumAffected:0,sumHits:{},maxPairs:{},maxHits:{}};let ca=r.collision;ca.frames+=Number(cs.affected>0);ca.maxAffected=Math.max(ca.maxAffected,cs.affected);ca.maxRatio=Math.max(ca.maxRatio,cs.ratio);ca.sumAffected+=cs.affected;for(let n of Object.keys(cs.pairs)){ca.maxPairs[n]=Math.max(ca.maxPairs[n]||0,cs.pairs[n]);ca.maxHits[n]=Math.max(ca.maxHits[n]||0,cs.hits[n]);ca.sumHits[n]=(ca.sumHits[n]||0)+cs.hits[n];}r.maxStretch=Math.max(r.maxStretch,s.maxStretch);r.minStretch=Math.min(r.minStretch,s.minStretch);r.longEdges=Math.max(r.longEdges,s.longEdges);r.shortEdges=Math.max(r.shortEdges,s.shortEdges);if(s.longEdges||s.shortEdges)r.badFrames++;for(let [n,k] of Object.entries(s.surfaces))r.surfaces[n]=Math.max(r.surfaces[n]||0,k);if(t===.5){poses[a.name]={p,g:q.g,m:q.m};if(!baseline){bootAudit.clips.push({name:a.name,...collision(p,bootProbes,bootTargets,["rs21_body"])});chestAudit.clips.push({name:a.name,...collision(p,chestProbes,chestTargets,["rs21_body"])})}}}clips.push(r);collisionAudit.clips.push({name:a.name,...r.collision})}
 assert(anim.length===53&&new Set(anim.map(a=>a.name)).size===53,"clip count");let rp=pose(null,0);poses.REST={p:deform(rp.m),g:rp.g,m:rp.m};collisionAudit.rest=collision(poses.REST.p);if(!baseline){bootAudit.rest=collision(poses.REST.p,bootProbes,bootTargets,["rs21_body"]);chestAudit.rest=collision(poses.REST.p,chestProbes,chestTargets,["rs21_body"])}
 // Binary export, source materials/UVs preserved, no donor mesh copied.
 j.buffers=[{byteLength:offset}];let json=JSON.stringify(j),n=align(json.length);assert([...json].every(x=>x.charCodeAt(0)<128),"JSON encoding");let out=new Uint8Array(28+n+offset),v=new DataView(out.buffer);v.setUint32(0,0x46546c67,true);v.setUint32(4,2,true);v.setUint32(8,out.length,true);v.setUint32(12,n,true);v.setUint32(16,0x4e4f534a,true);out.fill(32,20,20+n);for(let i=0;i<json.length;i++)out[20+i]=json.charCodeAt(i);v.setUint32(20+n,offset,true);v.setUint32(24+n,0x004e4942,true);let q=28+n;for(let b of chunks){out.set(b,q);q+=b.length}assert(q===out.length,"GLB length");
 const result=parse(out);assert(JSON.stringify(result.j.nodes.slice(0,65))===JSON.stringify(d.j.nodes.slice(0,65)),"rest hierarchy changed");assert(JSON.stringify(result.j.skins[0].joints)===JSON.stringify(dstSkin.joints)&&JSON.stringify(read(result,result.j.skins[0].inverseBindMatrices))===JSON.stringify(dib),"bind contract");for(let i=0;i<d.j.animations.length;i++){let old=d.j.animations[i],a=result.j.animations[i];assert(a.name===old.name&&JSON.stringify(a.channels)===JSON.stringify(old.channels),"animation target changed");for(let k=0;k<a.samplers.length;k++)for(let field of ["input","output"]){let x=result.j.accessors[a.samplers[k][field]],y=d.j.accessors[old.samplers[k][field]],xv=result.j.bufferViews[x.bufferView],yv=d.j.bufferViews[y.bufferView],A=result.b.subarray(xv.byteOffset||0,(xv.byteOffset||0)+xv.byteLength),B=d.b.subarray(yv.byteOffset||0,(yv.byteOffset||0)+yv.byteLength);assert(A.length===B.length&&A.every((z,k)=>z===B[k]),"animation bytes changed")}}
 const manifest={variant:baseline?"RS3.1":"RS3.6",status:"EXPERIMENTAL ONLY; NOT APPROVED FOR RUNTIME",sources:{rs21Candidate:"10051dba93622e27335f5e88142039b3887b9a5e",legacyMaster:"70246720824ea8738a66c461ed1febf5e1db464f",authoredSkin:{repo:"kblood/CharacterCreator",commit:"852e48f316b90a0937234886630e4fb4cdfd1f78",blob:"a5632913dddae4f7f50188e9f8eb273b78d7d1b0",license:"CC0 graphical data (RS2.1 provenance)"}},vertices:P.length,triangles:T.length,meshes,textures:j.images.length,bytes:out.length,rig:{jointNames:dn,sourceJointCount:sn.length,mapped:53,weightedJoints:used.size,originalBindError:bindError,exactRestHierarchy:true,exactBindMatrices:true,exactAnimationBufferViews:true,weightSumMaxError:maxWeightError,uvMatchedBodyVertices:pairs.length,bodyVertices:cp.length,nearestBodyFallback:cp.length-pairs.length,bounds:[mn.map(round),mx.map(round)],fitPivots:sn.map((n,i)=>({bone:n,from:fitted[i].map(round),to:destP[mapping[i]].map(round)})),method:baseline?"RS3.1 baseline":"RS3.6 conforming local shoulder/axilla edge splits, welded smoothing, shared sleeve relief, wrist/digit shaping, articulated waist clearance, raised boot welts; unchanged legacy bones"},topology,localFit,collisionAudit,bootAudit,chestAudit,restWarp:{edgesChecked:edges.length,maxStretch:round(restMax),edgesAbove2x:restLong,edgesBelowHalf:restShort},audit:{count:anim.length,frames:anim.length*9,phases,allFinite:true,socketTransformsFinite:true,flaggedClips:clips.filter(x=>x.badFrames>0).length,threshold:"edges >4mm, >2x or <0.5x flagged, not proof of self-intersection or engine fit",clips},gates:{productionMasterUnchanged:true,legacyFallbackUnchanged:true,animationData:true,finiteSampledDeformation:true,physicalEquipmentFit:false,engineImport:false,visualApproval:false,companionParity:false}};
 // Rasterise the actual posed triangles in a neutral orthographic diagnostic
 // palette. The output is untextured by design; retained GLB textures are intact.
 const colors=[[178,162,122],[68,80,82],[81,49,32],[215,208,184],[67,42,30],[87,58,42],[179,162,122],[105,65,41],[181,142,67],[185,165,128],[115,90,64],[125,92,55],[193,139,112]];
 function gallery(entries,cols,tw,th){let rows=Math.ceil(entries.length/cols),width=cols*tw,height=rows*th,rgb=new Uint8Array(width*height*3),z=new Float32Array(width*height).fill(-Infinity),light=unit([-.45,.68,.72]),fill=unit([.70,.22,.5]);for(let y=0;y<height;y++)for(let x=0;x<width;x++){let k=(y*width+x)*3,v=31+Math.round(9*(1-Math.abs((y%th)/th-.45)));rgb[k]=v;rgb[k+1]=v+5;rgb[k+2]=v+8;if(x%tw===0||y%th===0)rgb[k]=rgb[k+1]=rgb[k+2]=65}
 const digits=["111101101101111","010110010010111","111001111100111","111001111001111","101101111001001","111100111001111","111100111101111","111001001001001","111101111101111","111101111001111"];
 for(let e=0;e<entries.length;e++){let [name,angle,phase,label]=entries[e],q=phase===undefined?poses[name]:(()=>{let x=pose(anim.find(x=>x.name===name),phase);return {p:deform(x.m),g:x.g,m:x.m}})(),p=q.p,n=deform(q.m,true),c=Math.cos(angle),s=Math.sin(angle),xx=e%cols*tw,yy=(e/cols|0)*th,scale=entries[e][4]?.scale??Math.min((tw-10)/2.02,(th-22)/2.05),cx=xx+tw/2,cy=entries[e][4]?yy+th/2+scale*entries[e][4].focusY:yy+th-8,xp=new Float32Array(P.length),yp=new Float32Array(P.length),zp=new Float32Array(P.length),nx=new Float32Array(P.length),ny=new Float32Array(P.length),nz=new Float32Array(P.length);
 for(let i=0;i<P.length;i++){let x=p[i*3],y=p[i*3+1],b=p[i*3+2];xp[i]=cx+scale*(c*x-s*b);yp[i]=cy-scale*y;zp[i]=s*x+c*b;let a=n[i*3],f=n[i*3+1],g=n[i*3+2];nx[i]=c*a-s*g;ny[i]=f;nz[i]=s*a+c*g}
 for(let [i,j,k,m] of T){let ax=xp[i],ay=yp[i],bx=xp[j],by=yp[j],cx=xp[k],cy=yp[k],den=(by-cy)*(ax-cx)+(cx-bx)*(ay-cy);if(Math.abs(den)<1e-6)continue;let x0=Math.max(xx+1,Math.floor(Math.min(ax,bx,cx))),x1=Math.min(xx+tw-2,Math.ceil(Math.max(ax,bx,cx))),y0=Math.max(yy+12,Math.floor(Math.min(ay,by,cy))),y1=Math.min(yy+th-2,Math.ceil(Math.max(ay,by,cy))),col=colors[m];for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){let u=((by-cy)*(x+.5-cx)+(cx-bx)*(y+.5-cy))/den,v=((cy-ay)*(x+.5-cx)+(ax-cx)*(y+.5-cy))/den,w=1-u-v;if(Math.min(u,v,w)<-1e-6)continue;let depth=u*zp[i]+v*zp[j]+w*zp[k],id=y*width+x;if(depth<=z[id])continue;z[id]=depth;let a=unit([u*nx[i]+v*nx[j]+w*nx[k],u*ny[i]+v*ny[j]+w*ny[k],u*nz[i]+v*nz[j]+w*nz[k]]),shade=.52+.56*Math.max(0,dot(a,light))+.19*Math.max(0,dot(a,fill));for(let k=0;k<3;k++)rgb[id*3+k]=Math.min(255,Math.round(col[k]*shade))}}
 for(let [side,col] of [["l",[70,220,210]],["r",[240,120,75]]]){let ids=["hand_"+side,"index_01_"+side,"middle_01_"+side,"ring_01_"+side].map(n=>dstSkin.joints[di.get(n)]),a=q.g[ids[0]].slice(12,15),b=[0,1,2].map(k=>ids.slice(1).reduce((sum,id)=>sum+q.g[id][12+k],0)/3),v=add(mul(a,.21),mul(b,.79)),x=Math.round(cx+scale*(c*v[0]-s*v[2])),y=Math.round(cy-scale*v[1]);for(let dy=-2;dy<=2;dy++)for(let dx=-2;dx<=2;dx++)if(dx*dx+dy*dy<=5&&x+dx>xx&&x+dx<xx+tw&&y+dy>yy&&y+dy<yy+th)rgb.set(col,((y+dy)*width+x+dx)*3)}
 let lab=String(label??e+1).padStart(2,"0");for(let k=0;k<lab.length;k++)for(let y=0;y<5;y++)for(let x=0;x<3;x++)if(digits[+lab[k]][y*3+x]==="1")for(let dy=0;dy<2;dy++)for(let dx=0;dx<2;dx++)rgb.set([210,218,220],((yy+4+y*2+dy)*width+xx+8+k*8+x*2+dx)*3);
 }return {width,height,rgb}}
 const entries=[["REST",0],["REST",Math.PI/2],["REST",.65],["Idle",.55],["Walk",.55],["Run",.55],["Sword",.55,.45],["Heavy",.55,.45],["Guard",.55],["Dodge",.55],["Bow",.55,.45],["Greatsword",.55,.45],["Cast",.55,.45],["Npc_Sit",.55]];
 manifest.review={poseSheet:entries.map((e,i)=>({panel:i+1,clip:e[0],phase:e[2]??(e[0]==="REST"?0:.5)})),allClips:anim.map((a,i)=>({panel:i+1,clip:a.name,phase:.5})),detailPanels:["front upper body","profile upper body","three-quarter upper body","front boots","profile boots","three-quarter boots"],actionPanels:["Idle","Walk","Run","Sword","Heavy","Guard","Dodge","Npc_Sit"],render:"CPU raster of skinned geometry, diagnostic flat colours, cyan/orange knuckle-centroid socket markers; not fitted equipment"};
 return {glb:out,manifest,review:gallery(entries,4,210,220),contact:gallery(anim.map((a,i)=>[a.name,.6,undefined,i+1]),8,110,132),restReview:gallery(entries.slice(0,3),3,280,310),detailReview:gallery([["REST",0,undefined,1,{scale:420,focusY:1.41}],["REST",Math.PI/2,undefined,2,{scale:420,focusY:1.41}],["REST",.65,undefined,3,{scale:420,focusY:1.41}],["REST",0,undefined,4,{scale:620,focusY:.13}],["REST",Math.PI/2,undefined,5,{scale:620,focusY:.13}],["REST",.65,undefined,6,{scale:620,focusY:.13}]],3,240,200),actionReview:gallery([["Idle",.55],["Walk",.55],["Run",.55],["Sword",.55,.45],["Heavy",.55,.45],["Guard",.55],["Dodge",.55],["Npc_Sit",.55]],4,170,235)};
}
export {buildRS36};
