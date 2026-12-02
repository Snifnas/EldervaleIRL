import json, pathlib, hashlib, shutil, sys
root=pathlib.Path(sys.argv[1]);out=pathlib.Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
manifest=next(p for p in root.rglob("manifest.json") if p.parent.name=="hf2_special_candidates")
m=json.loads(manifest.read_text())
review=json.loads(next(root.rglob("hf2-special-review.json")).read_text())
accepted={row["uid"] for row in review["accepted"]}
# Inspected source geometry: wooden greenhouse, medieval tower with separate
# door and roof, observatory shell for dome extraction only.
wanted={"glasshouse":"bf455e7e9c434bd0abc2351fb3d24975","tower":"45a6c29ac5b44c608fea237840e31cca","observatory":"73f9ddfa1e96447093718cb3a6bc11fd"}
rows=[]
for name,uid in wanted.items():
    row=next(r for r in m["models"] if r["uid"]==uid)
    if uid not in accepted or row["license"] not in ("CC-BY-4.0","CC-BY-SA-4.0"):raise ValueError("unapproved candidate "+uid)
    src=manifest.parent/(row["candidate_file"]+".glb")
    data=src.read_bytes()
    if data[:4]!=b"glTF" or hashlib.sha256(data).hexdigest()!=row["sha256"]:raise ValueError("hash mismatch")
    shutil.copyfile(src,out/(name+".glb"));rows.append({**row,"id":name,"adaptation":"selected original mesh parts, fitted to game footprint; display scene excluded"})
(out/"manifest.json").write_text(json.dumps({"schema":1,"license":"mixed-CC","models":rows},indent=2)+"\n")
print("HF2_SELECTED_SPECIAL",len(rows))
