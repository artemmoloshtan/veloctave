#!/bin/bash
# Second pass: 1080p baseline plus one-at-a-time cost of each layer and effect.
P="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$P/benchmarks/run2"; mkdir -p "$OUT"
GODOT="${GODOT:-$(ls -d /Applications/Godot*.app 2>/dev/null | head -1)/Contents/MacOS/Godot}"
"$GODOT" --headless --path "$P" --import > "$OUT/import.log" 2>&1
: > "$OUT/summary.txt"
run() {   # label  mode  layers  [extra game args...]
  local label="$1" mode="$2" layers="$3"; shift 3
  echo "== $label"
  "$GODOT" --path "$P" --resolution 1920x1080 -- --benchmark="$mode" --bench-out="$OUT" --bench-label="$label" ${layers:+--layers=$layers} "$@" 2>&1 \
    | grep -E "^BENCH|SCRIPT ERROR|Parse Error" | tee -a "$OUT/summary.txt" | cut -c1-160
}
run full_a          trial ""
run full_b          trial ""
run full_fullscreen trial "" --fullscreen
run full_vsync      trial "" --vsync
run old_sky         trial "-skycache"
run no_scenery      trial "-scenery,-clouds,-wisps"
run no_volume       trial "-volume"
run no_vfx          trial "-vfx"
run no_clouds_vfx   trial "-volume,-vfx"
run no_shadows      trial "-shadows"
run no_glow         trial "-glow"
run no_msaa         trial "-msaa"
run no_fog          trial "-fog"
run no_hud          trial "-hud"
run no_trails_lines trial "-trails,-speedlines"
run res_1600x900    trial "" --res=1600x900
run full_race       full  ""
run full_race_old_sky full "-skycache"
run full_race_no_volume full "-volume"
echo "DONE. Results are in $OUT"
