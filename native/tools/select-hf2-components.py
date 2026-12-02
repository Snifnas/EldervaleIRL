import json,pathlib,sys
root=pathlib.Path(sys.argv[1]); review=json.loads(pathlib.Path(sys.argv[2]).read_text())
m=json.loads((root/"manifest.json").read_text())
accepted={row["id"] for row in review["accepted"]}
m["models"]=[row for row in m["models"] if row["id"] in accepted]
m["rejected"]+=review["rejected"]
for p in root.glob("*.glb"):
    if p.stem not in accepted:p.unlink()
(root/"manifest.json").write_text(json.dumps(m,indent=2)+"\n")
if not accepted:raise ValueError("No engine-validated source models")
