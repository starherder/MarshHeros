"""Preview the saved v0.15 TileMapLayer without running Godot. Requires Pillow."""
from base64 import b64decode
from collections import Counter, defaultdict
from pathlib import Path
import re
import struct
import sys

from PIL import Image


HERE = Path(__file__).resolve().parent
GAME = HERE.parents[2] / "game"
CORNERS = {"top_left": (0, 0), "top_right": (1, 0),
           "bottom_right": (1, 1), "bottom_left": (0, 1)}


def preview(check_original):
    scene = (GAME / "terrain/field.tscn").read_text(encoding="utf-8")
    tileset = (GAME / re.search(r'type="TileSet" [^\]]*?path="res://([^"]+)"', scene)[1]).read_text(encoding="utf-8")
    atlas = Image.open(GAME / re.search(r'type="Texture2D" [^\]]*?path="res://([^"]+)"', tileset)[1])
    properties = defaultdict(dict)
    for col, row, key, value in re.findall(r'^(\d+):(\d+)/0/(\S+) = (\S+)', tileset, re.M):
        properties[int(col), int(row)][key] = value

    # Godot 4.8 stores a 16-bit version followed by 12-byte cell records.
    data = b64decode(re.search(r'tile_map_data = PackedByteArray\("([^"]+)"\)', scene)[1])
    assert data[:2] == b"\0\0", "Unexpected TileMapLayer data version"
    image = Image.new("RGB", (4096, 4096))
    cells, vertices = {}, {}
    for x, y, source, u, v, alternative in struct.iter_unpack("<hhHHHH", data[2:]):
        assert source == alternative == 0, "Expected one atlas without transforms"
        assert 0 <= x < 64 and 0 <= y < 64 and (x, y) not in cells, (x, y)
        tile = properties[u, v]
        kind = ".T~"[int(tile["terrain"])]
        assert (tile.get("custom_data_0") == "true") == (kind == "."), (x, y)
        cells[x, y] = kind
        for corner, (dx, dy) in CORNERS.items():
            key = x + dx, y + dy
            terrain = tile[f"terrains_peering_bit/{corner}_corner"]
            assert vertices.setdefault(key, terrain) == terrain, f"Inconsistent corner {key}"
        patch = atlas.crop((u * 64, v * 64, (u + 1) * 64, (v + 1) * 64))
        image.paste(patch, (x * 64, y * 64))

    assert len(cells) == 4096
    if check_original:
        legacy = (HERE / "terrain_v015.gd").read_text(encoding="utf-8")
        rows = re.findall(r'"([.T~]{64})"', legacy)
        assert len(rows) == 64
        for (x, y), kind in cells.items():
            assert rows[y][x] == kind, (x, y, kind)
    out = HERE / "v0.15/map_overview.png"
    out.parent.mkdir(exist_ok=True)
    image.resize((1536, 1536), Image.Resampling.LANCZOS).save(out)
    print(Counter(cells.values()), len(vertices), "vertices", out)


if __name__ == "__main__":
    preview("--check-original" in sys.argv[1:])
