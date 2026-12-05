"""Merge the exact missing CC0 furniture, retaining all original published records."""
import json,pathlib,hashlib,shutil,sys
existing=pathlib.Path(sys.argv[1]);out=pathlib.Path(sys.argv[2]);required=json.loads(pathlib.Path(sys.argv[3]).read_text())
sources=[pathlib.Path(p) for p in sys.argv[4:]]
base=json.loads((existing/"manifest.json").read_text())
assert base["schema"]==1 and base["license"]=="CC0-1.0"
out.mkdir(parents=True,exist_ok=True)
rows={}
def add(folder,row):
    name=row["name"]
    src=folder/(name+".glb")
    data=src.read_bytes()
    if data[:4]!=b"glTF" or hashlib.sha256(data).hexdigest()!=row["sha256"] or row["quality"] not in ("original-1k","original-2k"):raise ValueError("unverified furniture "+name)
    shutil.copyfile(src,out/(name+".glb"));rows[name]=row
for row in base["models"]:add(existing,row)
for folder in sources:
    if not (folder/"manifest.json").exists():continue
    data=json.loads((folder/"manifest.json").read_text())
    if data["license"]!="CC0-1.0":raise ValueError("non-CC0 furniture")
    for row in data["models"]:
        if row["name"] not in rows:add(folder,row)
missing=[x["name"] for x in required["models"] if x["name"] not in rows]
if missing:raise ValueError("missing required artist furnishings: "+str(missing))
(out/"manifest.json").write_text(json.dumps({**base,"models":list(rows.values()),"stage":"AE7B","rejected":[]},indent=2)+"\n")
print("AE7B_FURNITURE_BANK_OK",len(rows))
