"""Acquire individually licensed artist models. Never manufacture substitutes."""
import json, sys, pathlib, shutil, re
import objaverse
cfg=json.loads(pathlib.Path(sys.argv[1]).read_text())
out=pathlib.Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
accepted=[];rejected=[]
for row in cfg["models"]:
    uid=row["uid"]
    try:
        if not re.fullmatch(r"[a-f0-9]{32}",uid): raise ValueError("Invalid UID")
        annotation=objaverse.load_annotations(uids=[uid]).get(uid)
        if not annotation: raise ValueError("Not in Objaverse annotation index")
        license=annotation.get("license",{})
        expected=row.get("expected_license","by")
        if expected not in ("by","by-sa"): raise ValueError("Unsupported license")
        label="CC BY-SA 4.0" if expected=="by-sa" else "CC BY 4.0"
        license_url="https://creativecommons.org/licenses/"+expected+"/4.0"
        if isinstance(license,str):
            if license!=expected: raise ValueError("License mismatch")
            license={"slug":expected,"url":license_url,"label":label}
        if not isinstance(license,dict): raise ValueError("Missing license metadata")
        url=license.get("url","")
        slug=license.get("slug","")
        if url.rstrip("/") not in (license_url,license_url.replace("https:","http:")) and not (slug==expected and "4.0" in str(license.get("label",""))):
            raise ValueError("License not verified as CC BY 4.0")
        title=str(annotation.get("name",""))
        if row.get("match",row["name"]) not in title.lower(): raise ValueError("Species identity mismatch")
        user=annotation.get("user",{})
        if not isinstance(user,dict): raise ValueError("Missing author")
        author=str(user.get("displayName") or user.get("username") or "")
        if not author: raise ValueError("Missing author")
        files=objaverse.load_objects(uids=[uid],download_processes=1)
        p=pathlib.Path(files[uid])
        if not p.is_file() or p.stat().st_size>90*1024*1024: raise ValueError("Source unavailable or too large")
        shutil.copyfile(p,out/(uid+".glb"))
        accepted.append({**row,"author":author,"annotation_license":license,"license":"CC-BY-SA-4.0" if expected=="by-sa" else "CC-BY-4.0"})
        print("SOURCE_OK",row["name"],author,flush=True)
    except Exception as exc:
        rejected.append({"name":row["name"],"reason":str(exc)})
        print("SOURCE_REJECT",row["name"],str(exc),flush=True)
(out/"manifest.json").write_text(json.dumps({"schema":1,"license":"CC-BY-4.0","models":accepted,"rejected":rejected},indent=2))
if not accepted: raise SystemExit("No licensed candidate was retrievable")
