import {NodeIO} from '@gltf-transform/core';
import sharp from 'sharp';

const clamp = n => Math.max(0, Math.min(1, n));
const smooth = n => { const t=clamp(n); return t*t*(3-2*t); };

async function bristles() {
  const width=512, height=256, pixels=Buffer.alloc(width*height*3);
  let seed=82933;
  const random=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);
  const shade = new Float32Array(width*height);
  for(let i=0;i<shade.length;i++) shade[i]=.69+.12*random();
  for(let i=0;i<18000;i++) {
    const x=random()*width,y=random()*height,len=3+random()*13,drop=.1+random()*.4;
    const light=(random()-.42)*.47;
    for(let j=0;j<len;j++) {
      const xx=Math.floor(x+j)%width, yy=Math.floor(y+j*drop)%height;
      shade[yy*width+xx]+=light*Math.sin(Math.PI*j/len);
    }
  }
  for(let i=0;i<shade.length;i++) {
    const grey=255*clamp(shade[i]);
    pixels.set([grey,grey*.97,grey*.91],i*3);
  }
  return sharp(pixels,{raw:{width,height,channels:3}}).jpeg({quality:90}).toBuffer();
}

// Coordinates below are in the source sculpt's space: +Z is the snout.
export async function rigFieldBoar(bytes) {
  const io=new NodeIO(), doc=await io.readBinary(bytes), root=doc.getRoot();
  const mesh=root.listMeshes()[0], animal=root.listNodes().find(n=>n.getMesh()===mesh);
  const buffer=root.listBuffers()[0], skin=doc.createSkin('Boar skeleton');
  const joints=[], origins=[];
  function bone(name,parent,origin) {
    const index=joints.length, joint=doc.createNode(name);
    const base=parent===null?[0,0,0]:origins[parent];
    joint.setTranslation(origin.map((v,i)=>v-base[i]));
    (parent===null?root.listScenes()[0]:joints[parent]).addChild(joint);
    joints.push(joint); origins.push(origin); skin.addJoint(joint);
    return index;
  }
  const body=bone('Withers',null,[0,2.35,0]), skull=bone('Neck',body,[0,2.58,1.22]);
  const legs=[];
  for(const front of [true,false]) for(const left of [true,false]) {
    const x=(left?1:-1)*.81,z=front?1.07:-2.14;
    const name=(front?'Fore':'Hind')+(left?'L':'R');
    const hip=bone(name,body,[x,1.83,z]), knee=bone(name+'Shin',hip,[x,.86,z]);
    legs.push({front,left,hip,knee});
  }
  const inverse=origins.flatMap(([x,y,z])=>[1,0,0,0,0,1,0,0,0,0,1,0,-x,-y,-z,1]);
  skin.setSkeleton(joints[body]).setInverseBindMatrices(doc.createAccessor('',buffer).setType('MAT4').setArray(Float32Array.from(inverse)));
  animal.setSkin(skin);
  const texture=doc.createTexture('Grizzled guard hairs').setImage(await bristles()).setMimeType('image/jpeg');
  for(const prim of mesh.listPrimitives()) {
    const mat=prim.getMaterial(), coat=mat.getName().startsWith('Fur'), eye=mat.getName()==='PaintRed';
    if(coat) mat.setBaseColorTexture(texture).setBaseColorFactor(mat.getName()==='Fur_Dark'?[.12,.086,.06,1]:[.31,.22,.15,1]);
    if(eye) mat.setBaseColorFactor([.145,.068,.016,1]).setRoughnessFactor(.32);
    const pos=prim.getAttribute('POSITION'), count=pos.getCount(), indices=[],weights=[],uv=[];
    for(let i=0;i<count;i++){
      const [x,y,z]=pos.getElement(i,[]);
      const head=smooth((z-1.2)/.8)*smooth((y-.78)/.52);
      const leg=legs.find(l=>l.front===(z>-.45)&&l.left===(x>0));
      const limb=(1-head)*(1-smooth((y-1.05)/.93))*(1-smooth((Math.abs(z-origins[leg.hip][2])-.45)/.6));
      const lower=limb*(1-smooth((y-.54)/.62));
      indices.push(body,skull,leg.hip,leg.knee); weights.push(1-head-limb,head,limb-lower,lower);
      uv.push(z*.36, y*.63+Math.abs(x)*.19);
    }
    const attr=(type,array)=>doc.createAccessor('',buffer).setType(type).setArray(array);
    prim.setAttribute('JOINTS_0',attr('VEC4',Uint16Array.from(indices)));
    prim.setAttribute('WEIGHTS_0',attr('VEC4',Float32Array.from(weights)));
    if(coat) prim.setAttribute('TEXCOORD_0',attr('VEC2',Float32Array.from(uv)));
  }
  function clip(name,duration,pose) {
    const anim=doc.createAnimation(name),frames=25;
    const times=doc.createAccessor('',buffer).setType('SCALAR').setArray(Float32Array.from({length:frames},(_,i)=>duration*i/(frames-1)));
    for(const [index,joint] of joints.entries()){
      const keys=Array.from({length:frames},(_,i)=>pose(index,i/(frames-1)));
      if(keys.every(a=>a===0)) continue;
      const roll=name==='Death'&&index===body;
      const values=keys.flatMap(a=>roll?[0,0,Math.sin(a/2),Math.cos(a/2)]:[Math.sin(a/2),0,0,Math.cos(a/2)]);
      const output=doc.createAccessor('',buffer).setType('VEC4').setArray(Float32Array.from(values));
      const sampler=doc.createAnimationSampler().setInput(times).setOutput(output);
      anim.addSampler(sampler).addChannel(doc.createAnimationChannel().setSampler(sampler).setTargetNode(joint).setTargetPath('rotation'));
    }
  }
  clip('Idle',2.6,(i,t)=>i===skull?.055*Math.sin(2*Math.PI*t):0);
  for(const [name,duration,stride] of [['Walk',.86,.28],['Run',.48,.55]]) clip(name,duration,(i,t)=>{
    const phase=2*Math.PI*t;
    if(i===skull) return .045*Math.sin(phase*2);
    const l=legs.find(l=>i===l.hip||i===l.knee); if(!l)return 0;
    const swing=Math.sin(phase+(l.left===l.front?0:Math.PI)+(l.front?0:.18));
    return i===l.hip?stride*swing:-stride*.72*Math.max(0,swing);
  });
  clip('Tusk strike',.85,(i,t)=>i===skull?.48*Math.sin(Math.PI*Math.min(1,t/.45))-.42*Math.sin(Math.PI*clamp((t-.45)/.55)):0);
  clip('Hit',.3,(i,t)=>i===skull?-.23*Math.sin(Math.PI*t):0);
  clip('Death',.8,(i,t)=>i===body?1.43*smooth(t):i===skull?.3*smooth(t):0);
  return Buffer.from(await io.writeBinary(doc));
}
