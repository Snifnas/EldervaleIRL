"""Regenerate CB2 support and collision polygons from published CC0 GLBs.
Use same pinned Python libraries as survey-ae7b-complete.py.
python native/tools/survey-ae7b-exteriors.py native/assets/ae7b_complete /tmp/exteriors.json
"""
import sys,json,hashlib
from pathlib import Path
import numpy as np
import trimesh
from shapely.geometry import MultiPoint,Polygon,LineString
from shapely.ops import unary_union

def clip_y(poly,y,above):
 out=[]
 for a,b in zip(poly,np.roll(poly,-1,axis=0)):
  ina=a[1]>=y if above else a[1]<=y;inb=b[1]>=y if above else b[1]<=y
  if ina:out.append(a)
  if ina!=inb:out.append(a+(b-a)*((y-a[1])/(b[1]-a[1])))
 return np.array(out)

def polygons(g):
 return [g] if g.geom_type=='Polygon' else list(g.geoms)

def rings(g):
 return [[[round(x,4),round(y,4)] for x,y in a.exterior.coords[:-1]] for a in polygons(g) if a.area>.005]

def survey(path,door,normal,length,floor_y):
 scene=trimesh.load(path,force='scene');floor=[];obs=[];contacts=[]
 for name in sorted(scene.graph.nodes_geometry):
  tf,k=scene.graph[name];mesh=scene.geometry[k].copy();mesh.apply_transform(tf)
  for t,n in zip(mesh.triangles,mesh.face_normals):
   if name=='Floor' and abs(n[1])>.96 and abs(np.mean(t[:,1]))<.03:floor.append(MultiPoint(t[:,[0,2]]).convex_hull)
   if t[:,1].max()>=-.08 and t[:,1].min()<=1.9:
    p=clip_y(t,-.08,True)
    if len(p)>=2:
     p=clip_y(p,1.9,False)
     if len(p)>=2:obs.append(MultiPoint(p[:,[0,2]]).convex_hull.buffer(.002))
   if t[:,1].min()<=.07 and t[:,1].max()>=-.08:
    p=clip_y(t,-.08,True)
    if len(p)>=2:
     p=clip_y(p,.07,False)
     if len(p)>=2:contacts.append(MultiPoint(p[:,[0,2]]).convex_hull.buffer(.015))
 f=unary_union(floor).buffer(.085).buffer(-.085)
 support=unary_union([f,*contacts]).buffer(.06).buffer(.06).buffer(-.06).simplify(.075,preserve_topology=True)
 support=unary_union([Polygon(p.exterior) for p in polygons(support) if p.area>.005])
 blockers=unary_union([support,*obs]).buffer(.29).simplify(.05,preserve_topology=True)
 d=np.array(door);n=np.array(normal);line=LineString([d+n*.50,d+n*length])
 assert line.distance(blockers)>.045 and support.difference(blockers).area<.01
 return {'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'supportArea':round(support.area,3),'blockedArea':round(blockers.area,3),'supports':rings(support),'blockers':rings(blockers),'entryOffset':.5,'floorY':floor_y}

if __name__=='__main__':
 root=Path(sys.argv[1])
 result={'schema':1,'state':'practice-exterior','models':{'tavern':survey(root/'tavern.glb',[0,.822],[1,0],12,0.),'forge':survey(root/'forge.glb',[-7.254,-2.947],[-1,0],3,.01)}}
 Path(sys.argv[2]).write_text(json.dumps(result,separators=(',',':'))+'\n')
