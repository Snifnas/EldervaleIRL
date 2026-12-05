"""Checksum-pin the two reviewed CC0 complete architecture sources."""
import json, pathlib, hashlib, shutil, sys
root=pathlib.Path(sys.argv[1]);selection=json.loads(pathlib.Path(sys.argv[2]).read_text());out=pathlib.Path(sys.argv[3])
out.mkdir(parents=True,exist_ok=True)
manifest=next(p for p in root.rglob("manifest.json") if p.parent.name=="candidates")
cfg=json.loads(manifest.read_text())
review=json.loads(next(root.rglob("review.json")).read_text())
models=[]
for row in selection["models"]:
    original=next(x for x in cfg["models"] if x["candidate_file"]==row["candidate_file"])
    evaluated=next(x for x in review["models"] if x["id"]==row["candidate_file"])
    for key in ("author","license","source","sha256","bytes","triangles"):
        if original[key]!=row[key]:raise ValueError("review identity mismatch: "+key)
    if row["license"]!="CC0-1.0" or evaluated["sha256"]!=row["sha256"] or len(evaluated["screenshots"])!=3:raise ValueError("unapproved source")
    data=(manifest.parent/(row["candidate_file"]+".glb")).read_bytes()
    if data[:4]!=b"glTF" or len(data)!=row["bytes"] or hashlib.sha256(data).hexdigest()!=row["sha256"]:raise ValueError("source hash/size mismatch")
    (out/(row["id"]+".glb")).write_bytes(data)
    models.append({**original,**row,"license_url":"https://creativecommons.org/publicdomain/zero/1.0/","parts":evaluated["parts"],"source_bank_only":True})
(out/"manifest.json").write_text(json.dumps({"schema":1,"license":"CC0-1.0","state":"selected-source-bank","models":models},indent=2)+"\n")
print("AE7B_COMPLETE_SOURCE_BANK_OK",len(models))
