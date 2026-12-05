import pathlib,shutil,sys,re
src=pathlib.Path(sys.argv[1]);out=pathlib.Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
for path in ["architecture_hd.gd","pbr_library.gd","architecture_interior.gdshader","pbr_authored.gdshader","shaders/aaa6_finish.gdshaderinc","hf1_ground_models.gd","fitted_mesh_lods.gd","hf2_architecture_assets.gd","hf2_modular_architecture.gd","tests/hf2_modular_cases.gd","tests/hf2_gallery.gd"]:
    dest=out/path;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src/path,dest)
shutil.copytree(src/"shaders",out/"shaders",dirs_exist_ok=True)
for bank in ("hf2_stone","hf2_components","hf2_special","pbr"):
    folder=src/"assets"/bank
    if folder.is_dir():shutil.copytree(folder,out/"assets"/bank,dirs_exist_ok=True,ignore=shutil.ignore_patterns("*.uid") if bank=="pbr" else shutil.ignore_patterns("*.import"))
shutil.copyfile(src/"assets/world/world.json",out/"world.json")
(out/"project.godot").write_text('[application]\nconfig/name="HF2 Architecture Review"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
