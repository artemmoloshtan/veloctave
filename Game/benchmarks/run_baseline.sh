#!/bin/bash
# Baseline performance at 1080p (design doc, section 5: environment and performance tests).
# Usage: bash run_baseline.sh        Results: JSON + CSV per run in this folder, summary in baseline_summary.txt
P="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$P/benchmarks"
GODOT="${GODOT:-$(ls -d /Applications/Godot*.app 2>/dev/null | head -1)/Contents/MacOS/Godot}"
echo "Godot: $GODOT"
"$GODOT" --version
echo "Refreshing import and class cache..."
"$GODOT" --headless --path "$P" --import > "$OUT/import.log" 2>&1
: > "$OUT/baseline_summary.txt"
run() {   # label  mode  layers  [engine args...]
  local label="$1" mode="$2" layers="$3"; shift 3
  echo "== $label"
  "$GODOT" "$@" --path "$P" --resolution 1920x1080 -- --benchmark="$mode" --bench-out="$OUT" --bench-label="$label" ${layers:+--layers=$layers} 2>&1 \
    | grep -E "^BENCH|SCRIPT ERROR|Parse Error" | tee -a "$OUT/baseline_summary.txt" | cut -c1-200
}
run trial_bare    trial "-clouds,-wisps,-towers,-fins,-ridges,-landmarks,-markers"
run trial_clouds  trial "-towers,-fins,-ridges,-landmarks,-markers"
run trial_near    trial "-ridges,-landmarks"
run trial_full    trial ""
run full_race     full  ""
run trial_full_compat trial "" --rendering-method gl_compatibility --rendering-driver opengl3
echo "DONE. Results are in $OUT"
