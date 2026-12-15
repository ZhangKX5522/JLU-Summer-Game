#!/bin/bash
# JLU Campus v2.7.0 ｜ 花园与庭院
# Run from the public game's clean master checkout. --build-only stays offline.
set -eu
cd "$(dirname "$0")/.."
exec python3 -B -u tools/distribute.py "$@"
