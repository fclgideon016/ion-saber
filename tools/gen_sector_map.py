#!/usr/bin/env python3
"""Generiert die Sternenkarten-Presets (M10): data/maps/sector_1.tres + sector_2.tres.

Deterministisch (fest verdrahteter Graph + Typen) — im Godot-Editor im
Inspector anpassbar (Positionen, Typen, Folgen, WRECK-Gewichte). Ausführen:

    python3 tools/gen_sector_map.py
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "data", "maps")

# Graph (15 Knoten, 1-basiert) — zusammenhängend mit Schleifen.
EDGES = [
    (1, 2), (1, 3),
    (2, 4), (2, 5),
    (3, 5), (3, 6),
    (4, 7),
    (5, 7), (5, 8),
    (6, 8),
    (7, 9), (7, 10),
    (8, 9),
    (9, 10), (9, 11), (9, 12),
    (10, 12),
    (11, 12), (11, 13),
    (12, 14),
    (13, 14), (13, 15),
    (14, 15),
]

# Positionen (logisch 1280x720, Kartenbereich mit Rand).
POSITIONS = {
    1: (120, 540), 2: (240, 380), 3: (250, 620),
    4: (400, 250), 5: (420, 480), 6: (410, 640),
    7: (560, 330), 8: (590, 560), 9: (700, 430),
    10: (760, 200), 11: (860, 560), 12: (880, 350),
    13: (990, 480), 14: (1010, 250), 15: (1150, 400),
}

# Typen + Folgen je Sektor. Boss immer Knoten 15 (feste Werte, keine Rampe).
SECTORS = {
    1: {
        "types": {2: "wreck", 4: "station", 6: "wreck", 9: "repair_yard",
                  10: "station", 11: "wreck", 13: "repair_yard"},
        "chip_after": {3, 7, 12},
        "artifact_after": {12},
        "wreck_weights": {2: (0.6, 0.4), 6: (0.5, 0.5), 11: (0.7, 0.3)},
    },
    2: {
        "types": {2: "wreck", 4: "station", 6: "wreck", 9: "repair_yard",
                  10: "station", 11: "wreck", 13: "repair_yard"},
        "chip_after": {3, 8, 12, 14},
        "artifact_after": {8, 14},
        "wreck_weights": {2: (0.4, 0.6), 6: (0.5, 0.5), 11: (0.3, 0.7)},
    },
}


def build_neighbors() -> dict:
    nb = {i: set() for i in range(1, 16)}
    for a, b in EDGES:
        nb[a].add(b)
        nb[b].add(a)
    return nb


def fmt_vector(x: int, y: int) -> str:
    return "Vector2(%d, %d)" % (x, y)


def write_sector(sector_index: int, spec: dict, neighbors: dict) -> str:
    n = 15
    lines = []
    lines.append('[gd_resource type="Resource" script_class="SectorMapData" '
                 'load_steps=%d format=3]' % (n + 2))
    lines.append("")
    lines.append('[ext_resource type="Script" path="res://core/sector_map_data.gd" id="1_sec"]')
    lines.append('[ext_resource type="Script" path="res://core/node_map_data.gd" id="2_node"]')
    lines.append("")
    for i in range(1, n + 1):
        ntype = spec["types"].get(i, "battle")
        boss = "true" if i == n else "false"
        nbs = sorted(neighbors[i])
        nb_str = ", ".join(str(x) for x in nbs)
        chip = "true" if i in spec["chip_after"] and ntype == "battle" else "false"
        arti = "true" if i in spec["artifact_after"] and i in spec["chip_after"] else "false"
        loot, combat = spec["wreck_weights"].get(i, (1.0, 1.0))
        px, py = POSITIONS[i]
        lines.append('[sub_resource type="Resource" id="Resource_n%02d"]' % i)
        lines.append('script = ExtResource("2_node")')
        lines.append('node_index = %d' % i)
        lines.append('type = &"%s"' % ntype)
        lines.append('boss = %s' % boss)
        lines.append('neighbors = Array[int]([%s])' % nb_str)
        lines.append('map_position = %s' % fmt_vector(px, py))
        lines.append('chip_after = %s' % chip)
        lines.append('artifact_after = %s' % arti)
        lines.append('wreck_loot_weight = %.1f' % loot)
        lines.append('wreck_combat_weight = %.1f' % combat)
        lines.append("")
    subs = ", ".join('SubResource("Resource_n%02d")' % i for i in range(1, n + 1))
    lines.append("[resource]")
    lines.append('script = ExtResource("1_sec")')
    lines.append('sector_index = %d' % sector_index)
    lines.append('nodes = Array[ExtResource("2_node")]([%s])' % subs)
    lines.append("")
    return "\n".join(lines)


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    neighbors = build_neighbors()
    for sector_index, spec in SECTORS.items():
        path = os.path.join(OUT_DIR, "sector_%d.tres" % sector_index)
        with open(path, "w", encoding="utf-8") as f:
            f.write(write_sector(sector_index, spec, neighbors))
        print("geschrieben: %s" % path)


if __name__ == "__main__":
    main()
