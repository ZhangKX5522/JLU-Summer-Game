#!/bin/zsh
set -e
cd "$(dirname "$0")"
godot="${G:-/Applications/Godot.app/Contents/MacOS/Godot}"
mkdir -p lab/nature
cp ../../game/nature/*.{gd,gdshader,uid,import} ../../game/nature/branches.res lab/nature/
python3 grow.py
cd lab
"$godot" --headless --path . --script res://bake.gd --quit-after 1
"$godot" --headless --editor --path . --import >../lab_import.log 2>&1
"$godot" --headless --path . -s res://check.gd --quit-after 180
"$godot" --path . --windowed --resolution 1280x720 --audio-driver Dummy -s res://shots.gd --quit-after 90 >../run.log 2>&1
head -30 ../run.log
