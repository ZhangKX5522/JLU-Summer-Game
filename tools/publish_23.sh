#!/bin/bash
# JLU Campus v2.3.0 ｜ 校园往事
# Run from the public game's clean master checkout. --build-only stays offline.
set -eu
cd "$(dirname "$0")/.."
exec python3 -B -u tools/distribute.py "$@"
