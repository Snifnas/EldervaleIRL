import pathlib,re,shutil,sys
src=pathlib.Path(sys.argv[1]);out=pathlib.Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
pending=["tests/hf2_world_fixture.gd"];seen=set()
while pending:
    name=pending.pop()
    if name in seen:continue
    seen.add(name);path=src/name
    if not path.is_file():raise FileNotFoundError(name)
    dst=out/name;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(path,dst)
    if path.suffix in (".gd",".gdshader",".gdshaderinc",".tscn",".tres"):
        pending.extend(re.findall(r'(?:preload\(|#include\s+)\s*"res://([^"]+)"',path.read_text()))
for bank in ("hf2_stone","hf2_components","hf2_special","hf_artist","pbr"):
    path=src/"assets"/bank
    if path.is_dir():shutil.copytree(path,out/"assets"/bank,dirs_exist_ok=True,ignore=shutil.ignore_patterns("*.uid"))
world=out/"assets/world";world.mkdir(parents=True,exist_ok=True)
for path in (src/"assets/world").iterdir():
    if path.name in ("world.json","world.heights.gz") or path.name.startswith("interior_") and path.name.endswith(".glb.gz"):shutil.copyfile(path,world/path.name)
data=out/"data";data.mkdir(exist_ok=True)
for path in (src/"data").iterdir():
    if path.name=="catalog.json" or path.name.startswith("cottage_") and path.name.endswith(".glb.gz"):shutil.copyfile(path,data/path.name)
(out/"project.godot").write_text('[application]\nconfig/name="HF2 actual world review"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
