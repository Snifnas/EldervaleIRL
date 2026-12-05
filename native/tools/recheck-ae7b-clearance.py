"""CB3 actual-height recheck of the CB1 conservative candidate masks.
Use CB1's pinned dependencies. Arguments: source dir, CB1 geometry, output.
"""
import json,sys,hashlib,math
from pathlib import Path
import numpy as np
import trimesh
from scipy.ndimage import label
from shapely.geometry import MultiPoint,Point
from shapely.ops import unary_union
import importlib.util
spec=importlib.util.spec_from_file_location('survey',Path(__file__).with_name('survey-ae7b-complete.py'))
survey=importlib.util.module_from_spec(spec);spec.loader.exec_module(survey)
clip_y=survey.clip_y
root=Path(sys.argv[1]);G=json.loads(Path(sys.argv[2]).read_text());result={}
for id,m in G['models'].items():
 p=root/(id+'.glb')
 assert hashlib.sha256(p.read_bytes()).hexdigest()==m['sha256']
 scene=trimesh.load(p,force='scene');meshes=[]
 for name in sorted(scene.graph.nodes_geometry):
  tf,k=scene.graph[name];mesh=scene.geometry[k].copy();mesh.apply_transform(tf);meshes.append(mesh.triangles)
 ts=np.concatenate(meshes);ys=ts[:,:,1];results=[]
 for f in m['floors']:
  old=np.full((f['depth'],f['width']),-10000,dtype=np.int16)
  for iz,row in enumerate(f['rows']):
   for a,b,h in row:old[iz,a:b+1]=h
  valid=old.copy();xs=f['origin'][0]+(np.arange(f['width'])+.5)*.2;zs=f['origin'][1]+(np.arange(f['depth'])+.5)*.2
  for h in sorted(set(old[old!=-10000])):
   y=h/100;lo=y+.10;hi=y+1.88;obs=[]
   for t in ts[(ys.max(axis=1)>=lo)&(ys.min(axis=1)<=hi)]:
    q=clip_y(t,lo,True)
    if len(q)<2:continue
    q=clip_y(q,hi,False)
    if len(q)<2:continue
    obs.append(MultiPoint(q[:,[0,2]]).convex_hull.buffer(.002))
   obstacle=unary_union(obs).buffer(.29+.2/math.sqrt(2))
   for iz,ix in np.argwhere(old==h):
    if obstacle.intersects(Point(xs[ix],zs[iz])):valid[iz,ix]=-10000
  labs,n=label(valid!=-10000);counts=np.bincount(labs.ravel());counts[0]=0;valid[labs!=counts.argmax()]=-10000
  for field in ['stairSurveyPoint','entrySpawn']:
   if field in f:
    q=f[field];ix=math.floor((q[0]-f['origin'][0])/.2+1e-8);iz=math.floor((q[1]-f['origin'][1])/.2+1e-8)
    assert valid[iz,ix]!=-10000,(id,f['floor'],field)
  drops=[]
  for z in range(len(old)):
   cols=np.where((old[z]!=-10000)&(valid[z]==-10000))[0];i=0
   while i<len(cols):
    a=int(cols[i]);b=a;i+=1
    while i<len(cols) and cols[i]==b+1:b=int(cols[i]);i+=1
    drops.append([z,a,b])
  results.append({'floor':f['floor'],'cells':int((valid!=-10000).sum()),'dropSpans':drops})
 result[id]={'sha256':m['sha256'],'floors':results}
Path(sys.argv[3]).write_text(json.dumps({'schema':1,'step':.2,'bodyRadius':.29,'bodyBand':[.1,1.88],'models':result},separators=(',',':'))+'\n')
