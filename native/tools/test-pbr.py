#!/usr/bin/env python3
"""Offline tests for source integrity, layer ordering, packing and safe URLs."""
import importlib.util
import io
import hashlib
from pathlib import Path
import tempfile
import unittest
from PIL import Image
spec=importlib.util.spec_from_file_location("pbr",Path(__file__).with_name("build-pbr.py"))
pbr=importlib.util.module_from_spec(spec)
spec.loader.exec_module(pbr)

class Pipeline(unittest.TestCase):
    def test_catalog(self):
        c,_=pbr.read_catalog()
        self.assertEqual(len(c["materials"]),16)
        self.assertEqual(c["materials"][c["surface_layers"][9]]["id"],"stone_wall")
        self.assertEqual(c["materials"][c["surface_layers"][11]]["id"],"timber")
        self.assertEqual(c["surface_layers"][14],-1)
        self.assertEqual(c["surface_layers"][20],-1)
    def test_url(self):
        for url in ("http://dl.polyhaven.org/a","https://evil.example/x","https://dl.polyhaven.org@evil.example/a"):
            with self.assertRaises(ValueError):
                pbr.validate_url(url)
        self.assertEqual(pbr.validate_url("https://dl.polyhaven.org/a"),"https://dl.polyhaven.org/a")
    def test_packing_and_offline(self):
        c,_=pbr.read_catalog()
        with tempfile.TemporaryDirectory() as tmp:
            cache=Path(tmp)
            records={}
            for key,mode,value in (("diff","RGB",(40,90,20)),("nor_gl","RGB",(128,128,255)),("rough","L",73),("ao","L",201),("disp","L",144)):
                buffer=io.BytesIO()
                Image.new(mode,(64,64),value).save(buffer,format="PNG")
                data=buffer.getvalue()
                digest=hashlib.md5(data).hexdigest()
                record={"url":"https://dl.polyhaven.org/"+key,"md5":digest,"size":len(data),"format":"png"}
                pbr.atomic(cache/"blobs"/digest,data)
                records[key]=record
            imgs,info=pbr.pack_layer(records,lambda r:pbr.source_bytes(cache,r,True),c["materials"][0],64)
            self.assertEqual(imgs[0].getpixel((0,0)),(40,90,20))
            self.assertEqual(imgs[1].getpixel((0,0)),(128,128,255))
            self.assertEqual(imgs[2].getpixel((0,0)),(201,73,144,0))
            self.assertEqual(info["metal"]["default"],0)
            (cache/"blobs"/records["diff"]["md5"]).write_bytes(b"bad")
            with self.assertRaises(ValueError):
                pbr.source_bytes(cache,records["diff"],True)
    def test_required_maps(self):
        with self.assertRaises(ValueError):
            pbr.pack_layer({},lambda _:b"",{"id":"fixture","default_metal":0},64)
    def test_decode_16bit_height(self):
        image=Image.new("I;16",(64,64),32768)
        buffer=io.BytesIO()
        image.save(buffer,format="PNG")
        self.assertAlmostEqual(pbr.decode(buffer.getvalue(),"L",64).getpixel((0,0)),128,delta=1)
    def test_provider_selection(self):
        record={"url":"https://dl.polyhaven.org/a.png","size":120,"md5":"a"*32}
        self.assertEqual(pbr.select_file({"nor_gl":{"1k":{"png":record}}},"nor_gl",1024)["format"],"png")
        self.assertIsNone(pbr.select_file({},"disp",1024))
        with self.assertRaises(ValueError):
            pbr.select_file({"diff":{"1k":{"jpg":dict(record,md5="bad")}}},"diff",1024)
    def test_real_provider_labels(self):
        record={"url":"https://dl.polyhaven.org/a.png","size":120,"md5":"a"*32}
        meta={name:{"1k":{"jpg":record,"png":record}} for name in ("Diffuse","nor_gl","Rough","AO","Displacement","Metal")}
        for key in pbr.MAP_KEYS:
            self.assertIsNotNone(pbr.select_file(meta,key,1024),key)
        self.assertEqual(pbr.select_file(meta,"diff",1024)["provider_channel"],"Diffuse")
        self.assertEqual(pbr.select_file(meta,"nor_gl",1024)["format"],"png")
        self.assertIsNone(pbr.select_file({"nor_dx":meta["nor_gl"]},"nor_gl",1024))
        self.assertIsNone(pbr.select_file({"rough_ao":meta["Rough"]},"rough",1024))
    def test_resolution_fallback(self):
        record={"url":"https://dl.polyhaven.org/a.png","size":120,"md5":"a"*32}
        meta={"Diffuse":{"2K":{"JPG":record},"4k":{"png":record}}}
        selected=pbr.select_file(meta,"diff",1024)
        self.assertEqual(selected["source_resolution"],"2k")
        self.assertEqual(selected["format"],"jpg")
        self.assertIsNone(pbr.select_file({"Diffuse":{"1k":{"jpg":record}}},"diff",2048))
    def test_import_contract(self):
        config=pbr.import_settings()
        for value in ('importer="2d_array_texture"',"compress/mode=2","mipmaps/generate=true","slices/horizontal=4","slices/vertical=4"):
            self.assertIn(value,config)

if __name__=="__main__":
    unittest.main()
