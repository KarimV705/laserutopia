#!/usr/bin/env python3
"""Build the Africa map of LaserUtopia from Natural Earth data.

    python3 tools/africa_map/generate.py NE_DIR OUT.json

NE_DIR holds ne_50m_admin_0_countries.geojson, ne_50m_lakes.geojson and
ne_50m_rivers_lake_centerlines.geojson (public domain, naturalearthdata.com).
The JSON is then written into tscn/main.tscn by write_scene.py.

How it works: land is rasterized at 0.1°, every African cell goes to the
nearest province seed (see provinces.py) after a smooth noise warp, stray
pieces are merged into their neighbours. Borders are traced along cell edges
and cut into chains between junctions; each chain is simplified and smoothed
once and shared by both provinces, so neighbouring slabs fit exactly.
"""
import json
import math
import sys
from collections import defaultdict, deque

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, __file__.rsplit("/", 1)[0])
from provinces import PROVINCES as AFRICA, ROMAN_LANDS, CONTEXT, ROME, RIVER_NAMES_EXCLUDED, LAKE_CLASSES  # noqa: E402

PROVINCES = AFRICA + ROMAN_LANDS

LON0, LON1, LAT0, LAT1 = -26.0, 62.0, 52.0, -42.0
RES = 0.1
W = int(round((LON1 - LON0) / RES))
H = int(round((LAT0 - LAT1) / RES))
# Map pixels per degree. Slightly narrower in longitude: Africa sits around the equator
# but the playable north is at 30°.
SX, SY = 57.0, 60.0
LON_WEIGHT = 0.95
CONTEXT_BASE = 1000


def lonlat_to_px(lon, lat):
    return ((lon - LON0) * SX, (LAT0 - lat) * SY)


def corner_to_px(r, c):
    # Corner (r, c) of the padded grid; padding shifts by one cell.
    return ((c - 1) * RES * SX, (r - 1) * RES * SY)


def rings(geometry):
    if geometry is None:
        return []
    if geometry["type"] == "Polygon":
        return [geometry["coordinates"][0]]
    if geometry["type"] == "MultiPolygon":
        return [p[0] for p in geometry["coordinates"]]
    return []


def to_raster(ring):
    return [((lon - LON0) / RES, (LAT0 - lat) / RES) for lon, lat in ring]


# --- geometry helpers --------------------------------------------------------

def douglas_peucker(points, tolerance):
    if len(points) < 3:
        return list(points)
    pts = np.asarray(points, dtype=float)
    keep = np.zeros(len(pts), dtype=bool)
    keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        a, b = stack.pop()
        if b <= a + 1:
            continue
        seg = pts[b] - pts[a]
        rel = pts[a + 1:b] - pts[a]
        length = math.hypot(*seg)
        if length < 1e-9:
            d = np.hypot(rel[:, 0], rel[:, 1])
        else:
            d = np.abs(seg[0] * rel[:, 1] - seg[1] * rel[:, 0]) / length
        i = int(np.argmax(d))
        if d[i] > tolerance:
            k = a + 1 + i
            keep[k] = True
            stack.append((a, k))
            stack.append((k, b))
    return [tuple(p) for p in pts[keep]]


def smooth_staircase(points, passes=6):
    """Turn a cell-edge staircase into a smooth line; the ends stay in place."""
    if len(points) < 4:
        return list(points)
    pts = np.asarray(points, dtype=float)
    closed = np.allclose(pts[0], pts[-1])
    for _ in range(passes):
        if closed:
            inner = pts[:-1]
            inner = 0.25 * np.roll(inner, 1, 0) + 0.5 * inner + 0.25 * np.roll(inner, -1, 0)
            pts = np.vstack([inner, inner[:1]])
        else:
            pts[1:-1] = 0.25 * pts[:-2] + 0.5 * pts[1:-1] + 0.25 * pts[2:]
    return [tuple(p) for p in pts]


def chaikin(points, iterations):
    """Corner cutting that keeps both endpoints in place."""
    pts = list(points)
    for _ in range(iterations):
        if len(pts) < 3:
            return pts
        out = [pts[0]]
        for i in range(len(pts) - 1):
            p, q = pts[i], pts[i + 1]
            out.append((0.75 * p[0] + 0.25 * q[0], 0.75 * p[1] + 0.25 * q[1]))
            out.append((0.25 * p[0] + 0.75 * q[0], 0.25 * p[1] + 0.75 * q[1]))
        out.append(pts[-1])
        # Drop the cut points next to the fixed ends so the ends stay sharp junctions.
        pts = [out[0]] + out[2:-2] + [out[-1]] if len(out) > 5 else out
    return pts


def polygon_area(points):
    s = 0.0
    n = len(points)
    for i in range(n):
        x1, y1 = points[i]
        x2, y2 = points[(i + 1) % n]
        s += x1 * y2 - x2 * y1
    return s * 0.5


def self_intersections(points):
    p = np.asarray(points, dtype=float)
    a = p
    b = np.roll(p, -1, axis=0)
    n = len(p)
    count = 0
    for i in range(n):
        j = np.arange(i + 2, n)
        if i == 0:
            j = j[j != n - 1]
        if len(j) == 0:
            continue
        p1, p2 = a[i], b[i]
        q1, q2 = a[j], b[j]

        def orient(u, v, w):
            return (v[..., 0] - u[..., 0]) * (w[..., 1] - u[..., 1]) - (v[..., 1] - u[..., 1]) * (w[..., 0] - u[..., 0])

        o1 = orient(p1, p2, q1)
        o2 = orient(p1, p2, q2)
        o3 = orient(q1, q2, p1[None, :].repeat(len(j), 0))
        o4 = orient(q1, q2, p2[None, :].repeat(len(j), 0))
        count += int(np.sum((o1 * o2 < 0) & (o3 * o4 < 0)))
    return count


def point_segment_distances(points, poly):
    """Distance from each point to the closed polyline poly."""
    a = np.asarray(poly, dtype=float)
    b = np.roll(a, -1, axis=0)
    ab = b - a
    ab_len2 = np.maximum((ab ** 2).sum(1), 1e-9)
    result = np.full(len(points), np.inf)
    for start in range(0, len(points), 2048):
        p = points[start:start + 2048][:, None, :]
        t = np.clip(((p - a[None]) * ab[None]).sum(2) / ab_len2[None], 0, 1)
        proj = a[None] + t[..., None] * ab[None]
        d = np.sqrt(((p - proj) ** 2).sum(2)).min(1)
        result[start:start + 2048] = d
    return result


# --- main --------------------------------------------------------------------

def main():
    ne_dir, out_path = sys.argv[1], sys.argv[2]
    countries = json.load(open(f"{ne_dir}/ne_50m_admin_0_countries.geojson"))["features"]

    africa_img = Image.new("L", (W, H), 0)
    roman_img = Image.new("L", (W, H), 0)
    context_img = Image.new("L", (W, H), 0)
    da, dr, dc = ImageDraw.Draw(africa_img), ImageDraw.Draw(roman_img), ImageDraw.Draw(context_img)
    group_names = list(CONTEXT.keys())
    context_of = {code: gi for gi, g in enumerate(group_names, start=1) for code in CONTEXT[g][1]}
    roman_of = {}
    for pi, prov in enumerate(PROVINCES, start=1):
        for code in prov.get("codes", []):
            roman_of[code] = pi
    for f in countries:
        props = f["properties"]
        code = props["ADM0_A3"]
        for ring in rings(f["geometry"]):
            pts = to_raster(ring)
            if props["CONTINENT"] == "Africa":
                da.polygon(pts, fill=1)
            elif code in roman_of:
                dr.polygon(pts, fill=roman_of[code])
            elif code in context_of:
                dc.polygon(pts, fill=context_of[code])
    africa = np.array(africa_img, dtype=bool)
    roman = np.array(roman_img, dtype=np.int32)
    context = np.array(context_img, dtype=np.int32)

    # African provinces: nearest seed after a smooth warp.
    rng = np.random.default_rng(1120)

    def noise(cells, amplitude):
        small = rng.standard_normal((H // cells + 2, W // cells + 2)).astype(np.float32)
        img = Image.fromarray(small, mode="F").resize((W, H), Image.BICUBIC)
        return np.array(img) * amplitude

    warp_x = noise(45, 0.9) + noise(14, 0.3)
    warp_y = noise(45, 0.9) + noise(14, 0.3)

    seeds, seed_owner = [], []
    for pi, prov in enumerate(PROVINCES, start=1):
        for lon, lat in prov.get("seeds", []):
            seeds.append((lon * LON_WEIGHT, lat))
            seed_owner.append(pi)
    seeds = np.asarray(seeds, dtype=np.float32)
    seed_owner = np.asarray(seed_owner, dtype=np.int32)

    rows, cols = np.nonzero(africa)
    lon = LON0 + (cols + 0.5) * RES + warp_x[rows, cols]
    lat = LAT0 - (rows + 0.5) * RES + warp_y[rows, cols]
    q = np.stack([lon * LON_WEIGHT, lat], 1).astype(np.float32)
    owner = np.empty(len(q), dtype=np.int32)
    for s in range(0, len(q), 20000):
        d = ((q[s:s + 20000, None, :] - seeds[None]) ** 2).sum(2)
        owner[s:s + 20000] = seed_owner[np.argmin(d, 1)]

    grid = np.zeros((H, W), dtype=np.int32)
    grid[context > 0] = CONTEXT_BASE + context[context > 0]
    grid[roman > 0] = roman[roman > 0]
    grid[rows, cols] = owner

    # Islands become provinces of their own.
    index_of = {prov["node"]: pi for pi, prov in enumerate(PROVINCES, start=1)}
    for pi, prov in enumerate(PROVINCES, start=1):
        if "island" not in prov:
            continue
        parent, ilon, ilat = prov["island"]
        if "cut" in prov:
            lon0, lon1, lat0, lat1 = prov["cut"]
            r0, r1 = int((LAT0 - lat1) / RES), int((LAT0 - lat0) / RES) + 1
            c0, c1 = int((lon0 - LON0) / RES), int((lon1 - LON0) / RES) + 1
            box = grid[r0:r1, c0:c1]
            box[box == index_of[parent]] = pi
            continue
        r, c = int((LAT0 - ilat) / RES), int((ilon - LON0) / RES)
        comps = sorted(components(grid == index_of[parent]), key=len, reverse=True)
        for k, comp in enumerate(comps):
            if (r, c) in set(comp):
                if k == 0:
                    print("island joins the mainland, give it a cut:", prov["node"], file=sys.stderr)
                    break
                for cr, cc in comp:
                    grid[cr, cc] = pi
                break
        else:
            print("island not found:", prov["node"], file=sys.stderr)

    merge_stray_pieces(grid, len(AFRICA))

    padded = np.zeros((H + 2, W + 2), dtype=np.int32)
    padded[1:-1, 1:-1] = grid

    chains, edge_chain = build_chains(padded)
    print(f"{len(chains)} border chains", file=sys.stderr)

    # Simplify and smooth every chain once (tolerance and passes in cell units).
    smooth = []
    for corners in chains:
        pts = smooth_staircase([(c, r) for r, c in corners])
        pts = douglas_peucker(pts, 0.18)
        pts = chaikin(pts, 1)
        smooth.append([corner_to_px(r, c) for c, r in pts])

    def is_province(label):
        return 0 < label <= len(PROVINCES)

    def is_roman(label):
        return is_province(label) and PROVINCES[label - 1]["owner"] == ROME

    neighbours = defaultdict(set)
    borders = []
    for cid, (la, lb) in enumerate(edge_chain["labels"]):
        if la == 0 or lb == 0:
            continue  # coast
        if is_province(la) and is_province(lb):
            neighbours[la].add(lb)
            neighbours[lb].add(la)
        if not (is_province(la) or is_province(lb)):
            continue  # between two lands beyond the empire
        length = sum(math.dist(smooth[cid][i], smooth[cid][i + 1]) for i in range(len(smooth[cid]) - 1))
        if length < 40:
            continue  # a scrap of border across a narrow strait
        limes = is_roman(la) != is_roman(lb)
        african = (0 < la <= len(AFRICA)) or (0 < lb <= len(AFRICA))
        borders.append(dict(kind="limes" if limes else "border", playable=african,
                            between=[PROVINCES[n - 1]["node"] if is_province(n) else "" for n in (la, lb)],
                            points=[[round(x, 1), round(y, 1)] for x, y in smooth[cid]]))

    def outer_loops(label):
        loops = trace_loops(padded, label)
        loops.sort(key=lambda l: -abs(polygon_area([e[0] for e in l])))
        if not loops:
            return []
        # The largest loop is an outer coast; holes run the other way round.
        outer = math.copysign(1, polygon_area([e[0] for e in loops[0]]))
        return [l for l in loops if polygon_area([e[0] for e in l]) * outer > 0
                and abs(polygon_area([e[0] for e in l])) >= 12]

    def rounded(poly):
        return [[round(x, 1), round(y, 1)] for x, y in poly]

    regions = []
    for pi, prov in enumerate(PROVINCES, start=1):
        loops = outer_loops(pi)
        if not loops:
            print("no cells:", prov["node"], file=sys.stderr)
            continue
        polys = [assemble(loop, chains, edge_chain, smooth) for loop in loops]
        for poly in polys:
            bad = self_intersections(poly)
            if bad:
                print(f"warning: {prov['node']} self-intersects {bad}x", file=sys.stderr)
        label = place_label(loop_mask(loops[0], padded, pi), polys[0], prov["name"])
        regions.append(dict(
            node=prov["node"], name=prov["name"], owner=prov["owner"], garrison=prov["garrison"],
            population=prov["population"], loyalty=prov["loyalty"],
            playable="seeds" in prov,
            polygons=[rounded(p) for p in polys],
            label=label,
            neighbours=sorted(PROVINCES[n - 1]["node"] for n in neighbours[pi]),
        ))

    lands = []
    for gi, group in enumerate(group_names, start=1):
        label_id = CONTEXT_BASE + gi
        for k, loop in enumerate(outer_loops(label_id)):
            poly = assemble(loop, chains, edge_chain, smooth)
            name = CONTEXT[group][0] if k == 0 else ""
            label = place_label(loop_mask(loop, padded, label_id), poly, name) if name else None
            lands.append(dict(node=f"{group}{k}", name=name, points=rounded(poly), label=label))

    lakes = []
    for f in json.load(open(f"{ne_dir}/ne_50m_lakes.geojson"))["features"]:
        props = f["properties"]
        if props.get("featurecla") not in LAKE_CLASSES:
            continue
        for ring in rings(f["geometry"]):
            if not all(LON0 < lon < LON1 and LAT1 < lat < LAT0 for lon, lat in ring):
                continue
            pts = douglas_peucker([lonlat_to_px(lon, lat) for lon, lat in ring[:-1]], 2.0)
            if len(pts) >= 3 and abs(polygon_area(pts)) > 300:
                lakes.append(dict(name=props.get("name") or "", points=rounded(pts)))

    rivers = []
    for f in json.load(open(f"{ne_dir}/ne_50m_rivers_lake_centerlines.geojson"))["features"]:
        props = f["properties"]
        name = props.get("name") or ""
        rank = props.get("scalerank", 9)
        if rank > 5 or any(x in name for x in RIVER_NAMES_EXCLUDED) or f["geometry"] is None:
            continue
        g = f["geometry"]
        lines = g["coordinates"] if g["type"] == "MultiLineString" else [g["coordinates"]]
        for line in lines:
            line = [(lon, lat) for lon, lat in line if LON0 < lon < LON1 and LAT1 < lat < LAT0]
            pts = douglas_peucker([lonlat_to_px(lon, lat) for lon, lat in line], 3.0)
            if len(pts) >= 2 and sum(math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1)) > 60:
                rivers.append(dict(name=name, width={1: 13, 2: 12, 3: 10, 4: 8}.get(rank, 7), points=rounded(pts)))

    bounds = dict(x=0, y=0, w=round(W * RES * SX, 1), h=round(H * RES * SY, 1))
    json.dump(dict(regions=regions, lands=lands, lakes=lakes, rivers=rivers, borders=borders, bounds=bounds),
              open(out_path, "w"), ensure_ascii=False)
    print(f"{len(regions)} regions, {len(lands)} lands, {len(lakes)} lakes, {len(rivers)} rivers, "
          f"{len(borders)} borders", file=sys.stderr)


def point_in_polygon(p, poly):
    x, y = p
    inside = False
    n = len(poly)
    for i in range(n):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1):
            inside = not inside
    return inside


def components(mask):
    """4-connected components of a boolean mask, as lists of (r, c)."""
    seen = np.zeros_like(mask, dtype=bool)
    result = []
    h, w = mask.shape
    for r0, c0 in zip(*np.nonzero(mask)):
        if seen[r0, c0]:
            continue
        comp = []
        queue = deque([(r0, c0)])
        seen[r0, c0] = True
        while queue:
            r, c = queue.popleft()
            comp.append((r, c))
            for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                rr, cc = r + dr, c + dc
                if 0 <= rr < h and 0 <= cc < w and mask[rr, cc] and not seen[rr, cc]:
                    seen[rr, cc] = True
                    queue.append((rr, cc))
        result.append(comp)
    return result


def merge_stray_pieces(grid, province_count):
    """Each province keeps its largest piece; other pieces join the neighbour
    they touch most. Pieces touching only the sea (islands) stay."""
    h, w = grid.shape
    for _ in range(6):
        changed = False
        for pi in range(1, province_count + 1):
            comps = components(grid == pi)
            if len(comps) < 2:
                continue
            comps.sort(key=len, reverse=True)
            for comp in comps[1:]:
                counts = defaultdict(int)
                for r, c in comp:
                    for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        rr, cc = r + dr, c + dc
                        if 0 <= rr < h and 0 <= cc < w:
                            v = grid[rr, cc]
                            if v != pi and 0 < v <= province_count:
                                counts[v] += 1
                if counts:
                    target = max(counts, key=counts.get)
                    for r, c in comp:
                        grid[r, c] = target
                    changed = True
        if not changed:
            return


def build_chains(g):
    """Cut all cell-edge borders into chains that run between junction corners."""
    hp, wp = g.shape
    a = g[:-1, :-1]
    b = g[:-1, 1:]
    d = g[1:, :-1]
    e = g[1:, 1:]
    distinct = (1 + (b != a).astype(int) + ((d != a) & (d != b)).astype(int)
                + ((e != a) & (e != b) & (e != d)).astype(int))
    checker = (a == e) & (b == d) & (a != b)
    junction = np.zeros((hp + 1, wp + 1), dtype=bool)
    junction[1:-1, 1:-1] = (distinct >= 3) | checker

    edges = []      # (u, v, label pair)
    incident = defaultdict(list)
    # Horizontal edges between cell (r-1, c) and (r, c): corners (r, c) -> (r, c+1)
    rr, cc = np.nonzero(g[:-1, :] != g[1:, :])
    for r, c in zip(rr + 1, cc):
        u, v = (r, c), (r, c + 1)
        edges.append((u, v, (int(g[r - 1, c]), int(g[r, c]))))
    # Vertical edges between cell (r, c-1) and (r, c): corners (r, c) -> (r+1, c)
    rr, cc = np.nonzero(g[:, :-1] != g[:, 1:])
    for r, c in zip(rr, cc + 1):
        u, v = (r, c), (r + 1, c)
        edges.append((u, v, (int(g[r, c - 1]), int(g[r, c]))))
    for i, (u, v, _) in enumerate(edges):
        incident[u].append(i)
        incident[v].append(i)

    used = [False] * len(edges)
    chains = []
    labels = []
    chain_of_edge = {}

    def walk(start_edge, corner):
        """Follow edges from `corner` away from start_edge until a junction."""
        path = []
        prev = start_edge
        while not junction[corner] and len(incident[corner]) == 2:
            nxt = incident[corner][0] if incident[corner][1] == prev else incident[corner][1]
            if used[nxt]:
                break
            used[nxt] = True
            path.append(nxt)
            u, v, _ = edges[nxt]
            corner = v if u == corner else u
            prev = nxt
        return path

    for i in range(len(edges)):
        if used[i]:
            continue
        used[i] = True
        u, v, pair = edges[i]
        forward = walk(i, v)
        backward = walk(i, u)
        sequence = list(reversed(backward)) + [i] + forward
        # Corner list along the sequence.
        corners = []
        first = edges[sequence[0]]
        if len(sequence) == 1:
            corners = [first[0], first[1]]
        else:
            second = edges[sequence[1]]
            start = first[0] if first[1] in (second[0], second[1]) else first[1]
            corners = [start]
            for k in sequence:
                eu, ev, _ = edges[k]
                corners.append(ev if eu == corners[-1] else eu)
        cid = len(chains)
        chains.append(corners)
        labels.append(tuple(sorted(pair)))
        index = {}
        for k, corner in enumerate(corners):
            index.setdefault(corner, k)
        for k in sequence:
            chain_of_edge[frozenset(edges[k][:2])] = cid
        chains[cid] = corners
        chain_index.append(index)
    return chains, {"edge": chain_of_edge, "labels": labels, "index": chain_index}


chain_index = []


def trace_loops(g, label):
    """Clockwise (screen) boundary loops of all cells with `label`, as lists of (u, v) corner edges."""
    rr, cc = np.nonzero(g == label)
    out = defaultdict(list)
    for r, c in zip(rr, cc):
        if g[r - 1, c] != label:
            out[(r, c)].append((r, c + 1))
        if g[r, c + 1] != label:
            out[(r, c + 1)].append((r + 1, c + 1))
        if g[r + 1, c] != label:
            out[(r + 1, c + 1)].append((r + 1, c))
        if g[r, c - 1] != label:
            out[(r + 1, c)].append((r, c))
    loops = []
    while out:
        start = next(iter(out))
        loop = []
        u = start
        while True:
            targets = out.get(u)
            if not targets:
                break
            v = targets.pop()
            if not targets:
                del out[u]
            loop.append((u, v))
            u = v
            if u == start:
                break
        if len(loop) >= 4:
            loops.append(loop)
    return loops


def assemble(loop, chains, edge_chain, smooth):
    """Polygon (map px) for a loop of corner edges, built from the smoothed chains."""
    ids = [edge_chain["edge"][frozenset(e)] for e in loop]
    n = len(loop)
    if all(cid == ids[0] for cid in ids):
        cid = ids[0]
        pts = smooth[cid][:-1] if smooth[cid][0] == smooth[cid][-1] else smooth[cid]
        index = edge_chain["index"][cid]
        u, v = loop[0]
        return list(pts) if is_forward(index, len(chains[cid]), u, v) else list(reversed(pts))
    start = next(i for i in range(n) if ids[i] != ids[i - 1])
    result = []
    i = 0
    while i < n:
        k = (start + i) % n
        cid = ids[k]
        u, v = loop[k]
        index = edge_chain["index"][cid]
        pts = smooth[cid] if is_forward(index, len(chains[cid]), u, v) else list(reversed(smooth[cid]))
        result.extend(pts[:-1])
        while i < n and ids[(start + i) % n] == cid:
            i += 1
    return result


def is_forward(index, length, u, v):
    iu, iv = index.get(u, -2), index.get(v, -1)
    return iv == iu + 1 or (iv == 0 and iu == length - 2)


def loop_mask(loop, g, label):
    """Cells of `label` inside this loop (for one island of a context land)."""
    poly = [(c, r) for (r, c), _ in loop]
    img = Image.new("L", (g.shape[1], g.shape[0]), 0)
    ImageDraw.Draw(img).polygon(poly, fill=1)
    inside = np.array(img, dtype=bool) & (g == label)
    return inside[1:-1, 1:-1]


def place_label(mask, poly, text):
    """Label point, angle and room, EU-style: along the province's long axis."""
    rows, cols = np.nonzero(mask)
    if len(rows) == 0:
        return None
    centers = np.stack([(cols + 0.5) * RES * SX, (rows + 0.5) * RES * SY], 1)
    step = max(1, len(centers) // 6000)
    sample = centers[::step]
    dist = point_segment_distances(sample, poly)
    inside = np.array([point_in_polygon(p, poly) for p in sample[np.argsort(-dist)[:400]]])
    order = np.argsort(-dist)[:400][inside]
    if len(order) == 0:
        order = np.argsort(-dist)[:1]
    centroid = centers.mean(0)
    reach = math.sqrt(len(centers)) * RES * SX
    score = dist[order] - 0.25 * np.hypot(*(sample[order] - centroid).T) * (dist[order].max() / max(reach, 1))
    best = sample[order[int(np.argmax(score))]]
    radius = float(dist[order[int(np.argmax(score))]])

    # Long axis from the cell distribution.
    cov = np.cov((centers - centroid).T) if len(centers) > 2 else np.eye(2)
    values, vectors = np.linalg.eigh(cov)
    major = vectors[:, int(np.argmax(values))]
    angle = math.degrees(math.atan2(major[1], major[0]))
    if angle > 90:
        angle -= 180
    if angle < -90:
        angle += 180
    elongation = math.sqrt(max(values.max(), 1e-9) / max(values.min(), 1e-9))
    if elongation < 1.4:
        angle = 0.0
    angle = max(-40.0, min(40.0, angle))

    # Room along that axis through the label point.
    direction = np.array([math.cos(math.radians(angle)), math.sin(math.radians(angle))])
    span = 0.0
    for sign in (1, -1):
        t = 0.0
        while t < 4000:
            p = best + direction * (t + 6) * sign
            if not point_in_polygon(p, poly):
                break
            t += 6
        span += t
    return dict(x=round(float(best[0]), 1), y=round(float(best[1]), 1), angle=round(angle, 1),
                width=round(span * 0.78, 1), height=round(radius * 1.5, 1))


if __name__ == "__main__":
    main()
