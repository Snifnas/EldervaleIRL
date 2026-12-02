"""Publish only explicitly reviewed, hash-pinned originals.
Usage: select-hf4-special.py CANDIDATE_ARTIFACT APPROVALS OUTPUT
The approval document must name the candidate UID, output SHA, selected mesh
part (or empty for a complete assembly), and the actual semantic review gates.
"""
import json, pathlib, hashlib, re, shutil, sys
root=pathlib.Path(sys.argv[1])
approvals=json.loads(pathlib.Path(sys.argv[2]).read_text())
out=pathlib.Path(sys.argv[3])
manifest=next(p for p in root.rglob("manifest.json") if p.parent.name=="hf4_special_candidates")
report=json.loads(next(root.rglob("hf4-special-review.json")).read_text())
sources=json.loads(manifest.read_text())["models"]
if approvals.get("schema")!=1 or not approvals.get("models"): raise SystemExit("No explicitly reviewed selections")
out.mkdir(parents=True,exist_ok=True)
result=[]
used=set()
for choice in approvals["models"]:
    id=choice["id"]
    if not re.fullmatch(r"[a-z0-9_]+(?::[a-z0-9_-]+)?",id) or id in used: raise ValueError("Invalid output ID")
    used.add(id)
    family=id.split(":")[0]
    row=next(r for r in sources if r["uid"]==choice["uid"])
    review=next(r for r in report["sources"] if r["uid"]==choice["uid"])
    if row["name"]!=family or choice.get("sha256")!=row["sha256"] or review["sha256"]!=row["sha256"] or row["license"]!="CC-BY-4.0":
        raise ValueError("Selection identity or licence mismatch")
    if choice.get("reviewed") is not True: raise ValueError("No visual approval")
    part=choice.get("part","")
    if part and not any(p["name"]==part for p in review["parts"]): raise ValueError("Unknown source mesh part")
    gates={"fence":["single_module"],"rail":["single_module"],"well":["compatible_original_water"],"fountain":["compatible_original_water"],"stall":["empty_structure","awning_compatible"]}.get(family,["complete_assembly"])
    if family in ["clock","orrery","vane","kite"]: gates.append("motion_compatible")
    if not all(choice.get(k) is True for k in gates): raise ValueError("Missing semantic approval: "+id)
    src=manifest.parent/(row["candidate_file"]+".glb")
    data=src.read_bytes()
    if data[:4]!=b"glTF" or hashlib.sha256(data).hexdigest()!=row["sha256"]: raise ValueError("Source hash mismatch")
    file=id.replace(":","_")+".glb"
    shutil.copyfile(src,out/file)
    result.append({**row,**choice,"file":file,"adaptation":"selected original artist mesh; uniformly fitted to exact native ownership"})
(out/"manifest.json").write_text(json.dumps({"schema":1,"license":"CC-BY-4.0","models":result},indent=2)+"\n")
print("HF4_SELECTED_SPECIAL",len(result))
