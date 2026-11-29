/* Eldervale v41: single-scene-pass cinematic composition and frame-continuous ambience. */
(function(){'use strict';
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
window.irlCinematicFactory=function(o){
 const T=o.T,R=o.renderer,scene=o.scene,cam=o.cam;let target=null,post=null,disabled=false,reason='',width=0,height=0,frames=0;
 const U={projection:{value:cam.projectionMatrix},inverseProjection:{value:cam.projectionMatrixInverse},lightView:{value:new T.Vector3()},image:{value:null},depth:{value:null},px:{value:new T.Vector2()},near:{value:cam.near},far:{value:cam.far},day:{value:1},gold:{value:0},cloud:{value:0},sun:{value:new T.Vector2(-2,-2)},sunStrength:{value:0},ultra:{value:0}};
 const vs='varying vec2 vUV;void main(){vUV=uv;gl_Position=vec4(position.xy,0.,1.);}';
 const fs=`varying vec2 vUV;uniform sampler2D image;uniform sampler2D depth;uniform vec2 px;uniform float near;uniform float far;uniform float day;uniform float gold;uniform float cloud;uniform vec2 sun;uniform float sunStrength;uniform float ultra;uniform mat4 projection,inverseProjection;uniform vec3 lightView;
 float linearDepth(vec2 p){float z=texture2D(depth,clamp(p,vec2(0.),vec2(1.))).r;return near*far/max(.0001,far-z*(far-near));}
 float occlusion(vec2 p,float d,vec2 off){float z=linearDepth(p+off);float delta=d-z;return smoothstep(.035,.22,delta)*(1.-smoothstep(.38,1.30,delta));}
 vec3 highlight(vec3 c){float l=max(c.r,max(c.g,c.b));return c*smoothstep(.78,2.2,l);}
 void main(){vec2 p=vUV;vec3 c=texture2D(image,p).rgb;float d=linearDepth(p);float ao=0.;vec2 a=px*clamp(22./max(d,1.),2.,8.);
 if(d<far*.96){ao+=occlusion(p,d,vec2(a.x,0.));ao+=occlusion(p,d,vec2(-a.x,0.));ao+=occlusion(p,d,vec2(0.,a.y));ao+=occlusion(p,d,vec2(0.,-a.y));if(ultra>.5){ao+=occlusion(p,d,a*vec2(.72,.72));ao+=occlusion(p,d,a*vec2(-.72,.72));ao+=occlusion(p,d,a*vec2(.72,-.72));ao+=occlusion(p,d,-a);ao*=.5;}c*=1.-min(.22,ao*.055);}
 // Trace a short view-space ray toward the sun against the existing depth buffer.
 if(ultra>.5&&d<30.&&day>.05){
  vec4 view=inverseProjection*vec4(p*2.-1.,texture2D(depth,p).r*2.-1.,1.);
  vec3 origin=view.xyz/view.w;float hit=0.;
  for(int i=1;i<=10;i++){
   float travel=.08+float(i*i)*.011;vec3 q=origin+lightView*travel;
   vec4 clip=projection*vec4(q,1.);if(clip.w<=0.)break;
   vec2 uv=clip.xy/clip.w*.5+.5;if(any(lessThan(uv,vec2(0.)))||any(greaterThan(uv,vec2(1.))))break;
   float gap=-q.z-linearDepth(uv);if(gap>.036&&gap<.16){hit=1.-travel*.48;break;}
  }
  c*=1.-hit*.20*day*(1.-cloud*.65)*(1.-smoothstep(18.,30.,d));
 }
 vec3 aaN=texture2D(image,p+vec2(0.,px.y)).rgb,aaS=texture2D(image,p-vec2(0.,px.y)).rgb,aaE=texture2D(image,p+vec2(px.x,0.)).rgb,aaW=texture2D(image,p-vec2(px.x,0.)).rgb;vec3 lum=vec3(.2126,.7152,.0722);float centerLum=dot(c,lum),low=min(centerLum,min(min(dot(aaN,lum),dot(aaS,lum)),min(dot(aaE,lum),dot(aaW,lum)))),hi=max(centerLum,max(max(dot(aaN,lum),dot(aaS,lum)),max(dot(aaE,lum),dot(aaW,lum))));float contrast=smoothstep(.08,.30,hi-low);c=mix(c,(aaN+aaS+aaE+aaW)*.25,contrast*.12);vec3 b=vec3(0.);vec2 r=px*5.;b+=highlight(texture2D(image,p+vec2(r.x,0.)).rgb);b+=highlight(texture2D(image,p-vec2(r.x,0.)).rgb);b+=highlight(texture2D(image,p+vec2(0.,r.y)).rgb);b+=highlight(texture2D(image,p-vec2(0.,r.y)).rgb);c+=b*.035;
 if(ultra>.5&&sunStrength>.001){vec2 stepUV=(sun-p)*.14;float rays=0.;for(int i=1;i<=5;i++){vec2 q=p+stepUV*float(i);float sky=step(far*.96,linearDepth(q));rays+=sky*(1.-float(i)*.12);}float glow=exp(-length((p-sun)*vec2(1.2,1.))*3.8);c+=vec3(.27,.19,.09)*rays*.20*glow*sunStrength;}
 float l=dot(c,vec3(.2126,.7152,.0722));c=mix(vec3(l),c,1.045);c*=mix(vec3(.94,1.01,1.10),vec3(1.06,1.01,.95),day);c=mix(c,c*vec3(1.10,1.015,.92),gold*.38);float v=dot(p-.5,p-.5);c*=1.-smoothstep(.12,.52,v)*.065;gl_FragColor=vec4(max(c,vec3(0.)),1.);
 #include <tonemapping_fragment>
 #include <colorspace_fragment>
 }`;
 function init(w,h){if(target&&w===width&&h===height)return;target?.dispose();width=w;height=h;
  target=new T.WebGLRenderTarget(w,h,{type:T.HalfFloatType,depthBuffer:true,stencilBuffer:false,minFilter:T.LinearFilter,magFilter:T.LinearFilter});target.texture.colorSpace=T.LinearSRGBColorSpace;target.depthTexture=new T.DepthTexture(w,h,T.UnsignedIntType);U.image.value=target.texture;U.depth.value=target.depthTexture;U.px.value.set(1/w,1/h);
  if(!post){let s=new T.Scene(),c=new T.OrthographicCamera(-1,1,1,-1,0,1),m=new T.ShaderMaterial({uniforms:U,vertexShader:vs,fragmentShader:fs,depthTest:false,depthWrite:false,toneMapped:true});let mesh=new T.Mesh(new T.PlaneGeometry(2,2),m);mesh.frustumCulled=false;s.add(mesh);post={s,c,m}}
 }
 function render(mode,w,h,a){if(disabled||mode==='balanced'||!R.capabilities.isWebGL2||!R.extensions.has('EXT_color_buffer_float')){R.render(scene,cam);return false}
  try{init(w,h);U.near.value=cam.near;U.far.value=cam.far;U.lightView.value.copy(a.sun).transformDirection(cam.matrixWorldInverse);U.day.value=a.day;U.gold.value=a.gold;U.cloud.value=a.cloud;U.ultra.value=mode==='ultra'?1:0;let world=cam.position.clone().addScaledVector(a.sun,60),local=world.clone().applyMatrix4(cam.matrixWorldInverse),p=world.project(cam);U.sun.value.set(p.x*.5+.5,p.y*.5+.5);U.sunStrength.value=local.z<0&&Math.abs(p.x)<1.5&&Math.abs(p.y)<1.5&&!a.inside?a.day*(1-a.cloud)*.8:0;
   R.setRenderTarget(target);R.render(scene,cam);R.setRenderTarget(null);R.render(post.s,post.c);frames++;return true
  }catch(e){disabled=true;reason=String(e);console.warn('Cinematic composition fallback',e);R.setRenderTarget(null);R.render(scene,cam);return false}
 }
 return {render,status:()=>({enabled:!disabled,frames,reason,scenePasses:1,depthAO:true,bloom:true})}
};
window.irlAtmosphereFactory=function(o){
 const T=o.T,scene=o.scene;let seed=41271;const r=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);
 const points=[],N=360;let p=new Float32Array(N*3),type=new Float32Array(N),size=new Float32Array(N),opacity=new Float32Array(N);
 const geo=new T.BufferGeometry();for(let [n,a,k] of [['position',p,3],['kind',type,1],['radius',size,1],['alpha',opacity,1]])geo.setAttribute(n,new T.BufferAttribute(a,k).setUsage(T.DynamicDrawUsage));
 const U={viewport:{value:700},day:{value:1}};let mat=new T.ShaderMaterial({transparent:true,depthWrite:false,uniforms:U,vertexShader:`attribute float kind;attribute float radius;attribute float alpha;varying float vKind;varying float vAlpha;uniform float viewport;void main(){vKind=kind;vAlpha=alpha;vec4 mv=modelViewMatrix*vec4(position,1.);gl_Position=projectionMatrix*mv;gl_PointSize=clamp(radius*viewport/max(1.,-mv.z),1.,96.);}`,fragmentShader:`varying float vKind;varying float vAlpha;uniform float day;void main(){vec2 q=gl_PointCoord*2.-1.;float d=length(q);float a=exp(-d*d*3.5)*(1.-smoothstep(.72,1.,d))*vAlpha;vec3 c=mix(vec3(.26,.32,.42),vec3(.72,.71,.64),day);if(vKind>.5&&vKind<1.5){c=vec3(1.,.79,.30);a*=(1.-smoothstep(.12,1.,d));}else if(vKind>1.5&&vKind<2.5){c=vec3(.91,.70,.30);a*=(1.-smoothstep(.4,1.,d));}else if(vKind>2.5&&vKind<3.5){c=mix(vec3(.18,.31,.40),vec3(.76,.90,.96),day);}else if(vKind>3.5){c=vec3(.67,.74,.72);a*=.42;}gl_FragColor=vec4(c,a);
 #include <tonemapping_fragment>
 #include <colorspace_fragment>
 }`});let cloud=new T.Points(geo,mat);cloud.frustumCulled=false;cloud.renderOrder=3;scene.add(cloud);
 let wings=new T.BufferGeometry();wings.setAttribute('position',new T.Float32BufferAttribute([0,0,0,-.35,.04,-.10,-.08,0,.18,0,0,0,.08,0,.18,.35,.04,-.10],3));wings.computeVertexNormals();
 let bm=new T.MeshBasicMaterial({color:0x736c60,side:T.DoubleSide});let birds=new T.InstancedMesh(wings,bm,14);birds.frustumCulled=false;birds.count=0;scene.add(birds);let dummy=new T.Object3D();
 let butterflies=new T.InstancedMesh(wings,new T.MeshBasicMaterial({color:0xffffff,side:T.DoubleSide}),20);butterflies.frustumCulled=false;butterflies.count=0;scene.add(butterflies);let butterflyColor=new T.Color();
 const duckBody=new T.SphereGeometry(1,8,6),duckParts=[new T.InstancedMesh(duckBody,new T.MeshStandardMaterial({color:0xffffff,roughness:.8}),6),new T.InstancedMesh(duckBody,new T.MeshStandardMaterial({color:0x607a55,roughness:.8}),6),new T.InstancedMesh(duckBody,new T.MeshStandardMaterial({color:0xbda361,roughness:.8}),6)];for(let m of duckParts){m.frustumCulled=false;m.count=0;scene.add(m)}
 const flags=[];const flagTime={value:0};for(let f of o.flags||[]){let g=new T.Group(),pole=new T.Mesh(new T.CylinderGeometry(.025,.025,.66,6),new T.MeshStandardMaterial({color:0x705238}));pole.position.y=-.02;g.add(pole);let geo=new T.PlaneGeometry(.66,.32,9,3);geo.translate(.33,.10,0);let m=new T.MeshStandardMaterial({color:f.color,side:T.DoubleSide,roughness:.88});m.onBeforeCompile=shader=>{shader.uniforms.eldFlagTime=flagTime;shader.vertexShader=shader.vertexShader.replace('#include <common>','#include <common>\nuniform float eldFlagTime;').replace('#include <begin_vertex>','#include <begin_vertex>\ntransformed.z+=sin(eldFlagTime*2.7-position.x*6.8)*position.x*.17;')};m.customProgramCacheKey=()=> 'eld-flag-v46';let flag=new T.Mesh(geo,m);g.add(flag);g.position.set(f.x,o.terrain(f.x,f.z)+1.55,f.z);g.visible=false;scene.add(g);flags.push(g)}
 const mills=[];for(let room of o.mills||[]){let g=new T.Group(),shaft=new T.Mesh(new T.CylinderGeometry(.075,.075,.22,10),new T.MeshStandardMaterial({color:0x806344}));shaft.rotation.x=Math.PI*.5;g.add(shaft);for(let i=0;i<4;i++){let arm=new T.Group();arm.rotation.z=i*Math.PI*.5;let beam=new T.Mesh(new T.BoxGeometry(.06,1.05,.05),new T.MeshStandardMaterial({color:0x705238}));beam.position.y=.55;arm.add(beam);let sail=new T.Mesh(new T.PlaneGeometry(.26,.64),new T.MeshStandardMaterial({color:0xc2b18a,side:T.DoubleSide,roughness:.98}));sail.position.set(.13,.70,.025);arm.add(sail);g.add(arm)}g.position.set(room.x,o.terrain(room.x,room.z)+2.64,room.z+room.d*.5+.26);g.visible=false;scene.add(g);mills.push(g)}
 for(let i=0;i<110;i++)points.push({x:(r()-.5)*140,z:(r()-.5)*140,phase:r(),a:r()*6.283});
 function update(a){let {x,z,time,day,cloud:cover,inside,reduce,mode,wind,rain,viewport}=a;U.viewport.value=viewport;U.day.value=day;flagTime.value=reduce?0:time;for(let f of flags)f.visible=!inside&&Math.hypot(f.position.x-x,f.position.z-z)<21;for(let m of mills){m.visible=!inside&&Math.hypot(m.position.x-x,m.position.z-z)<35;m.rotation.z=reduce?0:time*(.17+Math.min(1,wind/25)*.21)}let k=0,high=mode!=='balanced',butterflyCount=0;
  function add(x,y,z,kind,sz,alpha){if(k>=N||Math.hypot(x-a.x,z-a.z)>26)return;let j=k++;p.set([x,y,z],j*3);type[j]=kind;size[j]=sz;opacity[j]=alpha}
  if(inside&&!reduce&&a.room?.id==='fox-fig'&&a.room.w>=4.5){let f=a.room,xx=f.x-f.w*.38,zz=f.z-f.d*.32,yy=(f.floor??o.terrain(f.x,f.z))+.39;for(let i=0;i<12;i++){let t=(time*1.1+i/12)%1;add(xx+Math.sin(i*2.399+t*4)*.06*(1-t),yy+t*.25,zz+Math.cos(i*2.399)*.06,1,.05+.08*(1-t),(1-t)*.70)}}
  if(!inside&&!reduce){for(let ch of o.chimneys){if(Math.hypot(x-ch.x,z-ch.z)>21)continue;for(let i=0;i<(high?7:4);i++){let f=(time*.25+i/7)%1;add(ch.x+f*f*(.4+wind*.025),ch.y+.14+f*1.65,ch.z+f*.42,0,.13+f*.54,(1-f)*.32)}}
   for(let f of o.fountains){if(Math.hypot(x-f.x,z-f.z)>17)continue;for(let i=0;i<20;i++){let t=(time*.73+i/20)%1,ang=(i%6)*Math.PI/3,rr=.065+.34*t;add(f.x+Math.cos(ang)*rr,o.terrain(f.x,f.z)+1.32+.33*t-.695*t*t,f.z+Math.sin(ang)*rr,3,.012+.009*t,(1-t)*.58)}}
   for(let q of points){let xx=q.x+Math.sin(time*.41+q.a)*1.3,zz=q.z+Math.cos(time*.33+q.a)*1.3;if(Math.hypot(xx-x,zz-z)>18||o.wet(xx,zz))continue;let y=o.terrain(xx,zz)+.5+.25*Math.sin(time*1.2+q.a);if(day<.36)add(xx,y,zz,1,.10,(.35+.65*Math.pow(.5+.5*Math.sin(time*2.6+q.a),3))*.75);else if(rain<.2){add(xx,y,zz,2,.045,.30);if(high&&butterflyCount<20&&q.phase>.66){dummy.position.set(xx,y+.04,zz);dummy.rotation.set(.30*Math.sin(time*8+q.a),q.a+time*.33,0);dummy.scale.set(.32,.23+.24*Math.abs(Math.sin(time*11+q.a)),.32);dummy.updateMatrix();butterflies.setMatrixAt(butterflyCount,dummy.matrix);butterflyColor.set(['#b9a2c9','#d6b47a','#d7c6a2'][Math.floor(q.phase*3)%3]);butterflies.setColorAt(butterflyCount++,butterflyColor)}}}
   if(rain>.1){for(let i=0;i<36;i++){let f=(time*1.6+i*.381)%1,a2=i*2.399,rr=1.5+(i%9)*1.25,xx=x+Math.cos(a2)*rr,zz=z+Math.sin(a2)*rr;if(o.wet(xx,zz))continue;add(xx,o.terrain(xx,zz)+.04+Math.sin(f*Math.PI)*.09,zz,3,.035+f*.08,(1-f)*.32*clamp(rain,0,1))}}
   if(high&&cover>.3){for(let i=0;i<32;i++){let a2=i*2.399,rr=5+(i%7)*2.1,xx=x+Math.cos(a2)*rr+Math.sin(time*.13+i)*.7,zz=z+Math.sin(a2)*rr;add(xx,o.terrain(xx,zz)+.30+(i%3)*.10,zz,4,1.9,cover*.06)}}
  }
  butterflies.count=butterflyCount;butterflies.visible=butterflyCount>0;butterflies.instanceMatrix.needsUpdate=true;if(butterflies.instanceColor)butterflies.instanceColor.needsUpdate=true;
  let ducks=0;if(!inside&&!reduce&&o.riverCenter){for(let i=0;i<6;i++){let zz=-69+i*26+Math.sin(time*.12+i)*2.1,xx=o.riverCenter(zz)+Math.sin(time*.25+i)*1.25;if(Math.hypot(x-xx,z-zz)>23)continue;let yy=-.075+Math.sin(time*1.7+i)*.013,ang=Math.sin(time*.17+i)*.6;for(let j=0;j<3;j++){dummy.position.set(xx+(j?Math.sin(ang)*.14:0),yy+(j===0?.025:j===1?.14:.12),zz+(j===0?0:Math.cos(ang)*(j===1?.14:.235)));dummy.rotation.set(0,ang,0);dummy.scale.set(...(j===0?[.12,.09,.21]:j===1?[.075,.085,.075]:[.050,.025,.055]));dummy.updateMatrix();duckParts[j].setMatrixAt(ducks,dummy.matrix);if(j===0)duckParts[j].setColorAt(ducks,butterflyColor.set(i%2?'#9a8b76':'#d7d4be'))}ducks++}}for(let m of duckParts){m.count=ducks;m.visible=ducks>0;m.instanceMatrix.needsUpdate=true;if(m.instanceColor)m.instanceColor.needsUpdate=true}
  geo.setDrawRange(0,k);for(let n of ['position','kind','radius','alpha'])geo.attributes[n].needsUpdate=true;cloud.visible=k>0;
  let count=0;if(!inside&&!reduce&&day>.35&&rain<.5){for(let i=0;i<10;i++){let a2=time*.23+i*.48,xx=x+Math.cos(a2)* (15+i*.36),zz=z+Math.sin(a2)* (14+i*.2),yy=o.terrain(xx,zz)+5.5+Math.sin(a2*2)*.6;dummy.position.set(xx,yy,zz);dummy.rotation.set(.16*Math.sin(time*7+i),-a2,0);dummy.scale.set(1,.7+.3*Math.sin(time*7+i),1);dummy.updateMatrix();birds.setMatrixAt(count++,dummy.matrix)}}birds.count=count;birds.visible=count>0;birds.instanceMatrix.needsUpdate=true;
 }
 return {update,status:()=>({particles:geo.drawRange.count,birds:birds.count,butterflies:butterflies.count,ducks:duckParts[0].count,mills:mills.filter(m=>m.visible).length,maxParticles:N})};
};
})();
