#!/usr/bin/env bash
# Run from a disposable checkout, with Godot 4.5.1 on PATH.
# Optional argument is a clean previous version for cross-version writes.
set -euo pipefail
out=$(mktemp -d)
echo "Reports: $out"
export XDG_DATA_HOME="$out/data" XDG_CONFIG_HOME="$out/config"
godot --headless --editor --import >"$out/import.log" 2>&1
if grep -E '^ERROR:|^SCRIPT ERROR:|^SHADER ERROR:' "$out/import.log"; then exit 1;fi
function check_profile() {
  local name=$1
  local fps=60
  case "$name" in
    yard_film32|models32|running_film30) fps=24 ;;
    places33|styles33) fps=30 ;;
    character_qa) fps=0 ;;
  esac
  local log="$out/$name.log"
  local opts=()
  if ((fps>0)); then opts=(--fixed-fps "$fps");fi
  XDG_DATA_HOME="$out/$name" timeout 220 godot --headless --audio-driver Dummy "${opts[@]}" --script "res://tests/$name.gd" >"$log" 2>&1 || { tail -30 "$log";return 1; }
  if grep -E '^ERROR:|^SCRIPT ERROR:|^SHADER ERROR:|ObjectDB instances leaked' "$log"; then return 1; fi
  grep -q '^PASS:' "$log" || { tail -20 "$log";return 1; }
  echo "PASS: $name"
}
export out
export -f check_profile
xargs -P "${JOBS:-3}" -n1 bash -c 'check_profile "$1"' _ <<'SUITE'
balance25 belt_routes21 boots29 cart_walk cast_motion30 character_qa climate customer_save delivery20 expressions29 farm_day field_effects finery26 first17 garden_paths21 grip29 handcart hero29 intro18 living15 machines market_stress motion29 movement22 movement_film29 navigation15 route19 routes run30 save20 season stage_one startup stride29 studio27 town16 town_life transfer29 wildlife district15 menu17 courtyard_rewards cargo16 growth valley ranch yard_life footing32 carry32 reactions32 rides32 load32 trade context25 models32 outlands motor28 parcels32 crate32 light33 places33 cast_audit33 styles33 yard_film32
menus running_film30 districts shears33
SUITE
if [[ -n ${1:-} ]];then
  export XDG_DATA_HOME="$out/upgrade"
  godot --headless --path "$1" --editor --import >"$out/old.log" 2>&1
  run=(--headless --audio-driver Dummy --fixed-fps 60 --script "$PWD/tests/upgrade33.gd")
  SOURCE_GAME=1 timeout 90 godot --path "$1" "${run[@]}" >"$out/writer.log" 2>&1
  grep '^PASS:' "$out/writer.log"
  for n in 0 1 2;do
    ROUND=$n timeout 90 godot "${run[@]}" >"$out/load-$n.log" 2>&1
    grep '^PASS:' "$out/load-$n.log"
  done
fi
