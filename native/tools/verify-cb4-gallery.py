"""Verify the exact CB4 software render evidence, never mark human art acceptance."""
import hashlib,json,os,sys
from pathlib import Path
from PIL import Image,ImageStat
root=Path(sys.argv[1])
m=json.loads((root/"manifest.json").read_text())
assert m["schema"]==1 and m["commit"]==os.environ["GITHUB_SHA"] and m["renderer"]=="gl_compatibility" and not m["errors"]
required={f"{kind}-{view}.png" for kind in ("tavern","forge") for view in ("outside-day","outside-dusk","ground-exit","floor-0-orbit","floor-1-orbit","upper-eye")}
required|={f"{kind}-{view}.png" for kind in ("legacy-cottage","collegium") for view in ("ground-exit","floor-0-orbit")}
assert len(m["frames"])==len(required)==16
assert {x["file"] for x in m["frames"]}==required
assert {p.name for p in root.glob("*.png")}==required
hashes={}
for row in m["frames"]:
    p=root/row["file"]
    with Image.open(p) as im:
        im.load()
        assert im.size==(row["width"],row["height"]) and im.width>=640 and im.height>=360
        stats=ImageStat.Stat(im.convert("RGB"))
        assert max(stats.stddev)>5.0, f"Low information: {p.name}"
    assert 0<row["visible_subject_meshes"]<=400 and 0<row["subject_mesh_triangles"]<=600000
    assert row["viewport_draw_calls"]<=3000 and row["viewport_primitives"]<=3000000
    digest=hashlib.sha256(p.read_bytes()).hexdigest()
    assert digest not in hashes, f"Identical frames: {p.name}, {hashes.get(digest)}"
    hashes[digest]=p.name
(root/"checksums.json").write_text(json.dumps({v:k for k,v in hashes.items()},indent=2)+"\n")
print("CB4_EVIDENCE_OK",len(hashes),"distinct native scene renders; human review required")
