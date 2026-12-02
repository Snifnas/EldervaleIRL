"""Construct a small review project from the real native dependency closure."""
import pathlib, re, shutil, sys
source=pathlib.Path(sys.argv[1]).resolve(); out=pathlib.Path(sys.argv[2]).resolve()
out.mkdir(parents=True,exist_ok=True)
pending=["tests/hf1_native_fixture.gd","tests/hf1_gallery.gd"]
seen=set()
while pending:
    name=pending.pop()
    if name in seen: continue
    seen.add(name)
    src=source/name
    if not src.is_file(): raise FileNotFoundError(name)
    dst=out/name;dst.parent.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(src,dst)
    if src.suffix in (".gd",".gdshader",".gdshaderinc",".tscn",".tres"):
        text=src.read_text()
        pending.extend(re.findall(r'(?:preload\(|#include\s+)\s*"res://([^"]+)"',text))
for bank in ("hf1","hf1_ground","hf1_species"):
    shutil.copytree(source/"assets"/bank,out/"assets"/bank,dirs_exist_ok=True,ignore=shutil.ignore_patterns("*.import"))
for p in (source/"assets"/"world").glob("nature_*"):
    if p.is_file() and p.suffix not in (".import",".uid"):
        dst=out/"assets"/"world"/p.name;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(p,dst)
for name in ("assets/world/world.json","data/region_environment.json"):
    dst=out/name;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(source/name,dst)
(out/"project.godot").write_text('[application]\nconfig/name="HF1 Native Review"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
