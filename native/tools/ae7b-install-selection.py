"""Select only the two visually reviewed, checksum-pinned open-license originals."""
import json, pathlib, hashlib, shutil, sys
root=pathlib.Path(sys.argv[1]);selection=json.loads(pathlib.Path(sys.argv[2]).read_text());out=pathlib.Path(sys.argv[3])
out.mkdir(parents=True,exist_ok=True)
manifest=next(p for p in root.rglob("manifest.json") if p.parent.name=="candidates")
cfg=json.loads(manifest.read_text())
review=json.loads(next(root.rglob("review.json")).read_text())
models=[]
for row in selection["models"]:
    original=next(x for x in cfg["models"] if x["uid"]==row["uid"])
    candidate=original["candidate_file"]
    evaluated=next(x for x in review["models"] if x["id"]==candidate)
    if original["license"]!="CC-BY-4.0" or original["author"]!=row["author"] or original["sha256"]!=row["sha256"] or evaluated["sha256"]!=row["sha256"] or len(evaluated["screenshots"])!=3:raise ValueError("review identity mismatch")
    src=manifest.parent/(candidate+".glb");data=src.read_bytes()
    if data[:4]!=b"glTF" or len(data)!=row["bytes"] or hashlib.sha256(data).hexdigest()!=row["sha256"]:raise ValueError("source hash/size mismatch")
    shutil.copyfile(src,out/(row["id"]+".glb"))
    models.append({**original,**row,"source":"https://sketchfab.com/3d-models/"+row["uid"],"license_url":"https://creativecommons.org/licenses/by/4.0/","parts":evaluated["parts"],"source_bank_only":True})
(out/"manifest.json").write_text(json.dumps({"schema":1,"license":"mixed-CC","state":"selected-source-bank","models":models},indent=2)+"\n")
print("AE7B_SOURCE_BANK_OK",len(models))
