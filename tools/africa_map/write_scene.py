#!/usr/bin/env python3
"""Write the generated map (generate.py's JSON) into tscn/main.tscn.

    python3 tools/africa_map/write_scene.py OUT.json tscn/main.tscn

Replaces WorldMap/Regions, WorldMap/Lands and WorldMap/Water; everything else
in the scene is kept. Run it with the scene closed in the editor (or reload the
scene afterwards), otherwise the editor writes its old copy back.
"""
import json
import re
import sys

REGION_SCRIPT = '[ext_resource type="Script" uid="uid://n1x0hhchh4ex" path="res://scripts/region.gd" id="20_region"]'
LABEL_THEME_ID = "8_theme"


def vec_array(points):
    return "PackedVector2Array(" + ", ".join(f"{x:g}, {y:g}" for x, y in points) + ")"


def gd_string(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def sections(text):
    """Split a .tscn into its [header] sections (each with its body)."""
    parts = re.split(r"\n(?=\[)", text)
    return [p.strip("\n") for p in parts if p.strip()]


def main():
    data = json.load(open(sys.argv[1]))
    path = sys.argv[2]
    text = open(path).read()
    parts = sections(text)

    def node_path(part):
        m = re.match(r'\[node name="([^"]+)"(?: type="[^"]+")?(?: parent="([^"]*)")?', part)
        if not m:
            return None
        name, parent = m.group(1), m.group(2)
        if parent is None:
            return ""
        return name if parent == "." else f"{parent}/{name}"

    generated_roots = ("WorldMap/Regions", "WorldMap/Lands", "WorldMap/Water", "WorldMap/Borders")
    dropped_ext = ('id="2_a7rub"', 'id="7_ao1ln"', 'id="10_mapfx"', 'id="20_region"')
    kept = []
    for part in parts:
        if part.startswith("[ext_resource") and any(x in part for x in dropped_ext):
            continue
        if part.startswith("[sub_resource") and "ShaderMaterial_mapfx" in part:
            continue
        if part.startswith("[editable"):
            continue
        np_ = node_path(part) if part.startswith("[node") else None
        if np_ is not None:
            if np_ in ("Backdrop", "Backdrop/Background", "WorldMap/Camera2D"):
                continue
            if any(np_ == root or np_.startswith(root + "/") for root in generated_roots):
                continue
        kept.append(part)

    # Script resource for regions, after the last ext_resource.
    last_ext = max(i for i, p in enumerate(kept) if p.startswith("[ext_resource"))
    kept.insert(last_ext + 1, REGION_SCRIPT)
    if not any('path="res://scripts/map_3d.gd"' in p for p in kept):
        kept.insert(last_ext + 2, '[ext_resource type="Script" path="res://scripts/map_3d.gd" id="21_map3d"]')

    nodes = []
    nodes.append('[node name="Regions" type="Node2D" parent="WorldMap"]')
    for r in data["regions"]:
        label = r["label"]
        ox, oy = label["x"], label["y"]
        polygons = [[(x - ox, y - oy) for x, y in poly] for poly in r["polygons"]]
        nodes.append("\n".join([
            f'[node name="{r["node"]}" type="Node2D" parent="WorldMap/Regions"]',
            f"position = Vector2({ox:g}, {oy:g})",
            'script = ExtResource("20_region")',
            f"region_name = {gd_string(r['name'])}",
            f"population = {r['population']}",
            f"loyalty = {r['loyalty']}",
            f"playable = {'true' if r.get('playable', True) else 'false'}",
            f"owner_name = {gd_string(r['owner'])}",
            f"garrison = {gd_string(r['garrison'])}",
            "neighbours = PackedStringArray(" + ", ".join(gd_string(n) for n in r["neighbours"]) + ")",
            f"label_angle = {label['angle']:g}",
            f"label_width = {label['width']:g}",
            f"label_height = {label['height']:g}",
        ]))
        # The first polygon is the mainland, the others are its islands.
        for k, local in enumerate(polygons):
            nodes.append("\n".join([
                f'[node name="{"Polygon2D" if k == 0 else f"Island{k}"}" type="Polygon2D" parent="WorldMap/Regions/{r["node"]}"]',
                "color = Color(0.96, 0.94, 0.9, 1)",
                f"polygon = {vec_array(local)}",
            ]))
        nodes.append("\n".join([
            f'[node name="Label" type="Label" parent="WorldMap/Regions/{r["node"]}"]',
            "offset_left = -150.0",
            "offset_top = -20.0",
            "offset_right = 150.0",
            "offset_bottom = 20.0",
            "pivot_offset = Vector2(150, 20)",
            f"rotation = {label['angle'] * 3.141592653589793 / 180:.4f}",
            "mouse_filter = 2",
            f'theme = ExtResource("{LABEL_THEME_ID}")',
            'theme_type_variation = &"MapLabel"',
            f"text = {gd_string(r['name'])}",
            "horizontal_alignment = 1",
            "vertical_alignment = 1",
        ]))

    nodes.append('[node name="Lands" type="Node2D" parent="WorldMap"]')
    for land in data["lands"]:
        lines = [
            f'[node name="{land["node"]}" type="Polygon2D" parent="WorldMap/Lands"]',
            "color = Color(0.84, 0.81, 0.75, 1)",
            f"polygon = {vec_array(land['points'])}",
        ]
        if land.get("label"):
            lb = land["label"]
            lines += [
                f"metadata/label = {gd_string(land['name'])}",
                f"metadata/label_position = Vector2({lb['x']:g}, {lb['y']:g})",
                f"metadata/label_angle = {lb['angle']:g}",
                f"metadata/label_width = {lb['width']:g}",
                f"metadata/label_height = {lb['height']:g}",
            ]
        nodes.append("\n".join(lines))

    # Borders between provinces, drawn as glowing seams; "limes" is the frontier of Rome.
    b = data["bounds"]
    nodes.append("\n".join([
        '[node name="Borders" type="Node2D" parent="WorldMap"]',
        f"metadata/map_rect = Rect2({b['x']:g}, {b['y']:g}, {b['w']:g}, {b['h']:g})",
    ]))
    for i, border in enumerate(data["borders"]):
        nodes.append("\n".join([
            f'[node name="{border["kind"].capitalize()}{i}" type="Line2D" parent="WorldMap/Borders"]',
            f"points = {vec_array(border['points'])}",
            "width = 6.0",
            "default_color = Color(0.95, 0.75, 0.35, 1)" if border["kind"] == "limes" else "default_color = Color(0.9, 0.82, 0.6, 1)",
            f'metadata/kind = "{border["kind"]}"',
            f"metadata/playable = {'true' if border.get('playable', True) else 'false'}",
        ]))

    nodes.append('[node name="Water" type="Node2D" parent="WorldMap"]')
    nodes.append('[node name="Lakes" type="Node2D" parent="WorldMap/Water"]')
    for i, lake in enumerate(data["lakes"]):
        name = re.sub(r"[^A-Za-z0-9]", "", lake["name"]) or "Lake"
        nodes.append("\n".join([
            f'[node name="{name}{i}" type="Polygon2D" parent="WorldMap/Water/Lakes"]',
            "color = Color(0.62, 0.69, 0.7, 1)",
            f"polygon = {vec_array(lake['points'])}",
        ]))
    nodes.append('[node name="Rivers" type="Node2D" parent="WorldMap/Water"]')
    for i, river in enumerate(data["rivers"]):
        name = re.sub(r"[^A-Za-z0-9]", "", river["name"]) or "River"
        nodes.append("\n".join([
            f'[node name="{name}{i}" type="Line2D" parent="WorldMap/Water/Rivers"]',
            f"points = {vec_array(river['points'])}",
            f"width = {river['width']:g}",
            "default_color = Color(0.55, 0.65, 0.68, 1)",
            "joint_mode = 2",
            "begin_cap_mode = 2",
            "end_cap_mode = 2",
        ]))

    # Map3D right after the root so its _ready runs before WorldMap's.
    root_index = next(i for i, p in enumerate(kept) if p.startswith("[node") and node_path(p) == "")
    kept.insert(root_index + 1, '[node name="Map3D" type="Node3D" parent="."]\nscript = ExtResource("21_map3d")') \
        if not any(p.startswith('[node name="Map3D"') for p in kept) else None

    world_index = next(i for i, p in enumerate(kept) if p.startswith("[node") and node_path(p) == "WorldMap")
    # After WorldMap and its direct non-UI children: put generated nodes right after the WorldMap node.
    kept[world_index + 1:world_index + 1] = nodes

    open(path, "w").write("\n\n".join(kept) + "\n")


if __name__ == "__main__":
    main()
