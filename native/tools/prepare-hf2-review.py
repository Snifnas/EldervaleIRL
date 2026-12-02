"""Install only checksum-verified CC0 original objects from the trusted source review artifact."""
import json, pathlib, hashlib, shutil, sys, re
artifact=pathlib.Path(sys.argv[1]); project=pathlib.Path(sys.argv[2]); project.mkdir(parents=True,exist_ok=True)
manifests=[]
for p in artifact.rglob("manifest.json"):
    m=json.loads(p.read_text())
    if m.get("schema")==1 and m.get("license")=="CC0-1.0" and isinstance(m.get("models"),list):manifests.append((p,m))
if len(manifests)!=1:raise ValueError("Expected one artist component manifest")
manifest,m=manifests[0]
target=project/"assets"/"hf2_components";target.mkdir(parents=True,exist_ok=True)
rows=[]
for row in m["models"]:
    id=row["id"]
    if not re.fullmatch(r"[a-z0-9_]+",id) or row.get("license")!="CC0-1.0" or not row["source"].startswith("https://opengameart.org/content/"):
        raise ValueError("Unapproved source identity")
    src=manifest.parent/(id+".glb")
    data=src.read_bytes()
    if not 20<len(data)<90*1024*1024 or data[:4]!=b"glTF" or hashlib.sha256(data).hexdigest()!=row["sha256"]:raise ValueError("Invalid source "+id)
    shutil.copyfile(src,target/src.name);rows.append(row)
if not rows:raise ValueError("Empty authored bank")
(target/"manifest.json").write_text(json.dumps(m,indent=2)+"\n")
print("HF2 verified source components",len(rows))
