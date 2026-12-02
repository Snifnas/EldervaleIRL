"""Inventory artist objects and export actual original mesh components, not substitutes."""
import bpy, json, sys, pathlib, hashlib, re, math
from mathutils import Vector
args=sys.argv[sys.argv.index("--")+1:]
root=pathlib.Path(args[0]);out=pathlib.Path(args[1]);out.mkdir(parents=True,exist_ok=True)
cfg=json.loads((root/"manifest.json").read_text()); rows=[]; rejected=[]
def safe(v):return re.sub(r"[^a-z0-9]+","_",v.lower()).strip("_")
for source in cfg["sources"]:
    for file in source["blends"]:
        try:
            bpy.ops.wm.open_mainfile(filepath=str(root/file),use_scripts=False)
            for image in bpy.data.images:
                if image.source=="FILE" and not image.packed_file:
                    p=pathlib.Path(bpy.path.abspath(image.filepath))
                    if not p.is_file():
                        matches=list((root/source["id"]).rglob(p.name))
                        if len(matches)==1:image.filepath=str(matches[0])
            objects=[o for o in bpy.context.scene.objects if o.type=="MESH" and len(o.data.polygons)>0]
            print("HF2_SCENE",file,[(o.name,len(o.data.polygons),[round(x,3) for x in o.dimensions]) for o in objects],flush=True)
            for n,obj in enumerate(objects):
                if len(obj.data.polygons)<1 or len(obj.data.polygons)>1000000:continue
                if not obj.data.materials:continue
                # Preserve the artist object's scale and orientation, remove only display translation.
                bpy.ops.object.select_all(action="DESELECT")
                obj.hide_set(False);obj.hide_viewport=False;obj.hide_render=False;obj.select_set(True);bpy.context.view_layer.objects.active=obj
                key=source["id"]+"_"+safe(pathlib.Path(file).stem)+"_"+str(n)+"_"+safe(obj.name)[:50]
                path=out/(key+".glb")
                try:
                    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,export_yup=True,export_animations=False,export_cameras=False,export_lights=False)
                    data=path.read_bytes()
                    if len(data)>90*1024*1024:raise ValueError("Git blob limit")
                    gltf=json.loads(data[20:20+int.from_bytes(data[12:16],"little")])
                    if not gltf.get("meshes") or not gltf.get("images"):raise ValueError("missing authored texture or geometry")
                    if any(i.get("uri") or "bufferView" not in i for i in gltf["images"]):raise ValueError("external texture")
                    rows.append({"id":key,"source_id":source["id"],"source":source["source"],"author":source["author"],"license":source["license"],"source_sha256":source["sha256"],"source_file":file,"object":obj.name,"dimensions":[float(x) for x in obj.dimensions],"materials":[m.name for m in obj.data.materials if m],"polygons":len(obj.data.polygons),"bytes":len(data),"sha256":hashlib.sha256(data).hexdigest()})
                except Exception as exc:
                    path.unlink(missing_ok=True);rejected.append({"id":key,"reason":str(exc)})
        except Exception as exc:rejected.append({"file":file,"reason":str(exc)})
(out/"manifest.json").write_text(json.dumps({"schema":1,"license":"CC0-1.0","models":rows,"sources":cfg["sources"],"rejected":cfg["rejected"]+rejected},indent=2)+"\n")
print("HF2_COMPONENTS",len(rows),flush=True)
if not rows:raise RuntimeError("No textured artist mesh was exported")
