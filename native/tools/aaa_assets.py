#!/usr/bin/env python3
"""AAA1: verified static model and independent PBR asset bank. No runtime network."""
import argparse
import copy
import hashlib
import importlib.util
import io
import json
import math
from pathlib import Path, PurePosixPath
import re
import struct
from urllib.parse import unquote
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
CATALOG = HERE / "aaa_catalog.json"
OUTPUT = ROOT / "native/assets/aaa"
CACHE = ROOT / ".aaa-cache"
SPEC = importlib.util.spec_from_file_location("legacy_pbr", HERE / "build-pbr.py")
PBR = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PBR)
ID = re.compile(r"[a-z][a-z0-9_]{2,63}\Z")
SLUG = re.compile(r"[A-Za-z0-9_]+\Z")
HEX = re.compile(r"[0-9a-f]{64}\Z")
ALLOWED_EXTENSIONS = {"KHR_materials_specular", "KHR_materials_ior", "KHR_materials_emissive_strength", "KHR_texture_transform", "KHR_materials_unlit"}
MAPS = ("albedo.png", "normal.png", "surface.png")

def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))

def json_bytes(value):
    return (json.dumps(value, indent=2, sort_keys=True, allow_nan=False)+"\n").encode()

def sha(data):
    return hashlib.sha256(data).hexdigest()

def validate_catalog(c):
    if (c.get("schema"), c.get("provider"), c.get("license")) != (1, "Poly Haven", "CC0-1.0"):
        raise ValueError("Unapproved catalog")
    if c.get("license_url") != "https://polyhaven.com/license":
        raise ValueError("Invalid license URL")
    seen=set()
    for kind in ("models","materials"):
        if not isinstance(c.get(kind),list) or not c[kind]:
            raise ValueError("Empty catalog family")
        for entry in c[kind]:
            aid,slug=entry["id"],entry["slug"]
            if not ID.fullmatch(aid) or not SLUG.fullmatch(slug) or aid in seen:
                raise ValueError("Invalid or duplicate ID")
            seen.add(aid)
            if entry["source"]!="https://polyhaven.com/a/"+slug or entry["resolution"] not in (1024,2048,4096):
                raise ValueError("Invalid source or resolution")
            if entry["placement"]!="unapproved":
                raise ValueError("AAA1 must not change authored world placements")
            if kind=="models" and not (0<entry["max_triangles"]<=250000 and 0<entry["max_bytes"]<=96000000):
                raise ValueError("Model exceeds permitted budget")
            if kind=="materials" and not (0.1<=entry["repeat_m"]<=20 and 0<=entry["default_metal"]<=1):
                raise ValueError("Invalid material scale")
    return c

def descriptor(record):
    if not isinstance(record,dict):
        raise ValueError("Dependency lacks verified metadata")
    url=PBR.validate_url(record["url"])
    digest=str(record.get("md5","")).lower()
    size=record.get("size")
    if not re.fullmatch(r"[a-f0-9]{32}",digest) or type(size) is not int or not 0<size<=PBR.MAX_BYTES:
        raise ValueError("Missing or invalid provider checksum")
    return {"url":url,"md5":digest,"size":size}

def safe_uri(uri):
    if not isinstance(uri,str):
        raise ValueError("Missing local glTF dependency")
    path=unquote(uri)
    parts=path.split("/")
    if not path or "\\" in path or ":" in path or "?" in path or "#" in path or any(p in ("",".","..") for p in parts):
        raise ValueError("Unsafe glTF dependency: "+uri)
    return path

def gltf_record(meta,size):
    group=next((v for k,v in meta.items() if k.lower()=="gltf"),{})
    for res in (size,4096,2048,1024):
        if res>size:
            continue
        tier=next((v for k,v in group.items() if k.lower()==str(res//1024)+"k"),{})
        rec=next((v for k,v in tier.items() if k.lower()=="gltf"),tier) if isinstance(tier,dict) else {}
        if isinstance(rec,dict) and rec.get("url"):
            descriptor(rec)
            return rec,res
    raise ValueError("No compatible glTF source")

def dependency_record(uri,includes):
    key=safe_uri(uri)
    matches=[v for k,v in includes.items() if safe_uri(k)==key]
    if len(matches)!=1:
        raise ValueError("Missing/ambiguous dependency metadata: "+uri)
    return descriptor(matches[0])

def inspect_model(doc,budget):
    if doc.get("asset",{}).get("version")!="2.0":
        raise ValueError("Only glTF 2.0")
    if doc.get("animations") or doc.get("skins") or doc.get("cameras"):
        raise ValueError("Static bank cannot import animated rigs or cameras")
    if set(doc.get("extensionsRequired",[]))-ALLOWED_EXTENSIONS:
        raise ValueError("Unsupported required glTF extension")
    if "KHR_lights_punctual" in doc.get("extensionsUsed",[]):
        raise ValueError("Embedded lights are not permitted")
    accessors=doc.get("accessors",[])
    counts=[]
    positions=[]
    materials=doc.get("materials",[])
    for mesh in doc.get("meshes",[]):
        total=0
        for primitive in mesh.get("primitives",[]):
            if primitive.get("mode",4)!=4:
                raise ValueError("Non-triangle primitive")
            attributes=primitive.get("attributes",{})
            if not all(key in attributes for key in ("POSITION","NORMAL","TEXCOORD_0")):
                raise ValueError("Missing position, normals or UVs")
            position=accessors[attributes["POSITION"]]
            index=accessors[primitive["indices"]] if "indices" in primitive else position
            count=index["count"]
            if type(count) is not int or count<=0 or count%3:
                raise ValueError("Malformed triangle count")
            if "material" not in primitive or not 0<=primitive["material"]<len(materials):
                raise ValueError("Primitive has no valid material")
            total+=count//3
            lo,hi=position.get("min"),position.get("max")
            if not lo or not hi or len(lo)!=3 or len(hi)!=3 or not all(math.isfinite(x) for x in lo+hi) or any(a>b for a,b in zip(lo,hi)):
                raise ValueError("Missing or invalid bounds")
            positions.append((lo,hi))
        counts.append(total)
    # Count mesh references too, not just unique geometry. No scene LOD claim.
    triangles=sum(counts)
    instances=sum(counts[node["mesh"]] for node in doc.get("nodes",[]) if "mesh" in node)
    if not triangles or max(triangles,instances)>budget:
        raise ValueError(f"Geometry budget exceeded: {triangles}/{instances}")
    bounds=[min(v[0][i] for v in positions) for i in range(3)]+[max(v[1][i] for v in positions) for i in range(3)]
    return {"triangles":triangles,"instanced_triangles":instances,"mesh_count":len(counts),"material_count":len(materials),"mesh_local_bounds":bounds}

def pack_glb(doc, read, budget):
    doc=copy.deepcopy(doc)
    stats=inspect_model(doc,budget)
    data=bytearray()
    def append(blob):
        data.extend(b"\0"*((-len(data))%4))
        offset=len(data)
        data.extend(blob)
        return offset
    offsets=[]
    for buffer in doc.get("buffers",[]):
        raw=read(safe_uri(buffer["uri"]))
        if len(raw)<buffer["byteLength"] or len(raw)>buffer["byteLength"]+3:
            raise ValueError("Buffer length mismatch")
        offsets.append((append(raw),buffer["byteLength"]))
    if not offsets:
        raise ValueError("No geometry buffers")
    views=doc.setdefault("bufferViews",[])
    for view in views:
        start,length=offsets[view["buffer"]]
        off=view.get("byteOffset",0)
        if off<0 or view["byteLength"]<0 or off+view["byteLength"]>length:
            raise ValueError("Buffer view outside source")
        view["buffer"]=0
        view["byteOffset"]=start+off
    stats["image_count"]=len(doc.get("images",[]))
    if not stats["image_count"]:
        raise ValueError("No texture images")
    max_image=0
    for image in doc.get("images",[]):
        if "uri" not in image:
            raise ValueError("Expected external source image")
        raw=read(safe_uri(image.pop("uri")))
        with Image.open(io.BytesIO(raw)) as im:
            if im.format not in ("PNG","JPEG") or min(im.size)<16 or max(im.size)>4096:
                raise ValueError("Unsupported image format or size")
            im.verify()
            max_image=max(max_image,*im.size)
            mime="image/png" if im.format=="PNG" else "image/jpeg"
        offset=append(raw)
        image["bufferView"]=len(views)
        image["mimeType"]=mime
        views.append({"buffer":0,"byteOffset":offset,"byteLength":len(raw)})
    stats["max_texture_edge"]=max_image
    data.extend(b"\0"*((-len(data))%4))
    doc["buffers"]=[{"byteLength":len(data)}]
    payload=json.dumps(doc,separators=(",",":"),allow_nan=False).encode()
    payload+=b" "*((-len(payload))%4)
    out=struct.pack("<4sII",b"glTF",2,12+8+len(payload)+8+len(data))
    out+=struct.pack("<I4s",len(payload),b"JSON")+payload
    out+=struct.pack("<I4s",len(data),b"BIN\0")+data
    return out,stats

def metadata(entry,cache,offline,refresh):
    path=cache/"metadata"/(entry["slug"]+".json")
    if path.exists() and not refresh:
        return read_json(path)
    if offline:
        raise FileNotFoundError("Missing locked metadata: "+entry["id"])
    raw=PBR.download("https://api.polyhaven.com/files/"+entry["slug"],4*1024*1024)
    obj=json.loads(raw)
    PBR.atomic(path,json_bytes(obj))
    return obj

def build_model(entry,meta,cache,offline,size):
    record,chosen=gltf_record(meta,size)
    top=descriptor(record)
    source=PBR.source_bytes(cache,top,offline)
    doc=json.loads(source)
    provenance={"model":{**top,"sha256":sha(source)}}
    dependencies={}
    def read(uri):
        if uri not in dependencies:
            rec=dependency_record(uri,record.get("include",{}))
            raw=PBR.source_bytes(cache,rec,offline)
            provenance[uri]={**rec,"sha256":sha(raw)}
            dependencies[uri]=raw
        return dependencies[uri]
    blob,stats=pack_glb(doc,read,entry["max_triangles"])
    if len(blob)>entry["max_bytes"]:
        raise ValueError("GLB byte budget exceeded")
    if stats["max_texture_edge"]>chosen:
        raise ValueError("Unexpected source texture resolution")
    return {"model.glb":blob},{"source_resolution":chosen,**stats,"originals":provenance}

def build_material(entry,meta,cache,offline,size):
    records={k:PBR.select_file(meta,k,size) for k in PBR.MAP_KEYS}
    images,provenance=PBR.pack_layer(records,lambda r:PBR.source_bytes(cache,r,offline),entry,size)
    files={}
    for name,image in zip(MAPS,images):
        buf=io.BytesIO()
        image.save(buf,format="PNG")
        files[name]=buf.getvalue()
    return files,{"resolution":size,"repeat_m":entry["repeat_m"],"originals":provenance}

def build(catalog,out,cache,offline=False,refresh=False,resolution=None):
    rows=[]
    for kind,builder in (("models",build_model),("materials",build_material)):
        for entry in catalog[kind]:
            size=resolution or entry["resolution"]
            meta=metadata(entry,cache,offline,refresh)
            files,stats=builder(entry,meta,cache,offline,size)
            prefix=kind+"/"+entry["id"]+"/"
            outputs={}
            for name,blob in files.items():
                rel=prefix+name
                PBR.atomic(out/rel,blob)
                outputs[rel]={"sha256":sha(blob),"bytes":len(blob)}
            rows.append({"kind":kind,"id":entry["id"],"slug":entry["slug"],"source":entry["source"],"license":catalog["license"],"requested_resolution":size,**stats,"outputs":outputs})
            print("AAA1 built",entry["id"],flush=True)
    manifest={"schema":1,"catalog_sha256":sha(json_bytes(catalog)),"provider":catalog["provider"],"credit":catalog["credit"],"assets":rows}
    PBR.atomic(out/"manifest.json",json_bytes(manifest))
    return manifest

def verify(catalog,out):
    manifest=read_json(out/"manifest.json")
    if manifest.get("schema")!=1 or manifest.get("catalog_sha256")!=sha(json_bytes(catalog)):
        raise ValueError("Manifest/catalog mismatch")
    expected={e["id"]:(k,e) for k in ("models","materials") for e in catalog[k]}
    seen=set()
    for row in manifest["assets"]:
        aid=row["id"]
        kind,entry=expected[aid]
        if aid in seen or row["kind"]!=kind or row["source"]!=entry["source"] or row["license"]!=catalog["license"]:
            raise ValueError("Manifest asset mismatch")
        seen.add(aid)
        names=("model.glb",) if kind=="models" else MAPS
        if set(row["outputs"])!={kind+"/"+aid+"/"+name for name in names}:
            raise ValueError("Unexpected output paths")
        for rel,desc in row["outputs"].items():
            path=out/rel
            blob=path.read_bytes()
            if len(blob)!=desc["bytes"] or sha(blob)!=desc["sha256"]:
                raise ValueError("Corrupt output: "+rel)
            if kind=="models":
                if len(blob)>entry["max_bytes"] or struct.unpack_from("<4sII",blob)!=(b"glTF",2,len(blob)):
                    raise ValueError("Invalid GLB")
                length,chunk=struct.unpack_from("<I4s",blob,12)
                if chunk!=b"JSON": raise ValueError("Invalid GLB JSON")
                stats=inspect_model(json.loads(blob[20:20+length]),entry["max_triangles"])
                if stats["triangles"]!=row["triangles"]:
                    raise ValueError("Model stats mismatch")
            else:
                with Image.open(io.BytesIO(blob)) as image:
                    if image.size!=(row["resolution"],row["resolution"]) or image.mode!=("RGBA" if rel.endswith("surface.png") else "RGB"):
                        raise ValueError("Invalid material map")
    if seen!=set(expected):
        raise ValueError("Incomplete bank")
    print("AAA1_ASSETS_OK:",len(seen))
    return manifest

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out",type=Path,default=OUTPUT)
    parser.add_argument("--cache",type=Path,default=CACHE)
    parser.add_argument("--resolution",type=int,choices=(1024,2048,4096))
    parser.add_argument("--offline",action="store_true")
    parser.add_argument("--refresh",action="store_true")
    parser.add_argument("--verify",action="store_true")
    parser.add_argument("--check-catalog",action="store_true")
    a=parser.parse_args()
    if a.offline and a.refresh: parser.error("Offline and refresh are mutually exclusive")
    catalog=validate_catalog(read_json(CATALOG))
    if a.check_catalog:
        print("AAA1_CATALOG_OK:",len(catalog["models"]),len(catalog["materials"]))
    elif a.verify:
        verify(catalog,a.out)
    else:
        build(catalog,a.out,a.cache,a.offline,a.refresh,a.resolution)
        verify(catalog,a.out)

if __name__=="__main__":
    main()
