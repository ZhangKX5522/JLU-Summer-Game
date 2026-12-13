#!/bin/sh
set -eu
cd "$(dirname "$0")"
GO="${GO:-/Applications/Godot.app/Contents/MacOS/Godot}"
python3 forge.py
"$GO" --headless --path stage --script res://bake.gd
"$GO" --headless --path stage --script res://check.gd
if [ "${1:-}" = "--view" ]; then
    "$GO" --path stage --script res://view.gd
fi
