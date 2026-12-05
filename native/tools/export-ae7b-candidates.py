"""Quarantined full-scene export. Review only: no in-game installation."""
import bpy, json, pathlib, hashlib, sys, re, math
from mathutils import Vector
args=sys.argv[sys.argv.index("--")+1:]
root=pathlib.Path(args[0]);out=pathlib.Path(args[1]);out.mkdir(parents=True,exist_ok=True)
cfg=json.loads((root/"manifest.json").read_text())
models=[]; rejected=list(cfg.get("rejected",[]))
for row in cfg["sources"]:
    for n,file in enumerate(row["blends"]):
        key=row["id"]+"_"+str(n)
        dest=out/(key+".glb")
        try:
            bpy.ops.wm.open_mainfile(filepath=str(root/file),use_scripts=False)
            for image in bpy.data.images:
                if image.source=="FILE" and not image.packed_file:
                    p=pathlib.Path(bpy.path.abspath(image.filepath))
                    if not p.is_file():
                        matches=list((root/row["id"]).rglob(p.name))
                        if len(matches)==1:image.filepath=str(matches[0])
            objs=[o for o in bpy.context.scene.objects if o.type=="MESH" and len(o.data.polygons)>0 and not o.hide_render]
            if not objs or len(objs)>1000:raise ValueError("invalid visible object count")
            triangles=0; inventory=[]
            bpy.ops.object.select_all(action="DESELECT")
            for o in objs:
                o.data.calc_loop_triangles()
                triangles+=len(o.data.loop_triangles)
                if triangles>2000000:raise ValueError("candidate scene over review triangle cap")
                inventory.append({"name":o.name,"triangles":len(o.data.loop_triangles),"dimensions":list(o.dimensions),"materials":[m.name for m in o.data.materials if m]})
                o.hide_set(False);o.hide_viewport=False;o.select_set(True)
            bpy.context.view_layer.objects.active=objs[0]
            bpy.ops.export_scene.gltf(filepath=str(dest),export_format="GLB",use_selection=True,export_yup=True,export_animations=False,export_cameras=False,export_lights=False)
            data=dest.read_bytes()
            if data[:4]!=b"glTF" or len(data)>90*1024*1024:raise ValueError("invalid GLB or size cap")
            gltf=json.loads(data[20:20+int.from_bytes(data[12:16],"little")])
            if not gltf.get("meshes") or not gltf.get("images") or not gltf.get("materials"):raise ValueError("missing authored geometry or embedded textures")
            if any(i.get("uri") or "bufferView" not in i for i in gltf["images"]):raise ValueError("external textures")
            models.append({**row,"candidate_file":key,"source_file":file,"source_sha256":row["sha256"],"sha256":hashlib.sha256(data).hexdigest(),"bytes":len(data),"triangles":triangles,"objects":inventory,"approval":"pending"})
            print("AE7B_SOURCE_EXPORTED",key,triangles,flush=True)
        except Exception as exc:
            dest.unlink(missing_ok=True)
            rejected.append({"id":key,"reason":str(exc)})
(out/"manifest.json").write_text(json.dumps({"schema":1,"approved":False,"models":models,"rejected":rejected},indent=2)+"\n")
if not models:raise RuntimeError("No textured candidates exported")
