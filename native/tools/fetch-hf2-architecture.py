"""Acquire fixed, publicly licensed source files, without executing embedded scripts."""
import hashlib, json, pathlib, sys, urllib.request, zipfile, shutil
cfg=json.loads(pathlib.Path(sys.argv[1]).read_text()); out=pathlib.Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
records=[]; rejected=[]
for row in cfg["sources"]:
    try:
        if row["license"]!="CC0-1.0" or not row["url"].startswith("https://opengameart.org/sites/default/files/"):raise ValueError("unapproved source")
        req=urllib.request.Request(row["url"],headers={"User-Agent":"Eldervale Native asset importer (CC0 attribution retained)"})
        with urllib.request.urlopen(req,timeout=60) as response:
            if not response.url.startswith("https://opengameart.org/"):raise ValueError("unexpected redirect")
            data=response.read(150*1024*1024+1)
        if len(data)>150*1024*1024 or len(data)<1000:raise ValueError("invalid source length")
        folder=out/row["id"];folder.mkdir(exist_ok=True)
        original=folder/row["file"];original.write_bytes(data)
        if row["archive"]:
            with zipfile.ZipFile(original) as z:
                if sum(x.file_size for x in z.infolist())>500*1024*1024:raise ValueError("archive expansion limit")
                for x in z.infolist():
                    name=pathlib.PurePosixPath(x.filename.replace("\\","/"))
                    if name.is_absolute() or ".." in name.parts:raise ValueError("unsafe archive entry")
                    if x.is_dir():continue
                    dest=folder.joinpath(*name.parts)
                    dest.parent.mkdir(parents=True,exist_ok=True)
                    with z.open(x) as src,dest.open("wb") as target:shutil.copyfileobj(src,target)
        files=[str(p.relative_to(out)) for p in folder.rglob("*.blend")]
        if not files:raise ValueError("no Blender source")
        records.append({**row,"sha256":hashlib.sha256(data).hexdigest(),"bytes":len(data),"blends":files})
        print("HF2_SOURCE_OK",row["id"],files,flush=True)
    except Exception as exc:
        rejected.append({"id":row["id"],"reason":str(exc)})
        print("HF2_SOURCE_REJECT",row["id"],str(exc),flush=True)
(out/"manifest.json").write_text(json.dumps({"schema":1,"sources":records,"rejected":rejected},indent=2))
if not records:raise SystemExit("No licensed architecture sources downloaded")
