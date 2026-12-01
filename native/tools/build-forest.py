#!/usr/bin/env python3
"""Build a small, independent, licensed species-specific bark library."""
import argparse
import hashlib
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
SOURCES={"oak":"tree_bark_03","pine":"pine_bark"}
NAMES=("albedo.png","normal.png","surface.png")
SIZE=2048

def digest(data):
    return hashlib.sha256(data).hexdigest()

def verify(out):
    manifest=json.loads((out/"manifest.json").read_text())
    if manifest.get("schema")!=1 or manifest.get("license")!="CC0-1.0" or set(manifest["species"])!=set(SOURCES):
        raise ValueError("Invalid bark manifest")
    for kind,slug in SOURCES.items():
        row=manifest["species"][kind]
        if row["source"]!="https://polyhaven.com/a/"+slug or set(row["files"])!=set(NAMES):
            raise ValueError("Invalid source identity")
        for name in NAMES:
            data=(out/kind/name).read_bytes()
            if digest(data)!=row["files"][name]:
                raise ValueError("Corrupt bark texture "+kind+"/"+name)
            with Image.open(io.BytesIO(data)) as im:
                if im.size!=(SIZE,SIZE) or im.mode!=("RGBA" if name=="surface.png" else "RGB"):
                    raise ValueError("Incorrect bark texture dimensions/channels")
    print("AAA3_FOREST_MAPS_OK: 2 species, six 2K textures")

def build(out,cache,offline):
    manifest={"schema":1,"license":"CC0-1.0","provider":"Poly Haven","credit":"Powered by Poly Haven","species":{}}
    for kind,slug in SOURCES.items():
        records=pbr.source_record(cache,slug,SIZE,offline,False)
        images,provenance=pbr.pack_layer(records,lambda record:pbr.source_bytes(cache,record,offline),{"id":kind,"default_metal":0},SIZE)
        files={}
        for name,image in zip(NAMES,images):
            buffer=io.BytesIO()
            image.save(buffer,format="PNG")
            data=buffer.getvalue()
            pbr.atomic(out/kind/name,data)
            files[name]=digest(data)
        manifest["species"][kind]={"source":"https://polyhaven.com/a/"+slug,"originals":provenance,"files":files}
    pbr.atomic(out/"manifest.json",(json.dumps(manifest,indent=2,sort_keys=True)+"\n").encode())
    verify(out)

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out",type=Path,default=ROOT/"native/assets/forest")
    parser.add_argument("--cache",type=Path,default=ROOT/".pbr-cache")
    parser.add_argument("--offline",action="store_true")
    parser.add_argument("--verify",action="store_true")
    args=parser.parse_args()
    if args.verify: verify(args.out)
    else: build(args.out,args.cache,args.offline)
