"""CB1 deterministic survey of exact reviewed CC0 source GLBs.
Candidate planar cells only, not a released actor collision or stairs solver.
Dependencies: numpy==2.3.5 scipy==1.17.0 shapely==2.1.2 trimesh==4.11.1.
Usage: python native/tools/survey-ae7b-complete.py native/assets/ae7b_complete /tmp/geometry.json
"""
import hashlib,json,math,sys
from pathlib import Path
import numpy as np
import trimesh
from shapely.geometry import MultiPoint,Point,LineString
from shapely.ops import unary_union
from shapely import contains_xy
from scipy.ndimage import label

STEP=.20
RADIUS=.29
BODY_HEIGHT=1.85
SPECS={
 'tavern':{'floors':[(0.0,['Floor']), (2.82,['UpperFloorMain','UpperFloorRoom'])], 'door':[0,.822], 'normal':[1,0], 'outside':12., 'stairs':[[8.256,-5.521],[6.352,-4.795]]},
 'forge':{'floors':[(.01,['Floor']), (3.4,['FloorUpper'])], 'door':[-7.254,-2.947], 'normal':[-1,0], 'outside':3., 'stairs':[[1.075,-.88],[-.503,-4.396]]}}

def clip_y(poly,y,above):
 out=[]
 for a,b in zip(poly,np.roll(poly,-1,axis=0)):
  ina=a[1]>=y if above else a[1]<=y;inb=b[1]>=y if above else b[1]<=y
  if ina:out.append(a)
  if ina!=inb:out.append(a+(b-a)*((y-a[1])/(b[1]-a[1])))
 return np.array(out)

def survey(path,spec):
 scene=trimesh.load(path,force='scene'); meshes={}
 for name in sorted(scene.graph.nodes_geometry):
  transform,key=scene.graph[name];mesh=scene.geometry[key].copy();mesh.apply_transform(transform);meshes[name]=mesh
 floors=[]
 for index,(y,names) in enumerate(spec['floors']):
  support=[]
  for name,mesh in meshes.items():
   if not any(name==v or name.startswith(v+'_') for v in names):continue
   for tri,norm in zip(mesh.triangles,mesh.face_normals):
    if abs(norm[1])>.96 and abs(np.mean(tri[:,1])-y)<(.12 if index else .025):
     p=MultiPoint(tri[:,[0,2]]).convex_hull
     if p.area>1e-8:support.append((p,float(np.mean(tri[:,1]))))
  assert support,'no authored floor support'
  floor=unary_union([p for p,_ in support]).buffer(.085).buffer(-.085)
  obstacles=[]
  for mesh in meshes.values():
   for tri in mesh.triangles:
    if tri[:,1].max()<y+.12 or tri[:,1].min()>y+BODY_HEIGHT:continue
    p=clip_y(tri,y+.12,True)
    if len(p)<2:continue
    p=clip_y(p,y+BODY_HEIGHT,False)
    if len(p)<2:continue
    obstacles.append(MultiPoint(p[:,[0,2]]).convex_hull.buffer(.002))
  obs=unary_union(obstacles).buffer(RADIUS)
  clear=floor.buffer(-RADIUS).difference(obs)
  safe=clear.buffer(-STEP/math.sqrt(2))
  x0=math.floor(floor.bounds[0]/STEP)*STEP;z0=math.floor(floor.bounds[1]/STEP)*STEP
  nx=math.ceil((floor.bounds[2]-x0)/STEP);nz=math.ceil((floor.bounds[3]-z0)/STEP)
  xs=x0+(np.arange(nx)+.5)*STEP;zs=z0+(np.arange(nz)+.5)*STEP
  xx,zz=np.meshgrid(xs,zs);valid=contains_xy(safe,xx,zz)
  labels,n=label(valid)
  counts=np.bincount(labels.ravel());counts[0]=0
  assert n>0 and counts.max()>20,'no useful clearance'
  valid=labels==counts.argmax()
  height=np.zeros((nz,nx),dtype=np.int16)
  for iz,ix in np.argwhere(valid):
   q=Point(xs[ix],zs[iz]);candidates=[(p.distance(q),h) for p,h in support if p.distance(q)<=.0851]
   if not candidates:valid[iz,ix]=False;continue
   nearest=min(d for d,_ in candidates);height[iz,ix]=round(max(h for d,h in candidates if d<=nearest+.0001)*100)
  labels,n=label(valid);counts=np.bincount(labels.ravel());counts[0]=0;valid=labels==counts.argmax()
  points=np.stack((xx[valid],zz[valid]),axis=1)
  targets=spec['stairs'][index];best=points[np.argmin(np.linalg.norm(points-targets,axis=1))]
  rows=[]
  for iz in range(nz):
   spans=[];ix=0
   while ix<nx:
    if not valid[iz,ix]:ix+=1;continue
    start=ix;h=int(height[iz,ix]);ix+=1
    while ix<nx and valid[iz,ix] and int(height[iz,ix])==h:ix+=1
    spans.append([start,ix-1,h])
   rows.append(spans)
  report={'floor':index,'supportNames':names,'referenceY':y,'floorArea':round(floor.area,3),'clearArea':round(clear.area,3),'cellArea':round(float(valid.sum())*STEP*STEP,3),'cells':int(valid.sum()),'origin':[round(x0,3),round(z0,3)],'width':nx,'depth':nz,'heightCmRange':[int(height[valid].min()),int(height[valid].max())],'stairSurveyPoint':np.round(best,3).tolist(),'stairDistance':round(float(np.linalg.norm(best-targets)),3),'rows':rows}
  if index==0:
   q=np.array(spec['door']);n=np.array(spec['normal']);line=LineString([q-n*.55,q+n*spec['outside']]);assert not line.intersects(obs),'authored entry corridor obstructed'
   assert clear.covers(Point(q-n*.55)),'no inside approach'
   spawn=points[np.argmin(np.linalg.norm(points-(q-n*.85),axis=1))];report['entrySpawn']=np.round(spawn,3).tolist()
  floors.append(report)
 return {'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bounds':np.round(scene.bounds,6).tolist(),'triangles':sum(len(m.faces) for m in meshes.values()),'entry':spec['door'],'normal':spec['normal'],'checkedCorridorLength':spec['outside'],'stairSourceTreads':spec['stairs'],'floors':floors}

if __name__=='__main__':
 root=Path(sys.argv[1]);out=Path(sys.argv[2])
 result={'schema':1,'state':'survey-only','step':STEP,'bodyRadius':RADIUS,'bodyHeight':BODY_HEIGHT,'models':{id:survey(root/(id+'.glb'),spec) for id,spec in SPECS.items()}}
 out.write_text(json.dumps(result,separators=(',',':'))+'\n')
 for id,m in result['models'].items():print(id,m['sha256'],m['bounds'],m['triangles'],[{k:v for k,v in f.items() if k!='rows'} for f in m['floors']])
