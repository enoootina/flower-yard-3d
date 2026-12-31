#!/usr/bin/env bash
# Produce independent output for review. Never overwrite the in-game packs.
set -euo pipefail
if [ "$#" != 2 ]; then
  echo "Usage: bash rebuild.sh /path/to/numbered-pngs /new/output" >&2
  exit 2
fi
sheets=$(realpath "$1")
source_dir=$(dirname "$(realpath "$0")")
mkdir "$2"
cd "$2"
mkdir raw models
g++ -std=c++17 -O3 -Wall "$source_dir/sculpt.cpp" -l:libwebp.so.7 -lz -o sculpt
for number in $(seq -w 5 28); do
  files=("$sheets/$number"*.png)
  test "${#files[@]}" -eq 1
  test "$(identify -format '%wx%h' "${files[0]}")" = 1536x1024
  convert "${files[0]}" -alpha off -depth 8 "rgb:raw/$number.rgb"
done
./sculpt > shapes.txt
test "$(wc -l < shapes.txt)" -eq 202
