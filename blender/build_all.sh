#!/usr/bin/env bash
# Build every character and place GLB. Needs Blender's Python module (see README) and the Quaternius packs.
set -euo pipefail
cd "$(dirname "$0")"
PY="${YOM_BLENDER_PY:-.venv/bin/python}"
OUT="${YOM_OUT:-../build/characters}"
export YOM_PACKS="${YOM_PACKS:?set YOM_PACKS to the folder with the extracted packs}"
export YOM_TEX_OUT="${YOM_TEX_OUT:-$OUT/textures}"
mkdir -p "$OUT"
fail=0
for script in characters/*.py; do
  name="$(basename "$script" .py)"
  [[ "$name" == common_* ]] && continue
  start=$(date +%s)
  if log=$("$PY" -I "$script" "$OUT/$name.glb" 2>&1); then
    tris=$(grep -o 'TRIS [0-9]*' <<<"$log" | cut -d' ' -f2)
    echo "PASS $name  ${tris} triangles  $(( $(date +%s) - start ))s"
  else
    echo "FAIL $name"; tail -20 <<<"$log"; fail=1
  fi
done
PLACES="${YOM_PLACES_OUT:-$OUT/../places}"
mkdir -p "$PLACES"
for script in places/*.py; do
  name="$(basename "$script" .py)"
  start=$(date +%s)
  if log=$(YOM_TEX_OUT="$PLACES/textures" "$PY" -I "$script" "$PLACES/$name.glb" 2>&1); then
    tris=$(grep -o 'TRIS [0-9]*' <<<"$log" | cut -d' ' -f2)
    echo "PASS $name  ${tris} triangles  $(( $(date +%s) - start ))s"
  else
    echo "FAIL $name"; tail -20 <<<"$log"; fail=1
  fi
done
exit $fail
