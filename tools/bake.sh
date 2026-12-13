#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
B="${B:-/Applications/Blender.app/Contents/MacOS/Blender}"
C="${C:-$PWD/../JLU-Campus-Blender}"
export C
mkdir -p qa
"$B" --factory-startup -b "$C/JLU.blend" --disable-autoexec --python-exit-code 1 -P tools/extract.py
zstd -f -7 -T4 qa/campus.raw -o qa/district.zst
python3 -c "from pathlib import Path as P; P('game/world/district.jlu').write_bytes(P('qa/campus.raw').stat().st_size.to_bytes(4,'little')+P('qa/district.zst').read_bytes())"
python3 tools/map.py
python3 tools/landforms.py
G="${G:-/Applications/Godot.app/Contents/MacOS/Godot}"
"$G" --headless --path game --script "$PWD/tools/grounds.gd"
python3 tools/treebase.py
python3 tools/atlas.py
mkdir -p tools/heritage/stage/heritage
python3 tools/heritage/streets.py
"$G" --headless --path tools/heritage/stage -s res://streets.gd
cp tools/heritage/stage/heritage/streets.scn game/heritage/streets.scn
