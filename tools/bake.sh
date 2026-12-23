#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
B="${B:-/Applications/Blender.app/Contents/MacOS/Blender}"
python3 -c 'import numpy, PIL, shapely; assert hasattr(shapely, "constrained_delaunay_triangles"), "Install Shapely >= 2.1"'
# The published flight is already graded. Bake against the original
# ungraded source in an isolated folder without switching either checkout.
if [[ -z "${C:-}" ]]; then
    base_dir="$(mktemp -d)"
    trap 'rm -rf -- "$base_dir"' EXIT
    C="$base_dir"
    git -C "${JLU_MODELS:-$PWD/../JLU-Campus-Blender}" archive 3dbeddd928273eebe1508e1c208535146ab0057a JLU.blend assets source | tar -xf - -C "$C"
fi
export C
mkdir -p qa
"$B" --factory-startup -b "$C/JLU.blend" --disable-autoexec --python-exit-code 1 -P tools/extract.py
python3 tools/index27.py
zstd -f -13 -T4 qa/indexed.raw -o qa/district.zst
python3 -c "from pathlib import Path as P; P('game/world/district.jlu').write_bytes(P('qa/indexed.raw').stat().st_size.to_bytes(4,'little')+P('qa/district.zst').read_bytes())"
python3 tools/lanterns.py
python3 tools/map.py
python3 tools/skylight38.py
python3 tools/relocate17.py
python3 tools/landforms.py
G="${G:-/Applications/Godot.app/Contents/MacOS/Godot}"
"$G" --headless --path game --script "$PWD/tools/grounds.gd"
python3 tools/camera28.py
python3 tools/treebase.py
python3 tools/atlas.py
mkdir -p tools/heritage/stage/heritage
python3 tools/heritage/streets.py
"$G" --headless --path tools/heritage/stage -s res://streets.gd
cp tools/heritage/stage/heritage/streets.scn game/heritage/streets.scn
