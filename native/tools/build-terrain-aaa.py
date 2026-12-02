#!/usr/bin/env python3
"""Independent four-layer AAA terrain bank; verified Poly Haven sources."""
import argparse
import importlib.util
import io
import json
from pathlib import Path
from PIL import Image

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[1]
spec=importlib.util.spec_from_file_location("pbr",HERE/"build-pbr.py")
pbr=importlib.util.module_from_spec(spec)
spec.loader.exec_module(pbr)
LAYERS=["rock_wall_05","forrest_sand_01","brown_mud_rocks_01","cobblestone_floor_07"]
SIZE=2048
NAMES=("albedo.png","normal.png","surface.png")
IMPORT=pbr.import_settings().replace("slices/horizontal=4","slices/horizontal=2").replace("slices/vertical=4","slices/vertical=2")

def verify(out):
    manifest=json.loads((out/"manifest.json").read_text())
    if manifest.get("schema")!=1 or manifest.get("license")!="CC0-1.0" or manifest.get("layers")!=LAYERS or manifest.get("resolution")!=SIZE:
        raise ValueError("AAA4 invalid terrain manifest")
    for name in NAMES:
        raw=(out/name).read_bytes()
        if pbr.sha(raw)!=manifest["outputs"][name]:
            raise ValueError("AAA4 corrupt "+name)
        with Image.open(io.BytesIO(raw)) as im:
            if im.size!=(SIZE*2,SIZE*2) or im.mode!=("RGBA" if name=="surface.png" else "RGB"):
                raise ValueError("AAA4 invalid texture shape")
        sidecar=(out/(name+".import")).read_text()
        if not all(token in sidecar for token in ('importer="2d_array_texture"',"slices/horizontal=2","slices/vertical=2","mipmaps/generate=true","compress/mode=2")):
            raise ValueError("AAA4 invalid import")
    print("AAA4_TERRAIN_MAPS_OK: four independent 2K layers")

def build(out,cache,offline):
    atlases=[Image.new(mode,(SIZE*2,SIZE*2)) for mode in ("RGB","RGB","RGBA")]
    provenance={}
    for i,slug in enumerate(LAYERS):
        records=pbr.source_record(cache,slug,SIZE,offline,False)
        images,maps=pbr.pack_layer(records,lambda record:pbr.source_bytes(cache,record,offline),{"id":slug,"default_metal":0},SIZE)
        for atlas,image in zip(atlases,images):
            atlas.paste(image,((i%2)*SIZE,(i//2)*SIZE))
        provenance[slug]={"source":"https://polyhaven.com/a/"+slug,"maps":maps}
    outputs={}
    for name,atlas in zip(NAMES,atlases):
        buffer=io.BytesIO()
        atlas.save(buffer,format="PNG",compress_level=4)
        raw=buffer.getvalue()
        if len(raw)>=95*1024*1024: raise ValueError("AAA4 Git blob budget")
        pbr.atomic(out/name,raw)
        outputs[name]=pbr.sha(raw)
        sidecar=out/(name+".import")
        if not sidecar.exists() or "slices/horizontal=2" not in sidecar.read_text(): pbr.atomic(sidecar,IMPORT.encode())
    manifest={"schema":1,"provider":"Poly Haven","license":"CC0-1.0","credit":"Powered by Poly Haven","layers":LAYERS,"resolution":SIZE,"sources":provenance,"outputs":outputs}
    pbr.atomic(out/"manifest.json",(json.dumps(manifest,indent=2,sort_keys=True)+"\n").encode())
    verify(out)

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out",type=Path,default=ROOT/"native/assets/terrain_aaa")
    parser.add_argument("--cache",type=Path,default=ROOT/".pbr-cache")
    parser.add_argument("--offline",action="store_true")
    parser.add_argument("--verify",action="store_true")
    args=parser.parse_args()
    if args.verify: verify(args.out)
    else: build(args.out,args.cache,args.offline)
