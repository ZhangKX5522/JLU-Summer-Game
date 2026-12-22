#!/bin/bash
# JLU Campus v3.3.0 ｜ 轮上校园
# Run from the public game's clean master checkout. --build-only stays offline.
set -eu
cd "$(dirname "$0")/.."
exec python3 -B -u tools/distribute.py "$@"
