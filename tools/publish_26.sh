#!/bin/bash
# JLU Campus v2.6.0 ｜ 林荫道与清湖西岸
# Run from the public game's clean master checkout. --build-only stays offline.
set -eu
cd "$(dirname "$0")/.."
exec python3 -B -u tools/distribute.py "$@"
