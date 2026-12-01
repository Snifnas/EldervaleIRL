"""R1.1: read-only audit of baked street reflections and exported glass.
Run with Python 3 and Pillow. Never rewrites world assets or the atlas.
Geometry errors are distinct from appearance heuristics (which are warnings).
"""
import argparse
import gzip
import json
import math
import statistics
import struct
from collections import Counter, defaultdict
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
W, H = 192, 96
RECORD = struct.Struct("<hhhBBBB")
AXES = ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1))


def sub(a, b):
    return tuple(x-y for x, y in zip(a, b))


def dot(a, b):
    return sum(x*y for x, y in zip(a, b))


def cross(a, b):
    return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])


def unit(a):
    length = math.sqrt(dot(a, a))
    return tuple(x/length for x in a) if length else None


def midpoint(a, b):
    return tuple((x+y)/2 for x, y in zip(a, b))


def key_for(points, runtime=False):
    a, b, c = points
    n = unit(cross(sub(b, a), sub(c, a)))
    if n is None or abs(n[1]) >= .30:
        return None
    # Godot swaps vertices 1 and 2, then reverses the normal cross product.
    # Reproduce its longest-edge tie rule independently of the bake.
    if runtime:
        b, c = c, b
    edges = ((a, b), (b, c), (c, a))
    lengths = [dot(sub(u, v), sub(u, v)) for u, v in edges]
    index = (1 if lengths[1] > lengths[0] and lengths[1] >= lengths[2]
             else 2 if lengths[2] > lengths[0] else 0) if runtime else lengths.index(max(lengths))
    p = midpoint(*edges[index])
    side = (0 if n[0] > 0 else 1) if abs(n[0]) > abs(n[2]) else (2 if n[2] > 0 else 3)
    return f"{math.floor(p[0]/4)},{math.floor(p[2]/4)},{side}", p, n


def triangles(path):
    raw = gzip.decompress(path.read_bytes())
    if len(raw) % (RECORD.size*3):
        raise ValueError(f"Truncated triangle stream: {path.name}")
    rows = iter(RECORD.iter_unpack(raw))
    for a, b, c in zip(rows, rows, rows):
        if a[6] != 14:
            continue
        yield tuple(tuple(x/256 for x in v[:3]) for v in (a, b, c))


def tile_stats(image, col, row, side):
    # Only the outward hemisphere matters for an exterior pane.
    tile = image.crop((col*W, row*H, (col+1)*W, (row+1)*H))
    pixels = tile.load()
    rgb, alpha = [], []
    for y in range(H):
        pitch = (.5-(y+.5)/H)*math.pi
        for x in range(W):
            yaw = ((x+.5)/W-.5)*math.tau
            ray = (math.cos(yaw)*math.cos(pitch), math.sin(pitch), math.sin(yaw)*math.cos(pitch))
            if dot(ray, AXES[side]) < .2:
                continue
            r, g, b, a = pixels[x, y]
            alpha.append(a/255)
            if a >= 128:
                rgb.append((r, g, b))
    counts = Counter(rgb)
    dominant = counts.most_common(1)[0] if counts else ((0, 0, 0), 0)
    return {"coverage": round(statistics.mean(alpha), 4),
            "opaque_samples": len(rgb),
            "dominant_rgb": list(dominant[0]),
            "dominant_fraction": round(dominant[1]/max(1, len(rgb)), 4),
            "luma_stddev": round(statistics.pstdev([.2126*r+.7152*g+.0722*b for r,g,b in rgb]), 3) if rgb else 0}


def inspect(root):
    world = root/"assets/world"
    reflections = root/"assets/reflections"
    tiles = json.loads((reflections/"tiles.json").read_text())
    manifest = json.loads((world/"world.json").read_text())
    cottage = next(r for r in manifest["rooms"] if r["id"] == "player-home")
    groups, runtime_keys, mismatches = defaultdict(list), Counter(), Counter()
    tagged, skipped = 0, 0
    for path in sorted(world.glob("chunk_*_objects.bin.gz")):
        for points in triangles(path):
            tagged += 1
            baked = key_for(points)
            runtime = key_for(points, True)
            if baked is None:
                skipped += 1
                continue
            bk, p, n = baked
            rk = runtime[0]
            groups[bk].append((p,n))
            runtime_keys[rk] += 1
            if bk != rk:
                mismatches[f"{bk} -> {rk}"] += 1
    errors, warnings, results = [], [], {}
    if not groups:
        errors.append("No tagged vertical glass in exported world")
    missing = sorted(set(runtime_keys)-set(tiles))
    stale = sorted(set(tiles)-set(groups))
    if missing:
        warnings.append(f"{len(missing)} runtime keys absent from bake")
    if stale:
        warnings.append(f"{len(stale)} atlas keys no longer used by exported geometry")
    if mismatches:
        warnings.append(f"{sum(mismatches.values())} triangles differ between bake and runtime edge selection")
    with Image.open(reflections/"streets.png") as original:
        image = original.convert("RGBA")
        if "A" not in original.getbands() and "transparency" not in original.info:
            errors.append("Atlas has no alpha coverage channel")
        if image.width % W or image.height % H:
            errors.append("Atlas dimensions are not an integral tile grid")
        occupied = set()
        for key, cell in sorted(tiles.items()):
            try:
                parts = key.split(",")
                if len(parts) != 3:
                    raise ValueError()
                _, _, side = map(int, parts)
                col, row = cell
                if (type(col) is not int or type(row) is not int or not 0 <= side < 4
                        or col < 0 or row < 0 or (col+1)*W > image.width or (row+1)*H > image.height):
                    raise ValueError()
            except (TypeError, ValueError):
                errors.append(f"Invalid atlas entry: {key}: {cell}")
                continue
            if (col, row) in occupied:
                errors.append(f"Duplicate atlas cell: {key}")
            occupied.add((col,row))
            stat = tile_stats(image, col, row, side)
            samples = groups.get(key, [])
            if samples:
                centre = tuple(statistics.mean(p[i] for p,n in samples) for i in range(3))
                point, normal = min(samples, key=lambda s: dot(sub(s[0],centre),sub(s[0],centre)))
                # Same representative as baker. Offset may be inside another
                # mesh; this report records location, not a confirmed collision.
                stat["capture_origin"] = [round(p+.32*n,4) for p,n in zip(point,normal)]
                stat["max_sample_offset_m"] = round(max(math.dist(p,point) for p,n in samples),4)
                stat["near_cottage"] = any(abs(p[0]-cottage["x"]) <= cottage["w"]/2+1
                    and abs(p[2]-cottage["z"]) <= cottage["d"]/2+1 for p,n in samples)
            stat["triangles"] = runtime_keys[key]
            stat["flat_candidate"] = stat["coverage"] > .8 and (
                stat["dominant_fraction"] > .65 or stat["luma_stddev"] < 6)
            results[key] = stat
    flat = [k for k,s in results.items() if s["flat_candidate"]]
    if flat:
        warnings.append(f"{len(flat)} outward hemispheres have high coverage and low colour variation (heuristic)")
    return {"atlas_size": [image.width,image.height], "tagged_triangles": tagged,
            "nonvertical_or_degenerate": skipped, "baked_keys": len(groups),
            "runtime_keys": len(runtime_keys), "atlas_keys": len(tiles),
            "missing_runtime_keys": missing, "stale_atlas_keys": stale,
            "mapping_mismatches": dict(mismatches), "flat_candidates": flat,
            "cottage_keys": [k for k,s in results.items() if s.get("near_cottage")],
            "errors": errors, "warnings": warnings, "tiles": results}


def self_test():
    points = ((0,0,0),(2,0,0),(2,2,0))
    assert key_for(points) == key_for(points, True)
    assert key_for(((0,0,0),(1,0,0),(0,0,1))) is None
    assert key_for(((0,0,0),(0,0,0),(0,0,0))) is None
    assert key_for(((-.01,0,-.01),(-2,0,-.01),(-2,2,-.01)))[0] == "-1,-1,3"
    flat = tile_stats(Image.new("RGBA",(W,H),(100,70,30,255)),0,0,0)
    assert flat["coverage"] == 1 and flat["dominant_fraction"] == 1 and flat["luma_stddev"] == 0
    clear = tile_stats(Image.new("RGBA",(W,H),(0,0,0,0)),0,0,0)
    assert clear["coverage"] == 0 and clear["opaque_samples"] == 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    self_test()
    if args.self_test:
        print("R1_AUDIT_SELF_TEST_OK")
        return 0
    report = inspect(args.root)
    if args.output:
        args.output.parent.mkdir(parents=True,exist_ok=True)
        args.output.write_text(json.dumps(report,indent=2)+"\n")
    print(json.dumps({k:v for k,v in report.items() if k != "tiles"},indent=2))
    print("R1_AUDIT_" + ("ERROR" if report["errors"] else "OK"))
    return int(bool(report["errors"]))


if __name__ == "__main__":
    raise SystemExit(main())
