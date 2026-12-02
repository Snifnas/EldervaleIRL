#!/usr/bin/env python3
"""Convert pinned, artist-authored baked trees into compact, embedded glTF.
No downloads at runtime. SHA256 is checked against upstream Git LFS pointers.
"""
import argparse
import hashlib
import io
import json
from pathlib import Path
import struct
import numpy as np
from PIL import Image

SOURCE_REV = "c2f13cace6397595146c72a340b08616740c8a64"
LOCK = {
 "noel.npz": "a58ee1399fc2339f95e66de789934e620fce8158681c9174a291893f467d0f03",
 "noel_bark.png": "987fc3e46f901a1cc3e7d7e613b2fb0b8812cb92bed9efdbc9ed6d9025d605a0",
 "noel_branch.png": "2dad43caa9ede2d4871f45c7b7cf723c07e6b5117339c26f0b212c013a187cbc",
 "maple0.npz": "8716a70a606000c56b4881e921eae9db6831a8dc7e0bab172d42fbfa04990b89",
 "maple1.npz": "b74c95dc01d5e5603ce82e369514305df56bb100db1864082767a3eb01422b77",
 "fir.npz": "eff6b7ef015e5671a2f761e8eb2d31fa877bdd2fb0a6c2fcba620bb883408f6a",
 "maple_bark.png": "a423bb0a897d466257bcd72e485e65969aeb4e99774d15264f0cb3319196db56",
 "maple_leaves.png": "59441fec8a6fa771339202297219a8e0728704540e8f10b94bb926a9a70b6293",
 "fir_bark.png": "5a6e6161241c78d96b0c780e2e6c5b4790f1b546f154aa6c94a1aa591838ee96",
 "fir_branch.png": "36a4a008b9f4fa17759a37a45303ef7003267b6a285a2e296dd00027ab31607e",
}
SPECS = {
 "noel": ("o","b","noel_bark.png","noel_branch.png"),
 "maple0": ("b","c","maple_bark.png","maple_leaves.png"),
 "maple1": ("b","c","maple_bark.png","maple_leaves.png"),
 "fir": ("o","b","fir_bark.png","fir_branch.png"),
}
PLANTS={
 "fern_02": ("d9f4d55fa027959b67fff3decbc176c2e1fe1fef93f627bb941bf9a773fc7aa5","fern_02_b"),
 "shrub_04": ("8baf21dbd465a000e3400522661ac8485fea3d05092961b0e38d76b274505e94","shrub_04"),
}
# Each alias points to one exact named artist mesh, not a generated substitute.
COVER = {
 "grass_a": ("grass_medium_01", "c90cf4a5bae82084f99c5c57479eda32932545aaa2c5e658d279806d4a898695", "grass_medium_01_large_a"),
 "grass_c": ("grass_medium_01", "c90cf4a5bae82084f99c5c57479eda32932545aaa2c5e658d279806d4a898695", "grass_medium_01_large_c"),
 "grass_b": ("grass_medium_02", "0f6a6046a93a15951b6eb12ae12f166b37f358ddfbc8f0cae97a41fc2a13c024", "grass_medium_02_b"),
 "grass_d": ("grass_medium_02", "0f6a6046a93a15951b6eb12ae12f166b37f358ddfbc8f0cae97a41fc2a13c024", "grass_medium_02_d"),
 "flower_a": ("periwinkle_plant", "f07566661c77c6ffa5c7ba176a6a07efd74b6e966d8e6d3215c7869a206471ad", "periwinkle_plant_01"),
 "flower_b": ("periwinkle_plant", "f07566661c77c6ffa5c7ba176a6a07efd74b6e966d8e6d3215c7869a206471ad", "periwinkle_plant_02"),
 "nettle_a": ("nettle_plant", "fd4bc01eb17e02a0869e48c93d499f95b07be8c7f9c86ffd5d81e7aa2632f350", "nettle_plant_tall_a"),
}
MAX_TRIS=18000
MAX_FILE=8*1024*1024

def digest(data):
    return hashlib.sha256(data).hexdigest()

def verified(source,name):
    data=(source/name).read_bytes()
    if digest(data)!=LOCK[name]: raise ValueError(f"Hash mismatch: {name}")
    return data

def png(data,leaf):
    with Image.open(io.BytesIO(data)) as original:
        image=original.convert("RGBA" if leaf else "RGB")
        image.thumbnail((1024,1024),Image.Resampling.LANCZOS)
        if leaf and image.getchannel("A").getextrema()[0]>=250:
            raise ValueError("Foliage texture lost alpha cutout")
        out=io.BytesIO()
        image.save(out,format="PNG",optimize=True)
        return out.getvalue()

def pack_tree(npz,textures):
    doc={"asset":{"version":"2.0","generator":"Eldervale HF1"},
         "scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0}],
         "meshes":[{"primitives":[]}],"materials":[],"textures":[],"images":[],
         "samplers":[{"magFilter":9729,"minFilter":9987,"wrapS":10497,"wrapT":10497}],
         "buffers":[{"byteLength":0}],"bufferViews":[],"accessors":[]}
    buf=bytearray()
    def view(data,target=None):
        while len(buf)%4: buf.append(0)
        v={"buffer":0,"byteOffset":len(buf),"byteLength":len(data)}
        if target: v["target"]=target
        doc["bufferViews"].append(v); buf.extend(data)
        return len(doc["bufferViews"])-1
    def accessor(a,kind,component,target,bounds=False):
        a=np.ascontiguousarray(a)
        v={"bufferView":view(a.tobytes(),target),"componentType":component,"count":len(a),"type":kind}
        if bounds:
            v["min"]=a.min(axis=0).tolist(); v["max"]=a.max(axis=0).tolist()
        doc["accessors"].append(v)
        return len(doc["accessors"])-1
    parts=[]
    tris=0
    for p,n,u,i in npz:
        p=np.asarray(p,dtype="<f4"); n=np.asarray(n,dtype="<f4"); u=np.asarray(u,dtype="<f4")
        raw=np.asarray(i)
        if raw.dtype.kind not in "ui": raise ValueError("Invalid index type")
        i=raw.reshape(-1)
        if p.ndim!=2 or p.shape[1]!=3 or n.shape!=p.shape or u.shape!=(len(p),2) or not len(p):
            raise ValueError("Invalid vertex arrays")
        if not all(np.isfinite(a).all() for a in (p,n,u)) or not len(i) or len(i)%3 or i.min()<0 or i.max()>=len(p):
            raise ValueError("Invalid source geometry")
        tris+=len(i)//3
        if tris>MAX_TRIS or len(p)>60000: raise ValueError("Tree budget exceeded")
        n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-8)
        u=u.copy(); u[:,1]=1-u[:,1] # trimesh to glTF convention
        parts.append([p.copy(),n.astype("<f4"),u,i.astype("<u4")])
    allp=np.concatenate([p[0] for p in parts])
    floor=float(allp[:,1].min()); height=float(np.ptp(allp[:,1]))
    if not 0.9<=height<=1.1: raise ValueError("Unexpected upstream unit scale")
    bark=parts[0][0]
    base=bark[bark[:,1]<floor+height*.09]
    if not len(base): raise ValueError("Missing rooted trunk")
    center=np.median(base[:,[0,2]],axis=0)
    for k,(p,n,u,i) in enumerate(parts):
        p[:,[0,2]]-=center
        p[:,1]-=floor
        p/=height
        if np.max(np.abs(p))>2.0: raise ValueError("Unbounded source geometry")
        doc["images"].append({"bufferView":view(textures[k]),"mimeType":"image/png"})
        doc["textures"].append({"sampler":0,"source":k})
        material={"name":"Bark" if k==0 else "Foliage","pbrMetallicRoughness":{
            "baseColorTexture":{"index":k},"metallicFactor":0.0,"roughnessFactor":.85 if k==0 else .76}}
        if k: material.update(alphaMode="MASK",alphaCutoff=.45,doubleSided=True)
        doc["materials"].append(material)
        attrs={"POSITION":accessor(p,"VEC3",5126,34962,True),
               "NORMAL":accessor(n,"VEC3",5126,34962),
               "TEXCOORD_0":accessor(u,"VEC2",5126,34962)}
        doc["meshes"][0]["primitives"].append({"attributes":attrs,"indices":accessor(i,"SCALAR",5125,34963),"material":k,"mode":4})
    while len(buf)%4: buf.append(0)
    doc["buffers"][0]["byteLength"]=len(buf)
    meta=json.dumps(doc,separators=(",",":"),allow_nan=False).encode()
    meta+=b" "*((-len(meta))%4)
    blob=struct.pack("<4sII",b"glTF",2,12+8+len(meta)+8+len(buf))+struct.pack("<I4s",len(meta),b"JSON")+meta+struct.pack("<I4s",len(buf),b"BIN\0")+buf
    if len(blob)>MAX_FILE: raise ValueError("GLB size limit")
    return blob,tris

def plant_record(source,out,name,expected,mesh_name):
    path=source/(name+".glb")
    if not path.exists(): return None
    data=path.read_bytes()
    if data.startswith(b"version https://git-lfs.github.com/spec/v1"):
        print(f"Optional plant unavailable: {name}")
        return None
    if digest(data)!=expected or len(data)>4*1024*1024:
        raise ValueError(f"Plant integrity/size failure: {name}")
    magic,version,length=struct.unpack_from("<4sII",data)
    size,kind=struct.unpack_from("<I4s",data,12)
    if magic!=b"glTF" or version!=2 or length!=len(data) or kind!=b"JSON":
        raise ValueError(f"Not glTF 2: {name}")
    doc=json.loads(data[20:20+size])
    if any("uri" in entry for entry in doc.get("buffers",[])+doc.get("images",[])):
        raise ValueError("External plant dependencies")
    if doc.get("skins") or doc.get("animations") or doc.get("extensionsRequired"):
        raise ValueError("Unsupported plant extensions")
    candidates=[m for m in doc.get("meshes",[]) if m.get("name")==mesh_name]
    if not candidates:
        matches=[n for n in doc.get("nodes",[]) if n.get("name")==mesh_name and "mesh" in n]
        candidates=[doc["meshes"][n["mesh"]] for n in matches]
    if len(candidates)!=1: raise ValueError(f"Missing named plant mesh {mesh_name}")
    tris=0
    for part in candidates[0]["primitives"]:
        if part.get("mode",4)!=4: raise ValueError("Nontriangle plant")
        index=part.get("indices")
        count=doc["accessors"][index if index is not None else part["attributes"]["POSITION"]]["count"]
        if count%3: raise ValueError("Malformed plant index")
        tris+=count//3
    if not 0<tris<=6000: raise ValueError(f"Plant triangle budget: {name} {tris}")
    (out/(name+".glb")).write_bytes(data)
    return {"sha256":expected,"mesh":mesh_name,"triangles":tris,"bytes":len(data),"license":"CC0-1.0"}

def build(source,out):
    inputs={name:verified(source,name) for name in LOCK}
    out.mkdir(parents=True,exist_ok=True)
    records={}
    for name,(b,l,bt,lt) in SPECS.items():
        with np.load(io.BytesIO(inputs[name+".npz"]),allow_pickle=False) as data:
            parts=[[data[prefix+suffix] for suffix in ("P","N","U","I")] for prefix in (b,l)]
            blob,tris=pack_tree(parts,[png(inputs[bt],False),png(inputs[lt],True)])
        (out/(name+".glb")).write_bytes(blob)
        records[name]={"sha256":digest(blob),"triangles":tris,"bytes":len(blob)}
    plants={}
    for name,(expected,mesh_name) in PLANTS.items():
        try:
            row=plant_record(source,out,name,expected,mesh_name)
            if row: plants[name]=row
        except (ValueError, KeyError, IndexError, struct.error, OSError) as exc:
            print(f"Optional plant rejected: {name}: {exc}")
            (out/(name+".glb")).unlink(missing_ok=True)
    # Require the complete expansion pack before publishing. Both distance meshes
    # are checked against the same immutable upstream binary.
    for alias,(file,sha,mesh_name) in COVER.items():
        for suffix in ("","_far"):
            row=plant_record(source,out,file,sha,mesh_name+suffix)
            if not row: raise ValueError(f"Required authored cover missing: {alias}{suffix}")
            plants[alias+suffix]={**row,"file":file}
    for name in PLANTS:
        if name not in plants: raise ValueError(f"Required original cover missing: {name}")
        sha,mesh_name=PLANTS[name]
        row=plant_record(source,out,name,sha,mesh_name+"_far")
        if not row: raise ValueError(f"Required authored LOD missing: {name}")
        plants[name+"_far"]={**row,"file":name}
    manifest={"plants":plants,"schema":1,"source":"mcfletch/openglcontext-forest","revision":SOURCE_REV,"inputs":LOCK,"models":records,"license":"CC-BY-4.0","changes":"UV convention, rooted unit scale, 1K textures, glTF packaging"}
    (out/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--source",type=Path,required=True)
    parser.add_argument("--out",type=Path,required=True)
    a=parser.parse_args()
    build(a.source,a.out)

if __name__=="__main__": main()
