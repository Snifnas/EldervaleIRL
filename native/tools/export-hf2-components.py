"""Inventory artist objects and export actual original mesh components, not substitutes."""
import bpy, json, sys, pathlib, hashlib, re, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy
args=sys.argv[sys.argv.index("--")+1:]
root=pathlib.Path(args[0]);out=pathlib.Path(args[1]);out.mkdir(parents=True,exist_ok=True)
cfg=json.loads((root/"manifest.json").read_text()); rows=[]; rejected=[]
def safe(v):return re.sub(r"[^a-z0-9]+","_",v.lower()).strip("_")
SELECTED={"small":["HouseSmallWallsLower","HouseSmallWallsLowerBrick","HouseSmallBeamsLower","HouseSmallWallsUpper","HouseSmallWallsUpperBrick","HouseSmallBeamsUpper","HouseSmallRoof","HouseSmallRoofFrame","HouseSmallSeparatorUpper","HouseSmallFloor","ChimneyHearth","ChimneyHearthTop"],"medium":["HouseMediumWallsLower","HouseMediumWallsLowerBrick","HouseMediumBeamsLower","HouseMediumWallsUpper","HouseMediumWallsUpperBrick","HouseMediumBeamsUpper","HouseMediumRoof","HouseMediumRoofFrame","HouseMediumSeparatorUpper","HouseMediumWallsUpper2","HouseMediumWallsUpper2Brick","HouseMediumBeamsUpper2","HouseMediumRoof2","HouseMediumRoofFrame2","HouseMediumWallsMid","HouseMediumWallsMidBrick","HouseMediumBeamsMiddle","HouseMediumFloor","HouseMediumStairsLower","HouseMediumStairUpper"],"interior_windows":["WindowTavernFrame","WindowSquareYellowframe","WindowsDoubleLow1Frame","WindowsRectDoubleBlackFrame","WindowCircleFrame","WindowsSingleHigh1Frame","WindowsDoublePlasterFrame","WindowHalfRoundFrame","WindowRect2BlueFrame","WindowOut4YellowFrame","WindowsRectDoubleBoards","WindowSquareBoards"],"doors":["Door1","Door1Frame","Door1Handle","Door1Step","Door1Boards","Door2","Door2Frame","Door2Handle","Door3","Door3Frame","Door3Handle","Door4Left","Door4Right","Door4Frame"],"chimneys":["Chimney1","Chimney2","Chimney3","Chimney3Top"],"extensions":["BuildingExtension2","BuildingExtension2Roof","BuildingExtension2RoofFrame","BuildingExtension3","BuildingExtension3Top","BuildingExtension3Roof","BuildingExtension3RoofFrame"],"balconies":["Balcony3","Balcony3Handles","Balcony3Support"],"roofs":["Roof1Outer","Roof1Frame","Roof2Outer","Roof2Frame"],"stairs":["Stair1Wide","Stair1Thin"]}
for source in cfg["sources"]:
    if source["id"] not in SELECTED:continue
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
                if obj.name not in SELECTED[source["id"]]:continue
                if len(obj.data.polygons)<1 or len(obj.data.polygons)>1000000:continue
                if not obj.data.materials:continue
                # Preserve the artist object's scale and orientation, remove only display translation.
                bpy.ops.object.select_all(action="DESELECT")
                obj.hide_set(False);obj.hide_viewport=False;obj.hide_render=False;obj.select_set(True);bpy.context.view_layer.objects.active=obj
                key=source["id"]+"_"+safe(obj.name)
                path=out/(key+".glb")
                world_points=[obj.matrix_world @ v.co for v in obj.data.vertices]
                mn=[min(p[i] for p in world_points) for i in range(3)]
                mx=[max(p[i] for p in world_points) for i in range(3)]
                print("HF2_OBJECT",key,"bounds",mn,mx,"materials",[(m.name,m.use_nodes) for m in obj.data.materials if m],flush=True)
                try:
                    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,export_yup=True,export_animations=False,export_cameras=False,export_lights=False)
                    data=path.read_bytes()
                    if len(data)>90*1024*1024:raise ValueError("Git blob limit")
                    gltf=json.loads(data[20:20+int.from_bytes(data[12:16],"little")])
                    if not gltf.get("meshes") or not gltf.get("images"):raise ValueError("missing authored texture or geometry")
                    if any(i.get("uri") or "bufferView" not in i for i in gltf["images"]):raise ValueError("external texture")
                    rows.append({"id":key,"source_id":source["id"],"source":source["source"],"author":source["author"],"license":source["license"],"source_sha256":source["sha256"],"source_file":file,"object":obj.name,"dimensions":[float(x) for x in obj.dimensions],"materials":[m.name for m in obj.data.materials if m],"polygons":len(obj.data.polygons),"source_bounds_blender":[mn,mx],"bytes":len(data),"sha256":hashlib.sha256(data).hexdigest()})
                except Exception as exc:
                    path.unlink(missing_ok=True);rejected.append({"id":key,"reason":str(exc)})
        except Exception as exc:rejected.append({"file":file,"reason":str(exc)})
(out/"manifest.json").write_text(json.dumps({"schema":1,"license":"CC0-1.0","models":rows,"sources":cfg["sources"],"rejected":cfg["rejected"]+rejected},indent=2)+"\n")
print("HF2_COMPONENTS",len(rows),flush=True)
if not rows:raise RuntimeError("No textured artist mesh was exported")
