#!/usr/bin/env sh
# Run from the repository root: sh tools/fetch_cc0_assets.sh
# Downloads two Quaternius CC0 humanoid models into the paths used by AssetPipeline.
set -eu

ROOT="assets/production/characters"
BASE="https://raw.githubusercontent.com/trebeljahr/quaternius-showcase/main/public/glb"
mkdir -p "$ROOT"

fetch_model() {
  source_path="$1"
  output_path="$2"
  expected_min_bytes="$3"
  tmp_path="${output_path}.download"

  echo "Downloading $source_path"
  curl --fail --location --retry 3 --output "$tmp_path" "$BASE/$source_path"

  actual_bytes=$(wc -c < "$tmp_path" | tr -d ' ')
  if [ "$actual_bytes" -lt "$expected_min_bytes" ]; then
    echo "ERROR: downloaded file is unexpectedly small ($actual_bytes bytes): $source_path" >&2
    rm -f "$tmp_path"
    exit 1
  fi

  magic=$(od -An -tx1 -N4 "$tmp_path" | tr -d ' \n')
  if [ "$magic" != "676c5446" ]; then
    echo "ERROR: file is not a GLB (glTF binary header missing): $source_path" >&2
    rm -f "$tmp_path"
    exit 1
  fi

  mv "$tmp_path" "$output_path"
  echo "Installed $output_path ($actual_bytes bytes)"
}

fetch_model "modular_men/Swat.glb" "$ROOT/alpha.glb" 500000
fetch_model "modular_women/Soldier.glb" "$ROOT/bravo.glb" 500000

echo "CC0 character models downloaded. Reimport the project in Godot before testing."
