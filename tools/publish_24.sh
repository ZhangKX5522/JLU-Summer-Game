#!/bin/bash
# JLU Campus v2.4.0 ｜ 求实路与中心运动场
# Run from the public game's clean master checkout. --build-only stays offline.
set -eu
cd "$(dirname "$0")/.."
exec python3 -B -u tools/distribute.py "$@"
