#!/bin/bash
# JLU Campus v3.6.0 ｜ 装备工坊
# Run from the public game's clean master checkout. --build-only stays offline.
set -eu
cd "$(dirname "$0")/.."
exec python3 -B -u tools/distribute.py "$@"
