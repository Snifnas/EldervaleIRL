import hashlib
import io
import json
import struct
import tempfile
import unittest
from pathlib import Path
from asset_intake import Drive, NoRedirect, record, queue, MAX_BYTES

def blob():
    return struct.pack("<4sII",b"glTF",2,24)+struct.pack("<I4s",4,b"JSON")+b"{}  "

class Fake:
    def __init__(self, meta, content):
        self.meta, self.content = meta, content
        self.urls=[]
    def open(self, req, timeout):
        self.urls.append(req.full_url)
        assert req.full_url.startswith("https://www.googleapis.com/drive/v3/")
        assert req.get_header("Authorization")=="Bearer fixture-token"
        return io.BytesIO(self.content if "alt=media" in req.full_url else json.dumps(self.meta).encode())

class Intake(unittest.TestCase):
    def setUp(self):
        self.data=blob()
        self.r={"version":1,"assetId":"test-skin","kind":"skin","sha256":hashlib.sha256(self.data).hexdigest(),"bytes":len(self.data)}
        self.folder="folder-123456"
        self.meta={"files":[{"id":"file-1234567","name":self.r["sha256"]+".glb","parents":[self.folder],"trashed":False,"mimeType":"model/gltf-binary","size":str(len(self.data)),"sha256Checksum":self.r["sha256"],"capabilities":{"canDownload":True}}]}
    def run_ingest(self, meta=None, data=None, row=None):
        fake=Fake(self.meta if meta is None else meta,self.data if data is None else data)
        with tempfile.TemporaryDirectory() as d:
            output=Path(d)
            try:
                p=Drive("fixture-token",self.folder,fake).ingest(self.r if row is None else row,output)
                return p.read_bytes()
            except Exception:
                self.assertEqual(list(output.iterdir()),[])
                raise
    def test_roundtrip(self):
        self.assertEqual(self.run_ingest(),self.data)
        self.assertEqual(self.run_ingest(),self.data)
    def test_manifest(self):
        for change in [{"assetId":"../x"},{"sha256":"x"},{"bytes":MAX_BYTES+1},{"bytes":True},{"version":True},{"kind":[]},{"url":"https://example.com"}]:
            with self.subTest(change=change),self.assertRaises(ValueError):
                record({**self.r,**change})
    def test_queue(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)
            (p/"test-skin.json").write_text(json.dumps(self.r))
            self.assertEqual(queue(p),[self.r])
            (p/"second.json").write_text(json.dumps({**self.r,"assetId":"second"}))
            with self.assertRaises(ValueError): queue(p)
    def test_missing_duplicate(self):
        for meta in [{"files":[]},{"files":self.meta["files"]*2},{**self.meta,"nextPageToken":"x"}]:
            with self.assertRaises(ValueError): self.run_ingest(meta=meta)
    def test_wrong_metadata(self):
        for change in [{"parents":["other-folder"]},{"sha256Checksum":"a"*64},{"size":"999"},{"mimeType":"application/vnd.google-apps.shortcut"},{"trashed":True},{"capabilities":{"canDownload":False}},{"name":"other.glb"},{"id":"../x"}]:
            with self.subTest(change=change),self.assertRaises(ValueError):
                self.run_ingest(meta={"files":[{**self.meta["files"][0],**change}]})
    def test_corrupt_truncated_oversized(self):
        for data in [self.data[:-1],self.data+b"x",self.data[:-1]+b"x"]:
            with self.assertRaises(ValueError): self.run_ingest(data=data)
    def test_glb_header(self):
        data=b"bad!"+self.data[4:]
        row={**self.r,"sha256":hashlib.sha256(data).hexdigest()}
        meta={"files":[{**self.meta["files"][0],"name":row["sha256"]+".glb","sha256Checksum":row["sha256"]}]}
        with self.assertRaises(ValueError): self.run_ingest(meta=meta,data=data,row=row)
    def test_redirect(self):
        with self.assertRaises(ValueError): NoRedirect().redirect_request(None,None,302,"",{},"https://other.invalid")
    def test_config(self):
        for token,folder in [("",self.folder),("fixture-token","bad/path")]:
            with self.assertRaises(ValueError): Drive(token,folder)

if __name__=="__main__": unittest.main()
