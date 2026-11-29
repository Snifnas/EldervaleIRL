import {NodeIO} from '@gltf-transform/core';
import sharp from 'sharp';

// The source mesh faces +Y in Blender, with height along -Z. Build deltas
// before its exported node rotation so the modeled rear hinge stays fixed.
export async function rigMarketMimic(bytes) {
  const io = new NodeIO(), doc = await io.readBinary(bytes), root = doc.getRoot();
  const mesh = root.listMeshes()[0], prim = mesh.listPrimitives()[0];
  const position = prim.getAttribute('POSITION'), buffer = root.listBuffers()[0];
  const smooth = v => { v = Math.min(1, Math.max(0, v)); return v*v*(3-2*v); };
  function pose(name, angle, curl) {
    const delta = new Float32Array(position.getCount()*3);
    for (let i=0; i<position.getCount(); i++) {
      const [,front,down] = position.getElement(i, []), h=-down;
      const z=front+.23, y=h-.28;
      const lid=smooth((h-(.277+.32*z))/.027)*smooth((.2-front)/.05);
      const tongue=smooth((front-.14)/.40);
      const a=angle*lid;
      delta[3*i+1]=z*(Math.cos(a)-1)-y*Math.sin(a)-.045*tongue*curl;
      delta[3*i+2]=-(z*Math.sin(a)+y*(Math.cos(a)-1)+.14*tongue*curl);
    }
    const attr=doc.createAccessor(name, buffer).setType('VEC3').setArray(delta);
    prim.addTarget(doc.createPrimitiveTarget(name).setAttribute('POSITION',attr));
  }
  pose('Jaw shuts',-.48,-.40);
  pose('Jaw opens',.34,1);
  mesh.setWeights([0,0]);
  const node=root.listNodes().find(n=>n.getMesh()===mesh);
  function clip(name, times, weights, hops) {
    const anim=doc.createAnimation(name);
    const time=doc.createAccessor('',buffer).setType('SCALAR').setArray(Float32Array.from(times));
    function channel(path,type,values) {
      const output=doc.createAccessor('',buffer).setType(type).setArray(Float32Array.from(values));
      const sampler=doc.createAnimationSampler().setInput(time).setOutput(output).setInterpolation('LINEAR');
      anim.addSampler(sampler).addChannel(doc.createAnimationChannel().setTargetNode(node).setTargetPath(path).setSampler(sampler));
    }
    channel('weights','SCALAR',weights.flat());
    if(hops) channel('translation','VEC3',hops.flatMap(y=>[0,y,0]));
  }
  clip('Idle',[0,.8,1.4,2.6],[[.24,0],[0,.15],[0,.32],[.24,0]]);
  clip('Walk',[0,.23,.48,.65],[[.25,0],[0,.48],[.6,0],[.25,0]],[0,.085,0,0]);
  clip('Bite',[0,.25,.36,.43,.55,.90],[[.18,0],[0,.8],[0,1],[1,0],[.95,0],[.18,0]]);
  clip('Hit',[0,.12,.32],[[.2,0],[0,.85],[.2,0]]);
  clip('Death',[0,.24,.65,.9],[[0,.1],[0,.65],[.88,0],[1,0]]);
  for (const texture of root.listTextures()) {
    const image=await sharp(Buffer.from(texture.getImage())).resize({width:1024,height:1024,fit:'inside',withoutEnlargement:true}).jpeg({quality:88,chromaSubsampling:'4:4:4'}).toBuffer();
    texture.setImage(image).setMimeType('image/jpeg');
  }
  return Buffer.from(await io.writeBinary(doc));
}
