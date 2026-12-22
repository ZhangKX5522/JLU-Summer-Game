#!/bin/bash
# JLU Campus v3.0.0 ｜ 餐厅，教室与图书馆
# Run from the public game's clean master checkout. --build-only stays offline.
set -eu
cd "$(dirname "$0")/.."
exec python3 -B -u tools/distribute.py "$@"
