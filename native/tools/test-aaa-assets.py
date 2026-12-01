import copy
import importlib.util
import io
import json
from pathlib import Path
import struct
import unittest
from PIL import Image

spec=importlib.util.spec_from_file_location("aaa",Path(__file__).with_name("aaa_assets.py"))
aaa=importlib.util.module_from_spec(spec)
spec.loader.exec_module(aaa)

def fixture():
    image=io.BytesIO()
    Image.new("RGB",(32,32),(60,110,30)).save(image,format="PNG")
    files={"mesh.bin":bytes(96),"textures/leaf.png":image.getvalue()}
    doc={"asset":{"version":"2.0"},"buffers":[{"uri":"mesh.bin","byteLength":96}],
         "bufferViews":[{"buffer":0,"byteOffset":0,"byteLength":36}],
         "accessors":[{"bufferView":0,"componentType":5126,"count":3,"type":"VEC3","min":[0,0,0],"max":[1,1,1]}],
         "images":[{"uri":"textures/leaf.png"}],"textures":[{"source":0}],
         "materials":[{"pbrMetallicRoughness":{"baseColorTexture":{"index":0}}}],
         "meshes":[{"primitives":[{"attributes":{"POSITION":0,"NORMAL":0,"TEXCOORD_0":0},"material":0}]}],
         "nodes":[{"mesh":0}],"scenes":[{"nodes":[0]}],"scene":0}
    return doc,files

class Tests(unittest.TestCase):
    def test_catalog(self):
        c=aaa.validate_catalog(aaa.read_json(aaa.CATALOG))
        self.assertEqual(len(c["models"]),6)
        self.assertEqual(len(c["materials"]),8)
        bad=copy.deepcopy(c)
        bad["materials"][0]["id"]=bad["models"][0]["id"]
        with self.assertRaises(ValueError): aaa.validate_catalog(bad)

    def test_pack(self):
        doc,files=fixture()
        blob,stats=aaa.pack_glb(doc,files.__getitem__,10)
        self.assertEqual(struct.unpack_from("<4sII",blob),(b"glTF",2,len(blob)))
        length,kind=struct.unpack_from("<I4s",blob,12)
        packed=json.loads(blob[20:20+length])
        self.assertEqual(kind,b"JSON")
        self.assertEqual(stats["triangles"],1)
        self.assertEqual(stats["max_texture_edge"],32)
        self.assertNotIn("uri",packed["images"][0])
        self.assertNotIn("uri",packed["buffers"][0])
        self.assertEqual(blob,aaa.pack_glb(doc,files.__getitem__,10)[0])

    def test_budget_and_invalid_source(self):
        doc,files=fixture()
        doc["nodes"]=[{"mesh":0}]*11
        with self.assertRaises(ValueError): aaa.pack_glb(doc,files.__getitem__,10)
        doc,files=fixture()
        doc["bufferViews"][0]["byteLength"]=9999
        with self.assertRaises(ValueError): aaa.pack_glb(doc,files.__getitem__,10)
        doc,files=fixture()
        doc["extensionsRequired"]=["KHR_draco_mesh_compression"]
        with self.assertRaises(ValueError): aaa.pack_glb(doc,files.__getitem__,10)

    def test_uri_and_checksum(self):
        for name in ("../secret","%2e%2e/a","https://evil.example/x","a\\b","/a","data:image/png;base64,abc"):
            with self.assertRaises(ValueError): aaa.safe_uri(name)
        rec={"url":"https://dl.polyhaven.org/a.bin","md5":"a"*32,"size":30}
        self.assertEqual(aaa.dependency_record("textures/a.bin",{"textures/a.bin":rec}),rec)
        with self.assertRaises(ValueError): aaa.dependency_record("a.bin",{"a.bin":{"url":rec["url"]}})
        with self.assertRaises(ValueError): aaa.dependency_record("a.bin",{"x/a.bin":rec})

    def test_resolution(self):
        rec={"url":"https://dl.polyhaven.org/test.gltf","md5":"b"*32,"size":100}
        meta={"gltf":{"1k":{"gltf":rec}}}
        self.assertEqual(aaa.gltf_record(meta,2048),(rec,1024))

if __name__=="__main__":
    unittest.main()
