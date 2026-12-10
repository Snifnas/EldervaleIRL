// OP10 original static companion model. Sculptural stylised sage, no external artwork.
// Deterministic GLB, metres, front +Z. Individual fabric panels, gold seams, leather and face.
export function makeOracleSage(){
 const materials=[],groups=[],palette={
 robe:[.055,.10,.15,0,.92],panel:[.09,.16,.22,0,.88],shadow:[.025,.045,.065,0,.96],
 gold:[.62,.39,.115,.73,.32],goldLight:[.83,.63,.24,.68,.28],leather:[.105,.058,.035,0,.82],
 skin:[.48,.29,.19,0,.82],hair:[.30,.32,.32,0,.91],eye:[.025,.036,.035,0,.65],gem:[.12,.36,.33,.32,.25],linen:[.53,.47,.35,0,.94]};
 for(const [name,[r,g,b,m,roughnessFactor]] of Object.entries(palette)){materials.push({name,doubleSided:true,pbrMetallicRoughness:{baseColorFactor:[r,g,b,1],metallicFactor:m,roughnessFactor}});groups.push({name,p:[],n:[]})}
 const group=name=>groups.find(g=>g.name===name);
 const vsub=(a,b)=>a.map((v,i)=>v-b[i]);const unit=a=>{const d=Math.hypot(...a)||1;return a.map(v=>v/d)};
 function tri(name,a,b,c){const u=vsub(b,a),v=vsub(c,a),n=unit([u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]);if(!Math.hypot(...n))return;const g=group(name);g.p.push(...a,...b,...c);g.n.push(...n,...n,...n)}
 function quad(name,a,b,c,d){tri(name,a,b,c);tri(name,a,c,d)}
 // Elliptical sections with controlled folds; ring order bottom to top.
 function lathe(name,rings,steps=48,from=0,to=Math.PI*2,fold=0){
  const pt=(r,i)=>{const [x,y,z,rx,rz]=r,a=from+(to-from)*i/steps,w=1+fold*(Math.cos(8*a)+.35*Math.sin(13*a));return [x+rx*w*Math.sin(a),y,z+rz*w*Math.cos(a)]};
  for(let k=0;k<rings.length-1;k++)for(let i=0;i<steps;i++)quad(name,pt(rings[k],i),pt(rings[k],i+1),pt(rings[k+1],i+1),pt(rings[k+1],i));
 }
 function oval(name,x,y,z,rx,ry,rz){const rs=[];for(let i=0;i<=24;i++){let a=-Math.PI/2+Math.PI*i/24;rs.push([x,y+ry*Math.sin(a),z,rx*Math.cos(a),rz*Math.cos(a)])}lathe(name,rs,36)}
 function cord(name,points,r=.006){for(let i=1;i<points.length;i++){const a=points[i-1],b=points[i],d=vsub(b,a),u=unit(d),seed=Math.abs(u[1])>.9?[1,0,0]:[0,1,0],v=unit([u[1]*seed[2]-u[2]*seed[1],u[2]*seed[0]-u[0]*seed[2],u[0]*seed[1]-u[1]*seed[0]]),w=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];const q=(p,j)=>p.map((x,k)=>x+r*(v[k]*Math.cos(j*Math.PI/6)+w[k]*Math.sin(j*Math.PI/6)));for(let j=0;j<12;j++)quad(name,q(a,j),q(a,j+1),q(b,j+1),q(b,j))}}
 const hem=[[0,.10,0,.34,.23],[0,.17,0,.32,.21],[0,.46,0,.245,.17],[0,.78,0,.19,.135],[0,1.02,0,.165,.125]];
 lathe('robe',hem,80,0,2*Math.PI,.045);
 lathe('gold',[[0,.105,0,.344,.234],[0,.126,0,.339,.230]],80,0,2*Math.PI,.045);
 lathe('panel',[[0,.13,.012,.125,.23],[0,.5,.006,.12,.17],[0,.82,0,.087,.145],[0,1.03,0,.08,.134]],30,-.42,.42,.02);
 for(const sign of [-1,1]){
  oval('leather',sign*.115,.08,.06,.10,.082,.17);
  lathe('gold',[[sign*.115,.040,.06,.099,.167],[sign*.115,.050,.06,.102,.169]],36);
  // Long embroidered front borders.
  cord('gold',[[sign*.115,.13,.213],[sign*.102,.48,.166],[sign*.075,.82,.143],[sign*.069,1.04,.138]],.006);
 }
 lathe('robe',[[0,.91,0,.174,.14],[0,1.06,0,.19,.145],[0,1.32,0,.225,.13],[0,1.43,0,.12,.093],[0,1.47,0,.082,.079]],64);
 lathe('leather',[[0,.94,0,.18,.145],[0,1.015,0,.183,.147]],64);
 lathe('gold',[[0,.944,0,.183,.148],[0,.956,0,.184,.149]],64);
 lathe('gold',[[0,1.002,0,.184,.149],[0,1.014,0,.182,.148]],64);
 oval('goldLight',0,.981,.156,.044,.035,.014);oval('gem',0,.981,.171,.025,.02,.008);
 // Hood back and mantle, with sweeping layered cloth panels.
 lathe('shadow',[[0,.34,-.037,.31,.25],[0,.72,-.03,.30,.23],[0,1.09,-.015,.29,.18],[0,1.40,0,.265,.14],[0,1.47,0,.12,.09]],68,.78,Math.PI*2-.78,.05);
 for(const sign of [-1,1]){
  lathe('panel',[[0,1.15,0,.285,.18],[0,1.34,0,.28,.16],[0,1.45,0,.14,.10]],34,sign>0?.55:Math.PI,sign>0?Math.PI:Math.PI*2-.55,.035);
  cord('gold',[[sign*.08,1.45,.085],[sign*.18,1.36,.135],[sign*.23,1.19,.12],[sign*.26,.75,.16],[sign*.27,.35,.17]],.008);
  lathe('robe',[[sign*.32,.94,0,.095,.105],[sign*.30,1.13,0,.105,.108],[sign*.252,1.32,0,.119,.10],[sign*.17,1.4,0,.10,.09]],42);
  lathe('gold',[[sign*.32,.94,0,.099,.109],[sign*.319,.967,0,.101,.110]],42);
  oval('skin',sign*.328,.88,.015,.055,.092,.057);
  for(let f=0;f<4;f++)oval('skin',sign*(.295+f*.019),.823+.007*(f%2),.027,.011,.036,.015);
  oval('gold',sign*.17,1.365,.126,.024,.024,.012);oval('gem',sign*.17,1.365,.14,.012,.012,.007);
 }
 oval('skin',0,1.472,.016,.075,.09,.072);
 oval('skin',0,1.605,.026,.097,.126,.089);
 oval('skin',0,1.588,.108,.020,.030,.026);
 for(const sign of [-1,1]){oval('skin',sign*.092,1.597,.013,.022,.035,.027);oval('eye',sign*.038,1.628,.102,.018,.009,.009);cord('hair',[[sign*.02,1.649,.108],[sign*.047,1.654,.104],[sign*.065,1.645,.091]],.006)}
 lathe('hair',[[0,1.435,.062,.015,.015],[0,1.485,.073,.047,.032],[0,1.54,.063,.078,.042],[0,1.572,.036,.092,.065]],48,-Math.PI*.48,Math.PI*.48,.12);
 cord('hair',[[-.044,1.558,.111],[0,1.565,.128],[.044,1.558,.111]],.010);
 lathe('shadow',[[0,1.43,-.01,.12,.115],[0,1.57,-.021,.133,.119],[0,1.72,-.023,.13,.112],[0,1.81,-.028,.07,.07],[0,1.846,-.023,0,0]],68,.64,Math.PI*2-.64,.025);
 lathe('robe',[[0,1.44,-.015,.126,.116],[0,1.61,-.024,.142,.126],[0,1.75,-.025,.125,.112],[0,1.825,-.023,.066,.067],[0,1.85,-.022,0,0]],68,.71,Math.PI*2-.71,.02);
 for(const sign of [-1,1])cord('gold',[[sign*.083,1.45,.073],[sign*.091,1.61,.070],[sign*.080,1.75,.06],[sign*.04,1.826,.024],[0,1.85,-.022]],.006);
 // Chest chain and an open-eye emblem.
 cord('goldLight',[[-.17,1.365,.15],[-.13,1.27,.155],[-.08,1.215,.153],[0,1.18,.153],[.08,1.215,.153],[.13,1.27,.155],[.17,1.365,.15]],.004);
 oval('gold',0,1.165,.159,.044,.048,.012);oval('gem',0,1.165,.172,.028,.031,.009);
 for(let i=0;i<12;i++){const y=.19+i*.048;for(const sign of [-1,1]){const x=sign*(.11-.035*i/12),z=.214-.065*i/12;cord('gold',[[x-.013,y,z],[x,y+.016,z+.001],[x+.013,y,z]],.0025)}}
 const views=[],accessors=[],primitives=[],chunks=[];let offset=0;
 function attr(arr,pos){const a=Float32Array.from(arr),buf=Buffer.from(a.buffer);const view=views.length;views.push({buffer:0,byteOffset:offset,byteLength:buf.length,target:34962});chunks.push(buf);offset+=buf.length;const acc={bufferView:view,componentType:5126,count:a.length/3,type:'VEC3'};if(pos){acc.min=[0,1,2].map(k=>arr.filter((_,i)=>i%3===k).reduce((a,b)=>Math.min(a,b),Infinity));acc.max=[0,1,2].map(k=>arr.filter((_,i)=>i%3===k).reduce((a,b)=>Math.max(a,b),-Infinity))}accessors.push(acc);return accessors.length-1}
 groups.forEach((g,i)=>{if(g.p.length)primitives.push({attributes:{POSITION:attr(g.p,true),NORMAL:attr(g.n,false)},material:i,mode:4})});
 const bin=Buffer.concat(chunks),meta={asset:{version:'2.0',generator:'Eldervale OP10 original sculpt'},scene:0,scenes:[{nodes:[0]}],nodes:[{name:'Consummate Sage',mesh:0}],meshes:[{primitives}],materials,buffers:[{byteLength:bin.length}],bufferViews:views,accessors};
 let json=Buffer.from(JSON.stringify(meta));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)]);const header=Buffer.alloc(20),bhead=Buffer.alloc(8);header.writeUInt32LE(0x46546c67,0);header.writeUInt32LE(2,4);header.writeUInt32LE(20+json.length+8+bin.length,8);header.writeUInt32LE(json.length,12);header.writeUInt32LE(0x4e4f534a,16);bhead.writeUInt32LE(bin.length,0);bhead.writeUInt32LE(0x004e4942,4);return Buffer.concat([header,json,bhead,bin]);
}
