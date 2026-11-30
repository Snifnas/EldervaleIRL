#!/usr/bin/env python3
"""Build a licensed offline PBR texture-array bundle. No runtime network access."""
import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import re
import tempfile
import time
from urllib.parse import urlparse
from urllib.request import Request, HTTPRedirectHandler, build_opener
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CAT = Path(__file__).with_name("pbr_catalog.json")
OUTPUT = ROOT / "native/assets/pbr"
CACHE = ROOT / ".pbr-cache"
MAPS = ("albedo.png", "normal.png", "surface.png")
MAP_KEYS = ("diff", "nor_gl", "rough", "ao", "disp", "metal")
# API map labels differ from the filename suffixes. Never use a DirectX
# normal or combined roughness map as a silent replacement for a GL normal.
MAP_ALIASES = {
    "diff": ("diffuse", "diff", "albedo", "base_color", "basecolor", "color", "colour"),
    "nor_gl": ("nor_gl", "normal_gl", "normal (gl)", "normal opengl"),
    "rough": ("rough", "roughness"),
    "ao": ("ao", "ambient_occlusion", "ambient occlusion"),
    "disp": ("displacement", "disp", "height"),
    "metal": ("metal", "metallic", "metalness"),
}
HOSTS = {"api.polyhaven.com", "dl.polyhaven.org", "cdn.polyhaven.com"}
UA = "EldervaleNative-OfflineAssetBuilder/1.0 (Poly Haven CC0 materials)"
MAX_BYTES = 40 * 1024 * 1024
Image.MAX_IMAGE_PIXELS = 80_000_000  # 8192² packed sheet; source images checked separately.

def sha(data):
    return hashlib.sha256(data).hexdigest()

def validate_url(url):
    u = urlparse(url)
    if u.scheme != "https" or u.hostname not in HOSTS or u.username or u.password or u.port not in (None, 443):
        raise ValueError(f"Unapproved asset URL: {url}")
    return url

class SafeRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        validate_url(newurl)
        return super().redirect_request(req, fp, code, msg, headers, newurl)

def download(url, limit=MAX_BYTES):
    validate_url(url)
    for attempt in range(3):
        try:
            req = Request(url, headers={"User-Agent": UA})
            with build_opener(SafeRedirect()).open(req, timeout=30) as resp:
                validate_url(resp.geturl())
                data = resp.read(limit+1)
            if not data or len(data)>limit:
                raise ValueError(f"Invalid download length: {url}")
            return data
        except (OSError, TimeoutError) as exc:
            if attempt==2:
                raise
            print(f"Retry {attempt+1}: {exc}", flush=True)
            time.sleep(2**attempt)
    raise RuntimeError("unreachable")

def atomic(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as handle:
        temp = Path(handle.name)
        handle.write(data)
    try:
        os.replace(temp, path)
    finally:
        temp.unlink(missing_ok=True)

def read_catalog(path=CAT):
    raw=path.read_bytes()
    c=json.loads(raw)
    if c["schema"]!=1 or c["license"]!="CC0-1.0" or c["provider"]!="Poly Haven":
        raise ValueError("Unexpected catalog provider or schema")
    entries=c["materials"]
    count=c["columns"]*c["rows"]
    if count!=16 or len(entries)!=count or [m["layer"] for m in entries]!=list(range(count)):
        raise ValueError("Layer order must be complete and stable")
    if len({m["slug"] for m in entries})!=count or len({m["id"] for m in entries})!=count:
        raise ValueError("Duplicate material")
    for m in entries:
        if not re.fullmatch(r"[a-z0-9_]+",m["slug"]) or m["source"]!="https://polyhaven.com/a/"+m["slug"]:
            raise ValueError("Invalid asset identity")
        if not 0.1 <= m["repeat_m"] <= 20 or not 0 <= m["default_metal"] <= 1:
            raise ValueError("Invalid material settings")
    ids=c["surface_layers"]
    if len(ids)!=26 or any(type(x) is not int or x < -1 or x>=count for x in ids):
        raise ValueError("Invalid surface mapping")
    return c, sha(raw)

def select_file(meta, key, size):
    if not isinstance(meta,dict):
        raise ValueError("Invalid Poly Haven files response")
    groups={str(name).casefold(): (name,group) for name,group in meta.items()}
    for alias in MAP_ALIASES[key]:
        if alias not in groups:
            continue
        name,group=groups[alias]
        if not isinstance(group,dict):
            continue
        tiers={str(k).casefold():v for k,v in group.items()}
        # Exact resolution first, then the next larger supported source.
        # Downsampling is recorded in provenance; no artificial upsampling.
        for resolution in (f"{size//1024}k", *[f"{n}k" for n in (2,4) if n>size//1024]):
            tier=tiers.get(resolution,{})
            if not isinstance(tier,dict):
                continue
            formats={str(k).casefold():v for k,v in tier.items()}
            for fmt in (("png","jpg","jpeg") if key!="diff" else ("jpg","jpeg","png")):
                record=formats.get(fmt)
                if isinstance(record,dict) and record.get("url"):
                    validate_url(record["url"])
                    md5=record.get("md5","")
                    length=record.get("size",0)
                    if not re.fullmatch(r"[a-fA-F0-9]{32}",md5) or type(length) is not int or not 0<length<=MAX_BYTES:
                        raise ValueError(f"Invalid upstream checksum/size for {key} ({name}, {resolution})")
                    return {"url":record["url"],"md5":md5.lower(),"size":length,"format":fmt,
                            "provider_channel":name,"source_resolution":resolution}
    return None

def source_record(cache, slug, size, offline, refresh):
    path=cache/slug/f"{size}.json"
    if path.exists() and not refresh:
        cached=json.loads(path.read_text())
        if all(isinstance(cached.get(k),dict) and cached[k].get("provider_channel") for k in ("diff","nor_gl","rough")):
            return cached
        if offline:
            raise ValueError(f"Offline metadata needs updated provider labels: {slug}")
    if offline:
        raise FileNotFoundError(f"Offline metadata missing: {slug} {size}")
    meta=json.loads(download("https://api.polyhaven.com/files/"+slug,4*1024*1024))
    records={k:select_file(meta,k,size) for k in MAP_KEYS}
    missing=[k for k in ("diff","nor_gl","rough") if records[k] is None]
    if missing:
        available={name:list(group) if isinstance(group,dict) else type(group).__name__ for name,group in meta.items()}
        raise ValueError(f"Required photographic maps missing: {slug}: {missing}; API channels/resolutions: {available}")
    print(f"Resolved {slug}: "+", ".join(f"{k}={v['provider_channel']}/{v['source_resolution']}/{v['format']}" for k,v in records.items() if v is not None),flush=True)
    atomic(path,json.dumps(records,indent=2,sort_keys=True).encode()+b"\n")
    return records

def source_bytes(cache, record, offline):
    validate_url(record["url"])
    digest=record["md5"]
    if not re.fullmatch(r"[a-f0-9]{32}",digest) or not 0<record["size"]<=MAX_BYTES:
        raise ValueError("Invalid cached source descriptor")
    path=cache/"blobs"/digest
    data=path.read_bytes() if path.exists() else b""
    def valid(b):
        return len(b)==record["size"] and hashlib.md5(b).hexdigest()==digest
    if not valid(data):
        if offline:
            raise ValueError(f"Missing/corrupt offline source {digest}")
        data=download(record["url"],record["size"])
        if not valid(data):
            raise ValueError(f"Source digest mismatch: {record['url']}")
        atomic(path,data)
    return data

def decode(data, mode, size):
    with Image.open(io.BytesIO(data)) as original:
        if original.width<64 or original.height<64 or max(original.size)>4096:
            raise ValueError(f"Unexpected source dimensions {original.size}")
        original.load()
        if mode=="L" and original.mode in ("I;16","I;16B","I;16L","I"):
            original=original.convert("I").point(lambda v:v/257.0)
        return original.convert(mode).resize((size,size),Image.Resampling.LANCZOS)

def pack_layer(records, read, material, size):
    provenance={}
    def get(key, mode, default=None):
        record=records.get(key)
        if record is None:
            if default is None:
                raise ValueError(f"Required map missing: {material['id']} {key}")
            provenance[key]={"default":default}
            return Image.new(mode,(size,size),default)
        data=read(record)
        provenance[key]={**record,"sha256":sha(data)}
        return decode(data,mode,size)
    color=get("diff","RGB")
    normal=get("nor_gl","RGB")
    packed=Image.merge("RGBA",(
        get("ao","L",255),
        get("rough","L"),
        get("disp","L",128),
        get("metal","L",round(material["default_metal"]*255))))
    return (color,normal,packed),provenance

def verify(out, catalog, digest, size):
    try:
        m=json.loads((out/"manifest.json").read_text())
        if m["schema"]!=1 or m["catalog_sha256"]!=digest or m["resolution"]!=size or m["surface_layers"]!=catalog["surface_layers"]:
            return False
        if m["provider"]!=catalog["provider"] or m["license"]!=catalog["license"] or m["license_url"]!=catalog["license_url"]:
            return False
        if len(m["materials"])!=len(catalog["materials"]):
            return False
        for actual, expected in zip(m["materials"],catalog["materials"]):
            if any(actual.get(key)!=value for key,value in expected.items()):
                return False
            for key in MAP_KEYS:
                rec=actual["maps"][key]
                if "default" in rec:
                    if key in ("diff","nor_gl","rough"):
                        return False
                else:
                    validate_url(rec["url"])
                    if not re.fullmatch(r"[a-f0-9]{64}",rec["sha256"]) or not re.fullmatch(r"[a-f0-9]{32}",rec["md5"]):
                        return False
        for name in MAPS:
            path=out/name
            if sha(path.read_bytes())!=m["outputs"][name]:
                return False
            with Image.open(path) as im:
                if im.size!=(size*catalog["columns"],size*catalog["rows"]) or im.mode!=("RGBA" if name=="surface.png" else "RGB"):
                    return False
            sidecar=(out/(name+".import")).read_text()
            if not all(token in sidecar for token in ('importer="2d_array_texture"',"slices/horizontal=4","slices/vertical=4","mipmaps/generate=true","compress/mode=2","compress/high_quality=true")):
                return False
        return True
    except (OSError, ValueError, KeyError, TypeError):
        return False

def import_settings():
    # The editor fills the generated remap paths and UID on first import.
    return ('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[params]\n\n'
            'compress/mode=2\ncompress/high_quality=true\ncompress/channel_pack=0\n'
            'mipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=4\nslices/vertical=4\n')

def build(out, cache, catalog, digest, size, offline=False, refresh=False):
    if verify(out,catalog,digest,size) and not refresh:
        print("Verified cached Eldervale PBR bundle",flush=True)
        return
    # Resolve all provider descriptors before fetching large image files.
    # Report every failing material in one run instead of one failure per build.
    descriptors={}
    errors=[]
    for material in catalog["materials"]:
        try:
            descriptors[material["id"]]=source_record(cache,material["slug"],size,offline,refresh)
        except (OSError,ValueError,TypeError,KeyError) as exc:
            errors.append(f"{material['id']}: {exc}")
    if errors:
        raise ValueError("PBR catalogue preflight failed:\n"+"\n".join(errors))
    atlases=[Image.new(mode,(size*4,size*4)) for mode in ("RGB","RGB","RGBA")]
    materials=[]
    for material in catalog["materials"]:
        records=descriptors[material["id"]]
        images,provenance=pack_layer(records,lambda record:source_bytes(cache,record,offline),material,size)
        layer=material["layer"]
        for atlas,image in zip(atlases,images):
            atlas.paste(image,((layer%4)*size,(layer//4)*size))
        materials.append({**material,"maps":provenance})
        print("PBR",material["id"],material["source"],flush=True)
    out.mkdir(parents=True,exist_ok=True)
    hashes={}
    # Write manifest last; an incomplete bundle never passes verification.
    for name,atlas in zip(MAPS,atlases):
        buffer=io.BytesIO()
        atlas.save(buffer,format="PNG",compress_level=4)
        data=buffer.getvalue()
        if size==1024 and len(data)>=95*1024*1024:
            raise ValueError("CI texture sheet exceeds repository size budget")
        hashes[name]=sha(data)
        atomic(out/name,data)
        sidecar=out/(name+".import")
        if not sidecar.exists() or not all(token in sidecar.read_text() for token in ('importer="2d_array_texture"',"slices/horizontal=4","slices/vertical=4","mipmaps/generate=true","compress/mode=2","compress/high_quality=true")):
            atomic(sidecar,import_settings().encode())
    manifest={"schema":1,"catalog_sha256":digest,"resolution":size,"provider":"Poly Haven","license":"CC0-1.0",
              "license_url":catalog["license_url"],"materials":materials,"surface_layers":catalog["surface_layers"],
              "packed_channels":["ambient_occlusion","roughness","height","metallic"],
              "normal_convention":"OpenGL +Y","outputs":hashes}
    atomic(out/"manifest.json",json.dumps(manifest,indent=2,sort_keys=True).encode()+b"\n")
    if not verify(out,catalog,digest,size):
        raise RuntimeError("Generated PBR bundle failed verification")
    print(f"Verified {len(materials)} materials at {size}px. Powered by Poly Haven.",flush=True)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--size",type=int,choices=(1024,2048),default=1024)
    parser.add_argument("--cache",type=Path,default=CACHE)
    parser.add_argument("--out",type=Path,default=OUTPUT)
    parser.add_argument("--offline",action="store_true")
    parser.add_argument("--verify",action="store_true")
    parser.add_argument("--refresh",action="store_true")
    args=parser.parse_args()
    if args.offline and args.refresh:
        parser.error("--offline and --refresh cannot be combined")
    catalog,digest=read_catalog()
    if args.verify:
        if not verify(args.out,catalog,digest,args.size):
            raise SystemExit("PBR bundle missing or invalid")
        print("PBR verification passed")
    else:
        build(args.out,args.cache,catalog,digest,args.size,args.offline,args.refresh)

if __name__=="__main__":
    main()
