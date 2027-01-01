#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
mkdir -p build/ao
c++ -O3 -std=c++17 tests/bake/occlusion.cpp -o build/ao/bake
godot --headless --script res://tests/bake/cloth.gd
godot --headless --script res://tests/bake/portrait.gd
printf '%s\n' build/ao/*.geo | sed 's/\.geo$//' | xargs -P 4 -n 1 build/ao/bake
AO_PACK=yes godot --headless --script res://tests/bake/cloth.gd
AO_PACK=yes godot --headless --script res://tests/bake/portrait.gd
