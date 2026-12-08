"""AI2 private, read-only intake. No asset publication or account mutation."""
import hashlib
import json
import os
import re
import struct
import subprocess
import sys
import tempfile
import urllib.parse
import urllib.request
from pathlib import Path

MAX_BYTES = 200 * 1024 * 1024
MAX_BATCH = 512 * 1024 * 1024
MAX_RECORDS = 16
API = "https://www.googleapis.com/drive/v3/"
ID = re.compile(r"[A-Za-z0-9_-]{10,200}\Z")
SHA = re.compile(r"[0-9a-f]{64}\Z")
SLUG = re.compile(r"[a-z0-9][a-z0-9-]{0,79}\Z")
KINDS = {"skin", "equipment", "enemy", "environment", "prop"}
MIMES = {"model/gltf-binary", "application/octet-stream"}

def require(ok, message):
    if not ok:
        raise ValueError(message)

def record(raw):
    require(isinstance(raw, dict) and set(raw) == {"version","assetId","kind","sha256","bytes"}, "Invalid manifest fields")
    require(type(raw["version"]) is int and raw["version"] == 1, "Invalid manifest version")
    require(isinstance(raw["assetId"], str) and SLUG.fullmatch(raw["assetId"]), "Invalid asset ID")
    require(isinstance(raw["kind"], str) and raw["kind"] in KINDS, "Invalid asset kind")
    require(isinstance(raw["sha256"], str) and SHA.fullmatch(raw["sha256"]), "Invalid SHA-256")
    require(type(raw["bytes"]) is int and 20 <= raw["bytes"] <= MAX_BYTES, "Invalid byte budget")
    return raw

def queue(path):
    paths = sorted(path.glob("*.json"))
    require(0 < len(paths) <= MAX_RECORDS, "Empty or oversized queue")
    rows = []
    for p in paths:
        require(p.is_file() and not p.is_symlink() and p.stat().st_size <= 4096, "Invalid queue entry")
        r = record(json.loads(p.read_text(encoding="utf-8")))
        require(p.name == r["assetId"] + ".json", "Queue name mismatch")
        rows.append(r)
    require(len({r["sha256"] for r in rows}) == len(rows), "Duplicate queued source")
    require(sum(r["bytes"] for r in rows) <= MAX_BATCH, "Batch budget exceeded")
    return rows

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise ValueError("Unexpected Drive redirect")

class Drive:
    def __init__(self, token, folder, opener=None):
        require(isinstance(folder, str) and ID.fullmatch(folder), "Invalid configured folder")
        require(isinstance(token, str) and bool(token) and not any(c.isspace() for c in token), "Missing or invalid Drive token")
        self.token, self.folder = token, folder
        self.opener = opener or urllib.request.build_opener(NoRedirect())
    def request(self, route, params):
        req = urllib.request.Request(API + route + "?" + urllib.parse.urlencode(params), headers={
            "Authorization": "Bearer " + self.token, "Accept-Encoding": "identity"})
        return self.opener.open(req, timeout=60)
    def lookup(self, r):
        name = r["sha256"] + ".glb"
        q = "'" + self.folder + "' in parents and name = '" + name + "' and trashed = false"
        with self.request("files", {"q":q,"fields":"nextPageToken,files(id,name,mimeType,size,sha256Checksum,parents,trashed,capabilities(canDownload))","pageSize":2}) as resp:
            body = resp.read(65537)
        require(len(body) <= 65536, "Oversized Drive metadata")
        data = json.loads(body)
        matches = data.get("files", [])
        require(isinstance(matches,list) and len(matches)==1 and not data.get("nextPageToken"), "Missing or ambiguous source")
        f = matches[0]
        require(isinstance(f.get("id"),str) and ID.fullmatch(f["id"]), "Invalid Drive item ID")
        require(f.get("name")==name and f.get("parents")==[self.folder] and f.get("trashed") is False, "Source outside trusted folder")
        require(f.get("mimeType") in MIMES and f.get("capabilities",{}).get("canDownload") is True, "Source is not a downloadable binary")
        require(f.get("size")==str(r["bytes"]) and f.get("sha256Checksum")==r["sha256"], "Drive metadata checksum/size mismatch")
        return f["id"]
    def ingest(self, r, output):
        r = record(r)
        item_id = self.lookup(r)
        output.mkdir(mode=0o700,parents=True,exist_ok=True)
        target = output / (r["sha256"] + ".glb")
        fd, tmp = tempfile.mkstemp(prefix=".intake-",dir=output)
        try:
            with os.fdopen(fd,"wb") as out, self.request("files/"+item_id,{"alt":"media"}) as resp:
                digest, count, head = hashlib.sha256(), 0, bytearray()
                while True:
                    data = resp.read(1024*1024)
                    if not data:
                        break
                    count += len(data)
                    require(count<=r["bytes"], "Download exceeds expected size")
                    if len(head)<12:
                        head.extend(data[:12-len(head)])
                    digest.update(data)
                    out.write(data)
                require(count==r["bytes"] and digest.hexdigest()==r["sha256"], "Downloaded bytes/checksum mismatch")
                require(len(head)==12 and struct.unpack("<4sII",head)==(b"glTF",2,count), "Invalid GLB v2 header")
            os.replace(tmp,target)
        finally:
            if os.path.exists(tmp):
                os.unlink(tmp)
        return target

def main():
    rows = queue(Path(__file__).resolve().parents[1]/"asset-intake"/"queue")
    release_id = os.environ.get("AI_RELEASE_ID") if "--prepare-release" in sys.argv[1:] else None
    if "--prepare-release" in sys.argv[1:]:
        require(isinstance(release_id, str) and SLUG.fullmatch(release_id), "Invalid release ID")
        rows = [r for r in rows if r["assetId"] == release_id and r["kind"] == "skin"]
        require(len(rows) == 1, "Release source not queued")
        approval = Path(__file__).resolve().parents[1] / "asset-intake" / "approvals" / (release_id + ".json")
        require(approval.is_file() and not approval.is_symlink() and approval.stat().st_size <= 4096, "Committed approval required")
        require("--optimize" in sys.argv[1:] and "--register" in sys.argv[1:] and "--rig" in sys.argv[1:], "Release processing stages required")
    client = Drive(os.environ.get("AI_DRIVE_TOKEN",""),os.environ.get("AI_DRIVE_FOLDER",""))
    # Use a fresh private directory inside the runner's temp area, not the repo.
    with tempfile.TemporaryDirectory(prefix="eldervale-intake-",dir=os.environ.get("RUNNER_TEMP")) as temp:
        sources = []
        for r in rows:
            sources.append((r, client.ingest(r,Path(temp))))
            print("Verified",r["assetId"],r["bytes"],r["sha256"],flush=True)
        if "--optimize" in sys.argv[1:]:
            # Do not expose Drive/OIDC credentials to the model processing child.
            env = {k:os.environ[k] for k in ("PATH","HOME","TMPDIR","LANG","LC_ALL","SYSTEMROOT") if k in os.environ}
            native = Path(__file__).resolve().parents[1]
            for r, source in sources:
                receipt = Path(temp)/(r["assetId"]+".json")
                receipt.write_text(json.dumps(r),encoding="utf-8")
                subprocess.run(["node",str(native/"tools"/"asset_optimize.mjs"),str(source),str(Path(temp)/("candidate-"+r["assetId"])),str(receipt)],check=True,timeout=2400,env=env)
                if "--register" in sys.argv[1:]:
                    subprocess.run(["node",str(native/"tools"/"asset_register.mjs"),str(Path(temp)/("candidate-"+r["assetId"])),str(receipt),str(Path(temp)/("registration-"+r["assetId"]))],check=True,timeout=300,env=env)
                    if "--rig" in sys.argv[1:]:
                        subprocess.run(["node",str(native/"tools"/"asset_rig.mjs"),str(Path(temp)/("registration-"+r["assetId"])),str(Path(temp)/("rig-"+r["assetId"]))],check=True,timeout=600,env=env)
                    if release_id:
                        base = os.environ.get("GITHUB_SHA","")
                        require(re.fullmatch(r"[0-9a-f]{40}",base), "Invalid release base")
                        output = Path(os.environ["RUNNER_TEMP"]) / "ai7-release"
                        subprocess.run(["node",str(native/"tools"/"asset_promote.mjs"),str(Path(temp)/("registration-"+r["assetId"])),str(Path(temp)/("rig-"+r["assetId"])),str(output),r["assetId"],base],check=True,timeout=600,env=env)
                    else:
                        # Bounded hashes for review; never public model bytes or Drive IDs.
                        registration = json.loads((Path(temp)/("registration-"+r["assetId"])/"registration.json").read_text())
                        print("AI7 review output hashes",r["assetId"],json.dumps([{"file":o["file"],"sha256":o["sha256"]} for o in registration["outputs"]]),flush=True)
                        if "--rig" in sys.argv[1:]:
                            rig = json.loads((Path(temp)/("rig-"+r["assetId"])/"rig.json").read_text())
                            print("AI7 rig review",r["assetId"],rig["status"],rig.get("baseSha256"),json.dumps([{"file":o["file"],"sha256":o["sha256"]} for o in rig["outputs"]]),flush=True)
        print("Private transport/processing verified; no assets published.")

if __name__=="__main__":
    try:
        main()
    except Exception as exc:
        # Don't leak tokens, URLs, Drive identifiers, or response bodies into public logs.
        print("AI2 intake rejected:", type(exc).__name__)
        raise SystemExit(1) from None
