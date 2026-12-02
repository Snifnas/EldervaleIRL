"""Publish only the engine-validated original models, retaining all source credits."""
import hashlib, json, pathlib, re, sys, shutil
root=pathlib.Path(sys.argv[1])
review=json.loads(pathlib.Path(sys.argv[2]).read_text())
manifest=json.loads((root/"manifest.json").read_text())
rows=[]
for row in review["selected"]:
    name=row["name"]
    candidate=row.pop("candidate_file")
    if not re.fullmatch(r"[a-z_]+_[a-f0-9]{32}",candidate) or not re.fullmatch(r"[a-z_]+",name):
        raise ValueError("Invalid candidate identity")
    source=root/(candidate+".glb")
    if hashlib.sha256(source.read_bytes()).hexdigest()!=row["sha256"]:
        raise ValueError("Candidate checksum mismatch")
    shutil.copyfile(source,root/(name+".glb"))
    rows.append(row)
for p in root.glob("*.glb"):
    if p.stem not in {row["name"] for row in rows}:
        p.unlink()
manifest["models"]=rows
manifest["license"]="mixed-CC" if any(row.get("license")=="CC-BY-SA-4.0" for row in rows) else "CC-BY-4.0"
manifest["rejected"]+=review["rejected"]
(root/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
print("Engine-validated models:",", ".join(row["name"] for row in rows))
