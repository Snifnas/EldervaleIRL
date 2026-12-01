"""Blender background script. Bake view-independent incident light for native windows."""
import gzip
import json
import math
from collections import defaultdict
from pathlib import Path

import numpy as np
from mathutils.bvhtree import BVHTree
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / "assets/world"
OUT = ROOT / "assets/reflections"
WIDTH, HEIGHT, COLUMNS = 192, 96, 20
VERTEX = np.dtype([("position", "<i2", 3), ("colour", "u1", 3), ("tag", "u1")])
groups = defaultdict(list)
geometry, colours = [], []

for file in sorted(WORLD.glob("chunk_*.bin.gz")):
    with gzip.open(file) as stream:
        vertices = np.frombuffer(stream.read(), dtype=VERTEX).reshape(-1, 3)
    triangles = vertices["position"].astype(np.float32) / 256
    pane = vertices["tag"][:, 0] == 14
    geometry.append(triangles[~pane])
    colours.append(vertices["colour"][~pane, 0].copy())
    if not file.name.endswith("_objects.bin.gz"):
        continue
    for a, b, c in triangles[pane]:
        normal = np.cross(b-a, c-a)
        length = np.linalg.norm(normal)
        if length < 1e-8 or abs(normal[1]) >= .30 * length:
            continue
        normal /= length
        # Both triangles of a rectangular pane share their longest edge.
        u, v = max(((a,b), (b,c), (c,a)), key=lambda edge: np.linalg.norm(edge[0]-edge[1]))
        point = (u+v)/2
        axis = (0 if normal[0] > 0 else 1) if abs(normal[0]) > abs(normal[2]) else (2 if normal[2] > 0 else 3)
        key = f"{math.floor(point[0]/4)},{math.floor(point[2]/4)},{axis}"
        groups[key].append((point, normal))

# Include the actual trees and shrubs using the native distant-detail geometry.
with gzip.open(WORLD / "nature_templates.json.gz") as stream:
    templates = json.load(stream)
for file in sorted(WORLD.glob("nature_*.json.gz")):
    if file.name == "nature_templates.json.gz":
        continue
    with gzip.open(file) as stream:
        plants = json.load(stream)
    for plant in plants:
        if plant["kind"] not in ("oak", "pine", "sapling", "bush"):
            continue
        matrix = np.array(plant["matrix"]).reshape(4,4)
        for i, part in enumerate(templates[plant["far"] or plant["key"]]):
            points = np.array(part["position"]).reshape(-1,3)
            world = (points @ matrix[:3,:3] + matrix[3,:3]).astype(np.float32)
            geometry.append(world.reshape(-1,3,3))
            tint = np.array(plant["colors"][i])
            rgb = np.clip(tint ** (1/2.2)*255, 0, 255).astype(np.uint8)
            colours.append(np.tile(rgb, (len(world)//3, 1)))

points = np.concatenate(geometry).reshape(-1,3)
rgb = np.concatenate(colours)
del geometry, colours
tree = BVHTree.FromPolygons(points, np.arange(len(points)).reshape(-1,3), all_triangles=True)
del points
rows = math.ceil(len(groups)/COLUMNS)
atlas = np.zeros((rows*HEIGHT, COLUMNS*WIDTH, 4), dtype=np.uint8)
directions = []
for y in range(HEIGHT):
    pitch = (.5 - (y+.5)/HEIGHT)*math.pi
    for x in range(WIDTH):
        yaw = ((x+.5)/WIDTH-.5)*math.tau
        directions.append((math.cos(yaw)*math.cos(pitch), math.sin(pitch), math.sin(yaw)*math.cos(pitch)))

tiles = {}
for index, (key, samples) in enumerate(sorted(groups.items())):
    centre = np.mean([p for p, n in samples], axis=0)
    point, normal = min(samples, key=lambda sample: np.linalg.norm(sample[0]-centre))
    origin = tuple(point + normal*.32)
    col, row = index % COLUMNS, index // COLUMNS
    tiles[key] = [col, row]
    tile = np.zeros((HEIGHT*WIDTH, 4), dtype=np.uint8)
    for i, ray in enumerate(directions):
        _, hit_normal, face, distance = tree.ray_cast(origin, ray, 48)
        if face is None:
            continue  # Open sky uses the live weather and time-of-day lighting.
        shade = .64 + .30 * max(0, hit_normal.y)
        tile[i, :3] = rgb[face]*shade
        tile[i, 3] = round(255 * min(1., (48-distance)/10))
    atlas[row*HEIGHT:(row+1)*HEIGHT, col*WIDTH:(col+1)*WIDTH] = tile.reshape(HEIGHT,WIDTH,4)
OUT.mkdir(parents=True, exist_ok=True)
Image.fromarray(atlas).save(OUT / "streets.png", optimize=True)
(OUT / "tiles.json").write_text(json.dumps(tiles, separators=(",",":"))+"\n")
print(f"Baked {len(tiles)} street views at {WIDTH}x{HEIGHT}")
