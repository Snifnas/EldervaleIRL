// Shared-bone equipment adapter. Never animate or retain a second skeleton.
const near=(a,b,t=1e-5)=>a.length===b.length&&a.every((x,i)=>Number.isFinite(x)&&Number.isFinite(b[i])&&Math.abs(x-b[i])<=t);
export function verifySharedSkin(base,piece){
 if(!base?.isSkinnedMesh||!piece?.isSkinnedMesh)throw Error('Both meshes must be skinned');
 const a=base.skeleton,b=piece.skeleton;
 if(a.bones.length!==b.bones.length||!a.bones.length)throw Error('Joint count mismatch');
 const names=new Set(a.bones.map(n=>n.name));
 if(names.size!==a.bones.length)throw Error('Ambiguous bone names');
 for(let i=0;i<a.bones.length;i++){
  const x=a.bones[i],y=b.bones[i];
  if(x.name!==y.name||a.bones.indexOf(x.parent)!==b.bones.indexOf(y.parent)||!near(a.boneInverses[i].elements,b.boneInverses[i].elements)||!near(x.matrixWorld.elements,y.matrixWorld.elements))throw Error('Incompatible joint '+i);
 }
 if(!near(base.bindMatrix.elements,piece.bindMatrix.elements)||!near(base.matrixWorld.elements,piece.matrixWorld.elements))throw Error('Equipment bind space mismatch');
 return a;
}
export function attachSharedSkin(baseRoot,pieceRoot,group){
 const bases=[],pieces=[];
 baseRoot.traverse(n=>{if(n.isSkinnedMesh)bases.push(n)});
 pieceRoot.traverse(n=>{if(n.isMesh)pieces.push(n)});
 if(bases.length!==1||!pieces.length||pieces.some(n=>!n.isSkinnedMesh))throw Error('Unsupported modular skin layout');
 group.updateWorldMatrix(true,true);
 pieceRoot.updateWorldMatrix(true,true);
 const bindings=pieces.map(p=>verifySharedSkin(bases[0],p));
 // All validations precede mutation; retain only the meshes, not their imported bones.
 for(let i=0;i<pieces.length;i++){const p=pieces[i];group.attach(p);p.bind(bindings[i],p.bindMatrix.clone());p.frustumCulled=false;}
 return pieces;
}
// Coverage is authored in immutable base triangle order; never hide a merged body node.
export function maskBaseTriangles(baseRoot,coverages){
 const byNode=new Map();
 for(const c of coverages){
  const n=baseRoot.getObjectByName(c.node);
  if(!n?.isSkinnedMesh||!n.geometry.index)throw Error('Invalid coverage target');
  const idx=n.geometry.index;
  if(idx.count!==c.indexCount||idx.count%3)throw Error('Coverage topology mismatch');
  const set=byNode.get(n)||new Set();
  for(const t of c.triangles){if(!Number.isInteger(t)||t<0||t>=idx.count/3)throw Error('Invalid coverage triangle');set.add(t);}
  if(set.size>=idx.count/3)throw Error('Coverage hides entire body');byNode.set(n,set);
 }
 const updates=[];
 for(const [n,set] of byNode){
  const old=n.geometry,idx=old.index,keep=[];
  for(let i=0;i<idx.count;i+=3)if(!set.has(i/3))keep.push(idx.getX(i),idx.getX(i+1),idx.getX(i+2));
  if(old.groups.length>1)throw Error('Multi-material coverage requires authored groups');
  const g=old.clone();g.clearGroups();g.setIndex(keep);updates.push([n,old,g]);
 }
 for(const [n,old,g] of updates){n.geometry=g;old.dispose();}
}
